# Sistema de Análise de Violações de Trânsito

Sistema especialista em Prolog para análise inteligente de eventos de trânsito, detecção de violações e aplicação de exceções para veículos de emergência.

## 📁 Estrutura do Projeto

```
traffic-system/
├── principal.pl          # Arquivo principal - carrega módulos e executa
├── veiculos.pl           # Categorias, herança e estados de veículos
├── sinalizacao.pl        # Segmentos, limites, zonas especiais e janelas horárias
├── deteccao.pl           # Regras de detecção de violações
├── excecoes.pl           # Exceções para veículos de emergência
├── explicabilidade.pl    # Geração de explicações e justificativas
├── dias_semana.pl        # EXTENSÃO: Diferenciação por dia da semana
├── entrada.txt           # Arquivo de entrada com fatos
├── saida.txt             # Arquivo de saída gerado
└── README.md             # Esta documentação
```

## 🚀 Como Executar

### Pré-requisitos

#### Linux (Ubuntu/Debian)
```bash
sudo apt install swi-prolog
```

#### Windows
1. Baixe o instalador em: https://www.swi-prolog.org/download/stable
2. Execute o instalador e siga as instruções
3. Marque a opção "Add swipl to PATH" durante a instalação
4. Reinicie o terminal após a instalação

#### macOS
```bash
brew install swi-prolog
```

### Verificar Instalação
```bash
swipl --version
```

### Execução

1. **Navegue até a pasta do projeto:**
```bash
cd violacoes-transito
```

2. **Execute o sistema:**
```bash
swipl principal.pl
```

O sistema irá:
- Carregar os dados de `entrada.txt`
- Analisar todos os eventos
- Detectar violações e aplicar exceções
- Gerar o relatório em `saida.txt`

### Execução Manual no Console Prolog

```prolog
?- [principal].        % Carrega o sistema
?- executar.           % Executa a análise
?- reexecutar.         % Limpa e reexecuta
```

## 📥 Formato do Arquivo de Entrada

O arquivo `entrada.txt` contém fatos Prolog representando:

### Categorias e Herança de Veículos
```prolog
categoria(veiculo).
categoria(privado).
herda(privado, veiculo).
```

### Veículos e Estados
```prolog
veiculo(v1, carro, privado).
veiculo(v4, ambulancia, emergencia).
estado(v4, sirene_ligada(sim)).
estado(v4, emergencia_declarada(sim)).
```

### Segmentos e Sinalizações
```prolog
segmento(s1).
limite_basico(s1, 60).
zona_escolar(s1, hora(7, 0), hora(19, 0), limite(40)).
faixa_onibus(s2, hora(17, 0), hora(20, 0), politica(permissao_taxi, nao)).
proibido_estacionar(s3, hora(8, 0), hora(18, 0)).
sinal_vermelho(s4).
```

### Parâmetros de Segurança
```prolog
margem_emergencia_velocidade(0.30).
velocidade_cruzamento_segura(40).
autorizacao_carga_descarga(v5, s3, hora(9, 0), hora(11, 0)).
```

### Eventos (com data para extensão Dias Úteis vs Fim de Semana)
```prolog
% Formato: evento(Id, Veiculo, Segmento, data_hora(data(Ano,Mes,Dia), t(Hora,Min)), TipoEvento)

% Eventos em dias úteis
evento(e1, v1, s1, data_hora(data(2025, 11, 24), t(8, 30)), velocidade(72)).   % Segunda
evento(e2, v2, s2, data_hora(data(2025, 11, 25), t(17, 30)), faixa_onibus).    % Terça

% Eventos em fim de semana (regras diferentes!)
evento(e7, v1, s1, data_hora(data(2025, 11, 29), t(8, 30)), velocidade(52)).   % Sábado
evento(e8, v2, s2, data_hora(data(2025, 11, 30), t(17, 30)), faixa_onibus).    % Domingo
```

## 🔍 Consultas Disponíveis

### Consultas Principais 

```prolog
% Verificar violação de um evento
?- violacao(e1, Tipo, Motivos).
% Tipo = excesso_velocidade,
% Motivos = [leitura_velocidade(72), limite(40), segmento(s1), horario(t(8,30)), data(data(2025, 11, 24))].

% Verificar não violação
?- nao_violacao(e3, Motivos).
% Motivos = [emergencia_em_atendimento].

% Calcular limite efetivo
?- limite_efetivo(s1, t(8, 30), Limite).
% Limite = 40.  % zona escolar ativa

?- limite_efetivo(s1, t(21, 0), Limite).
% Limite = 60.  % fora do horário escolar

% Listar violações de um evento
?- violacoes_evento(e1, Lista).
% Lista = [(excesso_velocidade, [...])].

% Gerar explicação textual
?- explicacao((excesso_velocidade, [leitura_velocidade(72), limite(40)]), Texto).
% Texto = 'Excesso de velocidade: [leitura_velocidade(72), limite(40)]'.
```

### Consultas de Apoio

```prolog
% Verificar janela horária
?- em_janela(t(8, 30), hora(7, 0), hora(19, 0)).
% true.

% Verificar faixa de ônibus ativa
?- faixa_onibus_ativa(s2, t(17, 30), Politica).
% Politica = politica(permissao_taxi, nao).

% Verificar veículo de emergência em atendimento
?- em_atendimento(v4).
% true.

% Verificar herança de categorias
?- herda_trans(privado, veiculo).
% true.
```

### Consultas Interativas

```prolog
?- consultar_evento(e1).   % Mostra detalhes de um evento
?- listar_eventos.         % Lista todos os eventos
?- listar_emergencias.     % Lista veículos de emergência em atendimento
```

## 📊 Tipos de Violações Detectadas

| Tipo | Descrição | Condição |
|------|-----------|----------|
| `excesso_velocidade` | Excesso de velocidade | velocidade > limite_efetivo |
| `faixa_onibus_indevida` | Uso indevido de faixa exclusiva | veículo não autorizado + faixa ativa |
| `estacionamento_irregular` | Estacionamento em local proibido | estacionado + proibição ativa |
| `avancar_sinal_vermelho` | Avançar sinal vermelho | cruzamento + sinal vermelho |

## ⚡ Exceções Implementadas

### Veículos de Emergência
- **Excesso de velocidade**: Podem exceder até 30% do limite (se em atendimento)
- **Faixa de ônibus**: Podem usar se em atendimento
- **Estacionamento**: Podem estacionar se em atendimento
- **Sinal vermelho**: Podem cruzar se velocidade ≤ 40 km/h (segura)

### Outras Exceções
- **Táxis**: Podem usar faixa de ônibus se política permite + taxímetro ligado
- **Carga/Descarga**: Veículos autorizados podem estacionar na janela autorizada
- **Transporte Público**: Pode usar faixa de ônibus

## ✨ Extensão: Dias Úteis vs. Fim de Semana

A extensão implementa diferenciação de regras por dia da semana, tornando o sistema mais realista:

### Funcionalidades
- **Zonas escolares**: Só ativas em dias úteis (não há aula no fim de semana)
- **Faixas de ônibus**: Só ativas em dias úteis (menor demanda no fim de semana)
- **Proibição de estacionamento**: Só em dias úteis (horário comercial)

### Exemplos Práticos da Extensão

```prolog
% e7: Carro a 52 km/h às 8:30 de SÁBADO no segmento s1 (zona escolar)
% Em dia útil: limite seria 40 km/h → VIOLAÇÃO
% No sábado: limite é 60 km/h (zona escolar inativa) → NÃO VIOLAÇÃO
?- nao_violacao(e7, Mot).
% Mot = [dentro_do_limite, fim_de_semana_zona_escolar_inativa].

% e8: Moto em faixa de ônibus às 17:30 de DOMINGO
% Em dia útil: faixa ativa → VIOLAÇÃO
% No domingo: faixa inativa → NÃO VIOLAÇÃO
?- nao_violacao(e8, Mot).
% Mot = [faixa_onibus_inativa, fim_de_semana_faixa_inativa].

% e9: Caminhonete estacionada às 10:00 de SÁBADO em local normalmente proibido
% Em dia útil: proibido → precisaria de autorização
% No sábado: estacionamento liberado → NÃO VIOLAÇÃO
?- nao_violacao(e9, Mot).
% Mot = [estacionamento_permitido, fim_de_semana_estacionamento_liberado, autorizacao_carga_descarga].
```

### Predicados da Extensão
```prolog
?- limite_efetivo_com_dia(s1, data(2025,11,24), t(8,30), L).  % Segunda: L = 40
?- limite_efetivo_com_dia(s1, data(2025,11,29), t(8,30), L).  % Sábado: L = 60

?- faixa_onibus_ativa_com_dia(s2, data(2025,11,25), t(17,30), P).  % Terça: true
?- faixa_onibus_ativa_com_dia(s2, data(2025,11,30), t(17,30), P).  % Domingo: false
```

## 📝 Exemplos de Execução e Resultados

### Violações Detectadas (Dias Úteis)

```prolog
% e1: Carro a 72 km/h em zona escolar às 8:30 de SEGUNDA-FEIRA
?- violacao(e1, Tipo, Mot).
% Tipo = excesso_velocidade,
% Mot = [leitura_velocidade(72), limite(40), segmento(s1), horario(t(8,30)), data(data(2025,11,24))].

% e2: Moto em faixa de ônibus às 17:30 de TERÇA-FEIRA
?- violacao(e2, Tipo, Mot).
% Tipo = faixa_onibus_indevida,
% Mot = [faixa_onibus_ativa(s2,t(17,30)), politica(...), veiculo(v2), data(...)].
```

### Não Violações (Exceções e Fim de Semana)

```prolog
% e3: Ambulância cruza sinal vermelho a 32 km/h (emergência em atendimento)
?- nao_violacao(e3, Mot).
% Mot = [emergencia_em_atendimento].

% e4: Caminhonete estacionada com autorização de carga/descarga
?- nao_violacao(e4, Mot).
% Mot = [autorizacao_carga_descarga].

% e7: Carro a 52 km/h às 8:30 de SÁBADO (zona escolar inativa no FDS)
?- nao_violacao(e7, Mot).
% Mot = [dentro_do_limite, fim_de_semana_zona_escolar_inativa].

% e8: Moto em faixa de ônibus às 17:30 de DOMINGO (faixa inativa no FDS)
?- nao_violacao(e8, Mot).
% Mot = [faixa_onibus_inativa, fim_de_semana_faixa_inativa].
```

## 🧩 Predicados Principais

| Predicado | Descrição |
|-----------|-----------|
| `veiculo/3` | Cadastro de veículos (id, tipo, categoria) |
| `evento/5` | Eventos capturados (id, veículo, segmento, data_hora, leitura) |
| `limite_efetivo/3` | Calcula limite de velocidade efetivo |
| `limite_efetivo_com_dia/4` | Limite efetivo considerando dia da semana |
| `em_janela/3` | Verifica se tempo está em janela horária |
| `violacao/3` | Detecta violação com motivos |
| `nao_violacao/2` | Identifica não violação com motivos |
| `em_atendimento/1` | Verifica se emergência está em atendimento |
| `explicacao/2` | Gera explicação textual |

## 🧠 Conceitos Aplicados

- **Hierarquia de Categorias**: Herança transitiva entre categorias de veículos
- **Regras com Exceções**: Padrão base + exceção usando negação como falha
- **Negação como Falha**: Uso de `\+` para ausência de restrições
- **Raciocínio Temporal**: Janelas de horário e limites variáveis
- **Composição de Condições**: Veículo + sinalização + horário
- **Explicabilidade**: Geração automática de motivos

## 👥 Autores

Trabalho desenvolvido para a disciplina de Paradigmas de Programação - SENAC
- Felipe Ramos
- Phelipe Pereira

## 📄 Licença

Projeto acadêmico - uso educacional
