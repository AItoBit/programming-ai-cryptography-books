% GNU Prolog (1.5.0). Domains generate assignments; rules reject incompatible pairs.
allowed(Mask, Slot) :- between(0, 3, Slot), Mask /\ (1 << Slot) =\= 0.

distinct_when(Mask, Bit, A, B) :-
    (Mask /\ (1 << Bit) =:= 0 -> true ; A =\= B).

earlier_when(Mask, Bit, A, B) :-
    (Mask /\ (1 << Bit) =:= 0 -> true ; A < B).

solution(MA, MB, MC, D, P, [A,B,C]) :-
    allowed(MA, A),
    allowed(MB, B),
    distinct_when(D, 0, A, B),
    earlier_when(P, 0, A, B), earlier_when(P, 2, B, A),
    allowed(MC, C),
    distinct_when(D, 1, A, C), distinct_when(D, 2, B, C),
    earlier_when(P, 1, A, C), earlier_when(P, 3, B, C),
    earlier_when(P, 4, C, A), earlier_when(P, 5, C, B).

line_tail(-1, _, []) :- !.
line_tail(10, _, []) :- !.
line_tail(C, Stream, [C|Rest]) :- get_code(Stream, Next), line_tail(Next, Stream, Rest).

field([], [], []) :- !.
field([44|Tail], [], Tail) :- !.
field([C|Tail], [C|Digits], Rest) :- field(Tail, Digits, Rest).

number_fields(Codes, [N|Ns]) :-
    field(Codes, Digits, Rest), number_codes(N, Digits),
    (Rest = [] -> Ns = [] ; number_fields(Rest, Ns)).

emit([]).
emit([[A,B,C]|Rest]) :-
    format('~d:~d:~d', [A,B,C]),
    (Rest = [] -> true ; write('|'), emit(Rest)).

input_rows(-1, _) :- !.
input_rows(First, Stream) :-
    line_tail(First, Stream, Codes),
    number_fields(Codes, [Id,MA,MB,MC,D,P]),
    findall(T, solution(MA,MB,MC,D,P,T), Terms),
    sort(Terms, Ordered),
    format('ROW,~d,', [Id]), emit(Ordered), nl,
    get_code(Stream, Next), input_rows(Next, Stream).

run :-
    environ('TIMETABLE_CASES', Path),
    open(Path, read, Stream),
    get_code(Stream, First),
    input_rows(First, Stream), close(Stream).

main :- (run -> halt(0) ; halt(1)).
:- initialization(main).
