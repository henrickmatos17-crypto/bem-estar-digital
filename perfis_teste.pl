:- encoding(utf8).
:- ensure_loaded(regras).
perfil_teste(estudante_noturno, [tela=8.5, sono=3, estresse=9, felicidade=5]).
perfil_teste(tela_alta_mas_dorme_bem, [tela=7.5, sono=7, estresse=5]).
perfil_teste(estresse_sem_tela, [tela=4.0, sono=6, estresse=9]).
perfil_teste(equilibrado, [tela=3.5, sono=8, estresse=4, felicidade=9]).
perfil_teste(questionario_e_horas, [tela=8.5, sono_respostas=[3,2,3,2], horas_sono=4.5, estresse=9, felicidade=5]).
perfil_teste(favoravel_mas_dorme_pouco, [tela=3.5, sono_respostas=[1,0,1,1], horas_sono=5.5, estresse=4]).
rodar :- forall(perfil_teste(N, P), (format('~n===== ~w =====~n', [N]), imprime(P))).