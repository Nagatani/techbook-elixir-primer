%% poll_serverを見張る監視役
-module(poll_sup).
-behaviour(supervisor).
-export([start_link/1, init/1]).

start_link(Options) ->
    supervisor:start_link(?MODULE, Options).

init(Options) ->
    Flags = #{strategy => one_for_one, intensity => 3, period => 5},
    Child = #{id => poll_server,
              start => {poll_server, start_link, [Options]},
              restart => permanent},
    {ok, {Flags, [Child]}}.
