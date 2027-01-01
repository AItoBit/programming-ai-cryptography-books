-module(erl_broker).
-export([main/0]).
main() -> loop(queue:new()).
loop(Q) ->
    case io:get_line("") of
        eof -> ok;
        Line ->
            {Answer, Next} = command(string:tokens(string:trim(Line, trailing, "\r\n"), " "), Q),
            io:format("~s~n", [Answer]),
            loop(Next)
    end.
number(S) ->
    case string:to_integer(S) of
        {N, ""} when N >= 0, N =< 9999 -> N;
        _ -> invalid
    end.
command(["P", S], Q) ->
    case number(S) of
        invalid -> {"ERR", Q};
        N -> {"OK", queue:in(N, Q)}
    end;
command(["T"], Q) ->
    case queue:out(Q) of
        {empty, _} -> {"EMPTY", Q};
        {{value, N}, Next} -> {"V " ++ integer_to_list(N), Next}
    end;
command(["S"], Q) ->
    case queue:to_list(Q) of
        [] -> {"S", Q};
        Values -> {"S " ++ string:join(lists:map(fun erlang:integer_to_list/1, Values), ","), Q}
    end;
command(["R"], _) -> {"OK", queue:new()};
command(["R", Data], Q) ->
    Values = lists:map(fun number/1, string:split(Data, ",", all)),
    case lists:member(invalid, Values) of
        true -> {"ERR", Q};
        false -> {"OK", queue:from_list(Values)}
    end;
command(_, Q) -> {"ERR", Q}.
