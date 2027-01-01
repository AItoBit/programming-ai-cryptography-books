-module(router).
-export([main/1]).

worker(_Parent, crash_before) -> exit(injected_before);
worker(Parent, Mode) ->
    Parent ! {effect,self()},
    receive committed -> ok after 5000 -> exit(commit_timeout) end,
    case Mode of
        crash_after -> exit(injected_after);
        clean -> Parent ! {ack,self()}
    end.

attempt(Mode, Policy, Sink) ->
    Parent = self(),
    {Pid, Ref} = spawn_monitor(fun() -> worker(Parent,Mode) end),
    drain(Pid,Ref,Policy,Sink,false).

apply_effect(Policy,{Offers,Applied,Suppressed}) ->
    case Policy =:= dedup andalso Applied > 0 of
        true -> {Offers+1,Applied,Suppressed+1};
        false -> {Offers+1,Applied+1,Suppressed}
    end.

drain(Pid,Ref,Policy,Sink,Ack) ->
    receive
        {effect,Pid} ->
            Updated = apply_effect(Policy,Sink),
            Pid ! committed,
            drain(Pid,Ref,Policy,Updated,Ack);
        {ack,Pid} -> drain(Pid,Ref,Policy,Sink,true);
        {'DOWN',Ref,process,Pid,Reason} -> {Ack,Reason,Sink}
    after 5000 -> error(worker_timeout)
    end.

expected(clean) -> normal;
expected(crash_before) -> injected_before;
expected(crash_after) -> injected_after.

run(Mode,Policy,Rep) ->
    {Ack,Reason,Sink} = attempt(Mode,Policy,{0,0,0}),
    Reason = expected(Mode),
    {Offers,Applied,Suppressed,Tries,Ns} = case Ack of
        true ->
            {O,A,S} = Sink,
            {O,A,S,1,0};
        false ->
            Start = erlang:monotonic_time(nanosecond),
            {true,normal,{O,A,S}} = attempt(clean,Policy,Sink),
            {O,A,S,2,erlang:monotonic_time(nanosecond)-Start}
    end,
    io:format("~p,~p,~B,~B,~B,~B,~B,~B,~B~n",
              [Mode,Policy,Rep,Tries,Offers,Applied,max(0,Applied-1),Suppressed,Ns]).

input(Bin) ->
    [begin
         [M,P] = binary:split(Line,<<" ">>,[global]),
         {mode(M),policy(P)}
     end || Line <- binary:split(Bin,<<"\n">>,[global]), Line =/= <<>>].
mode(<<"clean">>) -> clean;
mode(<<"crash_before">>) -> crash_before;
mode(<<"crash_after">>) -> crash_after.
policy(<<"plain">>) -> plain;
policy(<<"dedup">>) -> dedup.

main([File,N]) ->
    Rep = list_to_integer(N),
    true = Rep >= 1 andalso Rep =< 300,
    {ok,Raw} = file:read_file(File),
    lists:foreach(fun({M,P}) -> lists:foreach(fun(I) -> run(M,P,I) end,lists:seq(1,Rep)) end,input(Raw)).
