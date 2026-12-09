package com.enjoytrip.web.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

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

    @BeforeEach
    void setUp() {
        service = new BoardService(repository, marathonService);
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
}
