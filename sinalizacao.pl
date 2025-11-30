% ============================================
% SINALIZACAO.PL
% ============================================
% Módulo responsável por segmentos viários, limites, zonas especiais e horários.
% Atualizado para suportar eventos com data (data_hora/2).
% ============================================
:- module(sinalizacao,
          [ segmento/1,
            limite_basico/2,
            zona_escolar/4,
            faixa_onibus/4,
            proibido_estacionar/3,
            sinal_vermelho/1,
            margem_emergencia_velocidade/1,
            velocidade_cruzamento_segura/1,
            autorizacao_carga_descarga/4,
            evento/5,
            em_janela/3,
            limite_efetivo/3,
            limite_efetivo_com_dia/4,
            faixa_onibus_ativa/3,
            faixa_onibus_ativa_com_dia/4,
            estacionamento_proibido_ativo/2,
            estacionamento_proibido_ativo_com_dia/3,
            extrair_tempo/2,
            extrair_data/2
          ]).

:- (dynamic segmento/1).
:- (dynamic limite_basico/2).
:- (dynamic zona_escolar/4).
:- (dynamic faixa_onibus/4).
:- (dynamic proibido_estacionar/3).
:- (dynamic sinal_vermelho/1).
:- (dynamic margem_emergencia_velocidade/1).
:- (dynamic velocidade_cruzamento_segura/1).
:- (dynamic autorizacao_carga_descarga/4).
:- (dynamic evento/5).

% ============================================
% EM_JANELA/3
% ============================================
% Descrição: Verifica se um tempo está dentro de uma janela horária especificada.
%
% Parâmetros:
%   - Tempo: estrutura t(H, M) representando hora e minuto
%   - Inicio: estrutura hora(H1, M1) representando início da janela
%   - Fim: estrutura hora(H2, M2) representando fim da janela
%
% Comportamento:
%   - Verifica se Tempo >= Inicio (hora maior OU hora igual com minuto maior/igual)
%   - Verifica se Tempo < Fim (hora menor OU hora igual com minuto menor)
%   - Sucede se Tempo está dentro da janela [Inicio, Fim)
%
% Exemplos de uso:
%   ?- em_janela(t(7, 30), hora(7, 0), hora(8, 0)).
%   true.  % 7:30 está entre 7:00 e 8:00
%
%   ?- em_janela(t(19, 0), hora(7, 0), hora(19, 0)).
%   false.  % limite superior é exclusivo
%
em_janela(t(H, M), hora(H1, M1), hora(H2, M2)) :-
    % Converte para minutos totais para facilitar comparação
    TempoMin is H*60+M,
    InicioMin is H1*60+M1,
    FimMin is H2*60+M2,
    % Verifica se está dentro da janela [Inicio, Fim)
    TempoMin>=InicioMin,
    TempoMin<FimMin.

% ============================================
% LIMITE_EFETIVO/3
% ============================================
% Descrição: Calcula o limite de velocidade efetivo para um segmento em um
%            horário específico, considerando zonas escolares e outros fatores.
%
% Parâmetros:
%   - Seg: átomo identificando o segmento
%   - Tempo: estrutura t(H, M) representando hora e minuto
%   - Lim: número representando o limite efetivo em km/h (saída)
%
% Comportamento:
%   - Obtém limite básico do segmento
%   - Se há zona escolar ativa no horário:
%     * Calcula mínimo entre limite básico e limite escolar
%   - Caso contrário:
%     * Usa limite básico
%
% Política:
%   - Sempre aplica o limite mais restritivo
%   - Prioriza segurança em zonas escolares
%
% Exemplos de uso:
%   ?- limite_efetivo(s1, t(8, 30), L).
%   L = 40.  % zona escolar ativa (7h-19h)
%
%   ?- limite_efetivo(s1, t(21, 0), L).
%   L = 60.  % fora do horário escolar
%
limite_efetivo(Seg, Tempo, Lim) :-
    limite_basico(Seg, LimBasico),
    (   zona_escolar(Seg, Inicio, Fim, limite(LimEscolar)),
        em_janela(Tempo, Inicio, Fim)
    ->  Lim is min(LimBasico, LimEscolar)
    ;   Lim=LimBasico
    ).

% ============================================
% FAIXA_ONIBUS_ATIVA/3
% ============================================
% Descrição: Verifica se a faixa de ônibus está ativa em um segmento e horário,
%            retornando a política aplicável.
%
% Parâmetros:
%   - Seg: átomo identificando o segmento
%   - Tempo: estrutura t(H, M) representando hora e minuto
%   - Politica: estrutura politica(permissao_taxi, PT) (saída)
%
% Comportamento:
%   - Verifica se há faixa de ônibus no segmento
%   - Verifica se tempo está dentro da janela de ativação
%   - Retorna política aplicável (permissão para táxis)
%
% Exemplos de uso:
%   ?- faixa_onibus_ativa(s2, t(17, 30), P).
%   P = politica(permissao_taxi, nao).
%
%   ?- faixa_onibus_ativa(s2, t(16, 30), P).
%   false.  % antes das 17h
%
faixa_onibus_ativa(Seg, Tempo, Politica) :-
    faixa_onibus(Seg, Inicio, Fim, Politica),
    em_janela(Tempo, Inicio, Fim).

% ============================================
% ESTACIONAMENTO_PROIBIDO_ATIVO/2
% ============================================
% Descrição: Verifica se o estacionamento está proibido em um segmento e horário.
%
% Parâmetros:
%   - Seg: átomo identificando o segmento
%   - Tempo: estrutura t(H, M) representando hora e minuto
%
% Comportamento:
%   - Verifica se há proibição de estacionamento no segmento
%   - Verifica se tempo está dentro da janela de proibição
%   - Sucede se estacionamento está proibido
%
% Exemplos de uso:
%   ?- estacionamento_proibido_ativo(s3, t(10, 0)).
%   true.  % horário comercial (8h-18h)
%
%   ?- estacionamento_proibido_ativo(s3, t(19, 0)).
%   false.  % fora do horário
%
estacionamento_proibido_ativo(Seg, Tempo) :-
    proibido_estacionar(Seg, Inicio, Fim),
    em_janela(Tempo, Inicio, Fim).

% ============================================
% EXTRAIR_TEMPO/2 e EXTRAIR_DATA/2
% ============================================
% Descrição: Extrai componentes de data_hora.
%
% Suporta tanto o formato antigo t(H,M) quanto o novo data_hora(Data, Tempo)
%
extrair_tempo(data_hora(_, Tempo), Tempo) :- !.
extrair_tempo(Tempo, Tempo).  % Formato antigo t(H,M)
extrair_data(data_hora(Data, _), Data) :- !.
extrair_data(_, none).  % Formato antigo não tem data

% ============================================
% LIMITE_EFETIVO_COM_DIA/4
% ============================================
% Descrição: Calcula limite efetivo considerando dia da semana.
%            Zonas escolares NÃO são ativas em fins de semana.
%
% Parâmetros:
%   - Seg: segmento
%   - Data: data(Ano, Mes, Dia) ou 'none'
%   - Tempo: t(H, M)
%   - Lim: limite efetivo
%
limite_efetivo_com_dia(Seg, none, Tempo, Lim) :-
    % Sem data, usa comportamento padrão
    limite_efetivo(Seg, Tempo, Lim), !.

limite_efetivo_com_dia(Seg, Data, Tempo, Lim) :-
    limite_basico(Seg, LimBasico),
    (   zona_escolar(Seg, Inicio, Fim, limite(LimEscolar)),
        em_janela(Tempo, Inicio, Fim),
        eh_dia_util_interno(Data)
    ->  Lim is min(LimBasico, LimEscolar)
    ;   Lim=LimBasico
    ).

% ============================================
% FAIXA_ONIBUS_ATIVA_COM_DIA/4
% ============================================
% Descrição: Verifica se faixa de ônibus está ativa considerando dia.
%            Faixas de ônibus são ativas apenas em dias úteis.
%
faixa_onibus_ativa_com_dia(Seg, none, Tempo, Politica) :-
    faixa_onibus_ativa(Seg, Tempo, Politica), !.

faixa_onibus_ativa_com_dia(Seg, Data, Tempo, Politica) :-
    eh_dia_util_interno(Data),
    faixa_onibus_ativa(Seg, Tempo, Politica).

% ============================================
% ESTACIONAMENTO_PROIBIDO_ATIVO_COM_DIA/3
% ============================================
% Descrição: Verifica se estacionamento está proibido considerando dia.
%            Proibição de estacionamento aplica-se apenas em dias úteis.
%
estacionamento_proibido_ativo_com_dia(Seg, none, Tempo) :-
    estacionamento_proibido_ativo(Seg, Tempo), !.

estacionamento_proibido_ativo_com_dia(Seg, Data, Tempo) :-
    eh_dia_util_interno(Data),
    estacionamento_proibido_ativo(Seg, Tempo).

% ============================================
% PREDICADOS INTERNOS PARA DIA DA SEMANA
% ============================================
% Algoritmo de Zeller para calcular dia da semana
dia_semana_interno(data(Ano, Mes, Dia), DiaSemana) :-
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
    DiaSemana is (H+6)mod 7.

eh_fim_de_semana_interno(Data) :-
    dia_semana_interno(Data, DiaSemana),
    member(DiaSemana, [0, 6]).  % domingo=0, sábado=6
eh_dia_util_interno(Data) :-
    \+ eh_fim_de_semana_interno(Data).
