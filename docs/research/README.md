# 調査資料：Java経験者に向けたElixir入門

公開されている入門文献を調べ、Javaなどのオブジェクト指向言語を使ってきた人に向けた解説へ組み込むための資料です。調査日は2026-12-26です。

| 文書 | 内容 |
|---|---|
| [hands-on/README.md](hands-on/README.md) | コードを動かして理解する教材（17題。1〜8はJavaとの比較、9〜17はVMと言語の落とし穴） |
| [java-to-elixir.md](java-to-elixir.md) | 文献から集めた「切り替えが必要な考え方」と、章への対応 |
| [drills/README.md](../../exercises/drills/README.md) | 穴埋め式の基礎ドリル（12組、217問）。自動で採点する |
| [quickpoll/README.md](quickpoll/README.md) | 本書の題材を、純粋な関数から監視ツリーと通知まで7段階で育てるコード |
| [projects/README.md](projects/README.md) | QuickPollのMixプロジェクト2つ（OTPだけの本体と、`sample-code/quick_poll/`に移したPhoenix版）。2章、12章、14章、16〜21章の材料。[マクロの実演](macros)も含む |
| [tools/README.md](tools/README.md) | メッセージの流れ、監視ツリー、混んでいるプロセスを表示する道具 |
| [errors/README.md](errors/README.md) | エラー図鑑。実際に起こした41件の表示と、読み方、直し方 |
| [erlang/README.md](erlang/README.md) | Erlangのコード、エラー、文書の読み方 |
| [vm-guide.md](vm-guide.md) | Erlang VMの構造と、ほかの実行環境から来た人が気をつけること |
| [pitfalls.md](pitfalls.md) | つまずきやすい点の一覧（重要度と章つき）と、本への組み込み案 |
| [learning-research.md](learning-research.md) | 教え方の調査。論文と公開講座の記録から、本の構成への提案 |
| [version-notes.md](version-notes.md) | 最新バージョンと、古い記事を読むときの注意 |
| [phase2/README.md](phase2/README.md) | フェーズ2の草案。章ごとの解説と分量の計画、9章の下書き |
| [sources.md](sources.md) | 文献の一覧。内容、対象バージョン、ライセンス、使い方 |

## おすすめの順番

1. [hands-on](hands-on/README.md)の1〜4で、考え方の違いをつかむ
2. [drills](../../exercises/drills/README.md)の1〜7で、言語の基礎を固める。困ったら[errors](errors/README.md)を引く
3. [hands-on](hands-on/README.md)の5〜8と、[drills](../../exercises/drills/README.md)の8〜12で、プロセスとOTPに進む。[tools](tools/README.md)で動きを確かめる
4. [quickpoll](quickpoll/README.md)で、ここまでの知識を1つのアプリケーションにまとめる
5. [hands-on](hands-on/README.md)の9〜17と[vm-guide.md](vm-guide.md)で、VMの注意点を知る
6. [projects](projects/README.md)で、テスト、画面、データベース、複数のノードへ広げる

## 進め方

1. フェーズ1（この資料）: 情報収集。著者が手を動かして内容を確かめる
2. フェーズ2: 確かめた内容をもとに、組み込む解説と章ごとの分量を決める（[草案](phase2/README.md)を作成済み）
3. フェーズ3: 原稿、サンプルコード、付録Bに組み込む（21章までの原稿に反映済み）

## フェーズ1でわかったこと

- 公式ガイドは内容が正確で新しいが、オブジェクト指向からの移行を順を追って説明する章はない。本書が補う価値はここにある
- Java経験者向けの記事はあるが、古いJava（仮想スレッドの登場前）と比べているものが目立つ
- 「軽い並行処理を大量に作れる」だけでは、もうJavaとの違いにならない。違いは、公平な切り替え、メモリの隔離、監視による復旧にある（教材の5〜7で実測）
- いちばん多く警告されている誤りは「オブジェクトの代わりにプロセスを使う」こと。クラスの置き換え先は、まずモジュールと構造体である

## 決まった方針（2026-12-26）

- **比較対象はJava 25とする。** 古いJavaと比べて、Elixirを不当によく見せない。レコード、シールインターフェイス、`switch`のパターンマッチ、仮想スレッドは、読者が使えるものとして扱う。構造化並行性はJava 25ではプレビュー機能なので、触れるときはそう書く
- **書籍に載せるコードはElixirとErlangを主役にし、比べるための短いJavaのコードを添える。** 当初は載せない方針だったが、執筆中に変更した。`hands-on/`のJavaのコードは、著者が確かめるための資料で、書籍には載せない

## フェーズ2で行うこと

1. **1章の説明を補強する。** 現在の原稿は、10万プロセスをOSのスレッドと比べている。Java 25の仮想スレッドでも10万個は簡単に作れるので、数だけでは違いが伝わらない。公平な切り替え（教材6）と、失敗からの復旧（教材7）を軸に書き直す
2. **Javaのコードがなくても伝わる説明を作る。** 教材のElixirのコードを、それだけで違いがわかる形に直し、`sample-code/`に移す
3. **Erlangのコードを載せる場所を決める。** 候補は16章（Erlangの資産を呼び出す、ドキュメントを読む）。ほかに、Elixirの構文がErlangの何にあたるかを見せる短い例が考えられる
