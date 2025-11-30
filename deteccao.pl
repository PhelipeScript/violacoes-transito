% ============================================
% DETECCAO.PL
% ============================================
% Módulo responsável pela detecção de violações de trânsito.
% Implementa regras para cada tipo de infração.
% ============================================
:- module(deteccao,
          [ base_violacao_velocidade/2,
            base_violacao_faixa_onibus/2,
            base_violacao_estacionamento/2,
            base_violacao_sinal/2,
            violacao/3
          ]).

:- use_module(veiculos).
:- use_module(sinalizacao).
:- use_module(excecoes).

% Declara violacao/3 como discontiguous
:- discontiguous violacao/3.

% ============================================
% BASE_VIOLACAO_VELOCIDADE/2
% ============================================
% Descrição: Detecta violação base de excesso de velocidade.
%            Considera dia da semana para zona escolar.
%
base_violacao_velocidade(EID, Motivos) :-
    evento(EID, _Veiculo, Seg, DataHora, velocidade(Vel)),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    limite_efetivo_com_dia(Seg, Data, Tempo, Lim),
    Vel > Lim,
    (Data = none ->
        Motivos = [leitura_velocidade(Vel), limite(Lim), segmento(Seg), horario(Tempo)]
    ;
        Motivos = [leitura_velocidade(Vel), limite(Lim), segmento(Seg), horario(Tempo), data(Data)]
    ).

% ============================================
% VIOLACAO/3 (excesso_velocidade)
% ============================================
violacao(EID, excesso_velocidade, Motivos) :-
    base_violacao_velocidade(EID, Motivos),
    \+ excecao_emergencia_vel(EID).

% ============================================
% BASE_VIOLACAO_FAIXA_ONIBUS/2
% ============================================
% Descrição: Detecta violação base de uso indevido de faixa de ônibus.
%            Faixa só ativa em dias úteis.
%
base_violacao_faixa_onibus(EID, Motivos) :-
    evento(EID, Veiculo, Seg, DataHora, faixa_onibus),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    faixa_onibus_ativa_com_dia(Seg, Data, Tempo, Politica),
    \+ eh_transporte_publico(Veiculo),
    (Data = none ->
        Motivos = [faixa_onibus_ativa(Seg, Tempo), politica(Politica), veiculo(Veiculo)]
    ;
        Motivos = [faixa_onibus_ativa(Seg, Tempo), politica(Politica), veiculo(Veiculo), data(Data)]
    ).

% ============================================
% VIOLACAO/3 (faixa_onibus_indevida)
% ============================================
violacao(EID, faixa_onibus_indevida, Motivos) :-
    base_violacao_faixa_onibus(EID, Motivos),
    \+ excecao_faixa_onibus(EID).

% ============================================
% BASE_VIOLACAO_ESTACIONAMENTO/2
% ============================================
% Descrição: Detecta violação base de estacionamento irregular.
%            Proibição só ativa em dias úteis.
%
base_violacao_estacionamento(EID, Motivos) :-
    evento(EID, Veiculo, Seg, DataHora, estacionado),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    estacionamento_proibido_ativo_com_dia(Seg, Data, Tempo),
    (Data = none ->
        Motivos = [estacionamento_proibido(Seg), horario(Tempo), veiculo(Veiculo)]
    ;
        Motivos = [estacionamento_proibido(Seg), horario(Tempo), veiculo(Veiculo), data(Data)]
    ).

% ============================================
% VIOLACAO/3 (estacionamento_irregular)
% ============================================
violacao(EID, estacionamento_irregular, Motivos) :-
    base_violacao_estacionamento(EID, Motivos),
    \+ excecao_estacionamento(EID).

% ============================================
% BASE_VIOLACAO_SINAL/2
% ============================================
% Descrição: Detecta violação base de avanço de sinal vermelho.
%
base_violacao_sinal(EID, Motivos) :-
    evento(EID, Veiculo, Seg, _DataHora, cruzamento(vermelho, VelCruz)),
    sinal_vermelho(Seg),
    Motivos = [sinal_vermelho(Seg), velocidade_cruzamento(VelCruz), veiculo(Veiculo)].

% ============================================
% VIOLACAO/3 (avancar_sinal_vermelho)
% ============================================
violacao(EID, avancar_sinal_vermelho, Motivos) :-
    base_violacao_sinal(EID, Motivos),
    \+ excecao_sinal(EID).
