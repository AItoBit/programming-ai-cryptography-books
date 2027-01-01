-module(broker_ffi).
-export([read_line/0, write_line/1]).
read_line() ->
    case io:get_line("") of
        eof -> {error, nil};
        Line -> {ok, list_to_binary(string:trim(Line, trailing, "\r\n"))}
    end.
write_line(Bin) ->
    io:format("~s~n", [Bin]),
    nil.
