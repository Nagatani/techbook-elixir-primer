%% 投票を数えるgen_server。Elixirから呼び出す。
%% % から行末まではコメント。
-module(tally).
-behaviour(gen_server).

-export([start_link/0, vote/2, votes/1]).
-export([init/1, handle_call/3, handle_cast/2]).

%% 公開関数。?MODULE は、このモジュールの名前に置き換わる
start_link() ->
    gen_server:start_link(?MODULE, [], []).

vote(Pid, Option) ->
    gen_server:cast(Pid, {vote, Option}).

votes(Pid) ->
    gen_server:call(Pid, votes).

%% コールバック
init([]) ->
    {ok, #{}}.

handle_call(votes, _From, Votes) ->
    {reply, Votes, Votes}.

handle_cast({vote, Option}, Votes) ->
    Add = fun(N) -> N + 1 end,
    {noreply, maps:update_with(Option, Add, 1, Votes)}.
