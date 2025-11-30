% ============================================
% VEICULOS.PL
% ============================================
% Módulo responsável por categorias de veículos, herança e estados operacionais.
% ============================================
:- module(veiculos,
          [ categoria/1,
            herda/2,
            herda_trans/2,
            veiculo/3,
            estado/2,
            eh_emergencia/1,
            em_atendimento/1,
            eh_transporte_publico/1,
            eh_taxi/1,
            taximetro_ligado/1
          ]).

:- (dynamic categoria/1).
:- (dynamic herda/2).
:- (dynamic veiculo/3).
:- (dynamic estado/2).

% ============================================
% HERDA_TRANS/2
% ============================================
% Descrição: Verifica herança transitiva entre categorias.
%
% Parâmetros:
%   - CategoriaFilha: categoria que herda
%   - CategoriaPai: categoria da qual herda
%
% Comportamento:
%   - Herança direta: herda(Cf, Cp)
%   - Herança transitiva: Cf herda de Cx, que herda de Cg
%
% Exemplos de uso:
%   ?- herda_trans(privado, veiculo).
%   true.
%
herda_trans(Cf, Cp) :-
    herda(Cf, Cp).
herda_trans(Cf, Cg) :-
    herda(Cf, Cx),
    herda_trans(Cx, Cg).

% ============================================
% EH_EMERGENCIA/1
% ============================================
% Descrição: Verifica se um veículo é da categoria emergência.
%
% Parâmetros:
%   - VeiculoId: identificador do veículo
%
% Exemplos de uso:
%   ?- eh_emergencia(v4).
%   true.
%
eh_emergencia(VeiculoId) :-
    veiculo(VeiculoId, _, Categoria),
    (   Categoria=emergencia
    ;   herda_trans(Categoria, emergencia)
    ).

% ============================================
% EM_ATENDIMENTO/1
% ============================================
% Descrição: Verifica se veículo de emergência está em atendimento.
%            Requer sirene ligada E emergência declarada.
%
% Parâmetros:
%   - VeiculoId: identificador do veículo
%
% Comportamento:
%   - Verifica se é veículo de emergência
%   - Verifica se sirene está ligada
%   - Verifica se emergência está declarada
%
% Exemplos de uso:
%   ?- em_atendimento(v4).
%   true.  % ambulância com sirene ligada e emergência declarada
%
em_atendimento(VeiculoId) :-
    eh_emergencia(VeiculoId),
    estado(VeiculoId, sirene_ligada(sim)),
    estado(VeiculoId, emergencia_declarada(sim)).

% ============================================
% EH_TRANSPORTE_PUBLICO/1
% ============================================
% Descrição: Verifica se um veículo é transporte público.
%
% Parâmetros:
%   - VeiculoId: identificador do veículo
%
eh_transporte_publico(VeiculoId) :-
    veiculo(VeiculoId, _, Categoria),
    (   Categoria=transporte_publico
    ;   herda_trans(Categoria, transporte_publico)
    ).

% ============================================
% EH_TAXI/1
% ============================================
% Descrição: Verifica se um veículo é táxi.
%
% Parâmetros:
%   - VeiculoId: identificador do veículo
%
eh_taxi(VeiculoId) :-
    veiculo(VeiculoId, _, taxi).

% ============================================
% TAXIMETRO_LIGADO/1
% ============================================
% Descrição: Verifica se o taxímetro do veículo está ligado.
%
% Parâmetros:
%   - VeiculoId: identificador do veículo
%
taximetro_ligado(VeiculoId) :-
    estado(VeiculoId, taximetro_ligado(sim)).
