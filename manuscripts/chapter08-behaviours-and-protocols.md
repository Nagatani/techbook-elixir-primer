# <b>8章</b> <span>ビヘイビアとプロトコル</span><small>継承のないポリモーフィズム</small>

## 本章の学習目標

- ビヘイビアでモジュールが守る約束を定義できる
- プロトコルでデータ型ごとの処理を追加できる
- 関数・ビヘイビア・プロトコルを目的に応じて選べる

## 関数を渡せば足りる場合

差し替えたい処理が1つだけなら、関数を渡すのが最も簡単です。
しくみを増やす前に、この選択肢から検討します。

インターフェイスや継承との対応は、付録B「他言語との対応表」にもまとめています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/appendix/language-comparison/`</span>。

## ビヘイビアでモジュールの約束を決める

`@callback`と`@behaviour`で、保存先を差し替えられる設計を作ります。
後の章で使うGenServerも、このしくみを土台にしています。

## プロトコルでデータ型ごとに分ける

`defprotocol`と`defimpl`で、既存の型に後から処理を加えます。
`String.Chars`や`Enumerable`など、標準のプロトコルにも対応します。

## 継承からの置き換え方

継承で書いていた例を、合成と関数の共有に置き換えます。
`use`が継承ではなく、コードを差し込むしくみであることも確認します。

## QuickPollを育てる

この章では、QuickPollを次の段階まで進めます。

- 結果の表示形式と保存先を差し替えられるようにする

## 本章のまとめ

本章では、継承を使わずに、関数・ビヘイビア・プロトコルで振る舞いを切り替える方法を学びました。

## 章末演習

本章の演習課題は、GitHubリポジトリに用意しています<span class="footnote">`https://github.com/Nagatani/techbook-elixir-primer/tree/main/exercises/chapter08/`</span>。
実際に手を動かしてコードを確認しながら理解を深めてください。

### 次のステップ

いよいよErlang VMの中心にある、プロセスの世界に入ります。
基礎課題が完了したら、次の章に進みましょう。
