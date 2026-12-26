# Erlangのコードと文書を読む

Elixirを使っていると、Erlangの公式文書、エラーの表示、ライブラリのコードを読む場面があります。書けなくても、読めれば十分に役立ちます。

## 動かす

```bash
cd docs/research/erlang
elixir run.exs
```

[tally.erl](tally.erl)（投票を数えるgen_server）と[basics.erl](basics.erl)（文法の見本）をコンパイルし、Elixirから呼び出します。

```
ErlangのGenServer: %{"カレー" => 2}
classify: :negative
sum: 6
doubled: [4, 6]
find: 1
first_ok: {:found, 5}
こんにちは、花子
子の数: 1
:queue: [1]
:crypto: AB274474
09:05
:timer.tc は時間を測る: true
```

## 最初に覚える3つ

1. **大文字で始まるのは変数、小文字で始まるのはアトム。** Elixirと逆の感覚になる。`Pid`は変数、`votes`は`:votes`にあたる
2. **区切りは`,`、`;`、`.`の3種類。** `,`は次の式へ続く。`;`は次の節へ続く。`.`は関数の終わり
3. **モジュールの呼び出しは`:`。** `lists:reverse(L)`は、Elixirでは`:lists.reverse(l)`と書く

## 対応表

| Erlang | Elixir |
|---|---|
| `X = 1` | `x = 1`（Erlangの変数は、関数の中で一度しか束縛できない） |
| `ok`、`'Hello World'` | `:ok`、`:"Hello World"` |
| `"abc"` | `~c"abc"`（文字リスト） |
| `<<"abc">>`、`<<"投票"/utf8>>` | `"abc"`、`"投票"` |
| `#{a => 1}` | `%{a: 1}` |
| `M#{a := 2}` | `%{m \| a: 2}`（キーがなければエラー） |
| `[H \| T]` | `[h \| t]` |
| `fun(X) -> X + 1 end` | `fn x -> x + 1 end` |
| `F(1)` | `f.(1)` |
| `fun lists:sum/1` | `&:lists.sum/1` |
| `=:=`、`=/=` | `===`、`!==` |
| `=<` | `<=` |
| `div`、`rem`（演算子） | `div/2`、`rem/2`（関数） |
| `[X * 2 \|\| X <- L]` | `for x <- l, do: x * 2` |
| `maybe {ok, V} ?= F() ... end` | `with {:ok, v} <- f() do ... end` |
| `Pid ! Message` | `send(pid, message)` |
| `-module(tally).` | `defmodule` |
| `-export([vote/2]).` | `def`（書かなければ非公開） |
| `-record(poll, {title})` | `defstruct`に近い。実体はタプル |
| `% コメント` | `# コメント` |

## エラーの表示を読む

Erlang由来の部分には、Erlangの書き方が残ります。

| 表示 | 意味 |
|---|---|
| `{badmatch, V}` | `=`の右側の値`V`が合わない。Elixirの`MatchError` |
| `function_clause` | どの関数の節にも合わない。`FunctionClauseError` |
| `badarg` | 引数が正しくない。`ArgumentError` |
| `badarith` | 計算できない値。`ArithmeticError` |
| `undef` | 関数がない。`UndefinedFunctionError` |
| `noproc` | 相手のプロセスがいない |
| `normal`、`shutdown` | 正常な終了。異常ではない |
| `gen_server.erl:2470` | OTPの内部の行。まず自分のファイルの行を探す |

## 文書の探し方

- Erlangの標準ライブラリは、IExでも`h :lists.reverse`のように調べられる（OTPに文書が含まれている場合）
- 引数の型は`-spec`で書かれている。`Fun :: fun((A) -> B)`は、`A`を受け取って`B`を返す関数という意味
- 文字列を渡すErlangの関数は、文字リストだけを受け取る場合と、バイナリも受け取る場合がある。文書の型を確かめ、必要なら`String.to_charlist/1`で変換する

## 読む練習

1. `tally.erl`の横にElixirの空のファイルを置き、同じ動きのGenServerを書く
2. `basics.erl`の6つの関数を、Elixirに直す
3. Erlangの[gen_serverの文書](https://www.erlang.org/doc/apps/stdlib/gen_server.html)で`handle_call`を探し、Elixirの文書と見比べる
