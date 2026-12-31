#!/usr/bin/env node
/**
 * 演習の解答例を動かし、README.md の「見本の出力」と同じ出力になるかを確かめる。
 *
 * - 「見本の出力（`answers/名前.exs`）：」の直後のコードブロックを、実際の出力と比べる
 * - answers/ にあるのに、README.md に見本の出力がないファイルを見つける
 * - fix.exs は、直す前に見本と同じ出力になっていないことを確かめる
 * - ExUnit の出力は、毎回変わる番号と時間を除き、「Result:」の行だけを比べる
 */
const fs = require('fs');
const path = require('path');
const { execFile } = require('child_process');

const ROOT = path.join(__dirname, '..', 'exercises');
const SAMPLE = /見本の出力（`answers\/([\w.]+)`）：\n\n```text\n([\s\S]*?)\n```/g;
const problems = [];

const run = (cwd, file) => new Promise((resolve) => {
  // テストの結果は、件数の行だけを比べる
  const trim = (out) => (out.includes('Running ExUnit') ? (out.match(/^Result: .*$/m) || [''])[0] : out.trimEnd());
  execFile('elixir', [file], { cwd, timeout: 60_000 }, (error, stdout, stderr) => resolve({ error, stdout: trim(stdout), stderr: stderr.trim() }));
});

const jobs = [];
for (const chapter of fs.readdirSync(ROOT).filter((d) => /^chapter\d+$/.test(d)).sort()) {
  const dir = path.join(ROOT, chapter);
  if (!fs.existsSync(path.join(dir, 'answers'))) continue;
  const samples = new Map([...fs.readFileSync(path.join(dir, 'README.md'), 'utf8').matchAll(SAMPLE)].map((m) => [m[1], m[2]]));
  for (const file of fs.readdirSync(path.join(dir, 'answers')).filter((f) => f.endsWith('.exs'))) {
    if (!samples.has(file)) problems.push(`${chapter}/answers/${file}: README.md に見本の出力がない`);
  }
  for (const [file, expected] of samples) {
    jobs.push(async () => {
      const answer = await run(dir, path.join('answers', file));
      if (answer.error || answer.stderr) problems.push(`${chapter}/answers/${file}: エラーか警告が出る\n${answer.stderr}`);
      else if (answer.stdout !== expected) problems.push(`${chapter}/answers/${file}: 見本と違う\n--- 見本\n${expected}\n--- 実際\n${answer.stdout}`);
    });
    if (file === 'fix.exs') {
      jobs.push(async () => {
        if ((await run(dir, file)).stdout === expected) problems.push(`${chapter}/${file}: 直す前から見本と同じ出力になる`);
      });
    }
  }
}

(async () => {
  const total = jobs.length;
  await Promise.all(Array.from({ length: 4 }, async () => { while (jobs.length) await jobs.shift()(); }));
  for (const p of problems) console.error(p);
  console.log(`演習の解答例: ${total}本を実行、問題 ${problems.length}件`);
  process.exit(problems.length ? 1 : 0);
})();
