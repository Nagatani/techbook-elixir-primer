%% 課題2: 間違いが2つある
-module(fix).
-export([label/2]).

label(Option, Votes) ->
    Text = integer_to_binary(votes),
    Text = <<Text/binary, "票"/utf8>>,
    <<Option/binary, ": ", Text/binary>>.
