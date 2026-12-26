# <b>5章</b> <span>コレクションと繰り返し</span><small>ループから再帰、そしてEnumへ</small>

## 本章の学習目標

- 再帰でリストを処理する関数を書ける
- `Enum`の主な関数を目的に応じて選べる
- `Stream`による遅延評価が役立つ場面を説明できる

## リストの構造と再帰

リストが先頭と残りでできていることを確かめ、合計や変換を再帰で書きます。
末尾呼び出しと蓄積変数を使う形も紹介します。

ループの書き換えの対応は、付録B「他言語との対応表」にもまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。

## Enumで目的を書く

手続き型の`for`文でよく書く処理を、`map`・`filter`・`reduce`・`group_by`などに対応付けます。
まず`Enum`を探し、なければ再帰を書くという順番を勧めます。

## 内包表記forの使いどころ

Elixirの`for`は文ではなく、コレクションを作る式です。
複数の生成器、絞り込み、`into:`の使い方を見ます。

## Streamで必要な分だけ処理する

大きなファイルを1行ずつ処理する例で、`Enum`と`Stream`のメモリの使い方を比べます。

## QuickPollを育てる

この章では、QuickPollを次の段階まで進めます。

- 票のリストから選択肢ごとの得票数を集計する

## 本章のまとめ

本章では、再帰でリストをたどるしくみと、`Enum`・`for`・`Stream`の使い分けを学びました。

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter05/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

マップと構造体を使い、アプリケーションのデータをモデル化します。
基礎課題が完了したら、次の章に進みましょう。
