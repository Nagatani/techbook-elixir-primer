# はじめに

## 本書の考え方

本書は、ほかのプログラミング言語を学んだ人がElixirを始めるための入門書です。

Elixirの構文を覚えるだけなら、それほど時間はかかりません。
難しいのは、変数を書き換え、オブジェクトに状態を持たせ、例外を捕まえるという習慣を切り替えることです。
そして、切り替えた先で待っているのが、Erlang VMという実行環境です。軽いプロセスを大量に動かし、失敗したものだけを切り離して立て直すしくみを、誰でも使えます。

本書は、このErlang VMの力を引き出せるようになることを目標にしています。
関数型の書き方も、Webフレームワークの使い方も、そのための道筋として説明します。

## 本書の対象読者

本書は、次のような読者を主な対象としています。

- Java、C#、Python、JavaScript、Cなどで、小さなプログラムを自分で書いたことがある人
- オブジェクト指向とは違う設計の考え方に触れたい人
- 多くの利用者が同時に使う、止まりにくいシステムの作り方に興味がある人

関数型言語の経験は必要ありません。
第5部ではWebアプリケーションを作るため、HTTP、HTML、SQLの初歩を知っていると読みやすくなります。

## 本書の構成と読み方

本書は6部構成です。

- 第1部では、Erlang VMの特徴を体験し、開発の道具をそろえる
- 第2部では、値の変換としてプログラムを書く考え方に切り替える
- 第3部では、本書の中心であるプロセスとOTPを学ぶ
- 第4部では、テストと型検査、ライブラリの使い方を学ぶ
- 第5部では、PhoenixでリアルタイムなWebアプリケーションを作る
- 第6部では、複数のノードで動かし、公開して観測する

第1部から第3部までは、順に読むことをお勧めします。
全体を通して、投票アプリ「QuickPoll」を1つの題材として育てます。

環境構築の詳しい手順は付録A「開発環境の構築」にまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/environment-setup/`</span>。
知っている言語の書き方から調べたいときは、付録B「他言語との対応表」を使ってください<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。
つまずきやすいエラーの対処法は、付録C「Elixirのよくあるエラーと対処法」にあります<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/common-errors/`</span>。

各章の末尾では、GitHubリポジトリに置いた演習課題へ案内しています。
第3章からは、空欄を埋めて自動で採点する基礎ドリルも使えます<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/drills/`</span>。
実際に手を動かしてコードを書くことで、理解を定着させましょう。
