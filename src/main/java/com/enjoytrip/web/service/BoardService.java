package com.enjoytrip.web.service;

import java.util.List;
import java.util.Set;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.enjoytrip.web.model.BoardPage;
import com.enjoytrip.web.model.BoardPost;
import com.enjoytrip.web.model.ReviewRating;
import com.enjoytrip.web.model.Member;
import com.enjoytrip.web.repository.BoardRepository;

@Service
public class BoardService {

    public static final List<String> REGIONS = List.of(
        "서울", "부산", "대구", "인천", "광주", "대전", "울산", "세종",
        "경기", "강원", "충북", "충남", "전북", "전남", "경북", "경남", "제주", "전국"
    );

    private static final Set<String> REGION_SET = Set.copyOf(REGIONS);
    private static final int PAGE_SIZE = 10;

    private final BoardRepository repository;
    private final MarathonService marathonService;

    private final org.springframework.context.ApplicationEventPublisher events;

    public BoardService(BoardRepository repository, MarathonService marathonService,
            org.springframework.context.ApplicationEventPublisher events) {
        this.repository = repository;
        this.marathonService = marathonService;
        this.events = events;
    }

    record ReviewChanged(long marathonId) {}

    private void reviewChanged(Long id) {
        if (id != null) events.publishEvent(new ReviewChanged(id));
    }

    public BoardPage findPage(String region, String keyword, int requestedPage, boolean freeBoard) {
        String normalizedRegion = freeBoard ? "" : normalizeRegionFilter(region);
        String normalizedKeyword = normalizeKeyword(keyword);
        long totalCount = repository.countPosts(normalizedRegion, normalizedKeyword, freeBoard);
        int totalPages = (int) Math.ceil(totalCount / (double) PAGE_SIZE);
        int page = Math.max(1, requestedPage);

        if (totalPages > 0) {
            page = Math.min(page, totalPages);
        } else {
            page = 1;
        }

        int offset = (page - 1) * PAGE_SIZE;
        List<BoardPost> posts = repository.findPosts(
            normalizedRegion,
            normalizedKeyword,
            offset,
            PAGE_SIZE,
            freeBoard
        );

        return new BoardPage(
            posts,
            page,
            PAGE_SIZE,
            totalCount,
            totalPages,
            normalizedRegion,
            normalizedKeyword
        );
    }

    public BoardPage findMarathonReviews(long marathonId, int requestedPage) {
        long totalCount = repository.countPostsByMarathonId(marathonId);
        int totalPages = (int) Math.ceil(totalCount / (double) PAGE_SIZE);
        int page = Math.max(1, requestedPage);

        if (totalPages > 0) {
            page = Math.min(page, totalPages);
        } else {
            page = 1;
        }

        int offset = (page - 1) * PAGE_SIZE;
        List<BoardPost> posts = totalCount > 0
            ? repository.findPostsByMarathonId(marathonId, offset, PAGE_SIZE)
            : List.of();

        return new BoardPage(
            posts,
            page,
            PAGE_SIZE,
            totalCount,
            totalPages,
            "",
            ""
        );
    }

    public BoardPost findPost(long postId) {
        if (postId <= 0) {
            return null;
        }

        BoardPost post = repository.findById(postId);

        if (post != null) {
            repository.increaseViewCount(postId);
            post.setViewCount(post.getViewCount() + 1);
        }

        return post;
    }

    public BoardPost findPostWithoutViewIncrease(long postId) {
        if (postId <= 0) {
            return null;
        }
        return repository.findById(postId);
    }

    @Transactional
    public long create(
        Member member,
        String region,
        String title,
        String content,
        Long marathonId,
        ReviewRating rating
    ) {
        BoardPost post = new BoardPost();
        post.setMemberId(member.id());
        post.setAuthorName(member.name());
        post.setRegion(marathonId == null ? null : validateRegion(region));
        post.setTitle(validateTitle(title));
        post.setContent(validateContent(content));
        post.setMarathonId(validateMarathonId(marathonId));
        if (rating != null) rating.validate(marathonId);
        long postId = repository.create(post);
        if (rating != null) repository.replaceRating(postId, rating);
        reviewChanged(marathonId);
        return postId;
    }

    @Transactional
    public void update(
        long postId,
        Member member,
        String region,
        String title,
        String content,
        Long marathonId,
        ReviewRating rating
    ) {
        BoardPost existing = repository.findById(postId);
        verifyOwner(existing, member);

        if (rating != null) rating.validate(marathonId);
        String validatedContent = validateContent(content);
        boolean updated = repository.update(
            postId,
            member.id(),
            validateMarathonId(marathonId),
            marathonId == null ? null : validateRegion(region),
            validateTitle(title),
            validatedContent
        );

        if (!updated) {
            throw new IllegalStateException("게시글이 변경되었거나 삭제되었습니다.");
        }
        if (existing.getRating() != null || rating != null) repository.replaceRating(postId, rating);
        if (!java.util.Objects.equals(existing.getMarathonId(), marathonId)) {
            reviewChanged(existing.getMarathonId());
            reviewChanged(marathonId);
        } else if (!java.util.Objects.equals(existing.getContent(), validatedContent)) {
            reviewChanged(marathonId);
        }
    }

    @Transactional
    public void delete(long postId, Member member) {
        BoardPost existing = repository.findById(postId);
        verifyOwner(existing, member);

        if (!repository.delete(postId, member.id())) {
            throw new IllegalStateException("게시글이 변경되었거나 삭제되었습니다.");
        }
        reviewChanged(existing.getMarathonId());
    }

    private void verifyOwner(BoardPost post, Member member) {
        if (post == null) {
            throw new IllegalArgumentException("게시글을 찾을 수 없습니다.");
        }

        if (member == null
                || post.getMemberId() == null
                || post.getMemberId().longValue() != member.id()) {
            throw new SecurityException("작성자만 게시글을 수정하거나 삭제할 수 있습니다.");
        }
    }

    private String normalizeRegionFilter(String region) {
        if (region == null || region.isBlank()) {
            return "";
        }
        String value = region.strip();
        if (!REGION_SET.contains(value)) {
            throw new IllegalArgumentException("지역 선택값이 올바르지 않습니다.");
        }
        return value;
    }

    private String normalizeKeyword(String keyword) {
        if (keyword == null || keyword.isBlank()) {
            return "";
        }
        String value = keyword.strip();
        if (value.length() > 50) {
            throw new IllegalArgumentException("검색어는 50자 이내로 입력해 주세요.");
        }
        return value;
    }

    private Long validateMarathonId(Long marathonId) {
        marathonService.validateOptionalMarathon(marathonId);
        return marathonId;
    }

    private String validateRegion(String region) {
        if (region == null || !REGION_SET.contains(region.strip()) || "전국".equals(region.strip())) {
            throw new IllegalArgumentException("게시글 지역을 선택해 주세요.");
        }
        return region.strip();
    }

    private String validateTitle(String title) {
        String value = MemberService.text(title, 100, "제목");
        if (value.length() < 2) {
            throw new IllegalArgumentException("제목은 2자 이상 입력해 주세요.");
        }
        return value;
    }

    private String validateContent(String content) {
        String value = MemberService.text(content, 10000, "내용");
        if (value.length() < 5) {
            throw new IllegalArgumentException("내용은 5자 이상 입력해 주세요.");
        }
        return value;
    }
}
