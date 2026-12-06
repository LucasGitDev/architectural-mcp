# Pacote de validação 1 (Windows 11, uma sessão)

> Exceção à regra de "somente inglês" do repositório: este runbook de operador está em pt-BR a
> pedido do dono do projeto. Comandos, caminhos, nomes de ferramentas, campos JSON, códigos de erro
> e textos impressos pelos scripts ficam em inglês, exatamente como aparecem.

## Resumo

**O que se testa.** O primeiro contato do projeto Architectural MCP com SketchUp 2025 e LayOut 2025
reais, no Windows 11. Nada disso pode ser verificado no devcontainer, então cada item "UNVERIFIED"
do projeto (lista em `docs/research/validation-pending.md`, V-001 a V-033) é conferido aqui, de uma vez:

1. Os scripts `scripts/windows/*.ps1` (instalar, status, resetar) funcionam e são repetíveis.
2. A extensão Ruby carrega no SketchUp, abre a ponte (bridge) local e a encerra direito.
3. Os experimentos TASK-8 (0 a 6) respondem se a ponte por timer + TCP e a automação do LayOut
   são viáveis (decisão da ADR 0003).
4. O servidor MCP em Python fala com a extensão e entrega as ferramentas de leitura do SketchUp
   para o Claude Code e para o Codex.
5. A máquina volta ao estado limpo no final.

**Por que.** Cada erro achado aqui evita retrabalho depois: o código é corrigido no devcontainer,
nunca no Windows. Você só executa, observa e cola os resultados.

**Duração estimada (UNVERIFIED):** Parte 0 10 min, A 25, B 60 a 90, C 25, D 60, E 25. Total cerca de 3,5 h.

**Fora do escopo:** ferramentas do LayOut no MCP (ainda não existem; pacote 2). V-013 e a forma
completa de V-028 ficam para o pacote 2.

## Como devolver os resultados

1. Antes de começar, copie este arquivo para fora do repositório e preencha a cópia:

   ```powershell
   Copy-Item C:\archmcp-exp\repo\docs\research\validation-pack-1.md C:\archmcp-exp\out\validation-pack-1-preenchido.md
   ```

   Não edite o arquivo dentro de `C:\archmcp-exp\repo`: qualquer alteração faz o `server_info` e o
   `status.ps1` marcarem `dirty` e invalida a comparação de versões.
2. Preencha cada bloco `COLE AQUI` (substitua o texto `COLE AQUI`) e marque `☐ passou` ou `☐ falhou`
   (troque o `☐` por `☒`). Preencha também os resultados dos experimentos da Parte B neste mesmo
   arquivo: o orquestrador transfere esses valores para `docs/research/task-8-runtime-results.md`.
3. Ao terminar (depois de E3), devolva ao orquestrador de uma destas formas:
   - cole o arquivo preenchido inteiro no chat; ou
   - faça commit só do arquivo preenchido em uma branch `validation/pack-1`
     (`git switch -c validation/pack-1`, copie o arquivo para `docs/research/validation-pack-1-results.md`,
     `git add`, `git commit`, `git push`; exige `git config user.name` e `user.email` já configurados).
4. Anexos (se um bloco ficar grande demais, anexe o texto bruto): PDF e `.layout` gerados pelo
   experimento 4 (`C:\archmcp-exp\out\archmcp_exp_04_mvp.pdf` e `.layout`), capturas de tela de
   diálogos inesperados (firewall, extensão não identificada, LayOut).
5. **Nunca cole o `token` do `bridge.json`.** Os comandos deste arquivo já omitem o token. Se algum
   texto colado contiver o token, troque o valor por `REDACTED`.

## Índice de passos (marque conforme avança)

- ☐ Parte 0: preparação e pré-requisitos
- Parte A, instalação limpa:
  ☐ A1 · ☐ A2 · ☐ A3 · ☐ A4 · ☐ A5 · ☐ A6
- Parte B, experimentos TASK-8:
  ☐ B0 · ☐ B1 · ☐ B2 · ☐ B3 · ☐ B4 · ☐ B5 · ☐ B6
- Parte C, ponte de ponta a ponta:
  ☐ C1 · ☐ C2 · ☐ C3 · ☐ C4 · ☐ C5 · ☐ C6 · ☐ C7
- Parte D1, ferramentas de leitura no Claude Code:
  ☐ D1.1 · ☐ D1.2 · ☐ D1.3 · ☐ D1.4 · ☐ D1.5 · ☐ D1.6 · ☐ D1.7 · ☐ D1.8 · ☐ D1.9
- Parte D2, as mesmas ferramentas no Codex:
  ☐ D2.1 · ☐ D2.2 · ☐ D2.3 · ☐ D2.4 · ☐ D2.5 · ☐ D2.6 · ☐ D2.7
- Parte D3: seleção com mais de 500 entidades
  ☐ D3
- Parte E, reset final:
  ☐ E1 · ☐ E2 · ☐ E3

## Convenções

- Comandos de shell rodam no Windows PowerShell 5.1 (`powershell`), a partir de `C:\archmcp-exp\repo`,
  salvo indicação contrária. Os scripts do projeto são chamados sempre como
  `powershell -ExecutionPolicy Bypass -File scripts\windows\<nome>.ps1 [opções]`.
- Linhas Ruby vão no Ruby Console do SketchUp: menu `Window > Ruby Console` (menu em inglês; se sua
  instalação estiver em português, procure o equivalente).
- Em caminhos de Ruby use barra normal (`C:/archmcp-exp/out`); em PowerShell, barra invertida.
- Nomes de menu do SketchUp aparecem como em uma interface em inglês (`File > Open`, `Extensions > ...`).
  Se sua instalação estiver em português, procure o equivalente.
- No PowerShell, `%APPDATA%` e `%LOCALAPPDATA%` escrevem-se `$env:APPDATA` e `$env:LOCALAPPDATA`.
- Pasta Plugins (UNVERIFIED, V-015): `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins`.
- Não corrija nada no Windows (ver "Se algo falhar"). Tudo marcado UNVERIFIED é uma suposição que o
  próprio pacote testa ou que não foi possível confirmar.
- Opções que existem: `install-dev.ps1 -RepoDir -PluginsDir -Rbz -RegisterClaude -RegisterCodex -Force`;
  `reset-dev.ps1 -KeepConfig -KeepVenv -ExperimentsOutDir -PluginsDir -RepoDir -Force`;
  `status.ps1 -RepoDir -PluginsDir`. Nunca use `-Force` neste pacote (invalida o teste).

## Glossário curto

- **Bridge (ponte):** pequeno servidor TCP que a extensão Ruby abre dentro do SketchUp, só em
  `127.0.0.1`. O servidor MCP em Python conversa com o SketchUp através dela.
- **`bridge.json`:** arquivo em `%LOCALAPPDATA%\ArchitecturalMCP\bridge.json` que a extensão escreve ao
  iniciar a ponte e apaga ao sair. Contém `protocol_version`, `port`, `token`, `pid`, `started_at`.
  O `token` é segredo: nunca cole.
- **Pasta Plugins:** pasta onde o SketchUp carrega extensões (`.rb`), em
  `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins`. O script de instalação copia a extensão para lá.
- **Cena (scene):** no SketchUp, uma "página" salva (câmera, tags visíveis, planos de corte). Aparece
  no painel Scenes e como abas no topo da janela. A API chama de `Page`.
- **Tag:** o que versões antigas do SketchUp chamavam de "layer" (camada). Pode ficar dentro de pastas de tags.
- **`persistent_id`:** número inteiro que identifica uma entidade e sobrevive a salvar e reabrir o modelo.
  É o que `sketchup_get_entity` recebe.
- **Commit (7 caracteres):** versão do código, de `git rev-parse --short=7`. Servidor Python, extensão
  instalada e este pacote precisam mostrar o mesmo commit.
- **UNVERIFIED = "não verificado":** suposição escrita a partir de documentação ou memória, nunca
  executada no Windows. Seu trabalho é confirmá-la ou refutá-la com o que você observa.
- **Orquestrador:** quem recebe este arquivo preenchido e decide as correções.

---

## Parte 0: Preparação (antes da sessão, 10 min)

**Objetivo:** garantir que a máquina tem tudo o que o pacote precisa e fixar a versão sob teste.

### Pré-requisitos

O pacote não instala nada por você. Se algo faltar, instale pela fonte oficial indicada, abra um
terminal novo (para o PATH atualizar) e confira de novo. Se não conseguir instalar, pare e avise o orquestrador.

| Item | Como conferir | Se faltar |
| --- | --- | --- |
| Windows 11 | `[System.Environment]::OSVersion.Version` (compilação 22000 ou maior) | Sem Windows 11 o pacote não vale. |
| SketchUp 2025 com licença ou teste ativo (inclui LayOut 2025) | Abra o SketchUp: `Help > About SketchUp` mostra 25.x. `Help > License` mostra licença ativa. A API do LayOut usada nos experimentos 3 a 5 exige LayOut (edição Pro/Studio ou período de teste). | https://www.sketchup.com/ |
| LayOut 2025 | Abra o LayOut pelo menu Iniciar. | Vem com o SketchUp 2025 (mesma página). |
| Git para Windows | `git --version` | https://git-scm.com/download/win |
| `uv` | `uv --version` | https://docs.astral.sh/uv/ (comando esperado, UNVERIFIED: `powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 \| iex"`; leia a página antes de executar) |
| Claude Code, com login feito | `claude --version`; depois `claude` abre sem pedir login | https://code.claude.com/docs (instalação e login) |
| Codex CLI, com login feito | `codex --version`; depois `codex` abre sem pedir login | Página oficial do Codex CLI da OpenAI (instalação e `codex login`; UNVERIFIED o comando exato de login) |
| Rede na primeira vez | `uv sync` (rodado por `install-dev.ps1`) baixa dependências (`mcp>=2,<3`) e, se faltar, um Python 3.11 ou maior | Conecte-se à internet; atrás de proxy, avise o orquestrador. |
| Windows PowerShell 5.1 | `$PSVersionTable.PSVersion` (já vem com o Windows) | Já incluído. PowerShell 7 (`pwsh`) é opcional, só para o passo A5. |
| Disco e tempo | cerca de 2 GB livres; 3,5 h sem interrupção | |

### Comandos

Clone para `C:\archmcp-exp\repo` para que os comandos deste arquivo funcionem sem mudança. Se o
repositório for privado, use as suas próprias credenciais (o Git for Windows abre o login do GitHub) ou
a forma SSH `git@github.com:LucasGitDev/architectural-mcp.git`.

```powershell
mkdir C:\archmcp-exp\out
git clone https://github.com/LucasGitDev/architectural-mcp.git C:\archmcp-exp\repo
cd C:\archmcp-exp\repo
git rev-parse --short HEAD
git log -1 --oneline
git status --short
git --version
uv --version
claude --version
codex --version
Get-ExecutionPolicy -List
Get-Process SketchUp, LayOut -ErrorAction SilentlyContinue
```

Se o clone já existir em `C:\archmcp-exp\repo`: `cd C:\archmcp-exp\repo; git pull` (se `git status --short`
mostrar algo, avise: o servidor vai marcar `dirty`). Feche o SketchUp, o LayOut e qualquer sessão do
Claude Code ou do Codex antes de seguir.

Resultado esperado: os cinco comandos de versão imprimem versões; `git status --short` não imprime
nada; `Get-Process` não imprime nada (nada aberto). Anote o commit: é o "commit sob teste" que
será comparado em C3, A5 e E1.

```text
Commit sob teste (git rev-parse --short HEAD):
COLE AQUI

git log -1 --oneline:
COLE AQUI

Versões (git, uv, claude, codex), Get-ExecutionPolicy -List, versão do Windows e do SketchUp (Help > About):
COLE AQUI
```
☐ passou ☐ falhou
Observações:

Cobre V-022 (`uv` presente) e dá contexto para V-019 (política de execução).

---

## Parte A: Instalação limpa (25 min)

**Objetivo geral:** validar os scripts `reset-dev.ps1`, `install-dev.ps1` e `status.ps1`, a carga da
extensão no SketchUp e a primeira abertura da ponte.

Faça o A1 com SketchUp e LayOut abertos; nos demais passos da Parte A eles ficam fechados, até o A6.

### A1. Nomes dos processos e recusa do script (V-016)

**Objetivo:** confirmar que os processos se chamam `SketchUp` e `LayOut` e que o reset se recusa a rodar com eles abertos.

1. Abra o SketchUp e o LayOut (qualquer estado, modelo vazio serve).
2. Rode:

   ```powershell
   Get-Process SketchUp, LayOut
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   ```
3. Se `Get-Process` acusar processo não encontrado, descubra os nomes reais e cole:
   `Get-Process | Where-Object { $_.ProcessName -match 'sketch|layout' }`.
4. Feche o SketchUp e o LayOut.

**Resultado esperado:** `Get-Process` lista os dois processos. O reset imprime o cabeçalho
(`reset-dev: removing Architectural MCP install artefacts` e `Resolved paths:`), depois para com o erro
`SketchUp or LayOut is running: SketchUp (pid N), LayOut (pid M). Close it and run the script again.`
e não remove nada (nenhuma linha `[REMOVE]`).

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

### A2. Reset, duas vezes (V-021, idempotência)

**Objetivo:** confirmar que o reset funciona em máquina limpa e que a segunda execução não muda nada.

1. Com SketchUp e LayOut fechados, rode duas vezes:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   ```

**Resultado esperado:** cada execução imprime as seções `--- SketchUp extension files ---`,
`--- Runtime and config ---`, `--- Client registrations (Claude Code, Codex) ---`,
`--- Repository artefacts ---` e `--- Summary ---`. Cada caminho aparece como `[REMOVE]` (existia)
ou `[SKIP  ] ... (absent)`. As linhas `removed from claude` ou `no registration removed (exit N)`
são normais. A segunda execução termina com `Removed 0 item(s); kept 0; N operation line(s) printed.`,
sem erro, e a linha final `Reset complete. Next: git pull or checkout the version under test, then run install-dev.ps1.`

```text
COLE AQUI (a saída da segunda execução basta; inclua a primeira se falhou)
```
☐ passou ☐ falhou
Observações:

### A3. `-KeepConfig` (V-021)

**Objetivo:** confirmar que o reset preserva `config.json` com `-KeepConfig` e o remove sem a opção.

1. Crie uma configuração inofensiva, rode o reset com `-KeepConfig` e confira que ela sobreviveu:

   ```powershell
   New-Item -ItemType Directory -Force "$env:APPDATA\ArchitecturalMCP" | Out-Null
   [System.IO.File]::WriteAllText("$env:APPDATA\ArchitecturalMCP\config.json", '{"bridge":{"port":0}}')
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1 -KeepConfig
   Test-Path "$env:APPDATA\ArchitecturalMCP\config.json"
   ```
2. Rode o reset sem a opção e confira de novo:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   Test-Path "$env:APPDATA\ArchitecturalMCP\config.json"
   ```

**Resultado esperado:** no passo 1, uma linha `[KEEP  ] ...\ArchitecturalMCP`, a frase
`Your config was kept: ...\config.json` e `Test-Path` imprime `True`. No passo 2, `Test-Path` imprime `False`.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

### A4. Instalar com os dois registros, duas vezes (V-015, V-017, V-018, V-019, V-021)

**Objetivo:** instalar a extensão e o servidor Python e registrar o servidor no Claude Code e no Codex; a segunda execução deve terminar no mesmo estado.

1. Rode duas vezes (exige rede na primeira):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude -RegisterCodex
   powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude -RegisterCodex
   ```
2. Se a pasta Plugins impressa em `Plugins :` for diferente de
   `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins`, anote o caminho real (V-015).

**Resultado esperado:** cabeçalho `install-dev: Architectural MCP development install` com `Resolved paths:`;
`[RUN   ] uv sync (in ...)` sem erro; linhas `[REMOVE]` ou `[SKIP  ]` da instalação anterior; `[CREATE]`,
`[COPY  ]` para o loader `architectural_mcp.rb` e a pasta `architectural_mcp\`; `[WRITE ]` de `build_info.json`;
`[RUN   ] claude mcp remove architectural-mcp ...` e `[RUN   ] claude mcp add --transport stdio architectural-mcp -- uv run --directory C:\archmcp-exp\repo architectural-mcp`,
seguido de `registered with Claude Code in local scope for ...`; o mesmo para o Codex
(`codex mcp add architectural-mcp -- uv run ...` e `registered with Codex.`). Se `codex mcp remove`
não existir, o script avisa (`codex mcp remove did not succeed ...`) e continua. Termina com
`Done. Extension version X, commit <7 caracteres>.` sem `(dirty)`. A segunda execução termina igual
(agora com `[REMOVE]` onde a primeira tinha `[SKIP  ]`).

```text
COLE AQUI (saída da segunda execução; inclua a primeira se falhou)
```
☐ passou ☐ falhou
Observações:

### A5. Status

**Objetivo:** confirmar que o estado instalado é o esperado e que o commit instalado é o commit sob teste.

1. Rode:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
   ```
2. Opcional (V-021, só se `pwsh` existir): rode o mesmo com
   `pwsh -ExecutionPolicy Bypass -File scripts\windows\status.ps1` e anote diferenças.

**Resultado esperado:** `Not running.` em SketchUp e LayOut; `Loader ...: present` e `Folder ...: present`;
`build_info.json: version X, commit <igual ao commit sob teste>, dirty False, built_at ...`;
`bridge.json: absent (...); the bridge is not running`; `config.json absent (...); defaults apply, eval_ruby is disabled`;
`Checkout commit <igual> , extension source version X`; `.venv: present`; `uv: uv <versão>`;
`Claude Code: registered (for the repository folder)`; `Codex: registered`.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

### A6. Primeira abertura do SketchUp (V-004, V-007, V-009, V-015)

**Objetivo:** confirmar que o SketchUp carrega a extensão, mostra o menu, abre a ponte e escreve o `bridge.json`.

1. Abra o SketchUp (modelo novo vazio serve). Abra também `Window > Ruby Console` antes de qualquer outra coisa.
2. Observe e anote:
   - Se aparece o aviso do Firewall do Windows Defender (copie o texto e a resposta dada; nenhum é esperado).
   - Se aparece um diálogo de extensão não identificada/não assinada do SketchUp (UNVERIFIED, mas
     plausível com a política padrão de carga). Se aparecer, copie o texto e escolha carregar a extensão.
     Se a extensão ficar bloqueada, o SketchUp tem a política "Identified Extensions Only" em
     `Extensions > Extension Manager` (engrenagem de configurações): anote, marque falhou e, só para seguir,
     mude para "Approve Unidentified Extensions" (preferência do SketchUp, não do repositório; desfaça no fim).
   - O menu `Extensions > Architectural MCP` com `Start bridge`, `Stop bridge` e `Bridge status`.
3. Confira no Ruby Console a linha `Architectural MCP [info] bridge listening on 127.0.0.1:<port>`.
4. Clique em `Extensions > Architectural MCP > Bridge status`.
5. No PowerShell, mostre o `bridge.json` sem o token:

   ```powershell
   Get-Content "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json" -Raw | ConvertFrom-Json | Select-Object protocol_version, port, pid, started_at
   ```
6. Deixe o SketchUp aberto para a Parte B.

**Resultado esperado:** menu presente; sem prompt de firewall; linha `bridge listening` com porta
dinâmica; `Bridge status` imprime
`Architectural MCP [info] version X, commit <igual ao commit sob teste>, bridge running on 127.0.0.1:<port>`;
`bridge.json` existe com `protocol_version`, `port`, `pid` e `started_at`.

```text
COLE AQUI (linhas do console; firewall sim/não; diálogo de extensão sim/não e texto; menu sim/não; saída do passo 5)
```
☐ passou ☐ falhou
Observações:

---

## Parte B: Experimentos TASK-8 (60 a 90 min)

**Objetivo geral:** responder, no SketchUp e no LayOut reais, as perguntas que decidem a ADR 0003: a
ponte timer + TCP é viável? A API do LayOut funciona a partir do console do SketchUp? Uma operação é
um único desfazer?

Tudo roda no Ruby Console do SketchUp (`Window > Ruby Console`). Cada experimento imprime linhas
`RESULT ...` (achados) e `ERROR ...` (falhas). **Cole o console inteiro** no bloco de cada experimento.
Os resultados ficam neste arquivo; o orquestrador os transfere para as linhas indicadas em
`docs/research/task-8-runtime-results.md` (coluna "Observed result"; o campo "Status" fica com ele).

Segurança: os scripts só escrevem arquivos novos chamados `archmcp_exp_*` em `C:/archmcp-exp/out`
e se recusam a sobrescrever. A única sobrescrita é a do 3c, que regrava o arquivo criado pelo 3a.
Os experimentos 5 e 6 mexem no modelo aberto: siga as instruções de cópia.

Ordem obrigatória e restrições:

| Ordem | Experimento | Script | Linhas de resultado | Cobre |
| --- | --- | --- | --- | --- |
| B0 | 0 modelo de teste (fixture) | `experiments/fixture/generate_fixture.rb` | 0 | V-001 |
| B1 | 1 ambiente | `experiments/sketchup/01_environment.rb` | 1a, 1b | V-001, V-011 |
| B2 | 2 ponte TCP por timer | `experiments/sketchup/02_bridge_timer_tcp.rb` | 2a a 2e | V-001, V-005 (2d), V-004 (2e) |
| B3 | 3 ciclo de vida do documento LayOut | `experiments/layout/03_document_lifecycle.rb` | 3a, 3b, 3c | V-001, V-011, V-014 |
| B4 | 4 pipeline MVP (modelo, layout, PDF) | `experiments/layout/04_mvp_pipeline.rb` | 4a, 4b, 4c | V-001, V-011, V-012 |
| B5 | 5 atualização de referência (substitui o modelo aberto; salve antes) | `experiments/layout/05_model_reference_update.rb` | 5 | V-001 |
| B6 | 6 desfazer (só na cópia `archmcp_exp_06_undo_copy.skp`) | `experiments/sketchup/06_undo_operation.rb` | 6 | V-001 |

- B0 vem primeiro. B4 e B5 precisam do fixture; B5 precisa do `.layout` do B4. B6 precisa de uma
  cópia do fixture feita no Explorer.
- Antes do B2: `Extensions > Architectural MCP > Stop bridge`. É só precaução (UNVERIFIED que algo
  conflite): a ponte da extensão usa porta dinâmica (config `bridge.port` 0) e o experimento 2 usa a
  porta fixa 47831 e não mexe no `bridge.json`; parar a ponte mantém os timers separados e deixa o B2
  medir a responsividade sozinho. Depois do passo 6 do B2, rode `Start bridge` de novo (ou reinicie o SketchUp).
- O 2e e a checagem de firewall do A6 respondem à mesma pergunta (V-004); registre os dois.
- O LayOut deve estar fechado para B3 (3a e 3b), B4 e B5. O passo 3c abre o LayOut; feche-o depois.
- Não rode um experimento duas vezes: os scripts recusam arquivos existentes. Se precisar repetir,
  diga ao orquestrador (apagar os `archmcp_exp_*` exige `reset-dev.ps1 -ExperimentsOutDir`).

### B0. Experimento 0: modelo de teste (fixture) (V-001)

**Objetivo:** gerar um modelo reprodutível (quatro paredes, porta, janela, cenas Plan, Elevation e
Section) e salvá-lo como `.skp` novo.

**Pré-condições:** SketchUp aberto com modelo vazio e não salvo; `C:/archmcp-exp/out/archmcp_exp_fixture.skp` não existe.

1. `File > New`. Depois `Edit > Select All` e `Edit > Delete` para apagar a figura de escala do modelo (o script recusa modelo não vazio).
2. Confirme que a barra de título não mostra nome de arquivo e que não há nenhuma figura no modelo.
3. No Ruby Console, rode:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/fixture/generate_fixture.rb'
   ArchMcpExperiments::Fixture.run('C:/archmcp-exp/out')
   ```
4. Confira o console e o modelo.

**Resultado esperado:** linhas `RESULT geometry_groups=6`, `RESULT scene=Plan perspective=false`,
`RESULT scene=Elevation perspective=false`, `RESULT scene=Section perspective=false section_plane=x_3.5m`,
`RESULT fixture_path=C:/archmcp-exp/out/archmcp_exp_fixture.skp` e `RESULT fixture_saved=true`; nenhuma linha `ERROR`.
O modelo mostra quatro paredes, uma porta no lado sul e uma janela no norte; o painel Scenes lista Plan,
Elevation e Section; a barra de título agora mostra `archmcp_exp_fixture.skp`. Se o modelo não estava
vazio, o script falha antes de mudar qualquer coisa: refaça com `File > New`.

```text
COLE AQUI (console completo)
```
Linha de resultado 0 (uma frase para o orquestrador: fixture gerado e salvo, sim ou não):
COLE AQUI

☐ passou ☐ falhou
Observações:

### B1. Experimento 1: ambiente (V-001, V-011)

**Objetivo:** registrar versões e plataforma do SketchUp e do Ruby, e se a API do LayOut existe no console do SketchUp.

**Pré-condições:** SketchUp 2025 aberto, qualquer modelo; o script só lê.

1. No Ruby Console, rode:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/sketchup/01_environment.rb'
   ArchMcpExperiments::Environment.run
   ```
2. Copie as linhas `RESULT`.

**Resultado esperado:** oito linhas, nesta ordem: `RESULT sketchup_version=...` (esperado 25.x),
`sketchup_version_number=...`, `layout_defined=...`, `layout_document_defined=...`, `send_to_layout_defined=...`,
`ruby_version=...` (esperado 3.2.x), `ruby_platform=...`, `main_thread=true`. Sem `ERROR`.
`layout_defined=true` significa que o módulo `Layout` existe neste processo; `false` significa que a API
do LayOut não está disponível no console do SketchUp (então B3 a B5 provavelmente falharão com `NameError`:
rode-os mesmo assim e cole os erros).

```text
COLE AQUI (console completo)
```
Linhas de resultado: 1a (versões do SketchUp e do Ruby) e 1b (`Layout` disponível sim/não):
COLE AQUI

☐ passou ☐ falhou
Observações:

### B2. Experimento 2: ponte TCP lida por timer (V-001, V-004, V-005)

**Objetivo:** validar o desenho da ponte: um servidor TCP em loopback lido por `UI.start_timer`
(0,1 s) sem nunca esperar I/O, com conexão persistente, cliente ocioso sem travar o SketchUp, e diálogo
modal aberto de dentro do timer (necessário para a confirmação do `eval_ruby`).

**Pré-condições:** SketchUp aberto (qualquer modelo); `Stop bridge` já executado; porta 47831 livre
(`Get-NetTCPConnection -LocalPort 47831 -ErrorAction SilentlyContinue` não imprime nada); uma segunda janela
do PowerShell aberta na mesma máquina.

1. No Ruby Console, rode:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/sketchup/02_bridge_timer_tcp.rb'
   ArchMcpExperiments::BridgeTimerTcp.start
   ```

   Esperado: `RESULT bridge_port=47831 bridge_started=true` e, no primeiro tick, `RESULT main_thread_in_timer=true` (ou `false`: anote).
2. **2a/2b, conexão persistente.** Na segunda janela do PowerShell, rode as linhas uma a uma. Cada `ReadLine()` imprime uma resposta JSON com o mesmo `id`:

   ```powershell
   $c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831)
   $s = $c.GetStream(); $w = New-Object System.IO.StreamWriter($s); $w.AutoFlush = $true
   $r = New-Object System.IO.StreamReader($s)
   $w.WriteLine('{"id":1,"method":"echo","params":{"x":1}}'); $r.ReadLine()
   $w.WriteLine('{"id":"two","method":"echo","params":{}}'); $r.ReadLine()
   $w.WriteLine('not json'); $r.ReadLine()
   ```

   Esperado, na ordem: `{"id":1,"result":{"echo":{"x":1}},"main_thread":true}`, depois a resposta
   com `"id":"two"` e `{"echo":{}}`, depois `{"id":null,"error":{"code":"parse_error","message":"..."}}`. No console do SketchUp: `RESULT client_connected=true`.
3. **2d, modal dentro do timer.** Na mesma sessão do PowerShell:

   ```powershell
   $w.WriteLine('{"id":3,"method":"modal","params":{}}'); $r.ReadLine()
   ```

   Um diálogo Sim/Não aparece no SketchUp com o texto `ArchMCP experiment 2d: allow this test call?`
   (se não aparecer, procure atrás de outras janelas). Espere cerca de 5 s e responda **Yes**. A resposta deve ser
   `{"id":3,"result":{"modal_answer":"yes"},"main_thread":true}`. Conte quantos diálogos aparecem (esperado: exatamente um)
   e anote se linhas `RESULT reentrant_tick=true` surgem no console enquanto o diálogo está aberto. Depois rode `$c.Close()`
   (o console mostra `RESULT client_disconnected reason=eof`).
4. **2c, cliente ocioso.** No PowerShell:

   ```powershell
   $c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831); Start-Sleep 30; $c.Close()
   ```

   Durante os 30 s, orbite o modelo e abra menus no SketchUp. Anote qualquer travada ou engasgo.
5. No Ruby Console: `ArchMcpExperiments::BridgeTimerTcp.stop`. Esperado: `RESULT bridge_stopped=true`.
6. Repita a primeira linha `$c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831)`. Ela deve falhar com erro
   de conexão recusada, o que mostra que a porta foi liberada.
7. Rode `Extensions > Architectural MCP > Start bridge` (ou reinicie o SketchUp) para religar a ponte da extensão.

**O que observar (2e):** apareceu prompt do Firewall do Windows no passo 1 ou 2? Se sim, copie o texto, a
resposta dada e se as requisições continuaram funcionando.

**Resultado esperado:** respostas em cerca de 0,1 a 0,3 s; SketchUp responsivo nos passos 2 a 4; um único
diálogo; nenhum `ERROR`; sem prompt de firewall (não esperado).

```text
COLE AQUI (console do SketchUp completo + as respostas JSON do PowerShell + erro do passo 6)
```
Linhas de resultado: 2a (thread do callback: `main_thread_in_timer`), 2b (respostas com ids texto e inteiro),
2c (SketchUp responsivo com cliente ocioso, sim/não), 2d (modal: quantos diálogos, `reentrant_tick`, resposta),
2e (firewall: sim/não, texto):
COLE AQUI

☐ passou ☐ falhou
Observações:

### B3. Experimento 3: ciclo de vida do documento LayOut (V-001, V-011, V-014)

**Objetivo:** verificar criar, salvar, abrir e regravar `.layout` com o LayOut fechado (3a, 3b) e abrir e
salvar enquanto o arquivo está aberto no aplicativo LayOut (3c).

**Pré-condições:** LayOut **fechado** para 3a e 3b; `C:/archmcp-exp/out/` existe; modelo opcional de
template (`.layout` com carimbo) só se você tiver um; para o 3c, `archmcp_exp_03a_new.layout` existe.

**3a e 3b**

1. Feche o LayOut.
2. No Ruby Console, rode:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/layout/03_document_lifecycle.rb'
   ArchMcpExperiments::DocumentLifecycle.run('C:/archmcp-exp/out')
   ```

   Para usar um template, passe-o como segundo argumento:
   `ArchMcpExperiments::DocumentLifecycle.run('C:/archmcp-exp/out', 'C:/archmcp-exp/template.layout')`
   (só se você tiver o template; o padrão é sem template).
3. Confira que `archmcp_exp_03a_new.layout` e `archmcp_exp_03b_resaved.layout` existem em `C:\archmcp-exp\out`.

**3c**

4. Dê um duplo clique em `C:\archmcp-exp\out\archmcp_exp_03a_new.layout` para abri-lo no LayOut. Deixe o LayOut aberto e não edite o documento.
5. No Ruby Console, rode:

   ```ruby
   ArchMcpExperiments::DocumentLifecycle.run_while_open('C:/archmcp-exp/out')
   ```
6. Copie cada linha `ERROR` exatamente. Anote qualquer diálogo do LayOut (por exemplo, arquivo em uso ou
   conflito de gravação) e o texto dele. Compare a janela do LayOut com o resultado da chamada.
7. Feche o LayOut. Anote se `archmcp_exp_03c_new_path.layout` foi criado.

**Resultado esperado (3a, 3b):** `RESULT 3a_pages=2` (UNVERIFIED: o documento novo já tem uma página e o script
acrescenta outra; anote o valor real), `RESULT saved_path=C:/archmcp-exp/out/archmcp_exp_03a_new.layout`,
`RESULT step=3a_create_and_save status=ok`, `RESULT 3b_opened_pages=... opened_path=...`,
`RESULT saved_path=C:/archmcp-exp/out/archmcp_exp_03b_resaved.layout`, `RESULT step=3b_open_and_resave status=ok`.
**3c:** o resultado é aberto (UNVERIFIED): a documentação diz que `save` levanta erro se o arquivo está aberto
no LayOut. Registre, para cada passo `3c_open_while_open`, `3c_save_same_path` e `3c_save_new_path`, se saiu
`RESULT step=... status=ok` ou `ERROR step=... class=... message=...`, e se o arquivo ficou corrompido ou o LayOut reclamou.

```text
COLE AQUI (console completo de 3a/3b e depois de 3c, separados por uma linha em branco; diálogos do LayOut)
```
Linhas de resultado: 3a (criar e salvar com LayOut fechado), 3b (abrir e salvar em novo caminho),
3c (abrir, salvar no mesmo caminho e salvar em novo caminho com o arquivo aberto no LayOut):
COLE AQUI

☐ passou ☐ falhou
Observações:

### B4. Experimento 4: pipeline MVP, modelo para layout para PDF (V-001, V-011, V-012)

**Objetivo:** a partir do fixture, montar um `.layout` novo com um viewport do SketchUp por cena
(cena atual, ortográfica, escala), um título, salvar e exportar PDF.

**Pré-condições:** B0 concluído (`archmcp_exp_fixture.skp` existe); LayOut **fechado**; `archmcp_exp_04_mvp.layout` e
`archmcp_exp_04_mvp.pdf` não existem.

1. No Ruby Console, rode:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/layout/04_mvp_pipeline.rb'
   ArchMcpExperiments::MvpPipeline.run('C:/archmcp-exp/out', 'C:/archmcp-exp/out/archmcp_exp_fixture.skp')
   ```
2. Confira o console (ver resultado esperado).
3. Abra `C:\archmcp-exp\out\archmcp_exp_04_mvp.pdf` em um leitor de PDF. Anote o número de páginas, o conteúdo
   de cada viewport e o título.
4. Opcional: abra `archmcp_exp_04_mvp.layout` no LayOut e compare os viewports com o PDF. Em
   `File > Document Setup > Paper`, leia o tamanho do papel. Selecione um viewport e leia a escala no painel
   SketchUp Model. Feche o LayOut depois.

**Resultado esperado:** `RESULT paper_width=... paper_height=... units_per_docs=inches` (compare com o papel real
no LayOut: confirma que as unidades são polegadas); `RESULT scene_count=4 scenes=...` (a cena padrão do LayOut
"Last saved SketchUp View" mais Plan, Elevation e Section); para cada cena do modelo, duas linhas
`RESULT viewport scene=<nome> perspective=false` e
`RESULT viewport scene=<nome> index=<n> scale=... camera_modified=false`; `RESULT title=added`;
`RESULT step=04_save_layout status=ok seconds=...`; `RESULT step=04_export_pdf status=ok seconds=...`;
`RESULT pdf_exists=true`. O PDF tem 3 páginas (uma por cena; Plan visto de cima, Elevation e Section ortográficas) com o título.
A escala `0.01` supostamente significa 1:100 (NÃO VERIFICADO): anote o que o LayOut mostra no painel SketchUp Model.
Anote se o SketchUp ficou sem resposta durante `04_save_layout` e `04_export_pdf` e os `seconds=` (definem o
prazo de exportação da ponte).

```text
COLE AQUI (console completo)
```
Número de páginas do PDF, escala vista no LayOut, tamanho do papel (Document Setup), título presente sim/não:
COLE AQUI

Linhas de resultado: 4a (pipeline completo com LayOut fechado), 4b (unidades em polegadas; `0.01` = 1:100),
4c (tempos de `04_save_layout` e `04_export_pdf`):
COLE AQUI

☐ passou ☐ falhou
Observações:

### B5. Experimento 5: referência do SketchUp depois de mudar o `.skp` (V-001)

**Objetivo:** verificar `render_needed?` e `render` dos viewports `Layout::SketchUpModel` antes e depois de
o `.skp` mudar, e como um layout novo reage a uma cópia alterada.

**Pré-condições:** B0 e B4 concluídos; LayOut **fechado**; nenhum arquivo `archmcp_exp_05_*` existe. **Salve qualquer
trabalho aberto antes:** o script chama `Sketchup.open_file` em uma cópia, e no Windows isso substitui o modelo atual
na janela. Se o SketchUp perguntar se salva o modelo atual, responda "No" (não salvar) e anote o prompt.

1. No Ruby Console, rode:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/layout/05_model_reference_update.rb'
   ArchMcpExperiments::ModelReferenceUpdate.run(
     'C:/archmcp-exp/out',
     'C:/archmcp-exp/out/archmcp_exp_04_mvp.layout',
     'C:/archmcp-exp/out/archmcp_exp_fixture.skp'
   )
   ```
2. Olhe a cópia aberta: ela tem um grupo quadrado novo, 2 m a oeste da origem.
3. Copie as linhas `RESULT` e `ERROR`.
4. Abra `C:\archmcp-exp\out\archmcp_exp_05_ref_changed.layout` no LayOut e confira se o novo viewport mostra o
   quadrado acrescentado depois de renderizar. Feche o LayOut.
5. Reabra o fixture (`File > Open` em `C:\archmcp-exp\out\archmcp_exp_fixture.skp`) se precisar dele depois.

**Resultado esperado:** linhas `RESULT before_change_viewport=0 render_needed=...` (uma por viewport) e as de `RESULT step=05_render_... status=ok`;
`RESULT changed_copy=C:/archmcp-exp/out/archmcp_exp_05_fixture_changed.skp`;
`RESULT ref_layout=C:/archmcp-exp/out/archmcp_exp_05_ref_changed.layout`; `RESULT after_change_viewport=<n> render_needed=...`
para cada viewport, inclusive o que referencia a cópia alterada. O resultado é aberto (UNVERIFIED): registre os
valores de `render_needed` e se o viewport da cópia mostra o quadrado. Copie todo `ERROR` literalmente.

```text
COLE AQUI (console completo)
```
Linha de resultado 5 (`render_needed` antes e depois, o novo viewport mostra o quadrado sim/não, prompt do SketchUp ao abrir a cópia):
COLE AQUI

☐ passou ☐ falhou
Observações:

### B6. Experimento 6: uma operação é um desfazer (V-001)

**Objetivo:** confirmar que a edição feita entre `start_operation` e `commit_operation` é desfeita por exatamente um Ctrl+Z.

**Pré-condições:** SketchUp aberto sobre uma **cópia** do fixture, nunca sobre um modelo seu.

1. No Windows Explorer, copie `C:\archmcp-exp\out\archmcp_exp_fixture.skp` para `C:\archmcp-exp\out\archmcp_exp_06_undo_copy.skp`.
   No SketchUp, `File > Open` nessa cópia.
2. No Ruby Console, rode:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/sketchup/06_undo_operation.rb'
   ArchMcpExperiments::UndoOperation.run
   ```
3. Confira as linhas do console e o cubo de 1 m na origem.
4. Abra o menu `Edit` e anote o texto do item de desfazer (esperado `Undo ArchMCP Exp Undo Probe`).
5. Pressione **Ctrl+Z uma vez**.
6. Observe: o cubo sumiu? Mais alguma coisa mudou (cenas, câmera, outra geometria)?
7. Não salve o modelo.

**Resultado esperado:** `RESULT entities_before=7`, `RESULT entities_after=8`, `RESULT marker_added=true`,
`RESULT next_step=press Ctrl+Z once and check the marker disappears` (7 = 6 grupos + plano de corte; UNVERIFIED). Um único Ctrl+Z
remove exatamente o cubo e nada mais.

```text
COLE AQUI (console completo)
```
Texto do menu Edit antes do desfazer; cubo removido por um Ctrl+Z (sim/não); outra mudança (sim/não):
COLE AQUI

☐ passou ☐ falhou
Observações:

### Fechamento da Parte B

Confira que cada experimento tem seu bloco preenchido (ou o motivo de não ter rodado). Rode
`Extensions > Architectural MCP > Start bridge` se ainda não religou a ponte.

```text
COLE AQUI (o que não coube nos blocos acima, por exemplo texto do firewall; ou "tudo nos blocos")
```
☐ passou ☐ falhou
Observações:

---

## Parte C: Ponte de ponta a ponta (25 min)

**Objetivo geral:** confirmar que o servidor MCP em Python encontra o SketchUp pelo `bridge.json`, conversa com a
extensão, compara versões e se recupera de saída normal, morte do SketchUp e build ausente.

### Como usar o Claude Code (vale para as Partes C e D1)

1. Abra um PowerShell novo e rode: `cd C:\archmcp-exp\repo` e depois `claude`. O registro foi feito em escopo local
   para essa pasta, então **precisa** começar dali. Se for a primeira vez nessa pasta, o Claude Code pergunta se você
   confia na pasta: aceite.
2. Confirme que o servidor está conectado: dentro do Claude Code digite `/mcp`; a lista deve mostrar `architectural-mcp`
   conectado (exatamente como a tela aparece é UNVERIFIED). Fora do Claude Code, `claude mcp list` também mostra o
   estado (UNVERIFIED).
   Se aparecer como falhou ou ausente: anote o texto, marque o passo como falhou e use "Se algo falhar".
3. As ferramentas aparecem como `mcp__architectural-mcp__<nome>` (por exemplo `mcp__architectural-mcp__server_info`).
4. Quando o Claude Code pedir permissão para chamar uma ferramenta do `architectural-mcp`, **aprove** (todas são de somente
   leitura). Se ele pedir para executar outros comandos (por exemplo `backlog`, `git` ou editar arquivos, porque o
   `CLAUDE.md` do repositório descreve um fluxo de tarefas), **recuse**: este teste não deve alterar o repositório.
5. Se o Claude Code ficar "ocupado" com outro trabalho, `Esc` interrompe e você repete o prompt.

Modelo de prompt para as chamadas (use o texto literal dado em cada passo):
`Use a ferramenta NOME do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`

### C1. Abrir o fixture

**Objetivo:** partir de um SketchUp recém-iniciado com o fixture aberto e a ponte rodando.

1. Feche o SketchUp (`File > Exit`) e abra de novo.
2. `File > Open` em `C:\archmcp-exp\out\archmcp_exp_fixture.skp`.
3. Confira no Ruby Console a linha `bridge listening` e, em `Extensions > Architectural MCP > Bridge status`, o commit.
4. Inicie o Claude Code como descrito acima e confirme `/mcp`.

**Resultado esperado:** linha `Architectural MCP [info] bridge listening on 127.0.0.1:<port>`; `Bridge status` com
`commit <igual ao commit sob teste>`; `/mcp` mostra `architectural-mcp` conectado.

```text
COLE AQUI (linha do console, Bridge status, o que `/mcp` mostrou)
```
☐ passou ☐ falhou
Observações:

### C2. Permissões do `bridge.json` (V-006)

**Objetivo:** ver quem pode ler o arquivo que contém o token.

1. Rode (sem mostrar o token):

   ```powershell
   Get-Content "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json" -Raw | ConvertFrom-Json | Select-Object protocol_version, port, pid, started_at
   icacls "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"
   ```

**Resultado esperado:** campos `protocol_version`, `port`, `pid`, `started_at` preenchidos; a ACL lista só o seu
usuário, SYSTEM e Administrators (ACL padrão herdada; é UNVERIFIED que isso seja aceitável: apenas registre).

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

### C3. Commits iguais (V-002, V-020)

**Objetivo:** confirmar que servidor Python, extensão e checkout estão na mesma versão.

1. No Claude Code, use o prompt (literal):
   `Use a ferramenta server_info do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
2. Depois o prompt (literal), que abre a conexão com a ponte:
   `Use a ferramenta sketchup_get_model_info do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
3. No Ruby Console do SketchUp, procure `Architectural MCP [info] client connected`.
4. Compare o `commit` do `server_info` com o commit do `Bridge status` e com o commit sob teste. Os três devem ser iguais e `dirty` deve ser `false`.
5. Procure um `WARNING` de versão ou commit no log MCP do cliente (formato `extension/server mismatch: ...`). O local do log é UNVERIFIED:
   uma tentativa é iniciar o Claude Code com `claude --debug` e ler o arquivo de log que ele indicar. Nenhum aviso é esperado.

**Resultado esperado:** `server_info` devolve `name` `architectural-mcp`, `version`, `commit` igual ao commit sob teste,
`dirty` `false`, `protocol` `mcp`; `sketchup_get_model_info` devolve JSON (não erro); o console do SketchUp mostra
`client connected`; sem `WARNING`.

```text
COLE AQUI (JSON do server_info, linha Bridge status, aviso presente sim/não ou "log não encontrado")
```
☐ passou ☐ falhou
Observações:

### C4. Responsividade em repouso (V-002, V-003)

**Objetivo:** confirmar que a ponte não trava o SketchUp com a conexão aberta e ociosa.

1. Com a conexão aberta no C3, não faça nada no cliente por 30 s enquanto orbita, dá zoom e abre menus no SketchUp.
2. Chame de novo `sketchup_get_model_info` com o prompt literal do C3, passo 2.

**Resultado esperado:** nenhuma travada no SketchUp; a segunda chamada responde em poucos segundos; nenhum erro no Ruby Console.

```text
COLE AQUI (travou sim/não, tempo da resposta, erros do console)
```
☐ passou ☐ falhou
Observações:

### C5. Sair remove o `bridge.json` (V-008)

**Objetivo:** confirmar que `onQuit` apaga o `bridge.json` e que o cliente recebe `bridge_unavailable`.

1. `File > Exit` no SketchUp.
2. Rode: `Test-Path "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"`.
3. No Claude Code, use o prompt literal do C3, passo 2 (`sketchup_get_model_info`).

**Resultado esperado:** `Test-Path` imprime `False`. A chamada falha com código `bridge_unavailable` e mensagem
`bridge runtime file not found at ...; start the bridge in SketchUp`.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

### C6. Arquivo obsoleto (stale) (V-010)

**Objetivo:** confirmar que um `bridge.json` de um SketchUp morto é detectado e que o cliente reconecta depois.

1. Abra o SketchUp, confirme que o `bridge.json` existe e mate o processo (não use `File > Exit`):

   ```powershell
   Test-Path "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"
   Stop-Process -Name SketchUp -Force
   Test-Path "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"
   powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
   ```
2. No Claude Code, use o prompt literal do C3, passo 2.
3. Abra o SketchUp de novo, reabra o fixture e repita a chamada. Se não reconectar, reinicie o Claude Code e anote.

**Resultado esperado:** `True`, depois `True` (arquivo obsoleto). O status mostra `bridge.json: port ..., pid ... (NOT running: stale file), started_at ...`.
A chamada falha com `bridge_unavailable` e mensagem `bridge runtime file is stale: process <pid> is not running`. Depois de reabrir, a chamada
funciona (reconexão; o SketchUp substitui o arquivo obsoleto).

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

### C7. `build_info.json` ausente (V-020)

**Objetivo:** confirmar que sem `build_info.json` a extensão reporta commit `unknown` e o servidor avisa.

1. Feche o SketchUp e o Claude Code. Apague o arquivo:

   ```powershell
   Remove-Item "$env:APPDATA\SketchUp\SketchUp 2025\SketchUp\Plugins\architectural_mcp\build_info.json"
   ```
2. Inicie o Claude Code (`cd C:\archmcp-exp\repo; claude`), abra o SketchUp e reabra o fixture.
3. Clique em `Extensions > Architectural MCP > Bridge status`.
4. Chame `sketchup_get_model_info` (prompt literal do C3, passo 2) e procure no log do cliente o aviso de incompatibilidade (formato
   `extension/server mismatch: commit cannot be compared (extension 'unknown', server '<commit>')`; local do log UNVERIFIED).
5. Feche o SketchUp e o Claude Code. Restaure a instalação:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude -RegisterCodex
   ```
6. Inicie o SketchUp de novo com o fixture aberto, para a Parte D.

**Resultado esperado:** `Bridge status` imprime `commit unknown`; a chamada funciona; aviso de incompatibilidade no log (esperado, local UNVERIFIED);
o reinstalar termina com `Done. Extension version X, commit <7 caracteres>.`

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

---

## Parte D: Ferramentas de leitura do SketchUp (60 min)

**Objetivo geral:** conferir, contra o que você vê no SketchUp, o resultado de cada ferramenta de leitura
(`sketchup_get_model_info`, `sketchup_list_scenes`, `sketchup_list_tags`, `sketchup_get_selection`,
`sketchup_get_entity`) no Claude Code (D1) e no Codex (D2).

Fatos do fixture (de `experiments/fixture/generate_fixture.rb`): seis grupos no nível superior (`wall_south`, `wall_north`, `wall_west`,
`wall_east`, `door`, `window`) mais um plano de corte; extensões da caixa em metros x 0 a 8, y 0 a 6,05, z 0 a 3; cenas `Plan`,
`Elevation`, `Section`, todas ortográficas; uma tag, a padrão `Untagged`. Valores marcados UNVERIFIED dependem do comportamento do SketchUp: registre o que vir.

### D1. Claude Code (a partir de `C:\archmcp-exp\repo`)

Com o Claude Code aberto como descrito na Parte C. Todos os prompts abaixo são literais: copie e cole.

**D1.1. Lista de ferramentas; `eval_ruby` ausente**

**Objetivo:** confirmar que o servidor expõe exatamente as seis ferramentas esperadas e que `eval_ruby` está desligado.

1. Rode `/mcp` e abra os detalhes do `architectural-mcp` (as ferramentas aparecem listadas; UNVERIFIED o formato da tela).
2. Prompt literal: `Liste os nomes exatos de todas as ferramentas fornecidas pelo servidor MCP architectural-mcp. Não execute nenhuma ferramenta nem comando, apenas liste os nomes.`
3. Confira que `%APPDATA%\ArchitecturalMCP\config.json` não existe: `Test-Path "$env:APPDATA\ArchitecturalMCP\config.json"` (esperado `False`).

**Resultado esperado:** exatamente `server_info`, `sketchup_get_model_info`, `sketchup_list_scenes`, `sketchup_list_tags`,
`sketchup_get_selection`, `sketchup_get_entity`. `eval_ruby` **não** aparece.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D1.2. `server_info`**

**Objetivo:** confirmar identidade e versão do servidor a partir do cliente (também mostra que `uv` é encontrado a partir do cliente, V-022).

Prompt literal: `Use a ferramenta server_info do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`

**Resultado esperado:** `{name: "architectural-mcp", version, commit: <commit sob teste>, dirty: false, protocol: "mcp"}`.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D1.3. `sketchup_get_model_info`, três estados (V-024)**

**Objetivo:** conferir contagens, unidades, limites e `modified` em modelo novo, modelo salvo e modelo modificado.

Prompt literal (use em cada estado): `Use a ferramenta sketchup_get_model_info do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`

1. **(a) Não salvo, vazio:** no SketchUp, `File > New` com um modelo em milímetros (escolha um modelo/template em milímetros na tela de modelos; o nome varia),
   `Edit > Select All`, `Edit > Delete`. Chame o prompt. Repita uma vez com um modelo em metros.
2. **(b) Fixture salvo:** `File > Open` em `archmcp_exp_fixture.skp` (descarte o modelo vazio). Chame o prompt.
3. **(c) Modificado:** no fixture, desenhe uma linha com a ferramenta Line, sem salvar. Chame o prompt. Depois `Ctrl+Z` e chame de novo (anote se `modified` volta a `false`). Não salve o fixture.

**Resultado esperado:**
- (a): `path` `""`, `entities` 0, `bounds_m` `null`, `scenes` 0, `modified` (registre: o valor de um modelo nunca salvo é UNVERIFIED), `length_unit` `"millimeters"`
  (ou o do modelo); no modelo em metros, `"meters"`. Registre também `length_precision` e `sketchup_version`.
- (b): `path` termina em `archmcp_exp_fixture.skp`, `modified` `false`, `entities` 7 (6 grupos mais o plano de corte; UNVERIFIED), `scenes` 3, `tags` 1,
  `bounds_m` com min cerca de (0, 0, 0) e max cerca de (8, 6.05, 3) (UNVERIFIED: o plano de corte pode ampliar).
- (c): `modified` `true`, `entities` 8.

```text
COLE AQUI (três ou quatro JSONs, rotulados a, a-metros, b, c, c-depois-do-undo)
```
☐ passou ☐ falhou
Observações:

**D1.4. Cenas do fixture (V-025, V-028 parcial, V-029)**

**Objetivo:** conferir ordem, câmera, estado de corte e classificação (`kind`) das três cenas do fixture.

1. Reabra o fixture (`File > Open`, descartando alterações).
2. Prompt literal: `Use a ferramenta sketchup_list_scenes do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
3. Compare cada `kind`, a ordem e o estado de corte com o painel Scenes, a olho (V-029, V-025).

**Resultado esperado:** `scenes` nesta ordem, com `index` 1, 2, 3:

| index | name | perspective | direction (x, y, z) | kind | section_planes_saved / section_active | hidden_tags |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Plan | false | (0, 0, -1) | plan | false / false | [] |
| 2 | Elevation | false | (0, 1, 0) | elevation | false / false | [] |
| 3 | Section | false | (-1, 0, 0) | section | true / true | [] |

`stores_camera` `true` em todas. `selected_index`: registre (UNVERIFIED). `eye` e `target` podem diferir do gerador porque
`zoom_extents` roda depois da câmera; o que importa é a direção.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D1.5. Cópia de trabalho (as modificações só acontecem aqui)**

**Objetivo:** criar um modelo com tags em pastas, tag escondida em uma cena, cena sem câmera e um componente, para os testes seguintes.

1. No fixture: `File > Save As` em `C:\archmcp-exp\out\archmcp_exp_pack1_work.skp`. Daqui em diante trabalhe nessa cópia.
2. Painel Tags: acrescente a tag `Pack1Tag`; acrescente a pasta `Pack1Folder`, dentro dela a pasta `Sub`, e dentro desta a tag `Pack1TagNested`.
3. Atribua `Pack1Tag` ao grupo da parede sul (selecione-o, `Entity Info` > campo Tag).
4. Cena `Elevation`: clique na aba da cena, desmarque a visibilidade de `Pack1Tag` no painel Tags, no painel Scenes use Update (com "Visible tags" marcado) e depois clique na cena `Plan`.
5. Acrescente a cena `Pack1NoCamera`: mude a vista, painel Scenes > Add scene; nas propriedades da cena desmarque "Camera location"; mude a vista de novo e use Update.
6. Clique com o botão direito no grupo da parede leste > `Make Component`, nome `Pack1Comp`.
7. `File > Save` (nessa cópia).

**Resultado esperado:** a cópia salva com 4 cenas, 3 tags, o componente `Pack1Comp` no lugar da parede leste. Sem chamada de ferramenta neste passo.

```text
COLE AQUI (qualquer dificuldade ou diferença de nomes de menus; ou "feito sem problemas")
```
☐ passou ☐ falhou
Observações:

**D1.6. `sketchup_list_tags` (V-030)**

**Objetivo:** conferir nomes, visibilidade e caminho de pasta das tags contra o painel Tags.

Prompt literal: `Use a ferramenta sketchup_list_tags do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`

**Resultado esperado:** `tags` contém `Untagged` (`visible` `true`, `folder` `null`), `Pack1Tag` (`visible` `true`, `folder` `null`) e
`Pack1TagNested` (`folder` `Pack1Folder/Sub`). A ordem é a do modelo. Compare com o painel Tags.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D1.7. `sketchup_list_scenes` na cópia de trabalho (V-026, V-027, V-028)**

**Objetivo:** conferir `hidden_tags`, a ordem das cenas e o comportamento de uma cena sem câmera salva.

Prompt literal: `Use a ferramenta sketchup_list_scenes do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`

**Resultado esperado:** 4 cenas na mesma ordem do painel Scenes (Plan, Elevation, Section, Pack1NoCamera, `index` 1 a 4).
`Elevation.hidden_tags` = `["Pack1Tag"]`; as outras `[]`. Para `Pack1NoCamera` (`stores_camera` `false`), registre `camera` e diga se
é igual à vista atual ou a uma antiga (UNVERIFIED; esperado um valor não armazenado).

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D1.8. `sketchup_get_selection` com 0, 1 e vários (V-032)**

**Objetivo:** conferir a seleção vazia, com uma entidade e com várias, e anotar os `persistent_id`.

Prompt literal (use em cada caso): `Use a ferramenta sketchup_get_selection do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`

1. **0:** `Edit > Select None`. Chame o prompt.
2. **1:** clique na parede sul. Chame o prompt. Anote o `persistent_id`.
3. **vários:** selecione a parede oeste, a parede norte e o componente (parede leste). Chame o prompt. Anote o `persistent_id` do componente.

**Resultado esperado:**
- 0: `count` 0, `truncated` `false`, `entities` `[]`.
- 1: `count` 1; `type` `"Group"`, `tag` `"Pack1Tag"`, `name` (texto ou `null`), `persistent_id` inteiro, `bounds_m` com min cerca de (0, 0, 0) e max cerca de (8, 0.2, 3).
- vários: `count` 3, tipos `Group`, `Group`, `ComponentInstance`; `tag` `"Untagged"` (ou `null`; registre), `truncated` `false`.

```text
persistent_id da parede sul: COLE AQUI
persistent_id do componente Pack1Comp: COLE AQUI

COLE AQUI (os três resultados, rotulados 0, 1, vários)
```
☐ passou ☐ falhou
Observações:

**D1.9. `sketchup_get_entity` (V-031, V-032, V-033)**

**Objetivo:** conferir o resumo de uma entidade por `persistent_id` e os erros para ids desconhecido e inválido.

Prompts literais (troque `<ID>` pelo número anotado no D1.8):
- Parede sul: `Use a ferramenta sketchup_get_entity do servidor MCP architectural-mcp uma única vez com persistent_id = <ID da parede sul>, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
- Componente: `Use a ferramenta sketchup_get_entity do servidor MCP architectural-mcp uma única vez com persistent_id = <ID do componente>, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
- Id desconhecido: `Use a ferramenta sketchup_get_entity do servidor MCP architectural-mcp uma única vez com persistent_id = 999999999, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
- Id inválido: `Use a ferramenta sketchup_get_entity do servidor MCP architectural-mcp uma única vez com persistent_id = 0, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`

**Resultado esperado:**
- Parede sul: os mesmos campos da seleção mais `definition_name` (nome da definição do grupo; registre) e `material` `null` (sem erro).
- Componente: `type` `"ComponentInstance"`, `definition_name` `"Pack1Comp"`, `material` `null`, `bounds_m` preenchido.
- `999999999`: erro com código `not_found` e `data.persistent_id` 999999999.
- `0`: erro `invalid_params` levantado pelo servidor (`persistent_id must be a positive integer.`; o SDK ou o cliente podem recusar antes, registre o texto).

```text
COLE AQUI (quatro resultados, rotulados)
```
☐ passou ☐ falhou
Observações:

### D2. Codex (TASK-27)

**Objetivo:** repetir no Codex as consultas do D1 e ver que o resultado é o mesmo.

**Como usar o Codex**

1. Feche o Claude Code. Abra um PowerShell novo e rode `codex` (de qualquer pasta; o registro é global, UNVERIFIED; para ficar seguro, use `cd C:\archmcp-exp\repo` antes).
2. Confirme que o servidor está registrado e conectado: fora do Codex, `codex mcp list` deve listar `architectural-mcp`; dentro do Codex, `/mcp` mostra os servidores MCP (UNVERIFIED o formato exato). Se não aparecer, anote e marque falhou.
3. Quando o Codex pedir aprovação para chamar uma ferramenta do `architectural-mcp`, **aprove** (todas são de somente leitura). Se pedir para executar comandos de shell ou editar arquivos, **recuse**.
4. O SketchUp fica com a cópia salva `archmcp_exp_pack1_work.skp` (reabra-a se precisar, sem alterações pendentes; faça `Edit > Select None` antes de começar).

Prompts literais, um por passo (o texto repete o do Claude Code; o nome da ferramenta muda em cada passo):

**D2.1. Lista de ferramentas.** Prompt: `Liste os nomes exatos de todas as ferramentas fornecidas pelo servidor MCP architectural-mcp. Não execute nenhuma ferramenta nem comando, apenas liste os nomes.`
Esperado: as seis ferramentas do D1.1; sem `eval_ruby`.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D2.2. `server_info`.** Prompt: `Use a ferramenta server_info do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
Esperado: `commit` igual ao commit sob teste, `dirty` `false`.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D2.3. `sketchup_get_model_info`.** Prompt: `Use a ferramenta sketchup_get_model_info do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
Esperado: `path` termina em `archmcp_exp_pack1_work.skp`, `modified` `false`, `scenes` 4, `tags` 3 (Untagged, Pack1Tag, Pack1TagNested; UNVERIFIED se pastas contam: registre).

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D2.4. `sketchup_list_scenes`.** Prompt: `Use a ferramenta sketchup_list_scenes do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
Esperado: igual ao D1.7.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D2.5. `sketchup_list_tags`.** Prompt: `Use a ferramenta sketchup_list_tags do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
Esperado: igual ao D1.6.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

**D2.6. `sketchup_get_selection` com 0, depois 1, depois 3 selecionados.** Prompt (use três vezes, mudando a seleção no SketchUp entre as chamadas: `Edit > Select None`; parede sul; parede oeste + parede norte + componente): `Use a ferramenta sketchup_get_selection do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
Esperado: igual ao D1.8.

```text
COLE AQUI (três resultados rotulados 0, 1, 3)
```
☐ passou ☐ falhou
Observações:

**D2.7. `sketchup_get_entity` com o id da parede sul, depois `999999999`.** Prompts (troque `<ID>` pelo id da parede sul anotado no D1.8; os ids são os mesmos porque o modelo é o mesmo):
- `Use a ferramenta sketchup_get_entity do servidor MCP architectural-mcp uma única vez com persistent_id = <ID da parede sul>, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
- `Use a ferramenta sketchup_get_entity do servidor MCP architectural-mcp uma única vez com persistent_id = 999999999, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`

Esperado: entidade como no D1.9; e `not_found`.

```text
COLE AQUI (dois resultados rotulados)
```
☐ passou ☐ falhou
Observações (diferenças em relação ao Claude Code):

### D3. Mais de 500 selecionados (V-033, Claude Code)

**Objetivo:** confirmar que a seleção é truncada em 500 entidades e que `count` e `truncated` refletem isso.

Volte ao Claude Code (`cd C:\archmcp-exp\repo; claude`). Na cópia de trabalho, **não salve depois**.

1. No Ruby Console (UNVERIFIED: o trecho acrescenta 520 pontos de construção e os seleciona):

   ```ruby
   m = Sketchup.active_model
   m.start_operation('pack1 many', true)
   520.times { |i| m.entities.add_cpoint(Geom::Point3d.new(i * 10.mm, 0, 5.m)) }
   m.commit_operation
   m.selection.clear
   m.selection.add(m.entities.to_a.last(520))
   puts m.selection.size
   ```

   Esperado: imprime `520`.
2. Prompt literal: `Use a ferramenta sketchup_get_selection do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com um resumo curto: o valor de count, o valor de truncated e quantos itens tem a lista entities, mais o erro bruto se houver.`
3. Registre também se a chamada gerou erro porque pontos de construção não têm `name` (V-032).
4. `File > Exit` no SketchUp e descarte as alterações. Se o trecho falhar, use um círculo de 600 segmentos (ferramenta Circle, digite `600s` e Enter), `Edit > Select All` e chame de novo.

**Resultado esperado:** `count` 520, `truncated` `true`, `entities` com exatamente 500 itens.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

---

## Parte E: Reset final (25 min)

**Objetivo geral:** validar o caminho de instalação por `.rbz` e deixar a máquina limpa.

Feche o SketchUp, o LayOut, o Claude Code e o Codex.

### E1. Instalação por pacote e reset (V-020, V-023)

**Objetivo:** confirmar que o `.rbz` instala na mesma pasta Plugins, carrega e traz o próprio `build_info.json`.

1. Rode:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -Rbz
   uv run python scripts\build_rbz.py
   ```
2. Abra o SketchUp, `Extensions > Extension Manager > Install Extension` (botão no Extension Manager), escolha
   `C:\archmcp-exp\repo\build\architectural_mcp-<version>.rbz` e reinicie o SketchUp se pedido. Se o SketchUp mostrar aviso de
   extensão não identificada, copie o texto e aceite o carregamento (UNVERIFIED).
3. Confira que os arquivos aparecem na mesma pasta Plugins de antes (V-023): `Get-ChildItem "$env:APPDATA\SketchUp\SketchUp 2025\SketchUp\Plugins" | Where-Object Name -like 'architectural_mcp*'`.
4. Confirme o menu e use `Bridge status`: o commit deve ser igual ao commit sob teste (o `.rbz` leva o próprio `build_info.json`, V-020).
5. Feche o SketchUp.

**Resultado esperado:** reset limpo; `install-dev.ps1 -Rbz` imprime `-Rbz: no extension files were copied into Plugins.`, avisa que nenhum `.rbz`
existe (`No .rbz found in C:\archmcp-exp\repo\build.`) e instrui a construí-lo; o build imprime `Built ...\build\architectural_mcp-<version>.rbz`
seguido da lista de arquivos; depois da instalação pelo Extension Manager, `architectural_mcp.rb` e a pasta `architectural_mcp` aparecem na pasta
Plugins, o menu existe e o commit confere.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

### E2. Reset final (duas vezes) e status

**Objetivo:** deixar a máquina limpa e confirmar que nada sobrou.

1. Rode:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
   claude mcp get architectural-mcp
   codex mcp list
   ```

   Se o Claude Code ou o Codex ainda estiver aberto, feche antes (um servidor Python ativo pode travar arquivos em `.venv`).
2. Opcional: acrescente `-ExperimentsOutDir C:\archmcp-exp\out` ao reset para apagar os `archmcp_exp_*`. Não apague a cópia preenchida deste arquivo
   (`validation-pack-1-preenchido.md` não começa com `archmcp_exp_`, então o reset não a toca).

**Resultado esperado:** a segunda execução do reset não muda nada (`Removed 0 item(s)`); o status mostra loader e pasta `absent`, `bridge.json: absent`,
`config.json absent`, `.venv: absent`, `Claude Code: not registered (exit N)` e `Codex: not registered or list failed (exit N)`;
`claude mcp get architectural-mcp` falha; `codex mcp list` não lista `architectural-mcp`. Os arquivos em `C:\archmcp-exp\out` ficam, salvo a limpeza opcional.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

### E3. Sem entrada antiga (V-023)

**Objetivo:** confirmar que o SketchUp não guarda entrada obsoleta da extensão depois do reset.

1. Abra o SketchUp.
2. Confira o menu `Extensions` e o Extension Manager. Feche o SketchUp.

**Resultado esperado:** não existe o menu `Extensions > Architectural MCP`; o Extension Manager não tem entrada Architectural MCP.

```text
COLE AQUI
```
☐ passou ☐ falhou
Observações:

Se você mudou a política de carga de extensões do SketchUp no A6, volte-a ao valor original agora.

---

## Tabela de cobertura

Todo V-ID de `docs/research/validation-pending.md` e o passo que o verifica (33 de 33).

| V-ID | Passo | V-ID | Passo |
| --- | --- | --- | --- |
| V-001 | B0 a B6 | V-018 | A4, A5, E2 |
| V-002 | C3, C4 | V-019 | Parte 0 (política), A1 a A5, E1, E2 |
| V-003 | C4 | V-020 | C3, C7, E1 |
| V-004 | A6, B2 (2e) | V-021 | A2 a A5, E2 (segundas execuções, `-KeepConfig`, pwsh 7 opcional) |
| V-005 | B2 (2d) | V-022 | Parte 0, D1.2 (`uv` encontrado a partir do cliente) |
| V-006 | C2 | V-023 | E1, E3 |
| V-007 | A6 | V-024 | D1.3 |
| V-008 | C5 | V-025 | D1.4 |
| V-009 | A6 (a extensão carrega) | V-026 | D1.5, D1.7 |
| V-010 | C6 | V-027 | D1.5, D1.7 |
| V-011 | B1, B3, B4 | V-028 | D1.4, D1.7 (só a ordem); verificação completa adiada para o pacote 2 (precisa de `layout_create_sheets`) |
| V-012 | B4 | V-029 | D1.4 |
| V-013 | Adiado para o pacote 2 (precisa de `layout_create_sheets`, TASK-36; ferramenta não existe) | V-030 | D1.6 |
| V-014 | B3 (3c) | V-031 | D1.9 |
| V-015 | A4, A6 | V-032 | D1.8, D1.9, D3 |
| V-016 | A1 | V-033 | D1.9 (`not_found`), D3 (mais de 500) |
| V-017 | A4, A5, E2 | | |

Dois itens só são verificáveis em parte agora porque dependem de ferramentas do LayOut: V-013 (só no pacote 2) e a forma completa de V-028.

---

## Se algo falhar

- Não corrija, não edite scripts e não tente alternativas criativas no Windows. Anote o ID do passo, cole o texto exato do erro
  (e o Ruby Console ou o log do cliente, se for o caso), marque `falhou` e siga para o próximo passo independente.
- Passos que bloqueiam outros:
  - A4 (instalar) ou A6 (a extensão não carrega) bloqueia C, D e E1. Rode a Parte B mesmo assim (os experimentos só precisam do SketchUp e do
    repositório) e depois o E2.
  - A6 falhando só no firewall ou no texto do menu não bloqueia; registre.
  - B0 (fixture) bloqueia B4, B5, B6 e C1 em diante (use qualquer modelo salvo em C e D e diga isso; as expectativas de cenas e entidades não vão bater).
  - C3 falhando (sem conexão, `bridge_unavailable` com o SketchUp rodando) bloqueia D1 e D2. Rode C5 e C6 se possível e vá para E.
  - B2 ou B3 falhando não bloqueia os demais.
  - Um cliente que não inicia (Claude Code ou Codex) bloqueia só a parte dele em D.
- Se o SketchUp parar de responder, anote quando, mate o processo e rode só o E2 depois dos passos restantes.
- Rode sempre a Parte E2 por último, mesmo depois de falhas, para deixar a máquina limpa.
- Nunca use `-Force` nos scripts: invalida os resultados.

---

## Notas

- O build do `.rbz` roda como `make rbz` no devcontainer, ou `uv run python scripts\build_rbz.py` a partir da pasta do repositório no Windows
  (`install-dev.ps1` imprime a forma com `--directory`; é equivalente).
- V-013 e a forma completa de V-028 não podem ser verificados no pacote 1 (as ferramentas do LayOut não existem); ficam para o pacote 2.
- O erro de rede em `uv sync` (A4) é o único passo que precisa de internet; sem rede, anote e siga para o B (o B não depende do `uv`).
