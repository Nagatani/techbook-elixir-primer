%% 文法を見比べるための短い関数
-module(basics).
-export([classify/1, sum/1, doubled/1, find/2, first_ok/1, greet/1]).

%% 節は ; で区切り、最後を . で閉じる
classify(N) when N > 0 -> positive;
classify(0) -> zero;
classify(N) when is_integer(N) -> negative.

%% 再帰。[先頭 | 残り] はElixirと同じ
sum([]) -> 0;
sum([N | Rest]) -> N + sum(Rest).

%% リスト内包表記。Elixirの for にあたる
doubled(List) ->
    [N * 2 || N <- List, N > 0].

%% case。=:= は、Elixirの === にあたる
find(Key, Map) ->
    case maps:find(Key, Map) of
        {ok, Value} when Value =:= none -> empty;
        {ok, Value} -> Value;
        error -> not_found
    end.

%% maybe。Elixirの with にあたる
first_ok(Result) ->
    maybe
        {ok, Value} ?= Result,
        {found, Value}
    else
        {error, Reason} -> {failed, Reason}
    end.

%% "..." は文字のリスト、<<"..."/utf8>> がElixirの文字列にあたる
greet(Name) ->
    <<"こんにちは、"/utf8, Name/binary>>.
