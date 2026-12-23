# Missão de Aula (`missao-aula`)

Widget interativo (`.wgt`) para a lousa digital **OpenBoard** que funciona como um painel flutuante (**HUD**) de foco durante as aulas.

## O que o projeto faz e por quê

O **Missão de Aula** foi criado para apoiar sessões de estudo em **blocos curtos (10 a 12 minutos)** — especialmente úteis para crianças com **TDAH** ou que se beneficiam de previsibilidade visual.

Em vez de deixar a aula solta, o painel divide o estudo em micro-vitórias (por exemplo, um bloco de Matemática e outro de Interpretação de Texto), usando:
- **Timer visual** com barra de progresso para tornar a passagem do tempo concreta.
- **Checklist interativo** de passos curtos para gerar sensação constante de avanço.
- **Apoio visual na lousa** (cores, destaque e etapas claras) para reduzir sobrecarga de memória de trabalho.

## Estrutura do repositório

```text
missao-aula/
├── docs/                   # Requisitos, roteiro de aula e integração com OpenBoard
├── scripts/                # Pipeline PowerShell de build, deploy, validação e geração de aulas
│   ├── Build-Widget.ps1    # Empacota src/ em dist/MissaoAula.wgt
│   ├── Deploy-OpenBoard.ps1# Copia o .wgt para a pasta de interatividades do OpenBoard
│   ├── Validate-Widget.ps1 # Valida manifesto e estrutura (em evolução)
│   └── New-Aula.ps1        # Gera src/data/aula-padrao.json a partir de templates/ (em evolução)
├── src/                    # Código-fonte empacotado no widget (.wgt)
│   ├── assets/             # Ícone e sons
│   ├── data/               # Configuração da aula atual (aula-padrao.json)
│   ├── config.xml          # Manifesto W3C Widget
│   └── index.html          # Interface e lógica do HUD
├── templates/              # Modelos JSON reutilizáveis por disciplina
├── tests/                  # Testes Pester de estrutura e manifesto
└── dist/                   # Saída compilada (.wgt — ignorada no Git)
