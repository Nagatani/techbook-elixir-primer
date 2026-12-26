# <b>13章</b> <span>Task・Agent・ETSの使い分け</span><small>並行処理の道具箱</small>

## 本章の学習目標

- `Task`で複数の処理を同時に進められる
- ETSで読み取りの多いデータを共有できる
- 必要な性質をもとに道具を選べる

## Taskで同時に進める

複数の外部APIを同時に呼ぶ例を、`Task.async/1`と`Task.await/2`で書きます。
ほかの言語の`async`と`await`との違いは、別のプロセスで動く点にあります。

## Task.async_streamで数を抑える

大量の処理を、同時に動かす数を決めて進めます。
`Task.Supervisor`を使い、失敗を呼び出し元に波及させない形も示します。

## ETSで読み取りを速くする

1つのGenServerに読み取りが集中する問題を、ETSのテーブルで解決します。
所有するプロセスが終わるとテーブルも消えることに注意します。

## 道具の選び方

関数で済むもの、`Task`、`Agent`、GenServer、ETSの順に、選ぶ基準を表にまとめます。
プロセスはコードの整理のためではなく、実行時の性質のために使います。

## QuickPollを育てる

この章では、QuickPollを次の段階まで進めます。

- 集計結果をETSに置き、大量の閲覧に耐えるようにする

## 本章のまとめ

本章では、`Task`・`Agent`・ETSの性質を比べ、必要な道具を選ぶ基準を学びました。

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter13/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

並行に動くプログラムを、自動テストで確かめる方法を学びます。
基礎課題が完了したら、次の章に進みましょう。
