#!/usr/bin/env node
/**
 * 付録C（appendix/common-errors/）のコードを動かし、README.md に載せた内容と合うかを確かめる。
 *
 * - README のリンク [before/名前.exs] と [after/名前.exs] の直後のコードは、そのファイルと同じ
 * - before の表示は、載せた行が、実際の出力に順番どおり出てくる（スタックの一部は省いてよい）
 * - after の表示は、標準出力と同じで、警告もエラーもない
 */
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFile } = require('child_process');

const DIR = path.join(__dirname, '..', 'appendix/common-errors');
const text = fs.readFileSync(path.join(DIR, 'README.md'), 'utf8');
const problems = [];
const jobs = [...text.matchAll(/\[((before|after)\/\w+\.exs)\]\(\1\)[^\n]*\n\n```elixir\n([\s\S]*?)\n```\n[\s\S]*?```text\n([\s\S]*?)\n```/g)]
  .map(([, file, kind, code, shown]) => ({ file, kind, code, shown }));

for (const kind of ['before', 'after']) {
  for (const f of fs.readdirSync(path.join(DIR, kind))) if (!jobs.some((j) => j.file === `${kind}/${f}`)) problems.push(`${kind}/${f}: README.md に載っていない`);
}

const lines = (s) => s.replace(/#PID<[\d.]+>/g, '#PID').split('\n').map((l) => l.trim()).filter(Boolean);

function check({ file, kind, code, shown }) {
  return new Promise((resolve) => {
    if (!fs.existsSync(path.join(DIR, file))) { problems.push(`${file}: ファイルがない`); resolve(); return; }
    if (fs.readFileSync(path.join(DIR, file), 'utf8').trimEnd() !== code) problems.push(`${file}: 載せたコードと違う`);
    execFile('elixir', [file], { cwd: DIR, timeout: 60_000, env: { ...process.env, NO_COLOR: '1' } }, (error, stdout, stderr) => {
      if (kind === 'after') {
        if (error || stderr.trim() || stdout.trimEnd() !== shown) problems.push(`${file}: 表示が違う\n${stdout}${stderr}`);
      } else {
        const actual = lines(stderr + stdout);
        let at = 0;
        for (const line of lines(shown)) {
          const i = actual.findIndex((l, n) => n >= at && l.includes(line));
          if (i < 0) { problems.push(`${file}: 載せた行が出てこない: ${line}\n${actual.join('\n')}`); break; }
          at = i + 1;
        }
      }
      resolve();
    });
  });
}

(async () => {
  const queue = [...jobs];
  const worker = async () => { while (queue.length) await check(queue.shift()); };
  await Promise.all(Array.from({ length: Math.min(4, os.cpus().length) }, worker));
  for (const p of problems) console.error(p);
  console.log(`付録Cのコード: ${jobs.length}本を実行、問題 ${problems.length}件`);
  process.exit(problems.length || !jobs.length ? 1 : 0);
})();
