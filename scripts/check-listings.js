#!/usr/bin/env node
/**
 * 原稿のサンプルコードが sample-code/ のファイルと同じか、載せた実行結果が実際の出力と同じかを確かめる。
 *
 * - 「サンプルコードX-Y　ファイル名」の直後のコードは、sample-code/chapterXX/XX-YY/ のファイルと比べる。
 *   ファイル名のあとに「（抜粋）」と書いたものは、ファイルの一部であることを確かめる
 * - .exs は elixir で、.java は java（25以降）で動かす
 * - 「実行結果：」の直後のブロックは、標準出力と比べる
 * - 「表示される警告：」の直後のブロックは、各行が標準エラー出力に含まれるかを確かめる
 * - 時間、メモリの量、pidは毎回変わるので、数字を除いて比べる
 * - 「quick_poll/...」で、章のフォルダーにないものは、完成形の sample-code/quick_poll/ と比べる
 * - Mixプロジェクトの examples/ にある .exs は、mix run で動かす
 * - 章のフォルダーにある poll.ex は、第7章の Poll モジュールと同じであることを確かめる
 */
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

const ROOT = path.join(__dirname, '..');
const CAPTION = /^<span class="listing-number">\*\*サンプルコード(\d+)-(\d+)\*\*　(.+?)(（抜粋）)?<\/span>$/;
const VARIES = /ミリ秒|マイクロ秒|KB|MB|バイト|#PID|終わらない計算|毎回変わる|プロセス: \d+個|\d+通/;
const UUID = /[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/g;
const pad = (n) => String(n).padStart(2, '0');
const normalize = (text) => text.trimEnd().replace(UUID, 'UUID').split('\n').map((l) => (VARIES.test(l) ? l.replace(/[\d.]+/g, 'N') : l.trimEnd())).join('\n');

/** i行目以降で最初のコードブロックを読む */
function block(lines, i) {
  while (i < lines.length && !lines[i].startsWith('```')) i += 1;
  const start = i + 1;
  let end = start;
  while (end < lines.length && lines[end] !== '```') end += 1;
  return { text: lines.slice(start, end).join('\n'), end };
}

const jobs = [];
const problems = [];
const seen = new Set();
for (const file of fs.readdirSync(path.join(ROOT, 'manuscripts')).filter((f) => /^chapter\d+.*\.md$/.test(f)).sort()) {
  const lines = fs.readFileSync(path.join(ROOT, 'manuscripts', file), 'utf8').split('\n');
  let job = null;
  for (let i = 0; i < lines.length; i += 1) {
    const caption = lines[i].match(CAPTION);
    if (caption) {
      const [, x, y, name, excerpt] = caption;
      let target = path.join('sample-code', `chapter${pad(x)}`, `${pad(x)}-${pad(y)}`, name);
      if (name.startsWith('quick_poll/') && !fs.existsSync(path.join(ROOT, target))) target = path.join('sample-code', name);
      const where = `${file}:${i + 1} サンプルコード${x}-${y}`;
      const { text, end } = block(lines, i);
      seen.add(target);
      i = end;
      if (!fs.existsSync(path.join(ROOT, target))) { problems.push(`${where}: ${target} がない`); continue; }
      const source = fs.readFileSync(path.join(ROOT, target), 'utf8').trimEnd();
      if (excerpt ? !source.includes(text) : source !== text) problems.push(`${where}: ${target} と内容が違う`);
      job = { where, target, stdout: null, stderr: null };
      jobs.push(job);
    } else if (/^#{2,3} /.test(lines[i])) {
      job = null; // 節が変わったら、出力とコードの対応を切る
    } else if (job && (lines[i] === '実行結果：' || lines[i] === '表示される警告：')) {
      const { text, end } = block(lines, i);
      job[lines[i] === '実行結果：' ? 'stdout' : 'stderr'] = text;
      i = end;
    }
  }
}

// 第9章以降のスクリプトが読み込む poll.ex は、第7章で作ったモジュールの写し
const POLL = `${fs.readFileSync(path.join(ROOT, 'sample-code/chapter07/07-06/poll.exs'), 'utf8').split('\nend\n')[0]}\nend\n`;

// 原稿から参照されていないファイルも見つける（Mixプロジェクトは、入り口だけを載せることがあるので除く）
for (const chapter of fs.readdirSync(path.join(ROOT, 'sample-code')).filter((d) => /^chapter\d+$/.test(d))) {
  for (const dir of fs.readdirSync(path.join(ROOT, 'sample-code', chapter))) {
    const full = path.join('sample-code', chapter, dir);
    if (!fs.statSync(path.join(ROOT, full)).isDirectory() || fs.existsSync(path.join(ROOT, full, 'mix.exs'))) continue;
    for (const f of fs.readdirSync(path.join(ROOT, full)).filter((n) => /\.(exs?|java)$/.test(n))) {
      if (f === 'poll.ex') {
        if (fs.readFileSync(path.join(ROOT, full, f), 'utf8') !== POLL) problems.push(`${full}/${f}: 第7章の Poll と違う`);
      } else if (!seen.has(path.join(full, f))) problems.push(`${full}/${f}: 原稿に載っていない`);
    }
  }
}

/** Mixプロジェクトの中のファイルは、単体で動かさない（check-projects.js が mix test で確かめる）。examples/ は除く */
function mixProject(target) {
  for (let d = path.dirname(target); d !== '.'; d = path.dirname(d)) if (fs.existsSync(path.join(ROOT, d, 'mix.exs'))) return d;
  return null;
}

/** 例のスクリプトを動かす前に、プロジェクトをコンパイルしておく */
const MIX_ENV = { ...process.env, MIX_ENV: 'test' };
function prepare(dir) {
  return new Promise((resolve) => {
    let output = '';
    const child = spawn('mix', ['do', 'deps.get', '--check-locked', '+', 'compile'], { cwd: path.join(ROOT, dir), env: MIX_ENV, timeout: 300_000 });
    child.stdout.on('data', (d) => (output += d));
    child.stderr.on('data', (d) => (output += d));
    child.on('error', (e) => { problems.push(`${dir}: ${e.message}`); resolve(); });
    child.on('close', (code) => { if (code !== 0) problems.push(`${dir}: コンパイルできない\n${output.trim()}`); resolve(); });
  });
}

/** 動かし方を決める。動かさないファイルなら null */
function command(target) {
  const project = mixProject(target);
  if (!project) {
    const cwd = path.dirname(target);
    if (target.endsWith('.java')) return { cwd, bin: 'java', args: [path.basename(target)] };
    return target.endsWith('.exs') ? { cwd, bin: 'elixir', args: [path.basename(target)] } : null;
  }
  const file = path.relative(project, target);
  if (!/^examples\/.*\.exs$/.test(file)) return null;
  // 完成形のアプリは、例のスクリプトが設定を変えてから起動する
  const start = project === path.join('sample-code', 'quick_poll') ? ['--no-start'] : [];
  return { cwd: project, bin: 'mix', args: ['run', ...start, file], project };
}

function run(job) {
  return new Promise((resolve) => {
    let stdout = '';
    let stderr = '';
    const { cwd, bin, args } = job.command;
    const child = spawn(bin, args, { cwd: path.join(ROOT, cwd), env: MIX_ENV, timeout: 60_000 });
    child.stdout.on('data', (d) => (stdout += d));
    child.stderr.on('data', (d) => (stderr += d));
    child.on('error', (e) => { problems.push(`${job.where}: ${e.message}`); resolve(); });
    child.on('close', (code) => {
      // 同じプロジェクトの例を同時に動かすと、Mixが順番待ちを知らせる
      stderr = stderr.split('\n').filter((l) => !l.includes('Waiting for lock')).join('\n');
      if (code !== 0) problems.push(`${job.where}: 終了コード${code}\n${stderr.trim()}`);
      else if (job.stdout !== null && normalize(stdout) !== normalize(job.stdout)) {
        problems.push(`${job.where}: 実行結果が違う\n--- 原稿\n${job.stdout}\n--- 実際\n${stdout.trimEnd()}`);
      }
      const warned = stderr.split('\n').map((l) => l.trim());
      for (const line of (job.stderr || '').split('\n').map((l) => l.trim()).filter(Boolean)) {
        if (!warned.includes(line)) problems.push(`${job.where}: 警告にない行「${line}」`);
      }
      if (code === 0 && job.stderr === null && stderr.trim()) problems.push(`${job.where}: 原稿に書いていない警告が出る\n${stderr.trim()}`);
      resolve();
    });
  });
}

(async () => {
  for (const j of jobs) j.command = fs.existsSync(path.join(ROOT, j.target)) ? command(j.target) : null;
  const queue = jobs.filter((j) => j.command);
  for (const dir of new Set(queue.map((j) => j.command.project).filter(Boolean))) await prepare(dir);
  const total = queue.length;
  const workers = Array.from({ length: Math.max(2, Math.floor(os.cpus().length / 2)) }, async () => {
    while (queue.length) await run(queue.shift());
  });
  await Promise.all(workers);
  for (const p of problems) console.error(p);
  console.log(`原稿のコードと実行結果: ${jobs.length}本を照合、${total}本を実行、問題 ${problems.length}件`);
  process.exit(problems.length ? 1 : 0);
})();
