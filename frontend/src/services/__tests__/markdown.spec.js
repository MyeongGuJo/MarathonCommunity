import { describe, expect, it } from 'vitest'
import { renderMarkdown } from '../markdown'

describe('renderMarkdown', () => {
  it('빈 입력이나 문자열이 아닌 값은 빈 문자열을 반환한다', () => {
    expect(renderMarkdown('')).toBe('')
    expect(renderMarkdown('   ')).toBe('')
    expect(renderMarkdown(null)).toBe('')
    expect(renderMarkdown(undefined)).toBe('')
  })

  it('굵게, 목록, 줄바꿈 등 기본 마크다운을 HTML로 변환한다', () => {
    const html = renderMarkdown('**경주 벚꽃 마라톤** 추천합니다.\n- 하프 코스\n- 평탄한 구간')
    expect(html).toContain('<strong>경주 벚꽃 마라톤</strong>')
    expect(html).toContain('<ul>')
    expect(html).toContain('<li>하프 코스</li>')
    expect(html).toContain('<li>평탄한 구간</li>')
  })

  it('원시 HTML 태그와 javascript: 링크를 차단한다 (XSS 방어)', () => {
    const html = renderMarkdown(
      '안전한 텍스트<script>alert(1)</script><img src=x onerror=alert(2)> [위험](javascript:alert(3))'
    )
    expect(html).toContain('안전한 텍스트')
    expect(html).not.toContain('<script>')
    expect(html).not.toContain('<img')
    expect(html).not.toContain('javascript:')
  })

  it('안전한 외부 링크는 새 탭과 rel 보안 속성을 포함해 렌더링한다', () => {
    const html = renderMarkdown('[공식 홈페이지](https://example.com)')
    expect(html).toContain('href="https://example.com"')
    expect(html).toContain('target="_blank"')
    expect(html).toContain('rel="noopener noreferrer"')
  })
})
