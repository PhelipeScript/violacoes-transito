% ============================================
% EXCECOES.PL
% ============================================
% Módulo responsável pelas exceções para veículos de emergência e autorizações.
% Implementa limites de segurança para exceções.
% ============================================
:- module(excecoes,
          [ excecao_emergencia_vel/1,
            excecao_faixa_onibus/1,
            excecao_estacionamento/1,
            excecao_sinal/1
          ]).

:- use_module(veiculos).
:- use_module(sinalizacao).

% ============================================
% EXCECAO_EMERGENCIA_VEL/1
% ============================================
% Descrição: Verifica se um evento de excesso de velocidade é justificado por
%            emergência, dentro da margem permitida (30%).
%            Considera dia da semana no cálculo do limite.
%
excecao_emergencia_vel(EID) :-
    evento(EID, Veiculo, Seg, DataHora, velocidade(Vel)),
    em_atendimento(Veiculo),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    limite_efetivo_com_dia(Seg, Data, Tempo, Lim),
    margem_emergencia_velocidade(Margem),
    LimiteComMargem is Lim*(1+Margem),
    Vel=<LimiteComMargem.

% ============================================
% EXCECAO_FAIXA_ONIBUS/1
% ============================================
% Descrição: Verifica se uso de faixa de ônibus é justificado por exceção.
%
% Comportamento:
%   - Exceção 1: Veículo é transporte público (ônibus)
%   - Exceção 2: Veículo de emergência em atendimento (sirene ligada)
%   - Exceção 3: Táxi com permissão (política permite + taxímetro ligado)
%

% Exceção 1: Transporte público
excecao_faixa_onibus(EID) :-
    evento(EID, Veiculo, _, _, faixa_onibus),
    eh_transporte_publico(Veiculo).

% Exceção 2: Veículo de emergência em atendimento
excecao_faixa_onibus(EID) :-
    evento(EID, Veiculo, _, _, faixa_onibus),
    em_atendimento(Veiculo).

% Exceção 3: Táxi com permissão e taxímetro ligado
excecao_faixa_onibus(EID) :-
    evento(EID, Veiculo, Seg, DataHora, faixa_onibus),
    eh_taxi(Veiculo),
    taximetro_ligado(Veiculo),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    faixa_onibus_ativa_com_dia(Seg,
                               Data,
                               Tempo,
                               politica(permissao_taxi, sim)).

% ============================================
% EXCECAO_ESTACIONAMENTO/1
% ============================================
% Descrição: Verifica se estacionamento é justificado por exceção.
%
% Comportamento:
%   - Exceção 1: Veículo de emergência em atendimento
%   - Exceção 2: Autorização de carga/descarga
%

% Exceção 1: Veículo de emergência em atendimento
excecao_estacionamento(EID) :-
    evento(EID, Veiculo, _, _, estacionado),
    em_atendimento(Veiculo).

% Exceção 2: Autorização de carga/descarga
excecao_estacionamento(EID) :-
    evento(EID, Veiculo, Seg, DataHora, estacionado),
    extrair_tempo(DataHora, Tempo),
    autorizacao_carga_descarga(Veiculo, Seg, Inicio, Fim),
    em_janela(Tempo, Inicio, Fim).

% ============================================
% EXCECAO_SINAL/1
% ============================================
% Descrição: Verifica se avanço de sinal vermelho é justificado por emergência
%            com velocidade de cruzamento segura.
%
% Comportamento:
%   - Verifica que veículo é de emergência em atendimento
%   - Verifica que velocidade de cruzamento é segura (<= 40 km/h)
%
excecao_sinal(EID) :-
    evento(EID,
           Veiculo,
           _,
           _,
           cruzamento(vermelho, VelCruz)),
    em_atendimento(Veiculo),
    velocidade_cruzamento_segura(VelSegura),
    VelCruz=<VelSegura.
