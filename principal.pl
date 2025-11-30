% ============================================
% PRINCIPAL.PL
% ============================================
% Arquivo principal do Sistema de Análise de Violações de Trânsito.
% Carrega todos os módulos, processa entrada e gera saída.
% ============================================

:- use_module(veiculos).
:- use_module(sinalizacao).
:- use_module(excecoes).
:- use_module(deteccao).
:- use_module(explicabilidade).
:- use_module(dias_semana).

% ============================================
% CARREGAR_ENTRADA/1
% ============================================
% Descrição: Carrega os fatos do arquivo de entrada.
%
carregar_entrada(Arquivo) :-
    open(Arquivo, read, Stream),
    carregar_fatos(Stream),
    close(Stream).

carregar_fatos(Stream) :-
    read_term(Stream, Termo, []),
    (Termo == end_of_file ->
        true
    ;
        processar_fato(Termo),
        carregar_fatos(Stream)
    ).

% Processa cada tipo de fato lido
processar_fato(categoria(C)) :-
    assertz(veiculos:categoria(C)), !.

processar_fato(herda(Cf, Cp)) :-
    assertz(veiculos:herda(Cf, Cp)), !.

processar_fato(veiculo(V, Tipo, Cat)) :-
    assertz(veiculos:veiculo(V, Tipo, Cat)), !.

processar_fato(estado(V, E)) :-
    assertz(veiculos:estado(V, E)), !.

processar_fato(segmento(S)) :-
    assertz(sinalizacao:segmento(S)), !.

processar_fato(limite_basico(S, L)) :-
    assertz(sinalizacao:limite_basico(S, L)), !.

processar_fato(zona_escolar(S, I, F, L)) :-
    assertz(sinalizacao:zona_escolar(S, I, F, L)), !.

processar_fato(faixa_onibus(S, I, F, P)) :-
    assertz(sinalizacao:faixa_onibus(S, I, F, P)), !.

processar_fato(proibido_estacionar(S, I, F)) :-
    assertz(sinalizacao:proibido_estacionar(S, I, F)), !.

processar_fato(sinal_vermelho(S)) :-
    assertz(sinalizacao:sinal_vermelho(S)), !.

processar_fato(margem_emergencia_velocidade(M)) :-
    assertz(sinalizacao:margem_emergencia_velocidade(M)), !.

processar_fato(velocidade_cruzamento_segura(V)) :-
    assertz(sinalizacao:velocidade_cruzamento_segura(V)), !.

processar_fato(autorizacao_carga_descarga(V, S, I, F)) :-
    assertz(sinalizacao:autorizacao_carga_descarga(V, S, I, F)), !.

processar_fato(evento(E, V, S, T, Tipo)) :-
    assertz(sinalizacao:evento(E, V, S, T, Tipo)), !.

processar_fato(_). % Ignora comentários e linhas vazias

% ============================================
% GERAR_SAIDA/1
% ============================================
gerar_saida(Arquivo) :-
    open(Arquivo, write, Stream),
    escrever_cabecalho(Stream),
    escrever_violacoes(Stream),
    escrever_nao_violacoes(Stream),
    escrever_resumo(Stream),
    escrever_rodape(Stream),
    close(Stream).

% ============================================
% ESCREVER_CABECALHO/1
% ============================================
escrever_cabecalho(Stream) :-
    format(Stream, '=== SISTEMA DE ANÁLISE DE VIOLAÇÕES DE TRÂNSITO ===~n', []),
    format(Stream, '=== Relatório de Eventos Analisados ===~n~n', []).

% ============================================
% ESCREVER_VIOLACOES/1
% ============================================
escrever_violacoes(Stream) :-
    format(Stream, '--- VIOLAÇÕES DETECTADAS ---~n~n', []),
    forall(
        (sinalizacao:evento(EID, _, _, _, _), violacao(EID, Tipo, Motivos)),
        escrever_violacao(Stream, EID, Tipo, Motivos)
    ),
    format(Stream, '~n', []).

escrever_violacao(Stream, EID, Tipo, Motivos) :-
    rotulo(Tipo, Rotulo),
    sinalizacao:evento(EID, Veiculo, Seg, DataHora, TipoEvento),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    format(Stream, 'EVENTO ~w:~n', [EID]),
    format(Stream, '  Veículo: ~w~n', [Veiculo]),
    format(Stream, '  Segmento: ~w~n', [Seg]),
    (Data = none ->
        format(Stream, '  Horário: ~w~n', [Tempo])
    ;
        format(Stream, '  Data/Hora: ~w às ~w~n', [Data, Tempo]),
        formatar_dia_semana(Data, NomeDia),
        format(Stream, '  Dia da semana: ~w~n', [NomeDia])
    ),
    format(Stream, '  Tipo de evento: ~w~n', [TipoEvento]),
    format(Stream, '  VIOLAÇÃO: ~w~n', [Rotulo]),
    format(Stream, '  Motivos: ~w~n~n', [Motivos]).

% Formata o nome do dia da semana
formatar_dia_semana(Data, NomeDia) :-
    dia_semana_calc(Data, Num),
    nome_dia_semana(Num, NomeDia).

dia_semana_calc(data(Ano, Mes, Dia), DiaSemana) :-
    (Mes < 3 ->
        M is Mes + 12,
        A is Ano - 1
    ;
        M is Mes,
        A is Ano
    ),
    Q is Dia,
    K is A mod 100,
    J is A // 100,
    H is (Q + ((13 * (M + 1)) // 5) + K + (K // 4) + (J // 4) - (2 * J)) mod 7,
    DiaSemana is ((H + 6) mod 7).

nome_dia_semana(0, 'Domingo').
nome_dia_semana(1, 'Segunda-feira').
nome_dia_semana(2, 'Terça-feira').
nome_dia_semana(3, 'Quarta-feira').
nome_dia_semana(4, 'Quinta-feira').
nome_dia_semana(5, 'Sexta-feira').
nome_dia_semana(6, 'Sábado').

% ============================================
% ESCREVER_NAO_VIOLACOES/1
% ============================================
escrever_nao_violacoes(Stream) :-
    format(Stream, '--- NÃO VIOLAÇÕES (com motivos) ---~n~n', []),
    forall(
        nao_violacao(EID, Motivos),
        escrever_nao_violacao(Stream, EID, Motivos)
    ),
    format(Stream, '~n', []).

escrever_nao_violacao(Stream, EID, Motivos) :-
    sinalizacao:evento(EID, Veiculo, Seg, DataHora, TipoEvento),
    extrair_tempo(DataHora, Tempo),
    extrair_data(DataHora, Data),
    format(Stream, 'EVENTO ~w:~n', [EID]),
    format(Stream, '  Veículo: ~w~n', [Veiculo]),
    format(Stream, '  Segmento: ~w~n', [Seg]),
    (Data = none ->
        format(Stream, '  Horário: ~w~n', [Tempo])
    ;
        format(Stream, '  Data/Hora: ~w às ~w~n', [Data, Tempo]),
        formatar_dia_semana(Data, NomeDia),
        format(Stream, '  Dia da semana: ~w~n', [NomeDia])
    ),
    format(Stream, '  Tipo de evento: ~w~n', [TipoEvento]),
    format(Stream, '  NÃO É VIOLAÇÃO~n', []),
    format(Stream, '  Motivos: ~w~n~n', [Motivos]).

% ============================================
% ESCREVER_RESUMO/1
% ============================================
escrever_resumo(Stream) :-
    format(Stream, '=== RESUMO GERAL ===~n~n', []),
    
    % Total de eventos
    findall(1, sinalizacao:evento(_, _, _, _, _), Eventos),
    length(Eventos, TotalEventos),
    format(Stream, 'Total de eventos analisados: ~w~n', [TotalEventos]),
    
    % Total de violações
    findall(1, violacao(_, _, _), Violacoes),
    length(Violacoes, TotalViolacoes),
    format(Stream, 'Total de violações: ~w~n', [TotalViolacoes]),
    
    % Total de não violações
    findall(1, nao_violacao(_, _), NaoViolacoes),
    length(NaoViolacoes, TotalNaoViolacoes),
    format(Stream, 'Total de não violações: ~w~n', [TotalNaoViolacoes]),
    
    % Violações por tipo
    format(Stream, '~nViolações por tipo:~n', []),
    contar_violacoes_tipo(excesso_velocidade, QtdVel),
    format(Stream, '  - Excesso de velocidade: ~w~n', [QtdVel]),
    contar_violacoes_tipo(faixa_onibus_indevida, QtdFaixa),
    format(Stream, '  - Faixa de ônibus indevida: ~w~n', [QtdFaixa]),
    contar_violacoes_tipo(estacionamento_irregular, QtdEst),
    format(Stream, '  - Estacionamento irregular: ~w~n', [QtdEst]),
    contar_violacoes_tipo(avancar_sinal_vermelho, QtdSinal),
    format(Stream, '  - Avançar sinal vermelho: ~w~n', [QtdSinal]),
    
    % Exceções aplicadas
    format(Stream, '~nExceções aplicadas:~n', []),
    contar_excecoes_emergencia(QtdEmerg),
    format(Stream, '  - Emergência em atendimento: ~w~n', [QtdEmerg]),
    contar_excecoes_carga(QtdCarga),
    format(Stream, '  - Autorização carga/descarga: ~w~n', [QtdCarga]),
    
    format(Stream, '~n', []).

contar_violacoes_tipo(Tipo, Qtd) :-
    findall(1, violacao(_, Tipo, _), Lista),
    length(Lista, Qtd).

contar_excecoes_emergencia(Qtd) :-
    findall(1, 
        (sinalizacao:evento(_, V, _, _, _), 
         em_atendimento(V)),
        Lista),
    length(Lista, Qtd).

contar_excecoes_carga(Qtd) :-
    findall(1,
        (sinalizacao:evento(_, V, S, DataHora, estacionado),
         sinalizacao:extrair_tempo(DataHora, T),
         sinalizacao:autorizacao_carga_descarga(V, S, I, F),
         sinalizacao:em_janela(T, I, F)),
        Lista),
    length(Lista, Qtd).

% ============================================
% ESCREVER_RODAPE/1
% ============================================
escrever_rodape(Stream) :-
    format(Stream, '=== FIM DO RELATÓRIO ===~n', []).

% ============================================
% LIMPAR_BASE/0
% ============================================
limpar_base :-
    retractall(veiculos:categoria(_)),
    retractall(veiculos:herda(_, _)),
    retractall(veiculos:veiculo(_, _, _)),
    retractall(veiculos:estado(_, _)),
    retractall(sinalizacao:segmento(_)),
    retractall(sinalizacao:limite_basico(_, _)),
    retractall(sinalizacao:zona_escolar(_, _, _, _)),
    retractall(sinalizacao:faixa_onibus(_, _, _, _)),
    retractall(sinalizacao:proibido_estacionar(_, _, _)),
    retractall(sinalizacao:sinal_vermelho(_)),
    retractall(sinalizacao:margem_emergencia_velocidade(_)),
    retractall(sinalizacao:velocidade_cruzamento_segura(_)),
    retractall(sinalizacao:autorizacao_carga_descarga(_, _, _, _)),
    retractall(sinalizacao:evento(_, _, _, _, _)).

% ============================================
% EXECUTAR/0
% ============================================
executar :-
    limpar_base,
    carregar_entrada('entrada.txt'),
    gerar_saida('saida.txt'),
    write('Análise concluída. Resultado em saida.txt'), nl.

% ============================================
% REEXECUTAR/0
% ============================================
reexecutar :-
    executar.

% ============================================
% CONSULTAS INTERATIVAS
% ============================================

% Consulta violações de um evento específico
consultar_evento(EID) :-
    (violacoes_evento(EID, Lista), Lista \= [] ->
        format('Violações do evento ~w:~n', [EID]),
        forall(member((Tipo, Motivos), Lista),
            (rotulo(Tipo, Rotulo),
             format('  - ~w: ~w~n', [Rotulo, Motivos])))
    ;
        (nao_violacao(EID, Motivos) ->
            format('Evento ~w: NÃO É VIOLAÇÃO~n', [EID]),
            format('  Motivos: ~w~n', [Motivos])
        ;
            format('Evento ~w não encontrado ou sem análise.~n', [EID])
        )
    ).

% Lista todos os eventos
listar_eventos :-
    format('Eventos cadastrados:~n', []),
    forall(sinalizacao:evento(EID, V, S, T, Tipo),
        format('  ~w: ~w em ~w às ~w (~w)~n', [EID, V, S, T, Tipo])).

% Lista veículos de emergência em atendimento
listar_emergencias :-
    format('Veículos de emergência em atendimento:~n', []),
    forall(em_atendimento(V),
        format('  - ~w~n', [V])).

% ============================================
% INICIALIZAÇÃO AUTOMÁTICA
% ============================================
:- initialization(executar).
