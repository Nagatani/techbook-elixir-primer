% 選択肢の見せ方を決める
-module(change).
-export([total/1, top/1]).

total([]) ->
    0;
total([{_Option, Votes} | Rest]) ->
    Votes + total(Rest).

%% いちばん票の多い選択肢を返す
top([{Option, Votes} | Rest]) ->
    top(Rest, Option, Votes).

top([], Best, _BestVotes) ->
    Best;
top([{Option, Votes} | Rest], _Best, BestVotes) when Votes > BestVotes ->
    top(Rest, Option, Votes);
top([_ | Rest], Best, BestVotes) ->
    top(Rest, Best, BestVotes).
