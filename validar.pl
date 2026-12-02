% Validacao das regras sobre os 500 registros da base.
% Alvo: felicidade_baixa (<= limiar). Compara preditores baseados nas regras.
:- encoding(utf8).
:- ensure_loaded(regras).
:- ensure_loaded(registros).

perfil_reg(registro(_, T, S, E, F), [tela=T, sono=S, estresse=E, felicidade=F]).
perfil_sem_f(registro(_, T, S, E, _), [tela=T, sono=S, estresse=E]).

alvo(R) :- perfil_reg(R, P), estado(felicidade_baixa, P).

pred(nivel_ge_2, R)      :- perfil_sem_f(R, P), nivel_atencao(P, N), N >= 2.
pred(risco_combinado, R) :- perfil_sem_f(R, P), indicador_ativo(risco_combinado, P, _, _, _).
pred(so_tela_alta, R)    :- perfil_sem_f(R, P), estado(tela_alta, P).      % baseline simples
pred(so_estresse_alto, R):- perfil_sem_f(R, P), estado(estresse_alto, P).  % baseline simples
pred(so_sono_ruim, R)    :- perfil_sem_f(R, P), estado(sono_ruim, P).      % baseline simples

contagem(Pred, TP, FP, FN, TN) :-
    findall(R, registro_(R), Rs),
    aggregate_all(count, (member(R, Rs), pred(Pred, R), alvo(R)), TP),
    aggregate_all(count, (member(R, Rs), pred(Pred, R), \+ alvo(R)), FP),
    aggregate_all(count, (member(R, Rs), \+ pred(Pred, R), alvo(R)), FN),
    aggregate_all(count, (member(R, Rs), \+ pred(Pred, R), \+ alvo(R)), TN).
registro_(R) :- registro(I, T, S, E, F), R = registro(I, T, S, E, F).

razao(_, 0, 0.0) :- !.
razao(A, B, X) :- X is A / B.

relatorio :-
    format('preditor,TP,FP,FN,TN,precisao,revocacao~n'),
    forall(member(Pr, [nivel_ge_2, risco_combinado, so_tela_alta, so_estresse_alto, so_sono_ruim]),
           ( contagem(Pr, TP, FP, FN, TN),
             PP is TP + FP, PR is TP + FN,
             razao(TP, PP, Prec), razao(TP, PR, Rev),
             format('~w,~w,~w,~w,~w,~2f,~2f~n', [Pr, TP, FP, FN, TN, Prec, Rev]) )),
    format('~nFelicidade média por nível de atenção:~n'),
    forall(between(0, 3, N),
           ( findall(F, (registro_(R), R = registro(_,_,_,_,F), perfil_sem_f(R, P), nivel_atencao(P, N)), Fs),
             length(Fs, Q),
             ( Q > 0 -> sum_list(Fs, Soma), M is Soma / Q ; M = 0 ),
             format('  nível ~w: n=~w, média=~2f~n', [N, Q, M]) )).
