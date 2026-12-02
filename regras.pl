% =====================================================================
% Assistente de bem-estar digital -- base de conhecimento (SWI-Prolog)
% Perfil = lista de Chave=Valor, ex.: [tela=7.2, sono=3, estresse=8]
%   tela (horas/dia), sono (qualidade 1-10), estresse (1-10),
%   felicidade (1-10, opcional).
% Limiares vem de limiares.pl (gerado a partir da base).
% =====================================================================
:- encoding(utf8).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(http/json)).
:- ensure_loaded(limiares).

% 'sono' (qualidade 1-10) pode vir direto no perfil ou ser estimado a partir
% das respostas do questionario (sono_respostas=[Latencia,Despertares,Descanso,Sonolencia],
% cada resposta de 0 = melhor a 3 = pior).
valor(P, sono, V) :- !,
    (   memberchk(sono=V0, P) -> V = V0
    ;   memberchk(sono_respostas=R, P), qualidade_estimada(R, V) ).
valor(P, K, V) :- memberchk(K=V, P).

sono_derivado(P) :- \+ memberchk(sono=_, P), memberchk(sono_respostas=_, P).

% Pontos 0-12 (como no PSQI, cada dominio vale 0-3) convertidos para a escala
% 1-10 da base: 0 pontos -> 10 ; 12 pontos -> 1. (Mapeamento definido por nos.)
qualidade_estimada([L,A,D,S], Q) :-
    forall(member(X, [L,A,D,S]), (integer(X), between(0, 3, X))),
    Soma is L + A + D + S,
    Q0 is round(10 - Soma * 0.75),
    Q is max(1, min(10, Q0)).

% Limiar vindo da literatura (nao da base): AASM/SRS, Watson et al. (2015)
limiar_lit(sono_horas_min, 7).

% ---------------------------------------------------------------------
% 1. Estados: fatos do usuario comparados aos limiares
% ---------------------------------------------------------------------
estado(tela_alta, P)         :- valor(P, tela, V),       limiar(tela_alta, L),            V >= L.
estado(sono_ruim, P)         :- valor(P, sono, V),       limiar(sono_ruim_max, L),        V =< L.
estado(estresse_alto, P)     :- valor(P, estresse, V),   limiar(estresse_alto, L),        V >= L.
estado(felicidade_baixa, P)  :- valor(P, felicidade, V), limiar(felicidade_baixa_max, L), V =< L.
estado(sono_curto, P)        :- valor(P, horas_sono, H), limiar_lit(sono_horas_min, M), H < M.
estado(faixa_favoravel, P)   :-
    \+ estado(sono_curto, P),
    valor(P, tela, T), valor(P, sono, S), valor(P, estresse, E),
    limiar(favoravel_tela_max, LT), limiar(favoravel_sono_min, LS), limiar(favoravel_estresse_max, LE),
    T =< LT, S >= LS, E =< LE.

% Evidencia (texto da explicacao) de cada estado
evidencia(tela_alta, P, T) :- valor(P, tela, V), limiar(tela_alta, L),
    format(atom(T), 'tela diária de ~w h (limiar: ≥ ~w h)', [V, L]).
evidencia(sono_ruim, P, T) :- valor(P, sono, V), limiar(sono_ruim_max, L),
    (   sono_derivado(P)
    ->  Fmt = 'qualidade do sono ~w/10, estimada pelas suas respostas (limiar: ≤ ~w)'
    ;   Fmt = 'qualidade do sono ~w/10 (limiar: ≤ ~w)' ),
    format(atom(T), Fmt, [V, L]).
evidencia(sono_curto, P, T) :- valor(P, horas_sono, H), limiar_lit(sono_horas_min, M),
    format(atom(T), 'dorme ~w h por noite (recomendado para adultos: ≥ ~w h)', [H, M]).
evidencia(estresse_alto, P, T) :- valor(P, estresse, V), limiar(estresse_alto, L),
    format(atom(T), 'estresse ~w/10 (limiar: ≥ ~w)', [V, L]).
evidencia(felicidade_baixa, P, T) :- valor(P, felicidade, V), limiar(felicidade_baixa_max, L),
    format(atom(T), 'felicidade relatada ~w/10 (limiar: ≤ ~w)', [V, L]).
evidencia(faixa_favoravel, P, T) :- valor(P, tela, A), valor(P, sono, B), valor(P, estresse, C),
    format(atom(T), 'tela ~w h, sono ~w/10 e estresse ~w/10, todos na faixa favorável', [A, B, C]).

% ---------------------------------------------------------------------
% 2. Indicadores: conjuncao de estados
%    indicador(Id, Estados, Prioridade, Titulo)   (1 = mais urgente)
% ---------------------------------------------------------------------
indicador(risco_combinado,   [tela_alta, sono_ruim, estresse_alto], 1, 'Risco combinado: tela, sono e estresse').
indicador(tela_e_sono,       [tela_alta, sono_ruim],                2, 'Tela intensa associada a sono ruim').
indicador(tela_e_estresse,   [tela_alta, estresse_alto],            2, 'Tela intensa associada a estresse alto').
indicador(sono_e_estresse,   [sono_ruim, estresse_alto],            2, 'Sono ruim com estresse alto').
indicador(sono_comprometido, [sono_ruim],                           3, 'Sono comprometido').
indicador(estresse_elevado,  [estresse_alto],                       3, 'Estresse elevado').
indicador(uso_intenso_tela,  [tela_alta],                           3, 'Uso intenso de tela').
indicador(bem_estar_baixo,   [felicidade_baixa],                    3, 'Bem-estar autorrelatado baixo').
indicador(sono_curto,        [sono_curto],                          3, 'Tempo de sono abaixo do recomendado').
indicador(perfil_favoravel,  [faixa_favoravel],                     4, 'Perfil favorável').

indicador_ativo(Id, P, Estados, Prio, Titulo) :-
    indicador(Id, Estados, Prio, Titulo),
    forall(member(E, Estados), estado(E, P)).

% ---------------------------------------------------------------------
% 3. Nivel de atencao
% ---------------------------------------------------------------------
sinal_risco(tela_alta).
sinal_risco(sono_ruim).
sinal_risco(estresse_alto).

nivel_atencao(P, N) :-
    findall(S, (sinal_risco(S), estado(S, P)), Ativos),
    length(Ativos, N).

rotulo_nivel(0, baixo).
rotulo_nivel(1, moderado).
rotulo_nivel(2, elevado).
rotulo_nivel(3, alto).

% ---------------------------------------------------------------------
% 4. Recomendacoes
% ---------------------------------------------------------------------
recomendacao(risco_combinado,   'Procure reduzir o tempo de tela de forma gradual e priorize a rotina de sono; se o estresse persistir, converse com um profissional de saúde.').
recomendacao(tela_e_sono,       'Defina um horário-limite de telas antes de dormir e mantenha o celular fora da cama.').
recomendacao(tela_e_estresse,   'Programe pausas sem tela ao longo do dia e reduza notificações não essenciais.').
recomendacao(sono_e_estresse,   'Foque em regularidade de horários de sono e em atividades de relaxamento no fim do dia.').
recomendacao(sono_comprometido, 'Mantenha horários regulares para dormir e acordar e observe o que antecede o sono.').
recomendacao(estresse_elevado,  'Reserve momentos de descanso e atividades fora das telas durante o dia.').
recomendacao(uso_intenso_tela,  'Acompanhe seu tempo de tela e estabeleça períodos do dia livres de telas.').
recomendacao(bem_estar_baixo,   'Observe quais hábitos digitais coincidem com os piores dias e considere conversar com alguém de confiança.').
recomendacao(sono_curto,        'Tente aumentar o tempo de sono aos poucos, adiantando o horário de dormir em blocos de 15 a 30 minutos.').
recomendacao(perfil_favoravel,  'Seus hábitos estão na faixa favorável; mantenha a rotina.').

% Origem de cada indicador: 'dados' (calibrado na base) ou 'literatura'.
% Indicadores da literatura NAO entram no nivel de atencao (que e validado na base).
fonte_indicador(sono_curto, literatura) :- !.
fonte_indicador(_, dados).

referencia(sono_curto,
    'Watson et al. (2015), consenso da AASM e da SRS: adultos de 18 a 60 anos devem dormir 7 horas ou mais por noite.').

% ---------------------------------------------------------------------
% 5. Analise completa
%    resultado(Nivel, Rotulo, [ind(Id, Titulo, Prio, Evidencias, Recomendacao)])
% ---------------------------------------------------------------------
analisa(P, resultado(N, Rotulo, Inds)) :-
    nivel_atencao(P, N),
    rotulo_nivel(N, Rotulo),
    findall(Prio-ind(Id, Titulo, Prio, Evs, Rec),
            ( indicador_ativo(Id, P, Estados, Prio, Titulo),
              findall(Ev, (member(E, Estados), evidencia(E, P, Ev)), Evs),
              recomendacao(Id, Rec) ),
            Pares),
    keysort(Pares, Ordenados),
    pairs_values(Ordenados, Inds).

% Saida legivel
imprime(P) :-
    analisa(P, resultado(N, Rot, Inds)),
    format('Nível de atenção: ~w (~w de 3 sinais de risco)~n', [Rot, N]),
    forall(member(ind(_, Tit, _, Evs, Rec), Inds),
           ( format('~n* ~w~n', [Tit]),
             forall(member(Ev, Evs), format('    porque: ~w~n', [Ev])),
             format('    sugestão: ~w~n', [Rec]) )).

% ---------------------------------------------------------------------
% 6. Saida JSON (consumida pela API)
%    Um indicador ativo e "detalhe" quando outro indicador ativo o contem
%    por inteiro (ex.: tela_e_sono esta contido em risco_combinado).
%    Os demais sao "principais" e ficam em destaque na interface.
% ---------------------------------------------------------------------
subsumido(Id, P) :-
    indicador_ativo(Id, P, Estados, _, _),
    indicador_ativo(Outro, P, EstadosOutro, _, _),
    Outro \== Id,
    subset(Estados, EstadosOutro),
    length(Estados, A), length(EstadosOutro, B),
    B > A.

analisa_dict(P, D) :-
    analisa(P, resultado(N, Rot, Inds)),
    findall(_{id: Id, titulo: Tit, prioridade: Prio, principal: Principal,
              evidencias: Evs, recomendacao: Rec, fonte: Fonte, referencia: Ref},
            ( member(ind(Id, Tit, Prio, Evs, Rec), Inds),
              ( subsumido(Id, P) -> Principal = false ; Principal = true ),
              fonte_indicador(Id, Fonte),
              ( referencia(Id, Ref) -> true ; Ref = '' ) ),
            Lista),
    D0 = _{nivel: N, rotulo: Rot, indicadores: Lista},
    (   sono_derivado(P)
    ->  valor(P, sono, Q), put_dict(sono_estimado, D0, Q, D)
    ;   D = D0 ).

json_analise(P) :-
    set_stream(user_output, encoding(utf8)),
    analisa_dict(P, D),
    json_write_dict(current_output, D, [width(0)]),
    nl.
