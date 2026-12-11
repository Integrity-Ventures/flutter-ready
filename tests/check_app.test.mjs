// 10xs QA test: decides done; changes only on the owner's word
// Outcome test for card e7-s2 (criterion 1): `flutter_ready check-app` on an
// APK whose only arm64-v8a .so has a 4 KB PT_LOAD alignment must exit 1 and
// name that library and its alignment. Uses the repo's existing misaligned
// ELF fixture and runs the real CLI as a user would.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { crc32 } from 'node:zlib';

const repo = join(dirname(fileURLToPath(import.meta.url)), '..');
const pkg = join(repo, 'packages', 'flutter_ready');

// Minimal zip writer (stored entries) so the test needs no extra tooling.
function zip(entries) {
  const locals = [];
  const centrals = [];
  let offset = 0;
  for (const [name, data] of entries) {
    const n = Buffer.from(name);
    const crc = crc32(data) >>> 0;
    const lh = Buffer.alloc(30);
    lh.writeUInt32LE(0x04034b50, 0); lh.writeUInt16LE(20, 4);
    lh.writeUInt32LE(crc, 14); lh.writeUInt32LE(data.length, 18);
    lh.writeUInt32LE(data.length, 22); lh.writeUInt16LE(n.length, 26);
    const ch = Buffer.alloc(46);
    ch.writeUInt32LE(0x02014b50, 0); ch.writeUInt16LE(20, 4); ch.writeUInt16LE(20, 6);
    ch.writeUInt32LE(crc, 16); ch.writeUInt32LE(data.length, 20);
    ch.writeUInt32LE(data.length, 24); ch.writeUInt16LE(n.length, 28);
    ch.writeUInt32LE(offset, 42);
    locals.push(lh, n, data);
    centrals.push(ch, n);
    offset += 30 + n.length + data.length;
  }
  const cd = Buffer.concat(centrals);
  const end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50, 0);
  end.writeUInt16LE(entries.length, 8); end.writeUInt16LE(entries.length, 10);
  end.writeUInt32LE(cd.length, 12); end.writeUInt32LE(offset, 16);
  return Buffer.concat([...locals, cd, end]);
}

test('check-app exits 1 and names the 4 KB-aligned arm64-v8a library', () => {
  const dir = mkdtempSync(join(tmpdir(), 'check_app_'));
  try {
    const so = readFileSync(join(pkg, 'test/fixtures/so_files/misaligned_arm64-v8a.so'));
    const apk = join(dir, 'app-release.apk');
    writeFileSync(apk, zip([
      ['AndroidManifest.xml', Buffer.from('<manifest/>')],
      ['lib/arm64-v8a/libbadalign.so', so],
    ]));

    const get = spawnSync('dart', ['pub', 'get'], { cwd: pkg, encoding: 'utf8', timeout: 180_000 });
    assert.equal(get.status, 0, `${get.stdout}\n${get.stderr}`);

    const r = spawnSync('dart', ['run', 'bin/flutter_ready.dart', 'check-app', apk], {
      cwd: pkg, encoding: 'utf8', timeout: 120_000,
    });
    const out = `${r.stdout}\n${r.stderr}`;

    assert.equal(r.status, 1, out);
    assert.match(out, /libbadalign\.so/, out);
    assert.match(out, /4\s?KB|4096|0x1000/i, out);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
