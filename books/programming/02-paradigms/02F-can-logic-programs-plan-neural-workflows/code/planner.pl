% Input terms are read as bounded data. They are never consulted or called.
has(Set,I) :- Set /\ (1 << I) =\= 0.
limit(L,H,X) :- integer(X), X >= L, X =< H.
limits(_,_,[]).
limits(L,H,[X|Xs]) :- limit(L,H,X), limits(L,H,Xs).

read_graphs(Stream,Gs) :-
    read_term(Stream,Term,[]),
    ( Term == end_of_file -> Gs = []
    ; ground(Term), Term=graph(Id,Cap,Sizes,Deps),
      limit(0,1000000,Id), limit(0,1000000,Cap),
      length(Sizes,N), length(Deps,N), N =< 8,
      Mask is (1 << N)-1,
      limits(1,1000000,Sizes), limits(0,Mask,Deps),
      Gs=[Term|T], read_graphs(Stream,T)
    ).

item(0,[X|_],X) :- !.
item(I,[_|Xs],X) :- I > 0, J is I-1, item(J,Xs,X).

consumer([D|_],I,Done,J) :- \+ has(Done,J), has(D,I), !.
consumer([_|Ds],I,Done,J) :- K is J+1, consumer(Ds,I,Done,K).

live_sum([],_,_,_,0).
live_sum([W|Ws],Deps,Done,I,Total) :-
    J is I+1, live_sum(Ws,Deps,Done,J,Tail),
    (has(Done,I), consumer(Deps,I,Done,0) -> Total is Tail+W ; Total=Tail).

choice(Cap,Sizes,Deps,Done,I) :-
    length(Sizes,N), H is N-1, between(0,H,I),
    \+ has(Done,I), item(I,Deps,Required), Required /\ Done =:= Required,
    live_sum(Sizes,Deps,Done,0,Live), item(I,Sizes,W), Live+W =< Cap.

plan(_,Sizes,_,Done,[]) :- length(Sizes,N), Done =:= (1 << N)-1, !.
plan(Cap,Sizes,Deps,Done,[I|Tail]) :-
    choice(Cap,Sizes,Deps,Done,I),
    Next is Done \/ (1 << I),
    plan(Cap,Sizes,Deps,Next,Tail).

greedy(_,Sizes,_,Done,[]) :- length(Sizes,N), Done =:= (1 << N)-1, !.
greedy(Cap,Sizes,Deps,Done,[I|Tail]) :-
    choice(Cap,Sizes,Deps,Done,I), !,
    Next is Done \/ (1 << I),
    greedy(Cap,Sizes,Deps,Next,Tail).

answers(exact,graph(Id,Cap,Sizes,Deps),Id-Paths) :-
    findall(P,plan(Cap,Sizes,Deps,0,P),Paths).
answers(first,graph(Id,Cap,Sizes,Deps),Id-Paths) :-
    (once(plan(Cap,Sizes,Deps,0,P)) -> Paths=[P] ; Paths=[]).
answers(greedy,graph(Id,Cap,Sizes,Deps),Id-Paths) :-
    (greedy(Cap,Sizes,Deps,0,P) -> Paths=[P] ; Paths=[]).
calculate(_,[],[]).
calculate(Mode,[G|Gs],[R|Rs]) :- answers(Mode,G,R), calculate(Mode,Gs,Rs).

slots([I]) :- write(I), !.
slots([I|Xs]) :- write(I), write(':'), slots(Xs).
path([]) :- write('-').
path(P) :- P=[_|_], slots(P).
paths([]).
paths([P|Tail]) :- path(P), (Tail=[] -> true ; write('|'), paths(Tail)).
rows([]).
rows([Id-Ps|Rs]) :- format('ROW,~d,',[Id]), paths(Ps), nl, rows(Rs).

measure(I,N,_,_) :- I>N, !.
measure(I,N,Mode,Gs) :-
    statistics(runtime,[A,_]),
    calculate(Mode,Gs,Output),
    statistics(runtime,[B,_]),
    (I=:=1 -> rows(Output); true),
    Ns is (B-A)*1000000, format('TIME,~d,~d~n',[I,Ns]),
    J is I+1, measure(J,N,Mode,Gs).

run :-
    environ('PLANNER_GRAPH',File), environ('PLANNER_MODE',Mode),
    member(Mode,[exact,first,greedy]),
    environ('PLANNER_REPS',Atom), atom_codes(Atom,Digits), number_codes(N,Digits),
    limit(1,50,N),
    open(File,read,S), read_graphs(S,Gs), close(S),
    measure(1,N,Mode,Gs).
main :- (run -> halt(0) ; halt(1)).
:- initialization(main).
