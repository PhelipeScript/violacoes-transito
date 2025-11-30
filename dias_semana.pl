% ============================================
% DIAS_SEMANA.PL
% ============================================
% EXTENSÃO: Dias Úteis vs. Fim de Semana
% ============================================
% Módulo que implementa a diferenciação de regras por dia da semana.
% Janelas horárias podem ser ativadas/desativadas conforme o dia.
% ============================================
:- module(dias_semana,
          [ dia_semana/2,
            dia_semana_evento/2,
            eh_fim_de_semana/1,
            eh_dia_util/1,
            nome_dia/2,
            zona_escolar_ativa_dia/4,
            faixa_onibus_ativa_dia/4,
            proibido_estacionar_ativo_dia/3,
            estatisticas_eventos_dia/2
          ]).

:- use_module(sinalizacao).

% ============================================
% DIA_SEMANA/2
% ============================================
% Descrição: Calcula o dia da semana para uma data.
%
% Parâmetros:
%   - Data: estrutura data(Ano, Mes, Dia)
%   - DiaSemana: número de 0 a 6 (0=domingo, 6=sábado)
%
% Comportamento:
%   - Usa o algoritmo de Zeller para calcular o dia
%   - Retorna o dia da semana como número
%
% Algoritmo de Zeller
dia_semana(data(Ano, Mes, Dia), DiaSemana) :-
    (   Mes<3
    ->  M is Mes+12,
        A is Ano-1
    ;   M is Mes,
        A is Ano
    ),
    Q is Dia,
    K is A mod 100,
    J is A//100,
    H is (Q+13*(M+1)//5+K+K//4+J//4-2*J)mod 7,
    % Ajuste para começar em domingo = 0
    DiaSemana is (H+6)mod 7.

% ============================================
% NOME_DIA/2
% ============================================
% Descrição: Mapeia número do dia para nome.
%
nome_dia(0, domingo).
nome_dia(1, segunda).
nome_dia(2, terca).
nome_dia(3, quarta).
nome_dia(4, quinta).
nome_dia(5, sexta).
nome_dia(6, sabado).

% ============================================
% EH_FIM_DE_SEMANA/1
% ============================================
% Descrição: Verifica se uma data é fim de semana.
%
% Parâmetros:
%   - Data: estrutura data(Ano, Mes, Dia)
%
eh_fim_de_semana(Data) :-
    dia_semana(Data, DiaSemana),
    member(DiaSemana, [0, 6]).  % domingo ou sábado

% ============================================
% EH_DIA_UTIL/1
% ============================================
% Descrição: Verifica se uma data é dia útil.
%
% Parâmetros:
%   - Data: estrutura data(Ano, Mes, Dia)
%
eh_dia_util(Data) :-
    \+ eh_fim_de_semana(Data).

% ============================================
% DIA_SEMANA_EVENTO/2
% ============================================
% Descrição: Retorna o dia da semana de um evento (se tiver data).
%
% Para eventos com data no formato evento(Id, V, S, data_hora(data(A,M,D), t(H,Min)), Tipo)
dia_semana_evento(EID, DiaSemana) :-
    evento(EID,
           _,
           _,
           data_hora(Data, _),
           _),
    dia_semana(Data, Num),
    nome_dia(Num, DiaSemana).

% ============================================
% ZONA_ESCOLAR_ATIVA_DIA/4
% ============================================
% Descrição: Verifica se zona escolar está ativa considerando o dia da semana.
%            Zonas escolares NÃO são ativas em fins de semana.
%
% Parâmetros:
%   - Seg: segmento
%   - Data: estrutura data(Ano, Mes, Dia)
%   - Tempo: estrutura t(H, M)
%   - LimiteEscolar: limite da zona escolar
%
% Política:
%   - Zonas escolares só são ativas em dias úteis
%   - Em fins de semana, usa-se o limite básico
%
zona_escolar_ativa_dia(Seg, Data, Tempo, LimiteEscolar) :-
    eh_dia_util(Data),
    zona_escolar(Seg, Inicio, Fim, limite(LimiteEscolar)),
    em_janela(Tempo, Inicio, Fim).

% ============================================
% FAIXA_ONIBUS_ATIVA_DIA/4
% ============================================
% Descrição: Verifica se faixa de ônibus está ativa considerando o dia.
%            Faixas de ônibus são ativas apenas em dias úteis.
%
% Parâmetros:
%   - Seg: segmento
%   - Data: estrutura data(Ano, Mes, Dia)
%   - Tempo: estrutura t(H, M)
%   - Politica: política da faixa
%
faixa_onibus_ativa_dia(Seg, Data, Tempo, Politica) :-
    eh_dia_util(Data),
    faixa_onibus_ativa(Seg, Tempo, Politica).

% ============================================
% PROIBIDO_ESTACIONAR_ATIVO_DIA/3
% ============================================
% Descrição: Verifica se estacionamento está proibido considerando o dia.
%            Proibição de estacionamento aplica-se apenas em dias úteis.
%
% Parâmetros:
%   - Seg: segmento
%   - Data: estrutura data(Ano, Mes, Dia)
%   - Tempo: estrutura t(H, M)
%
proibido_estacionar_ativo_dia(Seg, Data, Tempo) :-
    eh_dia_util(Data),
    estacionamento_proibido_ativo(Seg, Tempo).

% ============================================
% LIMITE_EFETIVO_DIA/4
% ============================================
% Descrição: Calcula limite efetivo considerando dia da semana.
%            Em fins de semana, zonas escolares não reduzem o limite.
%
% Parâmetros:
%   - Seg: segmento
%   - Data: data(Ano, Mes, Dia)
%   - Tempo: t(H, M)
%   - Lim: limite efetivo
%
limite_efetivo_dia(Seg, Data, Tempo, Lim) :-
    limite_basico(Seg, LimBasico),
    (   zona_escolar_ativa_dia(Seg, Data, Tempo, LimEscolar)
    ->  Lim is min(LimBasico, LimEscolar)
    ;   Lim=LimBasico
    ).

% ============================================
% ESTATISTICAS_EVENTOS_DIA/2
% ============================================
% Descrição: Gera estatísticas de eventos por tipo de dia.
%            Útil para análise de padrões de infrações.
%
% Parâmetros:
%   - TipoDia: dia_util ou fim_de_semana
%   - Contagem: número de eventos
%
% Nota: Requer eventos com data para funcionar
estatisticas_eventos_dia(TipoDia, Contagem) :-
    findall(1,
            ( evento(_,
                     _,
                     _,
                     data_hora(Data, _),
                     _),
              (   TipoDia=dia_util
              ->  eh_dia_util(Data)
              ;   eh_fim_de_semana(Data)
              )
            ),
            Lista),
    length(Lista, Contagem).
