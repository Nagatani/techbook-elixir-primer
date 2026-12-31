% 選択肢の見せ方を決める
-module(change).
-export([total/1]).

total([]) ->
    0;
total([{_Option, Votes} | Rest]) ->
    Votes + total(Rest).
