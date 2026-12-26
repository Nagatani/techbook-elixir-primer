#!/usr/bin/env node
/**
 * docs/research/ 配下のElixirコードを実行し、エラーなく終わるかを確かめる。
 * 出力の内容（時間やpidは毎回変わる）は比べない。ドリルは drill.exs verify で全問の解答を検証する。
 *
 * 時間を測る教材が互いに影響しすぎないように、同時に動かす数を抑える。
 */
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

const BASE = path.join(__dirname, '..', 'docs', 'research');
// drills は drill.exs から、lib は各スクリプトから読み込まれるので、単独では実行しない
const SKIP_DIRS = ['drills', 'lib', 'projects', '_build', 'deps'];
const TIMEOUT_MS = 60_000;

function walk(dir, out = []) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      if (!SKIP_DIRS.includes(entry.name)) walk(full, out);
    } else if (entry.name.endsWith('.exs')) out.push(full);
  }
  return out;
}

const jobs = [
  { name: 'drills', args: [path.join(__dirname, '..', 'exercises', 'drills', 'drill.exs'), 'verify'], show: true },
  ...walk(BASE).sort().map((file) => ({ name: path.relative(BASE, file), args: [file] })),
];

function run(job) {
  return new Promise((resolve) => {
    let output = '';
    const child = spawn('elixir', job.args, { cwd: os.tmpdir(), timeout: TIMEOUT_MS });
    child.stdout.on('data', (d) => (output += d));
    child.stderr.on('data', (d) => (output += d));
    child.on('error', (e) => resolve({ ...job, ok: false, output: e.message }));
    child.on('close', (code) => resolve({ ...job, ok: code === 0, output }));
  });
}

(async () => {
  const queue = [...jobs];
  const results = [];
  const workers = Array.from({ length: Math.max(2, Math.floor(os.cpus().length / 2)) }, async () => {
    while (queue.length) results.push(await run(queue.shift()));
  });
  await Promise.all(workers);

  for (const r of results) {
    if (!r.ok) console.error(`失敗: ${r.name}\n${r.output.trim().split('\n').slice(-15).join('\n')}\n`);
    else if (r.show) console.log(r.output.trim().split('\n').pop());
  }
  const failed = results.filter((r) => !r.ok).length;
  console.log(`調査資料のコード: ${results.length}本を実行、失敗 ${failed}本`);
  process.exit(failed ? 1 : 0);
})();
