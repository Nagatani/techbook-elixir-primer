%% 選択肢の見せ方を決める
-module(label).
-export([show/1, total/1]).

show({Option, 0}) ->
    <<Option/binary, ": まだ票がありません"/utf8>>;
show({Option, Votes}) when Votes > 0 ->
    Count = integer_to_binary(Votes),
    <<Option/binary, ": ", Count/binary, "票"/utf8>>.

%% 得票数を合計する
total([]) ->
    0;
total([{_Option, Votes} | Rest]) ->
    Votes + total(Rest).
