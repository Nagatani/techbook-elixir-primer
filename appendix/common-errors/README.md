# 付録C Elixirのよくあるエラーと対処法

学び始めに出会いやすいエラーをまとめるディレクトリです。各章の執筆に合わせて追記します。

| エラー | 主な原因 | 章 |
|---|---|---|
| `MatchError` | `=`の右辺が、左辺の形に合わない | 3 |
| `CaseClauseError` | どの`case`の節にも合わない値が来た | 3 |
| `FunctionClauseError` | どの関数の節にも合わない引数で呼んだ | 4 |
| `UndefinedFunctionError` | 名前か引数の数が違う。モジュールが読み込まれていない | 2、4 |
| `KeyError` | `map.key`で、存在しないキーを読んだ | 6 |
| `Protocol.UndefinedError` | プロトコルを実装していない型を渡した | 8 |
| `GenServer.call`の`timeout` | 既定の5秒以内に返事がない | 10 |
