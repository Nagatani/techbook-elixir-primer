# 書籍プロジェクト作業用スクリプト

いずれもリポジトリのルートで実行します。npmスクリプトがあるものは、そちらを使ってください。

## 検査

| スクリプト | npmスクリプト | 役割 |
|---|---|---|
| `check-structure.js` | `check:structure`、`crossref` | 章・演習・付録・用語集・相互参照ガイドの食い違いを検査する。`crossref`で相互参照ガイドを生成する |
| `appendices.js` | なし（ほかのスクリプトが読む） | 付録の登録表。付録の並び・題名・載せる巻・関連する章の正 |
| `appendix.js` | `appendix:list`、`appendix:renumber` | 付録の一覧を出す。登録表の並びを変えたあとに、本文・付録・演習・docsの「付録X」を書き換える |
| `check-claude-md-compliance.js` | `check:compliance` | CLAUDE.mdの表記ルール（リストのコロン、太字の見出し的使用など）への違反を検出する |
| `check-elixir-samples.js` | `check:elixir` | `sample-code/`・`appendix/`・`exercises/` の Elixir ファイルの構文と整形（1行73桁）を検査する。整形は `fix:elixir` で直す |
| `check-listings.js` | `check:listings` | 原稿のサンプルコードを`sample-code/`のファイルと照合し、実行して（ElixirとJava）、載せた結果と比べる |
| `check-concepts.js` | `check:concepts` | 説明する章より前の原稿と演習に、まだ習っていない記法が出てこないかを確かめる。台帳は `concepts.js`。わざと先に見せる場所は、理由を付けて例外にする |
| `check-exercises.js` | `check:exercises` | `exercises/chapterXX/answers/`の解答例を実行し、演習の`README.md`に載せた見本の出力と比べる |
| `check-errors.js` | `check:errors` | 付録Cの`before/`と`after/`を実行し、`README.md`に載せたコードと表示に合うかを確かめる |
| `check-research.js` | `check:research` | `docs/research/` のElixirコードを実行し、エラーなく終わるかを確かめる。`exercises/drills/` のドリルは全問の解答を検証する |
| `check-projects.js` | `check:projects` | `docs/research/projects/` と `sample-code/` のMixプロジェクトについて、整形、警告、テスト、例のスクリプトを確かめる。第17〜19章の演習の解答例は、QuickPollの写しに差分を当ててテストする |
| `check-code-wrap.js` | `check:code-wrap` | 紙面の幅でコードブロックの行が意図せず折り返さないか検査する |
| `build-book-index.js` | `index`、`index:check` | 節単位の索引（`docs/book-index/`）を作り、要約（`docs/summaries/`）の鮮度を検査する |
| `git-hooks/pre-commit` | `pre-commit` | 共有のpre-commitフック。`git config core.hooksPath scripts/git-hooks` で有効にする |

## ビルド

| スクリプト | npmスクリプト | 役割 |
|---|---|---|
| `build-volumes.js` | `build`、`build:release`、`build:kdp`、`build:myisbn`、`build:epub`、`build:press`、`build:lecture` | 書籍をビルドする（1冊構成の既定は `BOOK_VOLUME=all`、分冊定義があれば巻ごとにビルド） |
| `book-volumes.js` | なし（`vivliostyle.config.js`と`vfm-volume.js`が読む） | 巻構成の定義。`BOOK_VOLUME` と章選択 `BOOK_CHAPTERS` を読む |
| `build-all.js` | `build:all` | ALPHA版PDF・正規版PDF・KDP本文PDF・MyISBN本文PDF・EPUBをまとめて生成する |
| `convert-mermaid-to-images.js` | `mermaid:convert`（`build`から呼ばれる） | `docs/diagrams/*.mmd` を `manuscripts/images/diagrams/` のSVGに変換する |
| `diagram-size.js` | `check:diagrams` | 図を紙面に載せる大きさを決め、元データ・画像・原稿の対応を検査する |
| `diagram-metrics.js` | `mermaid:convert`から呼ばれる | 図をブラウザで開き、文字サイズや線と文字の重なりを測って `.diagram-metrics.json` に書く |
| `epub-assets.js` | `build:epub`から呼ばれる | EPUB用の表紙画像・図PNG・等幅フォントTTFを生成する |
| `myisbn-pdf.js` | `build:myisbn`から呼ばれる | MyISBN本文PDFからしおりと注釈を取り除く |
| `vfm-section-label.js` | `build`（`documentProcessor`） | 章タイトルの `<b>1章</b>` を読み、h2に `data-chapter` 属性を付け、ほかの `vfm-*.js` をまとめて組み込む |
| `vfm-edition.js` | `build`（`documentProcessor`） | 版（`alpha`・`release`・`lecture`）ごとに要素を出し分け、日付・配布先を入れる |
| `vfm-code-lines.js` | `build`（`documentProcessor`） | コードブロックを1行ずつの `span.code-line` に分ける |
| `vfm-code-segments.js` | `build`（`documentProcessor`） | 言語指定のあるコードブロックに行番号を付ける |
| `vfm-index-entries.js` | `build`（`documentProcessor`） | 索引・用語集の項目を用語と参照先に分ける |
| `vfm-volume.js` | `build`（`documentProcessor`） | 巻ごとに原稿・目次・索引・リンクを出し分ける |
| `vfm-links.js` | `build`（`documentProcessor`） | 本の中へのリンクを `.html` に直し、URLをリンクにする |
| `vfm-figure-size.js` | `build`（`documentProcessor`） | 図の `<img>` に幅と高さを書き込む |
| `vfm-line-breaks.js` | `build`（`documentProcessor`） | 両端揃えで字間が開かないように改行と折り返し位置を整える |
| `vfm-title-breaks.js` | `build`（`documentProcessor`） | 章の題名を文節の切れ目だけで折り返す |
| `vfm-advanced.js` | `build`（`documentProcessor`） | `{.advanced}` の節見出しに「発展」の印を付ける |
| `vfm-epub.js` | `build:epub`（`documentProcessor`） | EPUB向けに節番号・脚注・行番号・図を組み替える |
