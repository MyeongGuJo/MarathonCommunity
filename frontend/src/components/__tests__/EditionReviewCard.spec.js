import { expect, it } from 'vitest'
import { mount, RouterLinkStub } from '@vue/test-utils'
import EditionReviewCard from '../EditionReviewCard.vue'

function render(stats) {
  return mount(EditionReviewCard, {
    props: { edition: { marathonId: 7, year: 2024 }, stats, course: '10K' },
    global: { stubs: { RouterLink: RouterLinkStub, MarathonReviewSummary: true } },
  })
}

it('keeps edition links, course scores and full-edition AI counts distinct', async () => {
  const wrapper = render([
    { courseType: 'ALL', reviewCount: 5, ratingCount: 1, beginner: 3, personalBest: 4, scenery: 5 },
    { courseType: '10K', reviewCount: 1, ratingCount: 1, beginner: 4.2, personalBest: 4, scenery: 5,
      tip: '언덕 주의', excerpt: '벚꽃 길', quotePostId: 23 },
  ])
  expect(wrapper.text()).toContain('2024년')
  expect(wrapper.text()).toContain('10K 후기 1건')
  expect(wrapper.text()).toContain('언덕 주의')
  expect(wrapper.get('.metric b').text()).toBe('4.2')
  expect(wrapper.findAllComponents(RouterLinkStub).map(link => link.props('to')))
    .toEqual(['/marathons/7/reviews'])
  expect(wrapper.text()).not.toContain('벚꽃 길')
  expect(wrapper.find('button').exists()).toBe(false)
  expect(wrapper.get('marathon-review-summary-stub').attributes('marathonid')).toBe('7')
  await wrapper.setProps({ course: 'FULL' })
  expect(wrapper.text()).toContain('대회 전체 후기 5건')
})

it('does not replace missing ratings with zeros', async () => {
  const wrapper = render([])
  expect(wrapper.text()).toContain('등록된 후기가 아직 없어요')
  await wrapper.setProps({ stats: [{ courseType: 'ALL', reviewCount: 2, ratingCount: 0 }] })
  expect(wrapper.find('.metric').exists()).toBe(false)
  expect(wrapper.text()).toContain('평가는 아직 없어요')
})
