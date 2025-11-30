% ============================================
% EXPLICABILIDADE.PL
% ============================================
% Módulo responsável pela geração de explicações e justificativas.
% Inclui predicados para explicar decisões, violações e não violações.
% ============================================
:- module(explicabilidade,
          [ rotulo/2,
            violacoes_evento/2,
            explicacao/2,
            nao_violacao/2,
            motivo_nao_violacao/2
          ]).

:- use_module(veiculos).
:- use_module(sinalizacao).
:- use_module(deteccao).
:- use_module(excecoes).

% Declara motivo_nao_violacao/2 como discontiguous
:- (discontiguous motivo_nao_violacao/2).

% ============================================
% ROTULO/2
% ============================================
% Descrição: Mapeia tipos de violação para rótulos textuais legíveis.
%
rotulo(excesso_velocidade, 'Excesso de velocidade').
rotulo(faixa_onibus_indevida, 'Uso indevido de faixa de ônibus').
rotulo(estacionamento_irregular, 'Estacionamento irregular').
rotulo(avancar_sinal_vermelho, 'Avançar sinal vermelho').

% ============================================
% VIOLACOES_EVENTO/2
% ============================================
% Descrição: Lista todas as violações detectadas para um evento específico.
%
violacoes_evento(EID, Lista) :-
    findall((Tipo, Motivos),
            violacao(EID, Tipo, Motivos),
            Lista).

% ============================================
% EXPLICACAO/2
% ============================================
% Descrição: Gera explicação textual amigável para uma violação.
%
explicacao((Tipo, Motivos), Texto) :-
    rotulo(Tipo, Rotulo),
    format(atom(Texto), '~w: ~w', [Rotulo, Motivos]).

% ============================================
% NAO_VIOLACAO/2
% ============================================
% Descrição: Identifica eventos que não resultaram em violação.
%
nao_violacao(EID, Motivos) :-
    evento(EID, _, _, _, _),
    \+ violacao(EID, _, _),
    findall(Motivo, motivo_nao_violacao(EID, Motivo), Motivos),
    Motivos\=[].

% ============================================
% MOTIVO_NAO_VIOLACAO/2
% ============================================
% Descrição: Identifica motivos específicos pelos quais um evento não resultou
%            em violação (exceções aplicadas ou condições não satisfeitas).
%

% Motivo: Emergência em atendimento (para qualquer tipo de evento)
motivo_nao_violacao(EID, emergencia_em_atendimento) :-
    evento(EID, Veiculo, _, _, _),
    em_atendimento(Veiculo).

% Motivo: Velocidade dentro do limite (considera dia da semana)
motivo_nao_violacao(EID, dentro_do_limite) :-
    evento(EID, _, Seg, DataHora, velocidade(Vel)),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    limite_efetivo_com_dia(Seg, Data, Tempo, Lim),
    Vel=<Lim.

% Motivo: Faixa de ônibus inativa no horário OU fim de semana
motivo_nao_violacao(EID, faixa_onibus_inativa) :-
    evento(EID, _, Seg, DataHora, faixa_onibus),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    \+ faixa_onibus_ativa_com_dia(Seg, Data, Tempo, _).

% Motivo: Estacionamento permitido (não está proibido no horário OU fim de semana)
motivo_nao_violacao(EID, estacionamento_permitido) :-
    evento(EID, _, Seg, DataHora, estacionado),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    \+ estacionamento_proibido_ativo_com_dia(Seg, Data, Tempo).

% Motivo: Fim de semana (zona escolar inativa)
motivo_nao_violacao(EID, fim_de_semana_zona_escolar_inativa) :-
    evento(EID, _, Seg, DataHora, velocidade(_)),
    extrair_data(DataHora, Data),
    Data\=none,
    zona_escolar(Seg, _, _, _),
    eh_fim_de_semana_check(Data).

% Motivo: Fim de semana (faixa de ônibus inativa)
motivo_nao_violacao(EID, fim_de_semana_faixa_inativa) :-
    evento(EID, _, Seg, DataHora, faixa_onibus),
    extrair_data(DataHora, Data),
    Data\=none,
    faixa_onibus(Seg, _, _, _),
    eh_fim_de_semana_check(Data).

% Motivo: Fim de semana (estacionamento liberado)
motivo_nao_violacao(EID, fim_de_semana_estacionamento_liberado) :-
    evento(EID, _, Seg, DataHora, estacionado),
    extrair_data(DataHora, Data),
    Data\=none,
    proibido_estacionar(Seg, _, _),
    eh_fim_de_semana_check(Data).

% Motivo: Autorização de carga/descarga
motivo_nao_violacao(EID, autorizacao_carga_descarga) :-
    evento(EID, Veiculo, Seg, DataHora, estacionado),
    extrair_tempo(DataHora, Tempo),
    autorizacao_carga_descarga(Veiculo, Seg, Inicio, Fim),
    em_janela(Tempo, Inicio, Fim).

% Motivo: Transporte público pode usar faixa de ônibus
motivo_nao_violacao(EID, transporte_publico_autorizado) :-
    evento(EID, Veiculo, _, _, faixa_onibus),
    eh_transporte_publico(Veiculo).

% Helper para verificar fim de semana
eh_fim_de_semana_check(Data) :-
    dia_semana_check(Data, DiaSemana),
    member(DiaSemana, [0, 6]).

dia_semana_check(data(Ano, Mes, Dia), DiaSemana) :-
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
