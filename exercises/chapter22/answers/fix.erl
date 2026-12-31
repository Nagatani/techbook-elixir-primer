%% 変数は大文字で始め、新しい値には新しい名前を付ける
-module(fix).
-export([label/2]).

label(Option, Votes) ->
    Count = integer_to_binary(Votes),
    Text = <<Count/binary, "票"/utf8>>,
    <<Option/binary, ": ", Text/binary>>.
