package com.enjoytrip.web.controller;

import java.util.List;
import java.util.Map;

import com.enjoytrip.web.dao.QnaMapper;
import com.enjoytrip.web.dao.QnaMapper.Post;
import com.enjoytrip.web.dao.QnaMapper.PostSummary;
import com.enjoytrip.web.dao.QnaMapper.Reply;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/qna")
public class QnaController {
    public record ReplyInput(String content) {}

    public record PostInput(String title, String content) {
        PostInput validated() {
            String cleanTitle = title == null ? "" : title.strip();
            String cleanContent = content == null ? "" : content.strip();
            if (cleanTitle.isEmpty() || cleanTitle.length() > 120
                    || cleanContent.isEmpty() || cleanContent.length() > 5000) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "제목은 1~120자, 내용은 1~5000자로 입력해 주세요.");
            }
            return new PostInput(cleanTitle, cleanContent);
        }
    }

    private final QnaMapper posts;
    private final MemberController members;

    public QnaController(QnaMapper posts, MemberController members) {
        this.posts = posts;
        this.members = members;
    }

    @GetMapping
    public List<PostSummary> list() {
        return posts.findAll();
    }

    @GetMapping("/{id}")
    public Post detail(@PathVariable("id") long id) {
        Post post = posts.findById(id);
        if (post == null) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "게시글을 찾을 수 없습니다.");
        }
        return post;
    }

    @GetMapping("/{id}/replies")
    public List<Reply> replies(@PathVariable("id") long id) {
        detail(id);
        return posts.findReplies(id);
    }

    @PostMapping("/{id}/replies")
    @ResponseStatus(HttpStatus.CREATED)
    public void createReply(@PathVariable("id") long id, @RequestBody ReplyInput input,
                            HttpServletRequest request) {
        long authorId = authenticate(request);
        String content = input.content() == null ? "" : input.content().strip();
        if (content.isEmpty() || content.length() > 2000) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "답글은 1~2000자로 입력해 주세요.");
        }
        if (posts.insertReply(id, authorId, content) == 0) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "게시글을 찾을 수 없습니다.");
        }
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public void create(@RequestBody PostInput input, HttpServletRequest request) {
        long authorId = authenticate(request);
        PostInput post = input.validated();
        posts.insert(authorId, post.title(), post.content());
    }

    @PutMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void update(@PathVariable("id") long id, @RequestBody PostInput input,
                       HttpServletRequest request) {
        long authorId = authenticate(request);
        requireAuthor(id, authorId);
        PostInput post = input.validated();
        if (posts.update(id, authorId, post.title(), post.content()) == 0) {
            requireAuthor(id, authorId);
        }
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable("id") long id, HttpServletRequest request) {
        long authorId = authenticate(request);
        if (posts.delete(id, authorId) == 0) {
            requireAuthor(id, authorId);
        }
    }

    private long authenticate(HttpServletRequest request) {
        long authorId = members.requireMember(request).member().id();
        members.validateCsrf(request);
        return authorId;
    }

    private void requireAuthor(long id, long authorId) {
        if (detail(id).authorId() != authorId) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "작성자만 변경할 수 있습니다.");
        }
    }

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Map<String, String>> handleStatus(ResponseStatusException error) {
        return ResponseEntity.status(error.getStatusCode()).body(Map.of("message", error.getReason()));
    }

    @ExceptionHandler(SecurityException.class)
    public ResponseEntity<Map<String, String>> handleLogin(SecurityException error) {
        return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("message", error.getMessage()));
    }

    @ExceptionHandler(MemberController.CsrfException.class)
    public ResponseEntity<Map<String, String>> handleCsrf(MemberController.CsrfException error) {
        return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", error.getMessage()));
    }
}
