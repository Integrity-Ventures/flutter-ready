// Build-output checks for card e7-s1 (run `cd site && jaspr build` first).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const html = readFileSync(join(root, 'site/build/jaspr/index.html'), 'utf8');
const deadlines = JSON.parse(readFileSync(join(root, 'data/deadlines.json'), 'utf8')).deadlines;

test('every deadline source is a public https link on the page', () => {
  for (const d of deadlines) {
    assert.match(d.sourceUrl, /^https:\/\/(?!localhost)[\w.-]+\//, d.id);
    assert.ok(html.includes(`href="${d.sourceUrl}"`), `${d.id} link missing`);
  }
});

test('tile counts on / are unchanged (83/8/45/9)', () => {
  const n = (label) => Number(new RegExp(`(\\d+)</p><p class="count-label">${label}`).exec(html)?.[1]);
  assert.deepEqual([n('Blocked'), n('Unclear'), n('Ready'), n('Not affected')], [83, 8, 45, 9]);
});

test('headline names the next upcoming deadline and no future tense about 2 Dec 2026', () => {
  assert.match(html, /Next deadline: [^<]*1 Feb 2027/);
  assert.doesNotMatch(html, /before CocoaPods goes read-only/);
  assert.doesNotMatch(html, /SwiftPM \(CocoaPods read-only 2 Dec 2026\)/);
});
