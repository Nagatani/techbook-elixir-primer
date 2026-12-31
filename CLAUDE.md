# CLAUDE.md

This file provides guidance when working with manuscripts, sample code, and build tooling in this repository.

## Project Overview

- Title: 他言語経験者のためのElixir入門
- Author: Hidehiro Nagatani
- Audience: 手続き型・オブジェクト指向の言語をある程度学んだ人（関数型言語とErlang VMは未経験）
- Goal: Erlang VMの強み（軽量プロセス、障害の隔離、監視ツリー）を引き出せるようになること
- Target: Elixir 1.20, Erlang/OTP 29, Phoenix 1.8
- Typesetting: Vivliostyle (`@vivliostyle/cli` 11 + custom theme in `theme/my-theme` and `theme/epub-theme.css`)
- Volume structure: Single volume by default (`BOOK_VOLUME=all`); multi-volume support in `scripts/book-volumes.js`
- 企画の軸と章ごとのプロットの正は `docs/outline.md`。章立てを変えるときは、先に outline を直す

## Directory Structure

- `manuscripts/`: Book manuscripts (`cover.md`, `table-of-contents.md`, `preface.md`, `chapterXX-*.md`, `appendix-*.md`, `cross-reference-guide.md`, `glossary.md`, `colophon.md`)
- `sample-code/chapterXX/XX-YY/`: Runnable Elixir sample code corresponding to `サンプルコードX-Y`
- `sample-code/quick_poll/`: 投票アプリQuickPollの完成形（Phoenix、Ecto、LiveView）。第15章以降は、ここから抜粋して読み進める。`examples/`のスクリプトは`mix run --no-start`で動かす
- `exercises/chapterXX/`: Chapter exercises (`README.md` and starter/solution files)
- `exercises/drills/`: 読者に配る穴埋め式の基礎ドリル（`drill.exs` と `answers/`）
- `appendix/<slug>/`: Appendix materials registered in `scripts/appendices.js`
- `mentor/`: 読者に配る、AIメンターの使い方（`README.md`）と指示書（`instructions.md`）。章で習うことを変えたら、指示書の表も直す
- `docs/outline.md`: Book concept and plot
- `docs/research/`: 文献調査（出典とライセンス、Javaとの対比、動かして確かめる教材）。原稿に組み込む前の資料
- `docs/diagrams/*.mmd`: Mermaid diagram sources (converted to `manuscripts/images/diagrams/*.svg`)
- `docs/book-index/`, `docs/summaries/`: Section index and chapter summaries managed by `npm run index`
- `theme/`: Vivliostyle CSS themes (`my-theme/` for PDF/KDP/MyISBN, `epub-theme.css` for EPUB)
- `scripts/`: Build, VFM plugins, and consistency verification scripts

## Content Rules

- 変数や条件分岐とは何か、という入門的な説明は書かない。読者の知っている書き方との差分で説明する
- 各章は、読者が抱きそうな「問い」（`docs/outline.md`）に答える形で進める
- 書籍に載せるコードは Elixir と Erlang を主役にし、比べるために短い Java のコードを添える（コマンド、設定、HEEx、SQL、Dockerfile は必要な範囲で使う）
- Java のコードは、Java を書かない人が読んでもわかる簡単なものにする（1本30行まで、1章に1〜3本）。各章で最初に載せる前に「※ここではJavaで表現しますが、」で始まる断り書きを置く（「※」の注意書きは、これだけを例外として認める）。比べる Elixir のサンプルと同じ番号・同じフォルダーに置き、`java ファイル名` で動く形にする
- スクリプトの実行方法は第1章にまとめ、以降の章では、特別な手順がなければ `elixir` コマンドを書かない
- ほかの言語と比べるときの基準は Java 25。レコード、`switch` のパターンマッチ、仮想スレッドがある前提で書き、古い Java と比べない。Java を悪く見せるための、わざと下手なコードは書かない。Java を知らない読者にも伝わる書き方にする
- 「つまずきやすいところ」の節は、本章のまとめの直前に置く。根拠を`docs/research/pitfalls.md`に記録し、本文で扱っていない思い違いだけを、動くコードで確かめる
- Erlangのコードは、読むために載せる。必ずElixirの書き方との対応を示し、書けることは求めない
- 難しい10か所（`docs/clarity.md`）は、「ひとことで、小さく動かす、値を追う、なぜ、壊してみる」の順に説明する。ほかの節には当てはめない
- 説明する章より前のコードで、まだ習っていない記法を使わない。新しい記法を載せるときは、本文で説明し、`scripts/concepts.js`に加える
- 投票アプリQuickPollを章ごとに育てる。計算は純粋な関数に置き、プロセスは実行時の性質が必要なときだけ使う
- 長所だけでなく、向かない用途や落とし穴も書く
- Erlang VMの「プロセス」とOSのプロセスを混同しない。OSのほうは必ず「OSのプロセス」と書く

## Writing & Formatting Rules

1. **Tone & Style**
   - 本文: ですます調で統一する
   - 箇条書き（リスト項目）: である調または体言止めを使う
   - 絵文字は使わない（`✓✗★☆✔✘` 以外の絵文字は `check:structure` がエラーにする）
   - 外来語の長音は `prh-rules.yml` と `npm run lint`（textlint）に従う（例: サーバー、ブラウザー、スーパーバイザー、メモリ、ライブラリ）

2. **Markdown Structure (checked by `npm run check:compliance`)**
   - 見出しの代わりに太字段落（`**見出し**` のみの行）を使わない。適切な Markdown 見出し（`###` / `####`）を使う
   - リストの導入文の末尾にコロン（`:` / `：`）を使わない（例: 「次のとおりです。」とする）
   - 箇条書きの中で `**項目**: 説明` のようなコロン区切りを多用せず、自然な文または階層リストにする
   - `実行結果：` の直後は言語指定なしのコードブロックにする

3. **Chapters, Samples, Exercises, and Appendices (checked by `npm run check:structure`)**
   - 章見出しの1行目は `# <b>N章</b> <span>章タイトル</span><small>サブタイトル</small>` の形式にする
   - サンプルコードのキャプションは `<span class="listing-number">**サンプルコードX-Y**　ファイル名</span>` の形式にする
   - 図の番号はテーマが自動で付けるので、`<figcaption>` には題名だけを書き、本文では「次の図」のように案内する
   - 各章の演習は本文に埋め込まず、`exercises/chapterXX/` へのリンクで案内する
   - 演習は「予想する」「直す」「変える」「作る」の順に並べ、目安の時間、できた基準、`<details>`のヒントを付ける。解答例は`answers/`に置き、見本の出力は実際に動かした結果を載せる。17〜19章は、QuickPollの写しに重ねる`quick_poll/`と、差分の`answers/quick_poll.patch`にする
   - 付録の正は `scripts/appendices.js`。付録を並べ替えたら `npm run appendix:renumber` と `npm run crossref` を実行する
   - 各章で初めて付録を案内する段落には「付録X「題名」」と `appendix/<slug>/` のURLの両方を記載する
   - 最終章以外の章末は `### 次のステップ` で終え、「基礎課題が完了したら、次の章に進みましょう。」で結ぶ

4. **Elixir Conventions**
   - `sample-code/`・`exercises/`・`appendix/` の `.ex` / `.exs` は `mix format` で整形する（`.formatter.exs`。紙面に収まる1行73桁）
   - 原稿のコードは `sample-code/` のファイルと同じ内容にする。紙面の折り返しは `npm run check:code-wrap` で確認する
   - 実行結果は、対象バージョンで実際に動かした出力を載せる
   - 複数のファイルになるサンプルは Mix プロジェクトにし、`_build/`・`deps/` はコミットしない
   - 失敗しうる関数は `{:ok, 値}` / `{:error, 理由}` を返し、例外を投げる版には `!` を付ける
   - 利用者の入力から `String.to_atom/1` でアトムを作らない

## Commands

- Build PDF (ALPHA): `npm run build`
- Build PDF (Release): `npm run build:release`
- Build KDP / MyISBN / EPUB: `npm run build:kdp`, `npm run build:myisbn`, `npm run build:epub`
- Build all targets: `npm run build:all`
- Preview in browser: `npm run preview`
- Convert Mermaid diagrams: `npm run mermaid:convert`
- Check structure / generate crossref: `npm run check:structure`, `npm run crossref`
- Check CLAUDE.md rules: `npm run check:compliance`
- Check / format Elixir samples: `npm run check:elixir`, `npm run fix:elixir`
- Check manuscript listings and printed output against `sample-code/`: `npm run check:listings`
- Check textlint / autofix: `npm run lint`, `npm run lint:fix`
- Check that notation is not used before the chapter that explains it (`scripts/concepts.js`): `npm run check:concepts`
- Check appendix C code and messages: `npm run check:errors`
- Check exercise answers against the sample output: `npm run check:exercises`
- Update / check book index: `npm run index`, `npm run index:check`
- Run full local checks: `npm run check:local`
