#!/usr/bin/env node
/**
 * docs/research/projects/ と sample-code/ 配下のMixプロジェクトを検査する。
 * 整形、警告なしのコンパイル、テスト、例のスクリプトの順に行い、プロジェクトどうしは並行に進める。
 */
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');

const ROOT = path.join(__dirname, '..');
const BASE = path.join(ROOT, 'docs', 'research', 'projects');
const TIMEOUT_MS = 300_000;

// 実際に使うコマンド。どれかが失敗したら、そのプロジェクトの残りは行わない
const COMMON = [
  ['deps.get', '--check-locked'],
  ['format', '--check-formatted'],
  ['compile', '--warnings-as-errors'],
  ['test', '--warnings-as-errors'],
];
const EXTRA = {
  // ほかの例は、原稿に載せた結果と check-listings.js が照合する
  'sample-code/quick_poll': [
    ['credo'],
    ['run', '--no-start', 'examples/two_nodes.exs', 'global'],
  ],
};

function mix(cwd, args) {
  return new Promise((resolve) => {
    let output = '';
    const child = spawn('mix', args, { cwd, timeout: TIMEOUT_MS, env: { ...process.env, MIX_ENV: 'test' } });
    child.stdout.on('data', (d) => (output += d));
    child.stderr.on('data', (d) => (output += d));
    child.on('error', (e) => resolve({ ok: false, output: e.message }));
    child.on('close', (code) => resolve({ ok: code === 0, output }));
  });
}

/** sample-code/chapterXX/XX-YY/ とその1つ下にある、Mixプロジェクトを探す */
function sampleProjects() {
  const base = path.join(ROOT, 'sample-code');
  const children = (dir) => fs.readdirSync(dir, { withFileTypes: true }).filter((d) => d.isDirectory()).map((d) => path.join(dir, d.name));
  const chapters = children(base).filter((d) => path.basename(d).startsWith('chapter'));
  const listings = chapters.flatMap(children);
  return [...listings, ...listings.flatMap(children)].filter((d) => fs.existsSync(path.join(d, 'mix.exs')));
}

async function check(dir) {
  const name = path.dirname(dir) === BASE ? path.basename(dir) : path.relative(ROOT, dir);
  let tests = '';
  for (const args of [...COMMON, ...(EXTRA[name] || [])]) {
    const { ok, output } = await mix(dir, args);
    if (!ok) {
      console.error(`失敗: ${name}: mix ${args.join(' ')}\n${output.trim().split('\n').slice(-40).join('\n')}\n`);
      return false;
    }
    if (args[0] === 'test') tests = (output.match(/^Result: .*$/m) || [''])[0];
  }
  console.log(`${name}: ${tests}`);
  return true;
}

(async () => {
  const research = fs.readdirSync(BASE).map((n) => path.join(BASE, n)).filter((d) => fs.existsSync(path.join(d, 'mix.exs')));
  const dirs = [...research, ...sampleProjects(), path.join(ROOT, 'sample-code', 'quick_poll')];

  // 計算の決まりは、どのプロジェクトでも同じファイルであること
  const polls = dirs.map((d) => path.join(d, 'lib/quick_poll/poll.ex')).filter((f) => fs.existsSync(f));
  const same = new Set(polls.map((f) => fs.readFileSync(f, 'utf8'))).size === 1;
  if (!same) console.error(`失敗: lib/quick_poll/poll.ex の内容がそろっていない（${polls.length}件）`);

  const results = await Promise.all(dirs.map(check));
  const ok = same && results.every(Boolean);
  console.log(`Mixプロジェクトの検査: ${ok ? '問題なし' : '問題あり'}（${dirs.length}件）`);
  process.exit(ok ? 0 : 1);
})();
