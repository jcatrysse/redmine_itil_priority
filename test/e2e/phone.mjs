// The issue form and the plugin's settings on a phone (400 px wide): the
// priority next to impact and urgency is whole, linked and unlinked, and the
// matrix shows the labels it holds.
import { e2e } from '../../.codex/e2e/lib.mjs';

const t = await e2e('phone', { width: 400 });
const fail = (m) => t.problems.push(m);
// the part of an element that is cut off at the right by the field it stands in
const cutOff = (sel) => t.page.locator(sel).evaluate((el) =>
  Math.round(el.getBoundingClientRect().right - el.closest('p').getBoundingClientRect().right));

await t.login('manager');
await t.go('/projects/e2e-project/issues/new');
await t.page.selectOption('select#issue_impact_id', '3');
await t.page.selectOption('select#issue_urgency_id', '3');
let cut = await cutOff('#real-priority-display');
if (cut > 0) fail(`linked: ${cut} px of the priority cut off`);
await t.page.locator('#itil_priority_field').scrollIntoViewIfNeeded();
await t.shot('linked', 'New issue on a phone: the calculated priority stands under urgency and impact', { full: false });
await t.page.click('#itil_priority_link');
cut = await cutOff('#itil_issue_priority_id');
if (cut > 0) fail(`unlinked: ${cut} px of the priority list cut off`);
await t.page.selectOption('#itil_issue_priority_id', { label: 'Immediate' });
await t.shot('unlinked', 'Unlinked: the priority list is whole and can be used', { full: false });

await t.login('admin');
await t.go('/settings/plugin/redmine_itil_priority');
const narrow = await t.page.locator('.itil-priority-mapping input').evaluateAll((els) =>
  els.filter((el) => el.scrollWidth > el.clientWidth).map((el) => el.value));
if (narrow.length) fail(`settings: labels cut off: ${narrow.join(', ')}`);
await t.shot('settings', 'Plugin settings on a phone: the labels of the matrix are readable, the matrix scrolls', { full: false });
await t.done();
