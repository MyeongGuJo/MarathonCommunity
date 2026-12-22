package com.enjoytrip.web.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.any;
import static org.mockito.Mockito.argThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.enjoytrip.web.model.Member;
import com.enjoytrip.web.model.ReviewRating;
import com.enjoytrip.web.model.BoardPage;
import com.enjoytrip.web.model.BoardPost;
import com.enjoytrip.web.repository.BoardRepository;

@ExtendWith(MockitoExtension.class)
class BoardServiceTest {

    @Mock
    private BoardRepository repository;

    @Mock
    private MarathonService marathonService;

    private BoardService service;
    private final List<Object> changes = new java.util.ArrayList<>();

    @BeforeEach
    void setUp() {
        service = new BoardService(repository, marathonService, changes::add);
    }


    @Test
    void createWithoutMarathonStoresFreeBoardPostWithoutRegion() {
        Member member = new Member(7L, "runner@example.com", "러너", "서울");
        when(repository.create(any(BoardPost.class))).thenReturn(11L);

        long postId = service.create(member, null, "자유 글 제목", "자유게시판 내용입니다.", null, null);

        assertThat(postId).isEqualTo(11L);
        verify(repository).create(argThat(post ->
            post.getMarathonId() == null && post.getRegion() == null
        ));
    }

    @Test
    void createWithMarathonRequiresAndStoresRegion() {
        Member member = new Member(7L, "runner@example.com", "러너", "서울");
        when(repository.create(any(BoardPost.class))).thenReturn(12L);

        service.create(member, "서울", "마라톤 후기", "대회에 참가한 후기입니다.", 3L, null);

        verify(repository).create(argThat(post ->
            Long.valueOf(3L).equals(post.getMarathonId()) && "서울".equals(post.getRegion())
        ));
    }

    @Test
    void findMarathonReviewsReturnsOnlyLinkedPostsForRequestedPage() {
        BoardPost post = new BoardPost();
        post.setPostId(1L);
        post.setMarathonId(3L);
        post.setTitle("화성 효 후기");

        when(repository.countPostsByMarathonId(3L)).thenReturn(1L);
        when(repository.findPostsByMarathonId(3L, 0, 10)).thenReturn(List.of(post));

        BoardPage result = service.findMarathonReviews(3L, 1);

        assertThat(result.getTotalCount()).isEqualTo(1L);
        assertThat(result.getTotalPages()).isEqualTo(1);
        assertThat(result.getPage()).isEqualTo(1);
        assertThat(result.getPosts()).containsExactly(post);
        verify(repository).findPostsByMarathonId(3L, 0, 10);
    }

    @Test
    void findMarathonReviewsSkipsListQueryWhenCountIsZero() {
        when(repository.countPostsByMarathonId(527L)).thenReturn(0L);

        BoardPage result = service.findMarathonReviews(527L, 1);

        assertThat(result.getTotalCount()).isEqualTo(0L);
        assertThat(result.getTotalPages()).isEqualTo(0);
        assertThat(result.getPosts()).isEmpty();
        verify(repository, never()).findPostsByMarathonId(527L, 0, 10);
    }

    @Test
    void rejectsInvalidScoresAndFreeBoardRatingsBeforeSaving() {
        Member member = new Member(7L, "runner@example.com", "러너", "서울");
        for (var invalid : List.of(
                new ReviewRating("10K", null, 4, 5, null),
                new ReviewRating("10K", 1, 0, 5, null),
                new ReviewRating("10K", 1, 4, 6, null),
                new ReviewRating("UNKNOWN", 1, 4, 5, null),
                new ReviewRating("10K", 1, 4, 5, "가".repeat(151)))) {
            assertThatThrownBy(() -> service.create(member, "서울", "후기", "참가했습니다.", 3L, invalid))
                    .isInstanceOf(IllegalArgumentException.class);
        }
        var rating = new ReviewRating("10K", 1, 4, 5, null);
        assertThatThrownBy(() -> service.create(member, null, "자유 글", "본문입니다.", null, rating))
                .isInstanceOf(IllegalArgumentException.class);
        verify(repository, never()).create(any());
    }

    @Test
    void ratingFollowsPostCreationAndIsRemovedOnFreeBoardConversion() {
        Member member = new Member(7L, "runner@example.com", "러너", "서울");
        var rating = new ReviewRating("10K", 1, 4, 5, null);
        when(repository.create(any())).thenReturn(12L);
        service.create(member, "서울", "마라톤 후기", "참가했습니다.", 3L, rating);
        verify(repository).replaceRating(12L, rating);

        var post = new BoardPost();
        post.setMemberId(7L);
        post.setMarathonId(3L);
        post.setRating(rating);
        when(repository.findById(12L)).thenReturn(post);
        when(repository.update(12L, 7L, null, null, "자유 글", "본문입니다.")).thenReturn(true);
        service.update(12L, member, null, "자유 글", "본문입니다.", null, null);
        verify(repository).replaceRating(12L, null);
        assertThat(changes).containsExactly(new BoardService.ReviewChanged(3), new BoardService.ReviewChanged(3));
    }

    @Test
    void refreshesOnlyChangedReviewTextOrAffectedRaces() {
        Member member = new Member(7L, "runner@example.com", "러너", "서울");
        var post = new BoardPost();
        post.setMemberId(7L);
        post.setMarathonId(3L);
        post.setContent("기존 후기입니다.");
        when(repository.findById(12L)).thenReturn(post);
        when(repository.update(12L, 7L, 3L, "서울", "제목 변경", post.getContent())).thenReturn(true);
        service.update(12L, member, "서울", "제목 변경", post.getContent(), 3L, null);
        assertThat(changes).isEmpty();
        when(repository.update(12L, 7L, 3L, "서울", "제목 변경", "변경된 후기입니다.")).thenReturn(true);
        service.update(12L, member, "서울", "제목 변경", "변경된 후기입니다.", 3L, null);
        when(repository.delete(12L, 7L)).thenReturn(true);
        service.delete(12L, member);
        assertThat(changes).containsExactly(new BoardService.ReviewChanged(3), new BoardService.ReviewChanged(3));
    }
}
