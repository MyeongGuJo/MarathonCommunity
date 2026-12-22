package com.enjoytrip.web.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.enjoytrip.web.controller.CommentController;
import com.enjoytrip.web.dao.BoardCommentsDao;
import com.enjoytrip.web.dto.comment.CommentCreateRequest;
import com.enjoytrip.web.model.*;
import java.time.LocalDateTime;
import java.util.List;
import org.junit.jupiter.api.*;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.mock.web.MockHttpSession;

class CommentServiceTest {
    final BoardCommentsDao dao = mock(BoardCommentsDao.class);
    final BoardService boards = mock(BoardService.class);
    final CommentService service = new CommentService(dao, boards);
    final Member me = new Member(3, "a@example.com", "러너", "서울");
    final BoardComment root = new BoardComment();

    @BeforeEach
    void setup() {
        root.setCommentId(7L);
        root.setPostId(1);
        root.setMemberId(3L);
        root.setAuthorName(me.name());
        root.setContent("본문");
        when(boards.findPostWithoutViewIncrease(1)).thenReturn(new BoardPost());
        when(dao.find(1, 7, true)).thenReturn(root);
        when(dao.find(1, 7, false)).thenReturn(root);
    }

    @Test
    void anonymousPageHidesRemovedContentAndKeepsReplyCount() {
        root.setDeletedAt(LocalDateTime.now());
        root.setReplyCount(2);
        when(dao.count(1, null)).thenReturn(11L);
        when(dao.countActiveByPostId(1)).thenReturn(15L);
        when(dao.list(1, null, 10, 10)).thenReturn(List.of(root));
        var page = service.page(1, null, 99, null);
        assertEquals(2, page.getPage());
        assertEquals(15L, page.getCommentCount());
        var item = page.getComments().getFirst();
        assertNull(item.getContent());
        assertNull(item.getAuthorName());
        assertFalse(item.isCanEdit());
        assertTrue(item.isDeleted());
        assertEquals(2, item.getReplyCount());
        assertDoesNotThrow(() -> service.page(1, 7L, 1, null));
        verify(boards, never()).findPost(anyLong());
    }

    @Test
    void rejectsWrongPostDeletedAndNestedParents() {
        var request = new CommentCreateRequest(7L, "답글");
        when(boards.findPostWithoutViewIncrease(2)).thenReturn(new BoardPost());
        assertEquals(CommentError.COMMENT_NOT_FOUND, assertThrows(CommentError.Failure.class,
                () -> service.create(2, request, me)).error);
        root.setDeletedAt(LocalDateTime.now());
        assertEquals(CommentError.INVALID_COMMENT_PARENT, assertThrows(CommentError.Failure.class,
                () -> service.create(1, request, me)).error);
        root.setDeletedAt(null);
        root.setParentCommentId(9L);
        assertThrows(CommentError.Failure.class, () -> service.create(1, request, me));
        verify(dao, never()).insert(any());
    }

    @Test
    void insertsTrimmedReplyWithSessionAuthor() {
        doAnswer(call -> {
            BoardComment row = call.getArgument(0);
            row.setCommentId(10L);
            when(dao.find(1, 10, false)).thenReturn(row);
            return null;
        }).when(dao).insert(any());
        var result = service.create(1, new CommentCreateRequest(7L, " 답글 "), me);
        assertEquals("답글", result.getContent());
        assertEquals(7L, result.getParentCommentId());
        assertTrue(result.isCanDelete());
        assertEquals(me.name(), result.getAuthorName());
        verify(dao).find(1, 7, true);
    }

    @Test
    void validatesLengthAndOwnership() {
        assertThrows(CommentError.Failure.class, () -> service.update(1, 7, "  ", me));
        assertThrows(CommentError.Failure.class, () -> service.update(1, 7, "가".repeat(501), me));
        service.update(1, 7, "가".repeat(500), me);
        verify(dao).update(root);
        service.delete(1, 7, me);
        verify(dao).softDelete(root);
        root.setDeletedAt(LocalDateTime.now());
        assertThrows(CommentError.Failure.class, () -> service.delete(1, 7, me));
        assertThrows(CommentError.Failure.class, () -> service.update(1, 7, "수정", me));
    }

    @ParameterizedTest
    @ValueSource(longs = {4, 5})
    void rejectsOtherAuthors(long id) {
        root.setMemberId(id);
        assertEquals(CommentError.ACCESS_DENIED, assertThrows(CommentError.Failure.class,
                () -> service.delete(1, 7, me)).error);
        assertThrows(CommentError.Failure.class, () -> service.update(1, 7, "수정", me));
        verify(dao, never()).softDelete(any());
        verify(dao, never()).update(any());
    }

    @Test
    void checksLoginAndCsrfBeforeMutation() {
        var members = mock(MemberService.class);
        var controller = new CommentController(service, members);
        var session = new MockHttpSession();
        assertEquals(CommentError.AUTH_REQUIRED, assertThrows(CommentError.Failure.class,
                () -> controller.delete(1, 7, session, null)).error);
        session.setAttribute("memberId", 3L);
        session.setAttribute("version", 1L);
        session.setAttribute("csrf", "expected");
        when(members.account(3L)).thenReturn(new MemberAccount(3, "", "", "", "", 1));
        assertEquals(CommentError.CSRF_INVALID, assertThrows(CommentError.Failure.class,
                () -> controller.delete(1, 7, session, "wrong")).error);
        verify(dao, never()).softDelete(any());
    }
}
