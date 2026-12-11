// Unit tests per acceptance criterion for card e7-s3 (C1-C4).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { execSync } from 'node:child_process';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = join(dirname(fileURLToPath(import.meta.url)), '..');
const ev = join(repo, '10xs/workflow/evidence');
const src = join(ev, 'mockup-src');
const pages = ['index', 'plugin'];
const sizes = ['1280x800', '400x800'];

function dims(f) {
  const b = readFileSync(f);
  return `${b.readUInt32BE(16)}x${b.readUInt32BE(20)}`;
}
const htmls = () => pages.map((p) => readFileSync(join(src, `${p}.html`), 'utf8'));

test('C1: four mock-ups at the right sizes', () => {
  for (const p of pages) for (const s of sizes) assert.equal(dims(join(ev, `mockup-${p}-${s}.png`)), s);
});

test('C2: every element carries an allowed source label', () => {
  for (const h of htmls()) {
    const els = h.split('<div class="el').slice(1);
    assert.ok(els.length > 3);
    for (const e of els) assert.match(e, /src: (latest\.json|deadlines\.json|CLI output)/);
  }
});

test('C3: no price anywhere', () => {
  for (const h of htmls()) assert.doesNotMatch(h, /[$₹€£]|\bfree\b|per month|\bprice|\btier|\bplan\b|\bbuy\b|upgrade/i);
});

test('C4: site/ unchanged and deadline facts shown', () => {
  execSync('git diff --exit-code -- site/', { cwd: repo });
  for (const h of htmls()) {
    assert.match(h, /1 Feb 2027/);
    assert.match(h, /https:\/\/developer\.android\.com\/16kb-page-size/);
    assert.match(h, /Passed — 2 Dec 2026/);
  }
  assert.ok(readdirSync(ev).includes('cli-box-index-1280x800.png'));
});
