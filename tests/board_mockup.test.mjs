// 10xs QA test: decides done; changes only on the owner's word
// 10xs QA test: decides done; changes only on the owner's word
// Outcome test for card e7-s3 (criterion 1): the board redesign mock-ups a
// reviewer opens must exist under 10xs/workflow/evidence/mockup-*.png as real
// PNG images, covering two pages (/ and one plugin page) at both 1280x800 and
// 400x800, so at least two images of each size.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = join(dirname(fileURLToPath(import.meta.url)), '..');
const evidence = join(repo, '10xs', 'workflow', 'evidence');
const PNG_SIG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);

function pngSize(buf) {
  if (buf.length < 24 || !buf.subarray(0, 8).equals(PNG_SIG)) return null;
  if (buf.toString('latin1', 12, 16) !== 'IHDR') return null;
  return { w: buf.readUInt32BE(16), h: buf.readUInt32BE(20) };
}

test('mock-ups of / and a plugin page exist at 1280x800 and 400x800', () => {
  assert.ok(existsSync(evidence), `missing folder ${evidence}`);
  const files = readdirSync(evidence).filter((f) => /^mockup-.*\.png$/.test(f));
  assert.ok(files.length >= 4, `expected at least 4 mockup-*.png files, found: ${files.join(', ') || 'none'}`);

  const sizes = {};
  for (const f of files) {
    const s = pngSize(readFileSync(join(evidence, f)));
    assert.ok(s, `${f} is not a readable PNG`);
    const key = `${s.w}x${s.h}`;
    assert.ok(key === '1280x800' || key === '400x800', `${f} is ${key}, expected 1280x800 or 400x800`);
    (sizes[key] ??= []).push(f);
  }

  assert.ok((sizes['1280x800'] ?? []).length >= 2,
    `need / and a plugin page at 1280x800, got: ${(sizes['1280x800'] ?? []).join(', ') || 'none'}`);
  assert.ok((sizes['400x800'] ?? []).length >= 2,
    `need / and a plugin page at 400x800, got: ${(sizes['400x800'] ?? []).join(', ') || 'none'}`);
});
