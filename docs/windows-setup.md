# Setup do PC Windows 11 para validação

Legenda: 🤖 Agente (terminal) = comando que o agente (ou você) roda no PowerShell; 👤 Você = ação manual.
Itens **UNVERIFIED** vêm de documentação/memória e não foram executados no Windows.

## 1. Objetivo e pré-requisitos

Deixar o PC pronto para rodar os packs de validação (`docs/research/validation-pack-N.md`) com o agente
Claude Code. A instalação da extensão e o registro do servidor MCP NÃO fazem parte deste setup: são
feitos na Parte 1 do pack, via `scripts\windows\install-dev.ps1`.

| Item | Verificação | Esperado |
| --- | --- | --- |
| Claude Code | `claude --version` | versão impressa |
| Git | `git --version` | versão impressa |
| Node | `node --version` | versão impressa |
| uv | `uv --version` | versão impressa |
| SketchUp 2025 | 👤 abrir pelo menu Iniciar | abre sem erro |
| LayOut 2025 | 👤 abrir pelo menu Iniciar | abre sem erro |

Se `uv` faltar, o comando esperado (UNVERIFIED, V-022; confira em https://docs.astral.sh/uv/ antes):

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

## 2. Codex CLI

🤖 Agente (terminal):

```powershell
codex --version
```

Se não existir, instalar via npm (UNVERIFIED: o método não está confirmado em
`docs/research/mcp-sdk-choice.md`, que só cobre `codex mcp add`; confira a doc oficial da OpenAI):

```powershell
npm install -g @openai/codex
codex --version
```

👤 Você: rodar `codex` e fazer o login (sign in) na conta.

## 3. Pastas e clone

🤖 Agente (terminal):

```powershell
New-Item -ItemType Directory -Force C:\archmcp-exp\out
git clone https://github.com/LucasGitDev/architectural-mcp.git C:\archmcp-exp\repo
cd C:\archmcp-exp\repo
uv sync
uv run python -c "import architectural_mcp; print('ok')"
```

O repositório é privado: o `git clone` precisa das credenciais do dono. Opções:

- Git Credential Manager (abre o navegador no primeiro clone), ou
- `gh auth login` e depois `gh repo clone LucasGitDev/architectural-mcp C:\archmcp-exp\repo`, ou
- SSH: `git clone git@github.com:LucasGitDev/architectural-mcp.git C:\archmcp-exp\repo`.

👤 Você: se pedir autenticação, faça no navegador. O sanity check deve imprimir `ok`.

## 4. Execution policy

O Windows pode bloquear scripts locais. Rode sempre de forma escopada ao processo e NÃO mude a
política da máquina (UNVERIFIED, V-019):

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
```

Use clone via git (não zip), senão o Windows marca os scripts como vindos da internet.
Teste agora (somente leitura): o comando acima deve imprimir o relatório de status sem erro.

## 5. SketchUp 2025 e LayOut 2025

👤 Você:

1. Abra o SketchUp 2025 uma vez, confirme que a licença/trial está ativa e feche.
2. Abra o LayOut 2025 uma vez, confirme a licença/trial e feche.
3. Anote o idioma da interface do SketchUp (English ou Português). Os packs usam nomes de menu em
   inglês (ex.: Extensions > Extension Manager); se for Português, informe ao agente.

Os scripts recusam rodar com SketchUp/LayOut abertos; deixe-os fechados ao final.

## 6. Claude Code neste PC

🤖 Agente (terminal), sempre a partir da pasta do repositório (o registro MCP usa escopo local):

```powershell
cd C:\archmcp-exp\repo
claude
```

- O `CLAUDE.md` do repositório manda o agente rodar `backlog`. No Windows isso NÃO é necessário;
  o brief do agente no pack prevalece sobre essa instrução.
- NÃO registre o servidor MCP agora: a Parte 1 do pack faz isso via `install-dev.ps1`.

## 7. Checklist final

- ☐ `claude --version`, `git --version`, `node --version`, `uv --version` funcionam
- ☐ `codex --version` funciona e o login foi feito
- ☐ `C:\archmcp-exp\out` existe
- ☐ `C:\archmcp-exp\repo` clonado, `uv sync` concluído, sanity check imprime `ok`
- ☐ `status.ps1` roda com `-ExecutionPolicy Bypass` sem erro
- ☐ SketchUp 2025 e LayOut 2025 abrem, licença ativa, ambos fechados
- ☐ Idioma da interface do SketchUp anotado
- ☐ `claude` inicia a partir de `C:\archmcp-exp\repo`

Setup concluído → siga `docs/research/validation-pack-1.md`.

## 8. Atualizar para um pack novo

1. 👤 Feche SketchUp, LayOut e as sessões do Claude Code (um servidor Python em execução pode
   travar arquivos em `.venv`).
2. 🤖 Agente (terminal):

   ```powershell
   cd C:\archmcp-exp\repo
   git pull
   uv sync
   ```

3. A primeira parte do pack novo faz o reset e a reinstalação (`reset-dev.ps1` e `install-dev.ps1`).
