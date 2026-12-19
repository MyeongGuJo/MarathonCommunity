import { Marked } from 'marked'
import DOMPurify from 'dompurify'

function escapeHtml(value) {
  return value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;')
}

function isSafeHref(href) {
  if (typeof href !== 'string') return false
  const trimmed = href.trim()
  if (trimmed.startsWith('/')) return true
  try {
    const parsed = new URL(trimmed)
    return parsed.protocol === 'http:' || parsed.protocol === 'https:' || parsed.protocol === 'mailto:'
  } catch {
    return false
  }
}

const markdownParser = new Marked({
  gfm: true,
  breaks: true,
  renderer: {
    html({ text }) {
      return escapeHtml(text)
    },
    link({ href, title, tokens }) {
      const label = this.parser.parseInline(tokens)
      if (!isSafeHref(href)) return label
      const titleAttr = title ? ` title="${escapeHtml(title)}"` : ''
      return `<a href="${escapeHtml(href)}" target="_blank" rel="noopener noreferrer"${titleAttr}>${label}</a>`
    },
  },
})

/**
 * AI 챗봇의 마크다운 답변을 XSS로부터 안전한 HTML 문자열로 변환한다.
 */
export function renderMarkdown(text) {
  if (typeof text !== 'string' || !text.trim()) return ''
  const rawHtml = markdownParser.parse(text)
  return DOMPurify.sanitize(rawHtml, {
    ADD_ATTR: ['target', 'rel'],
  })
}
