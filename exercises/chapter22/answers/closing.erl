%% 投票1件を受け持つプロセス
-module(closing).
-behaviour(gen_server).

-export([start_link/1, vote/2, close/0]).
-export([init/1, handle_call/3, handle_cast/2]).

start_link(Options) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, Options, []).

vote(Voter, Option) ->
    gen_server:call(?MODULE, {vote, Voter, Option}).

close() ->
    gen_server:call(?MODULE, close).

init(Options) ->
    {ok, #{options => Options, votes => #{}, status => open}}.

%% 締め切ったあとの節を、先に書く
handle_call({vote, _Voter, _Option}, _From, #{status := closed} = State) ->
    {reply, {error, closed}, State};
handle_call({vote, Voter, Option}, _From, State) ->
    #{options := Options, votes := Votes} = State,
    case lists:member(Option, Options) of
        true ->
            NewVotes = Votes#{Voter => Option},
            {reply, ok, State#{votes := NewVotes}};
        false ->
            {reply, {error, unknown_option}, State}
    end;
handle_call(close, _From, State) ->
    {reply, ok, State#{status := closed}}.

handle_cast(_Request, State) ->
    {noreply, State}.
