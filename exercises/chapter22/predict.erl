%% 課題1で読むコード
-module(predict).
-export([a/1, b/1]).

a(List) ->
    [First | _] = lists:sort(List),
    First.

b({ok, N}) when N > 0 ->
    N * 2;
b(_) ->
    none.
