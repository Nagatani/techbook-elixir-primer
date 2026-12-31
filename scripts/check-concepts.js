#!/usr/bin/env node
/**
 * 読者がまだ習っていない記法が、原稿と演習のElixirのコードに出てこないかを確かめる。
 * 台帳は concepts.js。見つけられるのは記法の順番だけで、説明のわかりやすさは判断しない。
 *
 * - 説明する章より前のコードに出たら、エラーにする。わざと先に見せる章は、台帳の early に理由を書く
 * - 説明する章の本文に、台帳の prose の文字列がなければ、エラーにする
 * - コードに出てくるのに、台帳にも、説明の要らないものの一覧にもない記法があれば、エラーにする
 */
const fs = require('fs');
const path = require('path');
const concepts = require('./concepts');

const DIR = path.join(__dirname, '..', 'manuscripts');
const EXERCISES = path.join(__dirname, '..', 'exercises');
const pad = (n) => String(n).padStart(2, '0');

// ほかの言語から想像でき、説明の要らないもの。名前だけで読めるライブラリのマクロも含む
const PLAIN = new Set(`def defmodule do else end and or not in after use require defstruct assert refute
  create table alter schema scope pipeline field @moduledoc @doc @enforce_keys @primary_key`.split(/\s+/));
// 記法の候補。どれかに当たったら、台帳か PLAIN に必要
const CANDIDATES = [/@[a-z]\w*/g, /~[a-zA-Z](?=["([{|])/g, /\|>|<>|\+\+|--|=~|\|\||&&|<<|\\\\|=>|\^(?=\w)|&(?=[\w:])|::/g, /^\s*([a-z_]+)(?=\s.*\bdo\b\s*$)/g, /\b(def\w+(?=\s+[^=\s])|unless|cond|with|try|receive|quote|unquote|super|throw|import|alias|require)\b(?!:)/g];

/** 文字列とコメントを消し、埋め込んだ式だけを残す */
function strip(code) {
  return code
    .replace(/~H"""[\s\S]*?"""/g, '~H""')
    .replace(/@(module)?doc """[\s\S]*?"""/g, '@$1doc')
    .replace(/"""[\s\S]*?"""/g, '""')
    .split('\n')
    .map((l) => l.replace(/"(?:#\{[^}]*\}|\\.|[^"\\])*"/g, (s) => `"${(s.match(/#\{[^}]*\}/g) || []).join(' ')}"`).replace(/(^|\s)# .*$/, ''));
}

const problems = [];
const used = new Set();
const files = fs.readdirSync(DIR).filter((f) => /^chapter\d+.*\.md$/.test(f)).sort();
for (const file of files) {
  const chapter = Number(file.match(/\d+/)[0]);
  const text = fs.readFileSync(path.join(DIR, file), 'utf8');
  const prose = text.replace(/^```[\s\S]*?^```$/gm, '');
  for (const c of concepts) {
    if (c.chapter === chapter && !prose.includes(c.prose)) problems.push(`${file}: 「${c.name}」の説明が見つからない（探した文字列: ${c.prose}）`);
  }

  // 原稿のコードと、その章の演習のコードを、同じ基準で調べる
  const blocks = [...text.matchAll(/^```elixir\n([\s\S]*?)^```$/gm)].map((m) => ({ name: file, start: text.slice(0, m.index).split('\n').length + 1, code: m[1] }));
  for (const dir of [`chapter${pad(chapter)}`, `chapter${pad(chapter)}/answers`]) {
    const full = path.join(EXERCISES, dir);
    if (!fs.existsSync(full)) continue;
    for (const f of fs.readdirSync(full).filter((x) => x.endsWith('.exs')).sort()) {
      blocks.push({ name: `exercises/${dir}/${f}`, start: 1, code: fs.readFileSync(path.join(full, f), 'utf8') });
    }
  }

  const reported = new Set();
  for (const { name, start, code } of blocks) {
    const raw = code.split('\n');
    const lines = strip(code);
    // 複数行の文字列を消すと行がずれるので、元の行を探し直す
    const where = (l) => { const i = raw.findIndex((r) => r.includes(l.trim())); return `${name}:${start + Math.max(i, 0)}`; };
    for (const line of lines) {
      for (const c of concepts.filter((x) => x.code.test(line))) {
        if (c.chapter <= chapter) continue;
        if (c.early?.[chapter]) used.add(`${c.name}/${chapter}`);
        else if (!reported.has(c.name)) {
          reported.add(c.name);
          problems.push(`${where(line)}: 「${c.name}」は第${c.chapter}章で説明する記法: ${line.trim()}`);
        }
      }
      for (const found of CANDIDATES.flatMap((p) => [...line.matchAll(p)])) {
        const word = (found[1] || found[0]).trim();
        if (PLAIN.has(word) || reported.has(word)) continue;
        // その記法の位置に当たる項目が、台帳にあるか
        const at = found.index;
        const known = concepts.some((c) => [...line.matchAll(new RegExp(c.code.source, 'g'))].some((x) => x.index < at + found[0].length && at < x.index + x[0].length));
        if (known) continue;
        reported.add(word);
        problems.push(`${where(line)}: 台帳にない記法「${word}」: ${line.trim()}`);
      }
    }
  }
}
for (const c of concepts) {
  for (const n of Object.keys(c.early || {})) if (!used.has(`${c.name}/${n}`)) problems.push(`concepts.js: 「${c.name}」の第${n}章の例外は、もう要らない`);
}

for (const p of problems) console.error(p);
console.log(`概念の順番: ${concepts.length}件の記法、問題 ${problems.length}件`);
process.exit(problems.length ? 1 : 0);
