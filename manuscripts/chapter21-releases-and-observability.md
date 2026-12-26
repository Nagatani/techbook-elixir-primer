# <b>21章</b> <span>リリースと観測</span><small>動いているシステムと対話する</small>

## 本章の学習目標

- `mix release`で配布できる形を作れる
- 実行時の設定と秘密の情報を分けて管理できる
- 動いているシステムを観測し、問題の原因を調べられる

## リリースを作る

Erlang VMごとまとめた配布物を`mix release`で作ります。
`config/runtime.exs`による実行時の設定と、マイグレーションの実行方法も扱います。

## コンテナーで公開する

Dockerのマルチステージビルドで小さなイメージを作ります。
終了の合図を受けたとき、監視ツリーが順に終わることも確かめます。

## ログとTelemetryで観測する

構造化したログと、Telemetryのイベントから計測値を集めます。
Phoenix LiveDashboardで全体を眺めます。

## 動いているシステムを調べる

実行中のノードに接続し、メールボックスがたまったプロセスや、メモリの大きいプロセスを探します。
わざと詰まらせたQuickPollを題材に、原因をたどります。

## この先の学び方

NervesやNx、Broadway、GleamとErlangなど、Erlang VMから広がる分野を紹介します。
公式ガイドやコミュニティの歩き方も案内します。

## QuickPollを育てる

この章では、QuickPollを次の段階まで進めます。

- リリースを作って公開し、負荷をかけながら観測する

## 本章のまとめ

本章では、リリースの作り方と、動いているシステムを観測して調べる方法を学びました。

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter21/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。
