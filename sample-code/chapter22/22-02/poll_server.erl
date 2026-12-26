%% 投票1件を受け持つプロセス
-module(poll_server).
-behaviour(gen_server).

-export([start_link/1, vote/2, votes/0]).
-export([init/1, handle_call/3, handle_cast/2]).

%% 使う側が呼ぶ関数
start_link(Options) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, Options, []).

vote(Voter, Option) ->
    gen_server:call(?MODULE, {vote, Voter, Option}).

votes() ->
    gen_server:call(?MODULE, votes).

%% コールバック
init(Options) ->
    {ok, #{options => Options, votes => #{}}}.

handle_call({vote, Voter, Option}, _From, State) ->
    #{options := Options, votes := Votes} = State,
    case lists:member(Option, Options) of
        true ->
            NewVotes = Votes#{Voter => Option},
            {reply, ok, State#{votes := NewVotes}};
        false ->
            {reply, {error, unknown_option}, State}
    end;
handle_call(votes, _From, State) ->
    {reply, maps:get(votes, State), State}.

handle_cast(_Request, State) ->
    {noreply, State}.
