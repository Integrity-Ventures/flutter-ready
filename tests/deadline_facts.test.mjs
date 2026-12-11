// 10xs QA test: decides done; changes only on the owner's word
// Outcome test for card e7-s1 (Correct deadline facts).
// Checks what a visitor sees in the built site: run `cd site && jaspr build` first.
// Run: node --test tests/
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const buildDir = join(root, 'site', 'build', 'jaspr');
const indexPath = join(buildDir, 'index.html');

function allFiles(dir) {
  return readdirSync(dir).flatMap((name) => {
    const p = join(dir, name);
    return statSync(p).isDirectory() ? allFiles(p) : [p];
  });
}

function visibleText(html) {
  return html
    .replace(/<script[\s\S]*?<\/script>/gi, ' ')
    .replace(/<style[\s\S]*?<\/style>/gi, ' ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/g, ' ')
    .replace(/\s+/g, ' ');
}

test('built board shows the 16 KB deadline as 1 Feb 2027 with its Android source, and no build-slate text ships', () => {
  assert.ok(existsSync(indexPath), `No build output at ${indexPath}: run \`cd site && jaspr build\` first`);
  const html = readFileSync(indexPath, 'utf8');
  const text = visibleText(html);

  // Criterion 1: the visitor sees 1 Feb 2027 for 16 KB, linked to the official page.
  assert.match(text, /16\s?KB/i, 'index should mention the 16 KB page size deadline');
  assert.match(text, /1 Feb(ruary)? 2027/, 'index should show 1 Feb 2027 for the 16 KB deadline');
  assert.ok(
    html.includes('href="https://developer.android.com/16kb-page-size"'),
    'index should link the 16 KB deadline to https://developer.android.com/16kb-page-size',
  );

  // Criterion 2: the private build-slate name appears in no built file.
  const leaks = allFiles(buildDir).filter((f) => {
    try {
      return readFileSync(f, 'utf8').includes('Integrity Ventures build slate');
    } catch {
      return false;
    }
  });
  assert.deepEqual(leaks, [], `'Integrity Ventures build slate' found in: ${leaks.join(', ')}`);
});
