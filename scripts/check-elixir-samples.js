#!/usr/bin/env node
/**
 * sample-code/・appendix/・exercises/・docs/research/ 配下の Elixir ファイル（.ex / .exs）を検査する。
 * 実行はせず、構文と整形（リポジトリ直下の .formatter.exs。1行73桁）だけを確かめる。
 *
 * 起動が遅くならないように、elixir は1回だけ起動してすべてのファイルを渡す。
 */
const fs = require('fs');
const path = require('path');
const { spawnSync } = require('child_process');

const ROOT = path.join(__dirname, '..');
const TARGET_DIRS = ['sample-code', 'appendix', 'exercises', 'docs/research'];
const SKIP_DIRS = ['deps', '_build', 'node_modules', '.git', '.elixir_ls', 'work', 'projects'];

function walk(dir, out = []) {
  if (!fs.existsSync(dir)) return out;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (SKIP_DIRS.includes(entry.name)) continue;
    const full = path.join(dir, entry.name);
    // 完成形のアプリは、自分の設定で整形する（check-projects.js が確かめる）
    if (full === path.join(ROOT, 'sample-code', 'quick_poll')) continue;
    if (entry.isDirectory()) walk(full, out);
    else if (/\.exs?$/.test(entry.name)) out.push(path.relative(ROOT, full));
  }
  return out;
}

const files = TARGET_DIRS.flatMap((d) => walk(path.join(ROOT, d))).sort();
if (!files.length) {
  console.log('Elixirサンプルの検査: 対象ファイルなし');
  process.exit(0);
}

const PROGRAM = `
{opts, _} = Code.eval_file(".formatter.exs")

failed =
  Enum.reject(System.argv(), fn file ->
    source = File.read!(file)

    try do
      formatted = IO.iodata_to_binary([Code.format_string!(source, opts), "\\n"])
      if formatted != source, do: IO.puts(:stderr, "整形されていない: #{file}（npm run fix:elixir で直す）")
      formatted == source
    rescue
      e ->
        IO.puts(:stderr, "構文エラー: #{file}\\n#{Exception.message(e)}")
        false
    end
  end)

if failed != [], do: System.halt(1)
`;

const res = spawnSync('elixir', ['-e', PROGRAM, '--', ...files], { cwd: ROOT, stdio: 'inherit' });
if (res.error) {
  console.error(`elixir を起動できない: ${res.error.message}`);
  process.exit(2);
}
if (res.status !== 0) {
  console.error(`\nElixirサンプルの検査: 問題あり（全${files.length}ファイル）`);
  process.exit(1);
}
console.log(`Elixirサンプルの検査: 問題なし（${files.length}ファイル）`);
