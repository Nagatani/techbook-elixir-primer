# 第22章 Erlang/OTPを読み解く - 演習課題

`sample-code/chapter22/`のファイルを元に取り組みます。

## 基礎課題

1. `22-01/label.erl`に、いちばん票の多い選択肢を返す`top/1`を加え、Elixirから呼び出す。先にElixirで書き、本文の対応表を使ってErlangに直すと進めやすい
2. `22-02/poll_server.erl`に、投票を締め切る`close/0`を加える。締め切ったあとの投票には`{error, closed}`を返す
3. `22-04/sys_messages.exs`の`Counter`を、わざと落ちるように変える（たとえば`{:add, "3"}`を送る）。表示された記録から、理由、場所、最後のメッセージ、状態の4つを書き出す

できた基準: 1と2は、Elixirのスクリプトから呼び出して、期待した値が返る。3は、書き出した値を使い、`Counter.handle_call/3`を直接呼び出して、同じ失敗を再現できる。

## 発展課題

1. `22-05/poll_flow.exs`に、締め切ったあと決めた時間だけ取り消せる「猶予中」の段階を加える
2. [Erlangの`queue`の文書](https://www.erlang.org/doc/apps/stdlib/queue.html)から関数を3つ選び、例をElixirに書き直して動かす
