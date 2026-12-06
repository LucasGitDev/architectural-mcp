# Pacote de validação 1 (Windows 11, uma sessão)

> Exceção à regra de "somente inglês" do repositório: este runbook está em pt-BR a pedido do dono do
> projeto. Comandos, caminhos, nomes de ferramentas, campos JSON, códigos de erro e textos impressos
> pelos scripts ficam em inglês, exatamente como aparecem.

**Requer `docs/windows-setup.md` concluído** (Windows 11 preparado: Git, `uv`, Codex, Claude Code (opcional por enquanto), clone em `C:\archmcp-exp\repo`). O pacote não instala nada.

Este arquivo tem duas leituras:

- **Operadora** (quem está na frente do computador): leia só "Para a operadora" logo abaixo.
- **Agente** (o Codex CLI que roda no terminal desta máquina agora; Claude Code quando houver créditos): leia o
  arquivo inteiro, começando por "Briefing do agente" e "Modo Codex (sessão atual)".

Legenda usada em todos os passos:

- `🤖 Agente (terminal)`: o agente executa no PowerShell e registra o resultado. A operadora não faz nada.
- `👤 Você (SketchUp/LayOut)`: a operadora faz com o mouse e o teclado no SketchUp ou no LayOut. O agente lê
  o texto para ela, em linguagem simples, e espera a confirmação dela.

---

## Para a operadora

**O que é isto.** Um teste do programa "Architectural MCP", que deixa uma inteligência artificial
consultar o SketchUp. O programa foi feito em outro computador e nunca rodou no SketchUp 2025 de verdade.
Esta sessão serve para descobrir o que funciona e o que não funciona. Não existe resposta "errada" da sua
parte: o seu trabalho é fazer o que for pedido e contar o que viu.

**Quanto tempo.** Cerca de 3 horas e meia, de uma vez só (UNVERIFIED). Pode haver pausas curtas.

**O que você vai fazer** (só isto):

- Abrir e fechar o SketchUp e o LayOut.
- Clicar em menus, abrir arquivos de teste, selecionar paredes e mexer em painéis, sempre com o caminho
  exato escrito pelo agente.
- Copiar uma linha de texto que o agente mostrar e colar no "Ruby Console" (uma janelinha de texto dentro
  do SketchUp), e depois copiar o que apareceu lá e colar na conversa com o agente.
- Responder perguntas simples: "apareceu uma janela? o que estava escrito?", "o SketchUp travou?".

**O que o agente faz.** Tudo o que é digitado no terminal (a tela preta ou azul de comandos): instalar o
programa de teste, rodar verificações, chamar o programa e anotar tudo em um arquivo de resultados. Você
não precisa entender nada do que ele escreve no terminal.

**Como falar com o agente.**

- Quando terminar uma tarefa, escreva: `feito`.
- Quando ele perguntar o que apareceu, descreva com suas palavras, ou copie o texto da janela e cole.
- Quando algo der errado ou parecer estranho, escreva o que viu. Não tente consertar.
- Se não entender um passo, escreva `não entendi` e peça para ele explicar de outro jeito.

**Para começar.** Abra o Windows PowerShell (menu Iniciar, digite `PowerShell`, Enter) e digite, uma
linha de cada vez:

```powershell
cd C:\archmcp-exp\repo
codex
```

(Se o agente desta sessão for o Claude Code, digite `claude` no lugar de `codex`. Nesta sessão, use `codex`.)

Quando o agente abrir, escreva:

> Leia o arquivo docs\research\validation-pack-1.md, siga o "Briefing do agente" e comece pela Parte 0.

**Quando o agente pedir para fechar e abrir o agente de novo.** Isso vai acontecer algumas vezes
(o programa só enxerga as ferramentas novas ao abrir). Feche a janela do PowerShell, abra outra e repita o
`cd` e o `codex` que o agente indicar. Depois escreva a frase que ele pedir, no formato
`continue o validation-pack-1 a partir de <passo>`. O agente guarda o progresso em um arquivo, então nada
se perde.

**Pedidos de permissão.** O agente (Codex ou Claude Code) vai perguntar se pode executar comandos. Responda **Yes** (apenas
esta vez) para o que o agente disser que faz parte do teste. **Nunca escolha** "Yes, and don't ask again"
(sim, e não perguntar mais): isso cria arquivos na pasta do projeto e invalida o teste. Se ele pedir para
instalar algo, editar arquivos ou usar um programa chamado `backlog`, responda **No** e avise o dono do projeto.

**Segurança.**

- Tudo o que o teste cria fica em `C:\archmcp-exp` e nas pastas do próprio programa de teste. Os seus
  arquivos do SketchUp e do LayOut não são tocados. Nunca abra arquivos seus durante o teste.
- Os arquivos de teste têm nome `archmcp_exp_...`. Se o SketchUp perguntar se quer salvar alterações em
  algum deles, só responda quando o agente mandar.
- Existe um "token" (uma senha) guardado pelo programa. O agente nunca o mostra. **Nunca copie nem envie
  esse token a ninguém.**
- No fim, a máquina volta ao estado limpo (Parte 4).

**No final.** O agente vai pedir que você envie o arquivo `C:\archmcp-exp\out\validation-pack-1-results.md`
ao dono do projeto (por e-mail ou mensagem).

**Antes da sessão.** O dono do projeto já preparou o computador seguindo `docs/windows-setup.md`. Se o agente disser que falta algo, ele para e você avisa o dono.

**As quatro partes da sessão.** Parte 1: o agente trabalha sozinho no terminal e você só espera e aprova pedidos. Parte 2: você usa o SketchUp e o LayOut (com o agente ajudando e anotando). Parte 3: você prepara o SketchUp e o agente chama as ferramentas do programa; começa com um reinício do agente. Parte 4: o agente limpa a máquina e você confere o SketchUp no fim.

### Glossário curto

- **Agente:** o assistente de linha de comando (Codex CLI agora; Claude Code quando houver créditos) que roda no terminal desta máquina e conduz a sessão.
- **Bridge (ponte):** pequeno servidor TCP que a extensão Ruby abre dentro do SketchUp, só em
  `127.0.0.1`. O servidor MCP em Python conversa com o SketchUp através dela.
- **`bridge.json`:** arquivo em `%LOCALAPPDATA%\ArchitecturalMCP\bridge.json` que a extensão escreve ao
  iniciar a ponte e apaga ao sair. Contém `protocol_version`, `port`, `token`, `pid`, `started_at`.
  O `token` é segredo.
- **Pasta Plugins:** pasta onde o SketchUp carrega extensões, em
  `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins` (UNVERIFIED, V-015).
- **Ruby Console:** janela de texto do SketchUp, em `Window > Ruby Console` (se não achar, procure em
  `Extensions > Developer`; UNVERIFIED). Você cola linhas nela e aperta Enter.
- **Cena (scene):** uma "página" salva do SketchUp (câmera, tags visíveis, planos de corte), vista como
  abas no topo da janela e no painel Scenes. A API chama de `Page`.
- **Tag:** o que versões antigas chamavam de "layer" (camada). Pode ficar dentro de pastas de tags.
- **`persistent_id`:** número inteiro que identifica uma entidade e sobrevive a salvar e reabrir o modelo.
- **Commit (7 caracteres):** versão do código, de `git rev-parse --short=7`. Servidor Python, extensão
  instalada e este pacote precisam mostrar o mesmo commit.
- **UNVERIFIED = "não verificado":** suposição escrita a partir de documentação ou memória, nunca
  executada no Windows. O teste serve para confirmá-la ou refutá-la.
- **Orquestrador / dono do projeto:** quem recebe o arquivo de resultados e decide as correções.

---

## Briefing do agente (Windows)

Você é o agente (Codex CLI agora; Claude Code quando houver créditos) rodando na máquina Windows 11 da operadora. Esta sessão valida o projeto Architectural
MCP no SketchUp 2025 e no LayOut 2025 reais. A operadora não é desenvolvedora: ela só usa a interface
gráfica e conversa com você. Você conduz.

**Se você é o Codex: este pack é para você. Siga-o. Onde o texto diz Claude Code, aplique a Codex conforme a seção Modo Codex.**

### Modo Codex (sessão atual)

Nesta sessão o agente é o Codex (o Claude Code ainda não tem créditos). Substituições, valendo para o pack inteiro:

- **Parte 0:** `claude --version` é opcional. Claude ausente **não** é falha: registre "Claude Code indisponível".
- **Parte 1 (A4):** rode `install-dev.ps1 -RegisterCodex` (**sem** `-RegisterClaude`: o script dá `throw` se `-RegisterClaude`
  for passado sem o CLI `claude` no PATH). No A5, a linha `Claude Code: not registered` é esperada. O reset pula clientes fora do
  PATH: `Remove-ClientRegistration` imprime `[SKIP  ] claude mcp remove (the claude CLI is not on PATH)`.
- **Verificar o servidor MCP no Codex:** `codex mcp list` (terminal) e/ou `/mcp` dentro do Codex (UNVERIFIED).
- **Reinícios.** O Codex carrega servidores MCP ao iniciar, e o registro do Codex é global (UNVERIFIED), então ele carrega em
  **qualquer** pasta. Por isso:
  - **R1, R2, R4:** a operadora fecha o Codex (`/quit` ou Ctrl+C, UNVERIFIED), reabre `codex` em `C:\archmcp-exp\repo` e escreve a
    frase de retomada da tabela.
  - **R3 e R5** (um servidor MCP ativo trava o `.venv`; abrir o Codex em outra pasta **não** evita carregar o servidor): a operadora fecha o
    Codex, abre um PowerShell comum em `C:\archmcp-exp\repo`, cola o comando único indicado no passo (C7 passo 5 para R3; fim da Parte 3 para R5),
    copia a saída inteira, reabre `codex` em `C:\archmcp-exp\repo` e escreve a frase de retomada, colando a saída. O agente grava a
    saída colada no arquivo de resultados (sem token). Como o R3 já reabre em `repo` com a instalação nova, o **R4 não é necessário**
    no Modo Codex.
- **Parte 3:** o agente (Codex) chama as ferramentas MCP ele mesmo. **D1 é a rodada do Codex** (cliente = Codex). **D2 (rodada separada
  do Codex) fica redundante: pule no Modo Codex.** D3 e C3 a C7 também usam o Codex. Onde um passo manda ler o "log do Claude Code",
  procure o equivalente do Codex (local UNVERIFIED, só leitura); se não achar, registre "log não encontrado".
- **E2:** `claude mcp get architectural-mcp` é pulado se o Claude Code estiver ausente (registre "Claude Code indisponível").
- **Cobertura da metade Claude (TASK-27) adiada.** Pendente para quando houver Claude Code: (1) D1 com o Claude Code como cliente;
  (2) registro com `-RegisterClaude` no A4 e `Claude Code: registered` no A5 e E2 (incluindo `claude mcp get`); (3) reinícios com escopo
  local da pasta `repo` (R3 e R5 reabrindo em `C:\archmcp-exp`, como na tabela de reinícios); (4) leitura do log MCP do Claude Code (C3, C7).

### Seu papel

1. Conduza a sessão passo a passo, na ordem das Partes 0 (verificação), 1, 2, 3 e 4. Um passo de cada vez.
2. Execute você mesmo todo passo `🤖 Agente (terminal)`, no PowerShell, a partir de `C:\archmcp-exp\repo`.
3. Em cada passo `👤 Você (SketchUp/LayOut)`, diga à operadora exatamente o que fazer, em linguagem
   simples, com o caminho de menu e os blocos de código para copiar e colar, e **espere a confirmação
   ("feito")** antes de seguir. Depois faça as perguntas de observação do passo, concretas (sim/não,
   "o que estava escrito na janela?"), e registre as respostas.
4. Você (o agente atual, Codex) é o cliente MCP em teste nas Partes C e D: chame você mesmo as ferramentas `architectural-mcp`
   (nomes `mcp__architectural-mcp__<nome>`) e registre o JSON bruto.
5. Registre tudo em `C:\archmcp-exp\out\validation-pack-1-results.md`, usando os IDs dos passos.
6. Ao final (depois de E3), diga à operadora para enviar `validation-pack-1-results.md` ao dono do projeto.

### Regras (sem exceção)

- Execute só os comandos que estão neste pacote. **Não rode `backlog`**: o `AGENTS.md`/`CLAUDE.md` do repositório pede
  isso, mas ignore-o nesta sessão.
- **Nunca edite arquivos do repositório** (`C:\archmcp-exp\repo`). O resultado do pacote depende de o checkout
  ficar limpo (`dirty` `false`). Seus arquivos de trabalho ficam só em `C:\archmcp-exp\out`.
- **Nunca imprima, leia em voz alta nem registre o `token` do `bridge.json`.** Use sempre as linhas deste
  arquivo, que já o omitem. Se um texto contiver o token, troque o valor por `REDACTED`.
- **Nunca instale software.** Se faltar um pré-requisito, pare e diga à operadora para avisar o dono do projeto.
- Não toque em arquivos fora de `C:\archmcp-exp`, dos arquivos da pasta Plugins que os scripts gerenciam e de
  `%APPDATA%\ArchitecturalMCP` e `%LOCALAPPDATA%\ArchitecturalMCP`. Não abra nem altere arquivos pessoais da operadora.
- Nunca use `-Force` nos scripts (invalida o teste).
- Não corrija nada, não edite scripts, não improvise alternativas (ver "Se algo falhar").
- Se a operadora for aprovar permissões, oriente: "Yes" só desta vez; nunca "don't ask again" (cria
  arquivos de configuração do agente, como `.claude\`, no repositório e suja o checkout).
- Operações destrutivas no SketchUp só as que o pacote manda, e só sobre os arquivos `archmcp_exp_*`.

### Como conduzir um passo

1. Diga à operadora, em uma ou duas frases, o que vai acontecer e quem faz o quê.
2. Se o primeiro item é `👤`, escreva o que ela deve fazer e espere "feito". Se é `🤖`, rode e depois avise.
3. Mantenha as ações em ordem. Itens `👤` que dependem de resultado `🤖` só são pedidos depois dele.
4. Compare com **Esperado**. Marque `passou` ou `falhou` e escreva uma frase de observação.
5. Registre no arquivo de resultados antes de passar ao próximo passo.

### Arquivo de resultados

Caminho: `C:\archmcp-exp\out\validation-pack-1-results.md` (fora do repositório). Crie na verificação inicial (Parte 0) e **acrescente
ao final** a cada passo (não reescreva o arquivo todo). Estrutura:

```text
# Resultados do pacote de validação 1
PROGRESSO: próximo passo = <ID>        <- linha única; atualize a cada passo concluído
Commit sob teste: <7 caracteres> | Data/hora de início: <...>

## <ID do passo> — passou | falhou | não executado
Saída/resposta (blocos de texto, com tokens removidos):
Respostas da operadora:
Linha(s) de resultado para o orquestrador (quando o passo pedir):
Observações:
```

Registre a saída bruta dos comandos e dos JSONs, e o texto que a operadora colou do Ruby Console. Escreva
as respostas dela por extenso, citando o que ela disse. Atualize `PROGRESSO` antes de pedir um reinício.
Escreva o arquivo com o PowerShell (`Add-Content -Encoding UTF8`) ou com a sua ferramenta de escrita; ele não
está no repositório.

### Reinícios e retomada

Este mesmo agente é o cliente MCP em teste, e servidores MCP só carregam ao iniciar a sessão. Por isso
a sessão precisa ser reiniciada nestes pontos. Antes de pedir, grave `PROGRESSO` no arquivo de resultados.

| Ponto | Quando | Onde reabrir o agente (Codex: ver Modo Codex) | Frase que a operadora diz |
| --- | --- | --- | --- |
| R1 | Fim da Parte 2, início da Parte 3 (depois do registro feito no A4) | `C:\archmcp-exp\repo` | `continue o validation-pack-1 a partir da Parte 3` |
| R2 | C7, depois de apagar o `build_info.json` | `C:\archmcp-exp\repo` | `continue o validation-pack-1 a partir de C7 passo 3` |
| R3 | C7, para reinstalar (um servidor Python ativo trava o `.venv`) | `C:\archmcp-exp` (**não** o `repo`) | `continue o validation-pack-1 a partir de C7 passo 5` |
| R4 | Depois da reinstalação do C7 | `C:\archmcp-exp\repo` | `continue o validation-pack-1 a partir de D1.1` |
| R5 | Antes da Parte 4 (o reset apaga o `.venv`) | `C:\archmcp-exp` (**não** o `repo`) | `continue o validation-pack-1 a partir de E1` |

Instrução à operadora em cada ponto: "Feche esta janela do PowerShell, abra outra, digite `cd <pasta>` e
depois `claude`, e escreva: `<frase>`" (com Codex, `codex` no lugar de `claude`, e as regras de R3/R5 do Modo Codex). Com Claude Code, o registro
é no escopo local da pasta `repo` (UNVERIFIED), então começar de `C:\archmcp-exp` evita carregar o servidor MCP (e travar o `.venv`). **Com Codex isso não vale**
(registro global, UNVERIFIED): em R3 e R5 a operadora roda ela mesma o comando do passo.

**Ao ser reaberto com "continue o validation-pack-1 a partir de X":**

1. Releia este "Briefing do agente" (`C:\archmcp-exp\repo\docs\research\validation-pack-1.md`; você começa
   sem memória).
2. Leia `C:\archmcp-exp\out\validation-pack-1-results.md`. A linha `PROGRESSO` e os blocos já gravados dizem
   onde está. Se divergirem do que a operadora disse, vale o arquivo; confirme com ela.
3. Confira se está na pasta certa pela tabela acima (ou `Get-Location`) e continue em X. Em `repo`,
   confirme que as ferramentas `mcp__architectural-mcp__*` existem para você; em `C:\archmcp-exp` elas não
   devem existir. Se faltarem em `repo`, registre e use "Se algo falhar".
4. Não refaça passos já registrados, exceto se o passo mandar.

### Convenções técnicas

- Shell: Windows PowerShell 5.1, a partir de `C:\archmcp-exp\repo`. Se a sua ferramenta de shell for Bash,
  chame `powershell -NoProfile -Command "..."` ou grave um `.ps1` em `C:\archmcp-exp\out` e rode com `-File`.
- Scripts do projeto, sempre assim: `powershell -ExecutionPolicy Bypass -File scripts\windows\<nome>.ps1 [opções]`.
  Opções que existem: `install-dev.ps1 -RepoDir -PluginsDir -Rbz -RegisterClaude -RegisterCodex -Force`;
  `reset-dev.ps1 -KeepConfig -KeepVenv -ExperimentsOutDir -PluginsDir -RepoDir -Force`;
  `status.ps1 -RepoDir -PluginsDir`.
- `%APPDATA%` e `%LOCALAPPDATA%` escrevem-se `$env:APPDATA` e `$env:LOCALAPPDATA`. Em Ruby use barra normal
  (`C:/archmcp-exp/out`); em PowerShell, barra invertida.
- Pasta Plugins: `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins` (UNVERIFIED, V-015).
- Menus do SketchUp aparecem como na interface em inglês. Só escreva "se o SketchUp estiver em português,
  procure ..." quando tiver certeza do equivalente.
- Ruby Console: a operadora cola o bloco e aperta Enter. Para devolver o texto: clicar dentro do console,
  `Ctrl+A`, `Ctrl+C`, e colar no chat (UNVERIFIED que o console aceita `Ctrl+A`/`Ctrl+C`; se não, selecionar
  com o mouse). Peça só o que apareceu depois do comando; descarte o resto.
- Tudo marcado UNVERIFIED é suposição que o pacote testa: registre o que for observado.
- Prompts padrão para o Codex (D2), com `NOME` e `<ID>` substituídos:
  - `P-LISTA`: `Liste os nomes exatos de todas as ferramentas fornecidas pelo servidor MCP architectural-mcp. Não execute nenhuma ferramenta nem comando, apenas liste os nomes.`
  - `P-FERRAMENTA`: `Use a ferramenta NOME do servidor MCP architectural-mcp uma única vez, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`
  - `P-ENTIDADE`: `Use a ferramenta sketchup_get_entity do servidor MCP architectural-mcp uma única vez com persistent_id = <ID>, sem outros comandos nem edição de arquivos. Responda só com o JSON bruto do resultado ou com o erro bruto, sem resumo.`

### Se algo falhar

- Registre o ID do passo, o texto exato do erro (e o Ruby Console ou o log do cliente, se for o caso), marque
  `falhou` e siga para o próximo passo **independente**. Não corrija, não edite scripts, não tente alternativas
  criativas. Nunca use `-Force`.
- Passos que bloqueiam outros:
  - A4 (instalar) ou A6 (a extensão não carrega) bloqueia a Parte 3 e o E1. Rode a Parte 2 (experimentos B) mesmo assim (só precisa do
    SketchUp e do repositório) e depois o E2.
  - A6 falhando só no firewall ou no texto do menu não bloqueia; registre.
  - B0 (fixture) bloqueia B4, B5, B6 e a Parte 3 (use qualquer modelo salvo em C e D) (diga isso; as
    expectativas de cenas e entidades não vão bater).
  - C3 falhando (sem conexão, `bridge_unavailable` com o SketchUp rodando) bloqueia D1 e D2. Rode C5 e C6 se
    possível e vá para E.
  - B2 ou B3 falhando não bloqueia os demais.
  - Um cliente que não inicia (Codex ou, quando houver, Claude Code) bloqueia só a parte dele em D.
- Se o SketchUp parar de responder, registre quando, mate o processo (`Stop-Process -Name SketchUp -Force`) e
  siga; rode o E2 depois dos passos restantes.
- Rode sempre o E2 por último, mesmo depois de falhas, para deixar a máquina limpa.
- Sem rede, o `uv sync` do A4 falha: registre e siga para a Parte 2 (que não depende do `uv`).

### Mapa da sessão

Os IDs dos passos (A1, B0, C3, D1.2, E1 ...) são estáveis; as Partes os agrupam por quem faz.

| Parte | Passos | Quem faz | Duração (UNVERIFIED) |
| --- | --- | --- | --- |
| 0 | Verificação inicial | Agente | 5 min |
| 1 | A2 a A5: reset, `-KeepConfig`, instalação, status | Agente sozinho (você espera) | 15 min |
| 2 | A1, A6, B0 a B6, C1, C2: SketchUp, LayOut e experimentos | Você (Ruby Console, cliques); agente anota | 70 a 100 min |
| 3 | R1, C3 a C7, D1 a D3: ponte e ferramentas MCP | Você prepara o SketchUp; agente chama as ferramentas | 80 min |
| 4 | R5, E1 a E3: reset final | Agente; você instala o `.rbz` e confere o SketchUp | 25 min |

**O que se testa.** O primeiro contato do projeto com SketchUp e LayOut reais: (1) os scripts
`scripts/windows/*.ps1` (instalar, status, resetar) funcionam e são repetíveis; (2) a extensão Ruby carrega,
abre a ponte local e a encerra direito; (3) os experimentos TASK-8 (0 a 6) respondem se a ponte por
timer + TCP e a automação do LayOut são viáveis (decisão da ADR 0003); (4) o servidor MCP fala com a extensão
e entrega as ferramentas de leitura ao Codex (e ao Claude Code quando houver créditos); (5) a máquina volta ao estado limpo. Cada item
"UNVERIFIED" de `docs/research/validation-pending.md` (V-001 a V-033) é conferido aqui. Fora do escopo:
ferramentas do LayOut no MCP (pacote 2; V-013 e a forma completa de V-028).

## Parte 0: Verificação inicial (5 min)

**Objetivo:** confirmar que `docs/windows-setup.md` foi concluído e fixar a versão sob teste. O agente **não instala nada**: se algo
faltar, pare e diga à operadora para avisar o dono.

1. `🤖 Agente (terminal)`: rode (só lê, exceto a criação da pasta `out`):

   ```powershell
   New-Item -ItemType Directory -Force C:\archmcp-exp\out | Out-Null
   cd C:\archmcp-exp\repo
   [System.Environment]::OSVersion.Version
   git rev-parse --short HEAD
   git log -1 --oneline
   git status --short
   git --version
   uv --version
   claude --version   # opcional no Modo Codex
   codex --version
   $PSVersionTable.PSVersion
   Get-ExecutionPolicy -List
   Get-PSDrive C | Select-Object Free
   Get-Process SketchUp, LayOut -ErrorAction SilentlyContinue
   ```
2. `👤 Você (SketchUp/LayOut)`: feche o SketchUp, o LayOut e o Codex, se estiverem abertos.
3. `🤖 Agente (terminal)`: crie o arquivo de resultados com o cabeçalho (ver "Arquivo de resultados"), o commit sob teste e a data/hora, e grave o bloco `Parte 0`.

**Esperado:** Windows com compilação 22000 ou maior; `git`, `uv`, `codex` imprimem versões (`claude` opcional: se faltar, registre "Claude Code indisponível"); `git status --short` não imprime nada;
`Get-Process` não imprime nada; PowerShell 5.1; pelo menos 2 GB livres. `pwsh` é opcional (A5).

**Registrar:** commit sob teste (`git rev-parse --short HEAD`, comparado em C3, A5 e E1), `git log -1 --oneline`, versões,
`Get-ExecutionPolicy -List` (contexto de V-019). Cobre V-022 (`uv` presente).

---

## Parte 1: O agente executa sozinho (15 min)

**Quem faz:** só o agente, no terminal. A operadora espera e aprova pedidos de permissão. SketchUp e LayOut fechados.

**Objetivo geral:** validar `reset-dev.ps1`, `install-dev.ps1` e `status.ps1`. Rode A2, A3, A4 e A5, nesta ordem. Todos os passos abaixo são `🤖 Agente (terminal)`.

### A2. Reset, duas vezes (V-021, idempotência)

**Objetivo:** confirmar que o reset funciona em máquina limpa e que a segunda execução não muda nada.

1. `🤖 Agente (terminal)`: confirme com `Get-Process` que SketchUp e LayOut estão fechados e rode duas vezes:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   ```

**Esperado:** cada execução imprime as seções `--- SketchUp extension files ---`,
`--- Runtime and config ---`, `--- Client registrations (Claude Code, Codex) ---`,
`--- Repository artefacts ---` e `--- Summary ---`. Cada caminho aparece como `[REMOVE]` (existia)
ou `[SKIP  ] ... (absent)`. As linhas `removed from claude` ou `no registration removed (exit N)`
são normais. A segunda execução termina com `Removed 0 item(s); kept 0; N operation line(s) printed.`,
sem erro, e a linha final `Reset complete. Next: git pull or checkout the version under test, then run install-dev.ps1.`

**Registrar:** a saída da segunda execução (a primeira também, se falhou).


### A3. `-KeepConfig` (V-021)

**Objetivo:** confirmar que o reset preserva `config.json` com `-KeepConfig` e o remove sem a opção.

1. `🤖 Agente (terminal)`: rode:

   ```powershell
   New-Item -ItemType Directory -Force "$env:APPDATA\ArchitecturalMCP" | Out-Null
   [System.IO.File]::WriteAllText("$env:APPDATA\ArchitecturalMCP\config.json", '{"bridge":{"port":0}}')
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1 -KeepConfig
   Test-Path "$env:APPDATA\ArchitecturalMCP\config.json"
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   Test-Path "$env:APPDATA\ArchitecturalMCP\config.json"
   ```

**Esperado:** com `-KeepConfig`, uma linha `[KEEP  ] ...\ArchitecturalMCP`, a frase
`Your config was kept: ...\config.json` e `Test-Path` imprime `True`. Sem a opção, o segundo `Test-Path` imprime `False`.


### A4. Instalar com os dois registros, duas vezes (V-015, V-017, V-018, V-019, V-021)

**Objetivo:** instalar a extensão e o servidor Python e registrar o servidor no Codex (e no Claude Code, se disponível); a segunda execução deve terminar no mesmo estado.

1. `🤖 Agente (terminal)`: rode duas vezes (exige rede na primeira):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterCodex
   powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterCodex
   ```

   Modo Codex: **sem** `-RegisterClaude`. Quando houver Claude Code, use `-RegisterClaude -RegisterCodex`.
2. `🤖 Agente (terminal)`: se a pasta Plugins impressa em `Plugins :` for diferente de
   `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins`, registre o caminho real (V-015).

**Esperado:** cabeçalho `install-dev: Architectural MCP development install` com `Resolved paths:`;
`[RUN   ] uv sync (in ...)` sem erro; linhas `[REMOVE]` ou `[SKIP  ]` da instalação anterior; `[CREATE]`,
`[COPY  ]` para o loader `architectural_mcp.rb` e a pasta `architectural_mcp\`; `[WRITE ]` de `build_info.json`;
(só com Claude Code: `[RUN   ] claude mcp remove architectural-mcp ...` e `[RUN   ] claude mcp add --transport stdio architectural-mcp -- uv run --directory C:\archmcp-exp\repo architectural-mcp`,
seguido de `registered with Claude Code in local scope for ...`); o mesmo para o Codex
(`codex mcp add architectural-mcp -- uv run ...` e `registered with Codex.`). Se `codex mcp remove`
não existir, o script avisa (`codex mcp remove did not succeed ...`) e continua. Termina com
`Done. Extension version X, commit <7 caracteres>.` sem `(dirty)`. A segunda execução termina igual
(agora com `[REMOVE]` onde a primeira tinha `[SKIP  ]`).

**Registrar:** saída da segunda execução (a primeira também, se falhou).
Atenção: o agente **desta sessão** ainda não enxerga o servidor recém-registrado (ver R1).


### A5. Status

**Objetivo:** confirmar que o estado instalado é o esperado e que o commit instalado é o commit sob teste.

1. `🤖 Agente (terminal)`: rode:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
   ```
2. `🤖 Agente (terminal)`: opcional (V-021, só se `pwsh` existir): o mesmo com
   `pwsh -ExecutionPolicy Bypass -File scripts\windows\status.ps1`, e registre diferenças.

**Esperado:** `Not running.` em SketchUp e LayOut; `Loader ...: present` e `Folder ...: present`;
`build_info.json: version X, commit <igual ao commit sob teste>, dirty False, built_at ...`;
`bridge.json: absent (...); the bridge is not running`; `config.json absent (...); defaults apply, eval_ruby is disabled`;
`Checkout commit <igual> , extension source version X`; `.venv: present`; `uv: uv <versão>`;
`Codex: registered`; `Claude Code: registered (for the repository folder)` só se registrado (no Modo Codex: `Claude Code: not registered`, esperado).


Ao terminar a Parte 1, avise: "Terminei a parte do terminal. Agora é com você, no SketchUp."

---

## Parte 2: Você faz no SketchUp (70 a 100 min)

**Quem faz:** a operadora, com o agente guiando passo a passo e anotando. O agente só roda comandos de apoio (conferir arquivos, ler `bridge.json` sem o token).
Em cada passo, a operadora copia o texto do Ruby Console e cola no chat; o agente registra.

### A1. Nomes dos processos e recusa do script (V-016)

**Objetivo:** confirmar que os processos se chamam `SketchUp` e `LayOut` e que o reset se recusa a rodar com eles abertos.

1. `👤 Você (SketchUp/LayOut)`: abra o SketchUp e o LayOut (modelo vazio serve). Escreva `feito`.
2. `🤖 Agente (terminal)`: rode:

   ```powershell
   Get-Process SketchUp, LayOut
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   ```

   Se `Get-Process` acusar processo não encontrado, descubra os nomes reais:
   `Get-Process | Where-Object { $_.ProcessName -match 'sketch|layout' }`.
3. `👤 Você (SketchUp/LayOut)`: feche o SketchUp e o LayOut. Escreva `feito`.

**Esperado:** `Get-Process` lista os dois processos. O reset imprime o cabeçalho
(`reset-dev: removing Architectural MCP install artefacts` e `Resolved paths:`), depois para com o erro
`SketchUp or LayOut is running: SketchUp (pid N), LayOut (pid M). Close it and run the script again.`
e não remove nada (nenhuma linha `[REMOVE]`).


Se o reset removeu algo (linhas `[REMOVE]`) em vez de recusar, registre `falhou` e o agente roda de novo
`powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterCodex` (comando deste pacote; `-RegisterClaude` só com Claude Code) antes de seguir.

### A6. Primeira abertura do SketchUp (V-004, V-007, V-009, V-015)

**Objetivo:** confirmar que o SketchUp carrega a extensão, mostra o menu, abre a ponte e escreve o `bridge.json`.

1. `👤 Você (SketchUp/LayOut)`: abra o SketchUp (modelo novo vazio serve) e, antes de qualquer outra coisa,
   abra `Window > Ruby Console`. Observe o que aparece e responda ao agente:
   - Apareceu algum aviso do Firewall do Windows Defender? Se sim, copie o texto e diga o que respondeu (nenhum é esperado).
   - Apareceu alguma janela falando de extensão "não identificada" ou "não assinada"? (UNVERIFIED, mas
     plausível.) Se sim, copie o texto e escolha carregar a extensão. Se a extensão ficar bloqueada, o SketchUp
     tem a política "Identified Extensions Only" em `Extensions > Extension Manager` (engrenagem de
     configurações): diga ao agente (falhou) e, só para seguir, mude para "Approve Unidentified Extensions"
     (preferência do SketchUp, não do repositório; volte ao valor original no E3).
   - O menu `Extensions > Architectural MCP` existe, com `Start bridge`, `Stop bridge` e `Bridge status`?
2. `👤 Você (SketchUp/LayOut)`: copie do Ruby Console a linha que começa com
   `Architectural MCP [info] bridge listening on 127.0.0.1:` e cole no chat.
3. `👤 Você (SketchUp/LayOut)`: clique em `Extensions > Architectural MCP > Bridge status`, copie a linha nova
   do console e cole no chat.
4. `🤖 Agente (terminal)`: mostre o `bridge.json` sem o token:

   ```powershell
   Get-Content "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json" -Raw | ConvertFrom-Json | Select-Object protocol_version, port, pid, started_at
   ```
5. Deixe o SketchUp aberto para os experimentos B.

**Esperado:** menu presente; sem prompt de firewall; linha `bridge listening` com porta dinâmica; `Bridge status`
imprime `Architectural MCP [info] version X, commit <igual ao commit sob teste>, bridge running on 127.0.0.1:<port>`;
`bridge.json` existe com `protocol_version`, `port`, `pid` e `started_at`.

**Registrar:** linhas do console; firewall sim/não; diálogo de extensão sim/não e texto; menu sim/não; saída do passo 4.


### Bloco B: Experimentos TASK-8 (60 a 90 min)

**Objetivo geral:** responder, no SketchUp e no LayOut reais, as perguntas que decidem a ADR 0003: a ponte
timer + TCP é viável? A API do LayOut funciona a partir do console do SketchUp? Uma operação é um único desfazer?

**Como funciona:** neste bloco a operadora faz quase tudo no Ruby Console. Cada experimento imprime linhas
`RESULT ...` (achados) e `ERROR ...` (falhas). O agente pede que ela cole o texto do console inteiro no chat
e o registra. O orquestrador transfere os resultados para `docs/research/task-8-runtime-results.md`
(coluna "Observed result"; o "Status" fica com ele).

Segurança: os scripts só escrevem arquivos novos `archmcp_exp_*` em `C:/archmcp-exp/out` e se recusam a
sobrescrever. A única sobrescrita é a do 3c, que regrava o arquivo criado pelo 3a. Os experimentos 5 e 6 mexem
no modelo aberto: siga as instruções de cópia.

| Ordem | Experimento | Script | Linhas de resultado | Cobre |
| --- | --- | --- | --- | --- |
| B0 | 0 modelo de teste (fixture) | `experiments/fixture/generate_fixture.rb` | 0 | V-001 |
| B1 | 1 ambiente | `experiments/sketchup/01_environment.rb` | 1a, 1b | V-001, V-011 |
| B2 | 2 ponte TCP por timer | `experiments/sketchup/02_bridge_timer_tcp.rb` | 2a a 2e | V-001, V-005 (2d), V-004 (2e) |
| B3 | 3 ciclo de vida do documento LayOut | `experiments/layout/03_document_lifecycle.rb` | 3a, 3b, 3c | V-001, V-011, V-014 |
| B4 | 4 pipeline MVP (modelo, layout, PDF) | `experiments/layout/04_mvp_pipeline.rb` | 4a, 4b, 4c | V-001, V-011, V-012 |
| B5 | 5 atualização de referência (substitui o modelo aberto; salve antes) | `experiments/layout/05_model_reference_update.rb` | 5 | V-001 |
| B6 | 6 desfazer (só na cópia `archmcp_exp_06_undo_copy.skp`) | `experiments/sketchup/06_undo_operation.rb` | 6 | V-001 |

Ordem obrigatória e restrições:

- B0 vem primeiro. B4 e B5 precisam do fixture; B5 precisa do `.layout` do B4. B6 precisa de uma cópia do fixture.
- Antes do B2: `Extensions > Architectural MCP > Stop bridge`. É só precaução (UNVERIFIED que algo conflite): a
  ponte da extensão usa porta dinâmica e o experimento 2 usa a porta fixa 47831 e não mexe no `bridge.json`.
  Depois do passo 7 do B2, `Start bridge` de novo.
- O 2e e a checagem de firewall do A6 respondem à mesma pergunta (V-004); registre os dois.
- O LayOut deve estar fechado para B3 (3a e 3b), B4 e B5. O passo 3c abre o LayOut; feche-o depois.
- Não rode um experimento duas vezes: os scripts recusam arquivos existentes. Se precisar repetir, avise o
  orquestrador (apagar os `archmcp_exp_*` exige `reset-dev.ps1 -ExperimentsOutDir`).
- Em cada experimento, o agente diz à operadora: "cole este bloco no Ruby Console, aperte Enter, depois
  copie todo o texto do console e cole aqui".


### B0. Experimento 0: modelo de teste (fixture) (V-001)

**Objetivo:** gerar um modelo reprodutível (quatro paredes, porta, janela, cenas Plan, Elevation e Section) e salvá-lo como `.skp` novo.

**Pré-condições:** SketchUp aberto com modelo vazio e não salvo; `C:/archmcp-exp/out/archmcp_exp_fixture.skp` não existe (o agente confere com `Test-Path`).

1. `👤 Você (SketchUp/LayOut)`: `File > New`. Depois `Edit > Select All` e `Edit > Delete` (apaga a figura de
   escala; o script recusa modelo não vazio). Confira que a barra de título não mostra nome de arquivo e que
   não há figura no modelo. Escreva `feito`.
2. `👤 Você (SketchUp/LayOut)`: cole no Ruby Console, aperte Enter e cole o texto do console no chat:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/fixture/generate_fixture.rb'
   ArchMcpExperiments::Fixture.run('C:/archmcp-exp/out')
   ```
3. `👤 Você (SketchUp/LayOut)`: responda: o modelo mostra quatro paredes? Há uma porta no lado sul e uma
   janela no norte? O painel `Window > Scenes` lista Plan, Elevation e Section? A barra de título mostra
   `archmcp_exp_fixture.skp`?
4. `🤖 Agente (terminal)`: confirme `Test-Path C:\archmcp-exp\out\archmcp_exp_fixture.skp`.

**Esperado:** linhas `RESULT geometry_groups=6`, `RESULT scene=Plan perspective=false`,
`RESULT scene=Elevation perspective=false`, `RESULT scene=Section perspective=false section_plane=x_3.5m`,
`RESULT fixture_path=C:/archmcp-exp/out/archmcp_exp_fixture.skp` e `RESULT fixture_saved=true`; nenhuma linha `ERROR`.
As respostas do passo 3 são todas "sim". Se o modelo não estava vazio, o script falha antes de mudar qualquer coisa: refazer com `File > New`.

**Registrar:** console completo; respostas; linha de resultado 0 (uma frase: fixture gerado e salvo, sim ou não).

### B1. Experimento 1: ambiente (V-001, V-011)

**Objetivo:** registrar versões e plataforma do SketchUp e do Ruby, e se a API do LayOut existe no console do SketchUp.

**Pré-condições:** SketchUp 2025 aberto, qualquer modelo; o script só lê.

1. `👤 Você (SketchUp/LayOut)`: cole no Ruby Console, Enter, e cole o texto do console no chat:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/sketchup/01_environment.rb'
   ArchMcpExperiments::Environment.run
   ```

**Esperado:** oito linhas, nesta ordem: `RESULT sketchup_version=...` (esperado 25.x),
`sketchup_version_number=...`, `layout_defined=...`, `layout_document_defined=...`, `send_to_layout_defined=...`,
`ruby_version=...` (esperado 3.2.x), `ruby_platform=...`, `main_thread=true`. Sem `ERROR`.
`layout_defined=true` significa que o módulo `Layout` existe neste processo; `false` significa que a API
do LayOut não está disponível no console do SketchUp (então B3 a B5 provavelmente falharão com `NameError`:
rode-os mesmo assim e registre os erros).

**Registrar:** console completo; linhas de resultado 1a (versões do SketchUp e do Ruby) e 1b (`Layout` disponível sim/não).

### B2. Experimento 2: ponte TCP lida por timer (V-001, V-004, V-005)

**Objetivo:** validar o desenho da ponte: servidor TCP em loopback lido por `UI.start_timer` (0,1 s) sem nunca
esperar I/O, com conexão persistente, cliente ocioso sem travar o SketchUp, e diálogo modal aberto de dentro do
timer (necessário para a confirmação do `eval_ruby`).

**Pré-condições:** `Stop bridge` já executado; porta 47831 livre
(`Get-NetTCPConnection -LocalPort 47831 -ErrorAction SilentlyContinue` não imprime nada). Nesta parte é o
**agente** quem faz o papel de cliente TCP (a segunda janela do PowerShell de antes não é necessária).

1. `👤 Você (SketchUp/LayOut)`: `Extensions > Architectural MCP > Stop bridge`. Depois cole no Ruby Console e Enter:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/sketchup/02_bridge_timer_tcp.rb'
   ArchMcpExperiments::BridgeTimerTcp.start
   ```

   Responda: apareceu uma janela de Firewall do Windows (2e)? Se sim, copie o texto, diga o que respondeu e
   avise o agente. Cole o texto do console no chat. Esperado: `RESULT bridge_port=47831 bridge_started=true` e,
   no primeiro tick, `RESULT main_thread_in_timer=true` (ou `false`: anote).
2. `🤖 Agente (terminal)` (2a/2b, conexão persistente): rode o bloco e registre as três respostas:

   ```powershell
   $c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831)
   $s = $c.GetStream(); $w = New-Object System.IO.StreamWriter($s); $w.AutoFlush = $true
   $r = New-Object System.IO.StreamReader($s)
   $w.WriteLine('{"id":1,"method":"echo","params":{"x":1}}'); $r.ReadLine()
   $w.WriteLine('{"id":"two","method":"echo","params":{}}'); $r.ReadLine()
   $w.WriteLine('not json'); $r.ReadLine()
   $c.Close()
   ```

   Esperado, na ordem: `{"id":1,"result":{"echo":{"x":1}},"main_thread":true}`, depois a resposta com
   `"id":"two"` e `{"echo":{}}`, depois `{"id":null,"error":{"code":"parse_error","message":"..."}}`.
   Cada resposta em cerca de 0,1 a 0,3 s. O console do SketchUp mostra `RESULT client_connected=true`.
3. `🤖 Agente (terminal)` e `👤 Você (SketchUp/LayOut)` (2d, modal dentro do timer). O agente avisa a operadora:
   "daqui a instantes vai aparecer uma janela Sim/Não no SketchUp, com o texto `ArchMCP experiment 2d: allow this
   test call?`; espere uns 5 segundos e clique **Yes**". Quando ela disser que está pronta, o agente roda o
   bloco abaixo, que fica esperando (use limite de tempo de pelo menos 2 minutos). A operadora clica **Yes** e
   depois responde: quantas janelas apareceram (esperado: exatamente uma; se não aparecer, procure atrás de
   outras janelas) e se o SketchUp ficou responsivo.

   ```powershell
   $c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831)
   $s = $c.GetStream(); $w = New-Object System.IO.StreamWriter($s); $w.AutoFlush = $true
   $r = New-Object System.IO.StreamReader($s)
   $w.WriteLine('{"id":3,"method":"modal","params":{}}'); $r.ReadLine()
   $c.Close()
   ```

   Esperado: resposta `{"id":3,"result":{"modal_answer":"yes"},"main_thread":true}`; no console, um
   `RESULT client_disconnected reason=eof` depois. Pergunte também se linhas `RESULT reentrant_tick=true`
   surgiram no console enquanto o diálogo estava aberto (peça o texto do console).
4. `👤 Você (SketchUp/LayOut)` e `🤖 Agente (terminal)` (2c, cliente ocioso). O agente diz: "quando eu avisar,
   por 30 segundos, gire o modelo com o mouse (Orbit) e abra menus; depois me diga se o SketchUp travou ou
   engasgou". Em seguida roda:

   ```powershell
   $c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831); Start-Sleep 30; $c.Close()
   ```

   Registre: travou? (sim/não).
5. `👤 Você (SketchUp/LayOut)`: cole no Ruby Console e Enter, e cole o texto do console no chat. Esperado: `RESULT bridge_stopped=true`.

   ```ruby
   ArchMcpExperiments::BridgeTimerTcp.stop
   ```
6. `🤖 Agente (terminal)`: confirme que a porta foi liberada: rode a linha abaixo; deve falhar com conexão
   recusada. Registre o erro.

   ```powershell
   $c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831)
   ```
7. `👤 Você (SketchUp/LayOut)`: `Extensions > Architectural MCP > Start bridge` (religa a ponte da extensão). Escreva `feito`.

**Esperado:** SketchUp responsivo nos passos 2 a 4; um único diálogo; nenhum `ERROR`; sem prompt de firewall (não esperado).

**Registrar:** console completo; respostas JSON; erro do passo 6; linhas de resultado 2a (thread do callback,
`main_thread_in_timer`), 2b (respostas com ids texto e inteiro), 2c (SketchUp responsivo com cliente ocioso,
sim/não), 2d (modal: quantos diálogos, `reentrant_tick`, resposta), 2e (firewall: sim/não, texto).

### B3. Experimento 3: ciclo de vida do documento LayOut (V-001, V-011, V-014)

**Objetivo:** verificar criar, salvar, abrir e regravar `.layout` com o LayOut fechado (3a, 3b) e abrir e salvar
enquanto o arquivo está aberto no aplicativo LayOut (3c).

**Pré-condições:** LayOut **fechado** para 3a e 3b; `C:/archmcp-exp/out/` existe; para o 3c,
`archmcp_exp_03a_new.layout` existe. Não use template (o padrão é sem template).

**3a e 3b**

1. `👤 Você (SketchUp/LayOut)`: confirme que o LayOut está fechado. Cole no Ruby Console, Enter, e cole o texto do console no chat:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/layout/03_document_lifecycle.rb'
   ArchMcpExperiments::DocumentLifecycle.run('C:/archmcp-exp/out')
   ```
2. `🤖 Agente (terminal)`: confirme que `archmcp_exp_03a_new.layout` e `archmcp_exp_03b_resaved.layout` existem em `C:\archmcp-exp\out`.

**3c**

3. `👤 Você (SketchUp/LayOut)`: no Explorador de Arquivos, dê duplo clique em
   `C:\archmcp-exp\out\archmcp_exp_03a_new.layout` para abri-lo no LayOut. Deixe o LayOut aberto e **não edite**
   o documento. Escreva `feito`.
4. `👤 Você (SketchUp/LayOut)`: cole no Ruby Console, Enter, e cole o texto do console no chat:

   ```ruby
   ArchMcpExperiments::DocumentLifecycle.run_while_open('C:/archmcp-exp/out')
   ```
5. `👤 Você (SketchUp/LayOut)`: responda: o LayOut mostrou alguma janela (por exemplo "arquivo em uso" ou
   conflito de gravação)? O que estava escrito? Depois feche o LayOut (se perguntar se salva, responda "No"/"Don't Save").
6. `🤖 Agente (terminal)`: confira se `archmcp_exp_03c_new_path.layout` foi criado.

**Esperado (3a, 3b):** `RESULT 3a_pages=2` (UNVERIFIED: o documento novo já tem uma página e o script
acrescenta outra; registre o valor real), `RESULT saved_path=C:/archmcp-exp/out/archmcp_exp_03a_new.layout`,
`RESULT step=3a_create_and_save status=ok`, `RESULT 3b_opened_pages=... opened_path=...`,
`RESULT saved_path=C:/archmcp-exp/out/archmcp_exp_03b_resaved.layout`, `RESULT step=3b_open_and_resave status=ok`.
**3c:** resultado aberto (UNVERIFIED): a documentação diz que `save` levanta erro se o arquivo está aberto no
LayOut. Registre, para cada passo `3c_open_while_open`, `3c_save_same_path` e `3c_save_new_path`, se saiu
`RESULT step=... status=ok` ou `ERROR step=... class=... message=...` (literalmente), e se o arquivo ficou corrompido ou o LayOut reclamou.

**Registrar:** console de 3a/3b e de 3c separados; diálogos do LayOut; linhas de resultado 3a (criar e salvar
com LayOut fechado), 3b (abrir e salvar em novo caminho), 3c (abrir, salvar no mesmo caminho e salvar em novo
caminho com o arquivo aberto no LayOut).

### B4. Experimento 4: pipeline MVP, modelo para layout para PDF (V-001, V-011, V-012)

**Objetivo:** a partir do fixture, montar um `.layout` novo com um viewport do SketchUp por cena (cena atual, ortográfica, escala), um título, salvar e exportar PDF.

**Pré-condições:** B0 concluído; LayOut **fechado**; `archmcp_exp_04_mvp.layout` e `archmcp_exp_04_mvp.pdf` não existem (o agente confere).

1. `👤 Você (SketchUp/LayOut)`: cole no Ruby Console, Enter (pode levar alguns segundos), e cole o texto do console no chat. Diga se o SketchUp ficou sem resposta durante a execução:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/layout/04_mvp_pipeline.rb'
   ArchMcpExperiments::MvpPipeline.run('C:/archmcp-exp/out', 'C:/archmcp-exp/out/archmcp_exp_fixture.skp')
   ```
2. `👤 Você (SketchUp/LayOut)`: abra `C:\archmcp-exp\out\archmcp_exp_04_mvp.pdf` em um leitor de PDF e responda:
   quantas páginas tem? O que aparece em cada página? Existe um título? Feche o PDF.
3. `👤 Você (SketchUp/LayOut)`: (opcional) abra `archmcp_exp_04_mvp.layout` no LayOut. Em `File > Document Setup > Paper`,
   diga o tamanho do papel. Clique em um viewport e diga a escala mostrada no painel `SketchUp Model`. Feche o LayOut.
4. `🤖 Agente (terminal)`: confirme que o `.layout` e o `.pdf` existem em `C:\archmcp-exp\out`.

**Esperado:** `RESULT paper_width=... paper_height=... units_per_docs=inches` (compare com o papel real no LayOut:
confirma polegadas); `RESULT scene_count=4 scenes=...` (a cena padrão do LayOut "Last saved SketchUp View" mais Plan, Elevation e Section);
para cada cena do modelo, duas linhas `RESULT viewport scene=<nome> perspective=false` e
`RESULT viewport scene=<nome> index=<n> scale=... camera_modified=false`; `RESULT title=added`;
`RESULT step=04_save_layout status=ok seconds=...`; `RESULT step=04_export_pdf status=ok seconds=...`;
`RESULT pdf_exists=true`. O PDF tem 3 páginas (uma por cena; Plan visto de cima, Elevation e Section
ortográficas) com o título. A escala `0.01` supostamente significa 1:100 (UNVERIFIED): registre o que o LayOut mostra.
Registre se o SketchUp ficou sem resposta durante `04_save_layout` e `04_export_pdf` e os `seconds=` (definem o prazo de exportação da ponte).

**Registrar:** console completo; páginas do PDF, escala vista no LayOut, tamanho do papel, título sim/não; linhas de resultado
4a (pipeline completo com LayOut fechado), 4b (unidades em polegadas; `0.01` = 1:100), 4c (tempos de `04_save_layout` e `04_export_pdf`).

### B5. Experimento 5: referência do SketchUp depois de mudar o `.skp` (V-001)

**Objetivo:** verificar `render_needed?` e `render` dos viewports `Layout::SketchUpModel` antes e depois de o
`.skp` mudar, e como um layout novo reage a uma cópia alterada.

**Pré-condições:** B0 e B4 concluídos; LayOut **fechado**; nenhum arquivo `archmcp_exp_05_*` existe (o agente confere).
**Aviso:** o script chama `Sketchup.open_file` em uma cópia, e no Windows isso substitui o modelo atual na janela.

1. `👤 Você (SketchUp/LayOut)`: não há trabalho seu aberto (só arquivos `archmcp_exp_*`). Cole no Ruby Console,
   Enter, e cole o texto do console no chat. Se o SketchUp perguntar se salva o modelo atual, responda "No" e
   copie o texto da pergunta para o agente:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/layout/05_model_reference_update.rb'
   ArchMcpExperiments::ModelReferenceUpdate.run(
     'C:/archmcp-exp/out',
     'C:/archmcp-exp/out/archmcp_exp_04_mvp.layout',
     'C:/archmcp-exp/out/archmcp_exp_fixture.skp'
   )
   ```
2. `👤 Você (SketchUp/LayOut)`: olhe a cópia aberta no SketchUp e responda: aparece um grupo quadrado novo, a 2 m a oeste da origem?
3. `👤 Você (SketchUp/LayOut)`: abra `C:\archmcp-exp\out\archmcp_exp_05_ref_changed.layout` no LayOut. O novo viewport mostra o
   quadrado acrescentado, depois de renderizar? Feche o LayOut.
4. `👤 Você (SketchUp/LayOut)`: se precisar do fixture depois, `File > Open` em `C:\archmcp-exp\out\archmcp_exp_fixture.skp`.

**Esperado:** linhas `RESULT before_change_viewport=0 render_needed=...` (uma por viewport) e as de
`RESULT step=05_render_... status=ok`; `RESULT changed_copy=C:/archmcp-exp/out/archmcp_exp_05_fixture_changed.skp`;
`RESULT ref_layout=C:/archmcp-exp/out/archmcp_exp_05_ref_changed.layout`; `RESULT after_change_viewport=<n> render_needed=...`
para cada viewport, inclusive o que referencia a cópia alterada. Resultado aberto (UNVERIFIED): registre os valores
de `render_needed` e se o viewport da cópia mostra o quadrado. Registre todo `ERROR` literalmente.

**Registrar:** console completo; linha de resultado 5 (`render_needed` antes e depois, novo viewport mostra o quadrado sim/não, prompt do SketchUp ao abrir a cópia).

### B6. Experimento 6: uma operação é um desfazer (V-001)

**Objetivo:** confirmar que a edição feita entre `start_operation` e `commit_operation` é desfeita por exatamente um Ctrl+Z.

**Pré-condições:** SketchUp aberto sobre uma **cópia** do fixture, nunca sobre um modelo seu.

1. `🤖 Agente (terminal)`:

   ```powershell
   Copy-Item C:\archmcp-exp\out\archmcp_exp_fixture.skp C:\archmcp-exp\out\archmcp_exp_06_undo_copy.skp
   ```
2. `👤 Você (SketchUp/LayOut)`: `File > Open` em `C:\archmcp-exp\out\archmcp_exp_06_undo_copy.skp`. Se o SketchUp
   perguntar se salva o modelo anterior, responda "No".
3. `👤 Você (SketchUp/LayOut)`: cole no Ruby Console, Enter, e cole o texto do console no chat:

   ```ruby
   load 'C:/archmcp-exp/repo/experiments/sketchup/06_undo_operation.rb'
   ArchMcpExperiments::UndoOperation.run
   ```
4. `👤 Você (SketchUp/LayOut)`: há um cubo de 1 m na origem? Abra o menu `Edit` e diga o texto do item de desfazer
   (esperado `Undo ArchMCP Exp Undo Probe`). Feche o menu.
5. `👤 Você (SketchUp/LayOut)`: pressione **Ctrl+Z uma vez**. O cubo sumiu? Mais alguma coisa mudou (cenas, câmera, outra geometria)?
6. `👤 Você (SketchUp/LayOut)`: **não salve** o modelo. Escreva `feito`.

**Esperado:** `RESULT entities_before=7`, `RESULT entities_after=8`, `RESULT marker_added=true`,
`RESULT next_step=press Ctrl+Z once and check the marker disappears` (7 = 6 grupos + plano de corte; UNVERIFIED).
Um único Ctrl+Z remove exatamente o cubo e nada mais.

**Registrar:** console completo; texto do menu Edit antes do desfazer; cubo removido por um Ctrl+Z (sim/não); outra mudança (sim/não).


### C1. Abrir o fixture (ponte rodando)

**Objetivo:** partir de um SketchUp recém-iniciado com o fixture aberto e a ponte rodando.

1. `👤 Você (SketchUp/LayOut)`: feche o SketchUp (`File > Exit`) e abra de novo. Depois `File > Open` em
   `C:\archmcp-exp\out\archmcp_exp_fixture.skp`. Abra `Window > Ruby Console`, copie a linha `bridge listening`,
   clique em `Extensions > Architectural MCP > Bridge status`, copie a linha nova do console e cole as duas no chat.

**Esperado:** linha `Architectural MCP [info] bridge listening on 127.0.0.1:<port>`; `Bridge status` com
`commit <igual ao commit sob teste>`.


### C2. Permissões do `bridge.json` (V-006)

**Objetivo:** ver quem pode ler o arquivo que contém o token.

1. `🤖 Agente (terminal)`: rode (sem mostrar o token):

   ```powershell
   Get-Content "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json" -Raw | ConvertFrom-Json | Select-Object protocol_version, port, pid, started_at
   icacls "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"
   ```

**Esperado:** campos `protocol_version`, `port`, `pid`, `started_at` preenchidos; a ACL lista só o usuário,
SYSTEM e Administrators (ACL padrão herdada; é UNVERIFIED que isso seja aceitável: apenas registre).

### Fechamento da Parte 2

1. `👤 Você (SketchUp/LayOut)`: deixe o SketchUp **aberto** com o fixture e a ponte rodando (`Extensions > Architectural MCP > Start bridge` se ainda não religou).
   Escreva qualquer coisa que não coube nos passos (por exemplo texto do firewall), ou "nada".
2. `🤖 Agente (terminal)`: confira que cada passo da Parte 2 tem bloco no arquivo de resultados (ou o motivo de não ter rodado).
   Grave `PROGRESSO: próximo passo = Parte 3 (R1, depois C3)`.

---

## Parte 3: Ferramentas MCP (80 min)

**Quem faz:** a operadora prepara o SketchUp (abre arquivos, seleciona, mexe em painéis); o agente chama as ferramentas e registra o JSON bruto.

### Início da Parte 3: reinício R1 e retomada (obrigatório)

O servidor MCP foi registrado no A4, mas o agente só o carrega ao iniciar. Por isso, **antes de qualquer outro passo desta parte**:

1. `🤖 Agente (terminal)`: confirme que `PROGRESSO` está gravado como "Parte 3 (R1, depois C3)" e diga à operadora: "Feche esta janela do PowerShell, abra outra, digite
   `cd C:\archmcp-exp\repo` e depois `codex` (ou `claude`), e escreva: `continue o validation-pack-1 a partir da Parte 3`. Deixe o SketchUp aberto."
2. (sessão reaberta) `🤖 Agente (terminal)`: siga "Ao ser reaberto" do briefing. Confirme que as ferramentas `mcp__architectural-mcp__*` existem para você e rode
   `codex mcp list` (e `/mcp` no Codex, UNVERIFIED; com Claude Code, `claude mcp get architectural-mcp`); registre o estado como `C1 (parte MCP)` (UNVERIFIED o formato; deve indicar conectado). Se o servidor aparecer
   como falhou ou ausente: registre o texto, marque `falhou` e use "Se algo falhar".
3. Continue em C3.

### Bloco C: ponte de ponta a ponta com o cliente MCP (25 min)

**Objetivo geral:** confirmar que o servidor MCP em Python encontra o SketchUp pelo `bridge.json`, conversa com a
extensão, compara versões e se recupera de saída normal, morte do SketchUp e build ausente.

**Como o agente chama as ferramentas.** A partir de agora o agente é o cliente MCP. Em cada chamada, use a ferramenta
`mcp__architectural-mcp__<nome>` **uma única vez**, sem outros comandos, e registre o JSON bruto (ou o erro
bruto, com `code` e mensagem), sem resumo. Se a operadora precisar aprovar a chamada, ela responde "Yes" (as
ferramentas são de somente leitura).


### C3. Commits iguais (V-002, V-020)

**Objetivo:** confirmar que servidor Python, extensão e checkout estão na mesma versão.

1. `🤖 Agente (terminal)`: chame `server_info` e registre o JSON.
2. `🤖 Agente (terminal)`: chame `sketchup_get_model_info` (abre a conexão com a ponte) e registre o JSON.
3. `👤 Você (SketchUp/LayOut)`: no Ruby Console, existe uma linha `Architectural MCP [info] client connected`? Cole-a no chat.
4. `🤖 Agente (terminal)`: compare o `commit` do `server_info` com o commit do `Bridge status` (C1) e com o commit sob teste;
   os três devem ser iguais e `dirty` deve ser `false`.
5. `🤖 Agente (terminal)`: procure um `WARNING` de versão ou commit no log MCP do cliente (formato
   `extension/server mismatch: ...`). O local do log é UNVERIFIED: tente localizar, só lendo, a pasta de log MCP do
   cliente (Codex agora, ou Claude Code; provavelmente sob `$env:LOCALAPPDATA`; procure por arquivos recentes que citem `architectural-mcp`) e
   procurar `mismatch`. Se não achar, registre "log não encontrado". Nunca registre trechos que contenham o token.

**Esperado:** `server_info` devolve `name` `architectural-mcp`, `version`, `commit` igual ao commit sob teste,
`dirty` `false`, `protocol` `mcp`; `sketchup_get_model_info` devolve JSON (não erro); o console do SketchUp mostra
`client connected`; sem `WARNING`.

### C4. Responsividade em repouso (V-002, V-003)

**Objetivo:** confirmar que a ponte não trava o SketchUp com a conexão aberta e ociosa.

1. `👤 Você (SketchUp/LayOut)`: por 30 segundos, sem fazer nada no chat, gire o modelo (Orbit), dê zoom e abra menus no SketchUp. Depois diga: travou ou engasgou? Algum erro apareceu no Ruby Console?
2. `🤖 Agente (terminal)`: depois dos 30 s, chame `sketchup_get_model_info` de novo e registre o JSON e o tempo aproximado da resposta.

**Esperado:** nenhuma travada no SketchUp; a segunda chamada responde em poucos segundos; nenhum erro no Ruby Console.

### C5. Sair remove o `bridge.json` (V-008)

**Objetivo:** confirmar que `onQuit` apaga o `bridge.json` e que o cliente recebe `bridge_unavailable`.

1. `👤 Você (SketchUp/LayOut)`: `File > Exit` no SketchUp (se perguntar se salva, "No"). Escreva `feito`.
2. `🤖 Agente (terminal)`: `Test-Path "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"`.
3. `🤖 Agente (terminal)`: chame `sketchup_get_model_info` e registre o erro bruto.

**Esperado:** `Test-Path` imprime `False`. A chamada falha com código `bridge_unavailable` e mensagem
`bridge runtime file not found at ...; start the bridge in SketchUp`.

### C6. Arquivo obsoleto (stale) (V-010)

**Objetivo:** confirmar que um `bridge.json` de um SketchUp morto é detectado e que o cliente reconecta depois.

1. `👤 Você (SketchUp/LayOut)`: abra o SketchUp (não use `File > Exit` depois; o agente vai encerrá-lo). Escreva `feito`.
2. `🤖 Agente (terminal)`: rode (o `Stop-Process` é só neste passo; mata o SketchUp de propósito):

   ```powershell
   Test-Path "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"
   Stop-Process -Name SketchUp -Force
   Test-Path "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"
   powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
   ```
3. `🤖 Agente (terminal)`: chame `sketchup_get_model_info` e registre o erro bruto.
4. `👤 Você (SketchUp/LayOut)`: abra o SketchUp de novo e reabra `C:\archmcp-exp\out\archmcp_exp_fixture.skp`
   (se o SketchUp oferecer recuperar um arquivo, diga o texto e escolha não recuperar). Escreva `feito`.
5. `🤖 Agente (terminal)`: chame `sketchup_get_model_info` de novo. Se não reconectar, registre e peça um
   reinício como R1 (`continue o validation-pack-1 a partir de C7`), depois de gravar a observação.

**Esperado:** `True`, depois `True` (arquivo obsoleto). O status mostra `bridge.json: port ..., pid ... (NOT running: stale file), started_at ...`.
A chamada falha com `bridge_unavailable` e mensagem `bridge runtime file is stale: process <pid> is not running`. Depois de reabrir, a chamada
funciona (reconexão; o SketchUp substitui o arquivo obsoleto).

### C7. `build_info.json` ausente (V-020)

**Objetivo:** confirmar que sem `build_info.json` a extensão reporta commit `unknown` e o servidor avisa.
Este passo tem três reinícios (R2, R3, R4), porque o agente é o cliente MCP e o servidor Python trava o `.venv`. No Modo Codex, R3 e R5 são feitos pela operadora (ver Modo Codex) e o R4 é dispensado.

1. `👤 Você (SketchUp/LayOut)`: feche o SketchUp (`File > Exit`). Escreva `feito`.
2. `🤖 Agente (terminal)`: apague o arquivo:

   ```powershell
   Remove-Item "$env:APPDATA\SketchUp\SketchUp 2025\SketchUp\Plugins\architectural_mcp\build_info.json"
   ```

   Grave `PROGRESSO: próximo passo = C7 passo 3` e peça o reinício **R2** (reabrir em `C:\archmcp-exp\repo`;
   frase `continue o validation-pack-1 a partir de C7 passo 3`).
3. (depois de R2) `👤 Você (SketchUp/LayOut)`: abra o SketchUp, abra `C:\archmcp-exp\out\archmcp_exp_fixture.skp`,
   clique em `Extensions > Architectural MCP > Bridge status` e cole a linha nova do Ruby Console no chat.
4. `🤖 Agente (terminal)`: chame `sketchup_get_model_info` e registre o JSON. Procure no log do cliente o aviso
   (formato `extension/server mismatch: commit cannot be compared (extension 'unknown', server '<commit>')`; local
   do log UNVERIFIED, como no C3 passo 5).
5. `👤 Você (SketchUp/LayOut)`: feche o SketchUp. Escreva `feito`. Depois o agente grava
   `PROGRESSO: próximo passo = C7 passo 5` (Modo Codex: `C7 passo 6`) e pede o reinício **R3** (com Claude Code: reabrir em `C:\archmcp-exp`, **não** em
   `repo`; frase `continue o validation-pack-1 a partir de C7 passo 5`).

   **R3 no Modo Codex (a operadora executa a reinstalação):** o agente diz: "Feche o Codex (`/quit` ou Ctrl+C). Abra um PowerShell comum, cole esta linha,
   espere terminar e copie toda a saída:

   ```powershell
   cd C:\archmcp-exp\repo; powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterCodex
   ```

   Depois abra `codex` em `C:\archmcp-exp\repo` e escreva: `continue o validation-pack-1 a partir de C7 passo 6`, colando a saída."
   O agente grava a saída colada (esperado: termina com `Done. Extension version X, commit <7 caracteres>.`) e segue para o passo 7
   (o R4 é dispensado, pois o Codex já foi reaberto em `repo`).
6. (com Claude Code, depois de R3) `🤖 Agente (terminal)`: `cd C:\archmcp-exp\repo` e restaure a instalação:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude -RegisterCodex
   ```

   Grave `PROGRESSO: próximo passo = D1.1` e peça o reinício **R4** (Modo Codex: dispensado; reabrir em `C:\archmcp-exp\repo`; frase
   `continue o validation-pack-1 a partir de D1.1`).
7. (depois de R4) `👤 Você (SketchUp/LayOut)`: abra o SketchUp e abra `C:\archmcp-exp\out\archmcp_exp_fixture.skp`,
   para o bloco D. Escreva `feito`.

**Esperado:** `Bridge status` imprime `commit unknown`; a chamada funciona; aviso de incompatibilidade no log
(esperado, local UNVERIFIED); o reinstalar termina com `Done. Extension version X, commit <7 caracteres>.`


---

### Bloco D: ferramentas de leitura do SketchUp (60 min)

**Objetivo geral:** conferir, contra o que a operadora vê no SketchUp, o resultado de cada ferramenta de leitura
(`sketchup_get_model_info`, `sketchup_list_scenes`, `sketchup_list_tags`, `sketchup_get_selection`,
`sketchup_get_entity`) no cliente MCP: D1 (o próprio agente; no Modo Codex, o Codex) e D2 (rodada separada do Codex, **pular no Modo Codex**).

Fatos do fixture (de `experiments/fixture/generate_fixture.rb`): seis grupos no nível superior (`wall_south`,
`wall_north`, `wall_west`, `wall_east`, `door`, `window`) mais um plano de corte; extensões da caixa em metros
x 0 a 8, y 0 a 6,05, z 0 a 3; cenas `Plan`, `Elevation`, `Section`, todas ortográficas; uma tag, a padrão
`Untagged`. Valores marcados UNVERIFIED dependem do comportamento do SketchUp: registre o que for visto.

### D1. Cliente = o agente atual (Codex no Modo Codex; Claude Code quando houver) chama as ferramentas

Mesma regra do bloco C: cada chamada é uma única vez e o JSON bruto é registrado.

**D1.1. Lista de ferramentas; `eval_ruby` ausente**

**Objetivo:** confirmar que o servidor expõe exatamente as seis ferramentas esperadas e que `eval_ruby` está desligado.

1. `🤖 Agente (terminal)`: liste os nomes exatos das ferramentas do servidor `architectural-mcp` que você enxerga (sem executar nenhuma).
   Se necessário, confirme com `codex mcp list` (ou `claude mcp get architectural-mcp` com Claude Code).
2. `🤖 Agente (terminal)`: `Test-Path "$env:APPDATA\ArchitecturalMCP\config.json"` (esperado `False`).

**Esperado:** exatamente `server_info`, `sketchup_get_model_info`, `sketchup_list_scenes`, `sketchup_list_tags`,
`sketchup_get_selection`, `sketchup_get_entity`. `eval_ruby` **não** aparece.

**D1.2. `server_info`**

**Objetivo:** confirmar identidade e versão do servidor a partir do cliente (também mostra que `uv` é encontrado a partir do cliente, V-022).

1. `🤖 Agente (terminal)`: chame `server_info`.

**Esperado:** `{name: "architectural-mcp", version, commit: <commit sob teste>, dirty: false, protocol: "mcp"}`.

**D1.3. `sketchup_get_model_info`, três estados (V-024)**

**Objetivo:** conferir contagens, unidades, limites e `modified` em modelo novo, modelo salvo e modelo modificado.

1. `👤 Você (SketchUp/LayOut)` (a, vazio, milímetros): `File > New` e, na tela de modelos, escolha um modelo em
   **milímetros** (o nome varia; diga qual escolheu). `Edit > Select All`, `Edit > Delete`. Se o SketchUp
   perguntar se salva o modelo anterior, "No". Escreva `feito`.
   `🤖 Agente (terminal)`: chame `sketchup_get_model_info` (rótulo `a`).
2. `👤 Você (SketchUp/LayOut)`: repita com um modelo em **metros** (`File > New`, modelo em metros, `Select All`, `Delete`). `feito`.
   `🤖 Agente (terminal)`: chame `sketchup_get_model_info` (rótulo `a-metros`).
3. `👤 Você (SketchUp/LayOut)` (b, fixture salvo): `File > Open` em `C:\archmcp-exp\out\archmcp_exp_fixture.skp` (descarte o modelo vazio). `feito`.
   `🤖 Agente (terminal)`: chame `sketchup_get_model_info` (rótulo `b`).
4. `👤 Você (SketchUp/LayOut)` (c, modificado): no fixture, desenhe uma linha com a ferramenta Line (`Draw > Lines > Line`,
   clique em dois pontos no chão). **Não salve.** `feito`.
   `🤖 Agente (terminal)`: chame `sketchup_get_model_info` (rótulo `c`).
5. `👤 Você (SketchUp/LayOut)`: pressione `Ctrl+Z` e escreva `feito`. `🤖 Agente (terminal)`: chame de novo (rótulo
   `c-depois-do-undo`); registre se `modified` voltou a `false`. Não salve o fixture.

**Esperado:**
- (a): `path` `""`, `entities` 0, `bounds_m` `null`, `scenes` 0, `modified` (registre: o valor de um modelo nunca salvo é UNVERIFIED), `length_unit` `"millimeters"`
  (ou o do modelo); no modelo em metros, `"meters"`. Registre também `length_precision` e `sketchup_version`.
- (b): `path` termina em `archmcp_exp_fixture.skp`, `modified` `false`, `entities` 7 (6 grupos mais o plano de corte; UNVERIFIED), `scenes` 3, `tags` 1,
  `bounds_m` com min cerca de (0, 0, 0) e max cerca de (8, 6.05, 3) (UNVERIFIED: o plano de corte pode ampliar).
- (c): `modified` `true`, `entities` 8.

**D1.4. Cenas do fixture (V-025, V-028 parcial, V-029)**

**Objetivo:** conferir ordem, câmera, estado de corte e classificação (`kind`) das três cenas do fixture.

1. `👤 Você (SketchUp/LayOut)`: reabra o fixture (`File > Open` em `C:\archmcp-exp\out\archmcp_exp_fixture.skp`, descartando alterações). `feito`.
2. `🤖 Agente (terminal)`: chame `sketchup_list_scenes`.
3. `👤 Você (SketchUp/LayOut)`: abra `Window > Scenes` e responda: quais abas de cena aparecem no topo, em que ordem?
   A cena `Section` mostra um corte (plano de seção ativo)? As cenas `Plan` e `Elevation` parecem ortográficas (sem perspectiva)?
   O agente compara com cada `kind`, a ordem e o estado de corte (V-029, V-025).

**Esperado:** `scenes` nesta ordem, com `index` 1, 2, 3:

| index | name | perspective | direction (x, y, z) | kind | section_planes_saved / section_active | hidden_tags |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Plan | false | (0, 0, -1) | plan | false / false | [] |
| 2 | Elevation | false | (0, 1, 0) | elevation | false / false | [] |
| 3 | Section | false | (-1, 0, 0) | section | true / true | [] |

`stores_camera` `true` em todas. `selected_index`: registre (UNVERIFIED). `eye` e `target` podem diferir do gerador porque
`zoom_extents` roda depois da câmera; o que importa é a direção.

**D1.5. Cópia de trabalho (as modificações só acontecem aqui)**

**Objetivo:** criar um modelo com tags em pastas, tag escondida em uma cena, cena sem câmera e um componente, para os testes seguintes. Sem chamada de ferramenta neste passo.

1. `👤 Você (SketchUp/LayOut)`: no fixture: `File > Save As` em `C:\archmcp-exp\out\archmcp_exp_pack1_work.skp`. Daqui em diante trabalhe só nessa cópia.
2. `👤 Você (SketchUp/LayOut)`: no painel Tags (`Window > Tags`): acrescente a tag `Pack1Tag`; acrescente a pasta `Pack1Folder`,
   dentro dela a pasta `Sub`, e dentro desta a tag `Pack1TagNested`.
3. `👤 Você (SketchUp/LayOut)`: atribua `Pack1Tag` ao grupo da parede sul: selecione-o e, em `Window > Entity Info`, escolha a tag no campo Tag.
4. `👤 Você (SketchUp/LayOut)`: clique na aba da cena `Elevation`, desmarque a visibilidade de `Pack1Tag` no painel Tags, no painel
   Scenes clique em Update (com "Visible tags" marcado) e depois clique na aba da cena `Plan`.
5. `👤 Você (SketchUp/LayOut)`: acrescente a cena `Pack1NoCamera`: mude a vista com o mouse, painel Scenes > Add scene; nas
   propriedades da cena desmarque "Camera location"; mude a vista de novo e clique em Update.
6. `👤 Você (SketchUp/LayOut)`: clique com o botão direito no grupo da parede leste > `Make Component`, nome `Pack1Comp`.
7. `👤 Você (SketchUp/LayOut)`: `File > Save` (nessa cópia). Responda: quantas abas de cena existem (esperado 4) e quantas tags (não
   pastas) o painel Tags lista (esperado 3)? Algum nome de menu foi diferente do descrito? Alguma dificuldade?

**Esperado:** a cópia salva com 4 cenas, 3 tags, o componente `Pack1Comp` no lugar da parede leste.

**D1.6. `sketchup_list_tags` (V-030)**

**Objetivo:** conferir nomes, visibilidade e caminho de pasta das tags contra o painel Tags.

1. `🤖 Agente (terminal)`: chame `sketchup_list_tags`.
2. `👤 Você (SketchUp/LayOut)`: leia ao agente os nomes das tags e pastas do painel Tags, na ordem em que aparecem, e se todas estão visíveis.

**Esperado:** `tags` contém `Untagged` (`visible` `true`, `folder` `null`), `Pack1Tag` (`visible` `true`, `folder` `null`) e
`Pack1TagNested` (`folder` `Pack1Folder/Sub`). A ordem é a do modelo.

**D1.7. `sketchup_list_scenes` na cópia de trabalho (V-026, V-027, V-028)**

**Objetivo:** conferir `hidden_tags`, a ordem das cenas e o comportamento de uma cena sem câmera salva.

1. `🤖 Agente (terminal)`: chame `sketchup_list_scenes`.
2. `👤 Você (SketchUp/LayOut)`: leia ao agente a ordem das abas de cena. Depois clique na aba `Pack1NoCamera` e diga se
   a vista é igual à vista atual de antes do clique ou a outra mais antiga.

**Esperado:** 4 cenas na mesma ordem do painel Scenes (Plan, Elevation, Section, Pack1NoCamera, `index` 1 a 4).
`Elevation.hidden_tags` = `["Pack1Tag"]`; as outras `[]`. Para `Pack1NoCamera` (`stores_camera` `false`), registre `camera` e diga se
é igual à vista atual ou a uma antiga (UNVERIFIED; esperado um valor não armazenado).

**D1.8. `sketchup_get_selection` com 0, 1 e vários (V-032)**

**Objetivo:** conferir a seleção vazia, com uma entidade e com várias, e anotar os `persistent_id`.

1. `👤 Você (SketchUp/LayOut)` (0): `Edit > Select None`. `feito`. `🤖 Agente (terminal)`: chame `sketchup_get_selection` (rótulo `0`).
2. `👤 Você (SketchUp/LayOut)` (1): clique na parede sul. `feito`. `🤖 Agente (terminal)`: chame (rótulo `1`) e **anote o `persistent_id` da parede sul**.
3. `👤 Você (SketchUp/LayOut)` (vários): selecione a parede oeste, a parede norte e o componente (a parede leste), segurando `Shift`. `feito`.
   `🤖 Agente (terminal)`: chame (rótulo `vários`) e **anote o `persistent_id` do componente**.

**Esperado:**
- 0: `count` 0, `truncated` `false`, `entities` `[]`.
- 1: `count` 1; `type` `"Group"`, `tag` `"Pack1Tag"`, `name` (texto ou `null`), `persistent_id` inteiro, `bounds_m` com min cerca de (0, 0, 0) e max cerca de (8, 0.2, 3).
- vários: `count` 3, tipos `Group`, `Group`, `ComponentInstance`; `tag` `"Untagged"` (ou `null`; registre), `truncated` `false`.

**Registrar:** os três resultados rotulados e os dois `persistent_id` (usados no D1.9 e no D2.7).

**D1.9. `sketchup_get_entity` (V-031, V-032, V-033)**

**Objetivo:** conferir o resumo de uma entidade por `persistent_id` e os erros para ids desconhecido e inválido.

1. `🤖 Agente (terminal)`: chame `sketchup_get_entity` com `persistent_id` = (id da parede sul, do D1.8).
2. `🤖 Agente (terminal)`: chame com `persistent_id` = (id do componente, do D1.8).
3. `🤖 Agente (terminal)`: chame com `persistent_id` = `999999999`.
4. `🤖 Agente (terminal)`: chame com `persistent_id` = `0`.

Não é preciso ação da operadora aqui.

**Esperado:**
- Parede sul: os mesmos campos da seleção mais `definition_name` (nome da definição do grupo; registre) e `material` `null` (sem erro).
- Componente: `type` `"ComponentInstance"`, `definition_name` `"Pack1Comp"`, `material` `null`, `bounds_m` preenchido.
- `999999999`: erro com código `not_found` e `data.persistent_id` 999999999.
- `0`: erro `invalid_params` levantado pelo servidor (`persistent_id must be a positive integer.`; o SDK ou o cliente podem recusar antes, registre o texto).

### D2. Codex (TASK-27) (pular no Modo Codex: o D1 já é a rodada do Codex)

**Objetivo:** repetir no Codex as consultas do D1 e ver que o resultado é o mesmo.

**Como o agente usa o Codex.**

1. `👤 Você (SketchUp/LayOut)`: deixe aberta a cópia `archmcp_exp_pack1_work.skp` (reabra-a se precisar, sem alterações pendentes) e faça `Edit > Select None`. `feito`.
2. `🤖 Agente (terminal)`: confirme `codex mcp list` (deve listar `architectural-mcp`; registre).
3. `🤖 Agente (terminal)`: para cada passo, rode o Codex sem interface, com o prompt do passo (de "Prompts padrão"; os prompts não têm aspas duplas):

   ```powershell
   codex exec "<prompt>"
   ```

   UNVERIFIED que `codex exec` carrega as ferramentas MCP e consegue chamá-las sem pedir aprovação. Se o Codex não enxergar
   `architectural-mcp`, ficar esperando aprovação ou falhar, registre o texto e use o **plano B**: a operadora abre uma
   janela nova do PowerShell, digita `cd C:\archmcp-exp\repo` e `codex`, e a cada passo o agente escreve o prompt
   exato para ela colar; ela aprova a chamada da ferramenta `architectural-mcp` ("Yes", só desta vez; recusa qualquer pedido de
   executar comandos ou editar arquivos) e copia a resposta do Codex de volta para o chat, que o agente registra.
4. O agente registra a resposta do Codex literalmente e compara com o D1.

**D2.1. Lista de ferramentas.** Prompt `P-LISTA`. Esperado: as seis ferramentas do D1.1; sem `eval_ruby`.

**D2.2. `server_info`.** `P-FERRAMENTA` com `NOME` = `server_info`. Esperado: `commit` igual ao commit sob teste, `dirty` `false`.

**D2.3. `sketchup_get_model_info`.** `P-FERRAMENTA`. Esperado: `path` termina em `archmcp_exp_pack1_work.skp`, `modified` `false`,
`scenes` 4, `tags` 3 (Untagged, Pack1Tag, Pack1TagNested; UNVERIFIED se pastas contam: registre).

**D2.4. `sketchup_list_scenes`.** `P-FERRAMENTA`. Esperado: igual ao D1.7.

**D2.5. `sketchup_list_tags`.** `P-FERRAMENTA`. Esperado: igual ao D1.6.

**D2.6. `sketchup_get_selection` com 0, depois 1, depois 3 selecionados.** `P-FERRAMENTA`, três vezes. Esperado: igual ao D1.8.
Antes de cada chamada, o agente pede à operadora (`👤 Você (SketchUp/LayOut)`) a seleção, e espera "feito":
(0) `Edit > Select None`; (1) a parede sul; (3) a parede oeste, a parede norte e o componente (parede leste).

**D2.7. `sketchup_get_entity` com o id da parede sul, depois `999999999`.** `P-ENTIDADE` com `<ID>` = o `persistent_id` da parede sul
anotado no D1.8 (os ids são os mesmos porque o modelo é o mesmo), e depois com `999999999`. Esperado: entidade como no D1.9; e `not_found`.

**Registrar (D2):** resposta literal de cada passo e diferenças em relação ao D1 (ou ao Claude Code, quando houver). Se usou o plano B, diga.

### D3. Mais de 500 selecionados (V-033)

**Objetivo:** confirmar que a seleção é truncada em 500 entidades e que `count` e `truncated` refletem isso.
Na cópia de trabalho; **não salve depois**.

1. `👤 Você (SketchUp/LayOut)`: com `archmcp_exp_pack1_work.skp` aberto, cole no Ruby Console e Enter (UNVERIFIED: o
   trecho acrescenta 520 pontos de construção e os seleciona). Diga o número impresso (esperado `520`):

   ```ruby
   m = Sketchup.active_model
   m.start_operation('pack1 many', true)
   520.times { |i| m.entities.add_cpoint(Geom::Point3d.new(i * 10.mm, 0, 5.m)) }
   m.commit_operation
   m.selection.clear
   m.selection.add(m.entities.to_a.last(520))
   puts m.selection.size
   ```
2. `🤖 Agente (terminal)`: chame `sketchup_get_selection` e registre `count`, `truncated` e quantos itens tem a lista `entities`
   (resumo curto, mais o erro bruto se houver). Registre se houve erro porque pontos de construção não têm `name` (V-032).
3. `👤 Você (SketchUp/LayOut)`: `File > Exit` no SketchUp e **descarte** as alterações ("Don't Save"/"No"). `feito`.
4. Se o trecho do passo 1 falhar: `👤` desenhe um círculo de 600 segmentos (ferramenta Circle, digite `600s` e Enter), `Edit > Select All`,
   e `🤖` chame a ferramenta de novo.

**Esperado:** `count` 520, `truncated` `true`, `entities` com exatamente 500 itens.

**Ao final da Parte 3:** `🤖 Agente (terminal)`: grave `PROGRESSO: próximo passo = E1` e peça o reinício **R5**
(reabrir em `C:\archmcp-exp`, **não** em `repo`; frase `continue o validation-pack-1 a partir de E1`). Antes disso,
a operadora fecha o SketchUp, o LayOut e qualquer janela do Codex.

**R5 no Modo Codex (a operadora executa o reset):** o agente diz: "Feche o Codex (`/quit` ou Ctrl+C). Abra um PowerShell comum, cole esta linha, espere
terminar e copie toda a saída:

```powershell
cd C:\archmcp-exp\repo; powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
```

Depois abra `codex` em `C:\archmcp-exp\repo` e escreva: `continue o validation-pack-1 a partir de E1`, colando a saída." O agente grava a saída
colada; o reset do E1 passo 1 é repetido e deve ser idempotente (`Removed 0 item(s)`).

---

## Parte 4: Reset final (25 min)

**Quem faz:** o agente roda os scripts; a operadora instala o `.rbz` no SketchUp (E1) e confere o SketchUp (E3).

**Objetivo geral:** validar o caminho de instalação por pacote (`.rbz`) e deixar a máquina limpa.
SketchUp e LayOut fechados. O agente desta sessão foi reaberto depois do reset (R5; no Modo Codex, depois do reset feito pela operadora), então não segura o `.venv`.

### E1. Instalação por pacote e reset (V-020, V-023)

**Objetivo:** confirmar que o `.rbz` instala na mesma pasta Plugins, carrega e traz o próprio `build_info.json`.

1. `🤖 Agente (terminal)`: `cd C:\archmcp-exp\repo` e rode:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -Rbz
   uv run python scripts\build_rbz.py
   ```
2. `👤 Você (SketchUp/LayOut)`: abra o SketchUp, `Extensions > Extension Manager`, clique no botão `Install Extension`, escolha
   `C:\archmcp-exp\repo\build\architectural_mcp-<version>.rbz` (o agente diz o nome exato do arquivo) e reinicie o SketchUp se pedido.
   Se aparecer aviso de extensão não identificada, copie o texto e aceite o carregamento (UNVERIFIED). `feito`.
3. `🤖 Agente (terminal)`: confira os arquivos na pasta Plugins (V-023):

   ```powershell
   Get-ChildItem "$env:APPDATA\SketchUp\SketchUp 2025\SketchUp\Plugins" | Where-Object Name -like 'architectural_mcp*'
   ```
4. `👤 Você (SketchUp/LayOut)`: o menu `Extensions > Architectural MCP` existe? Clique em `Bridge status` e cole a linha do Ruby Console no chat
   (o commit deve ser igual ao commit sob teste; o `.rbz` leva o próprio `build_info.json`, V-020). Depois feche o SketchUp.

**Esperado:** reset limpo; `install-dev.ps1 -Rbz` imprime `-Rbz: no extension files were copied into Plugins.`, avisa que nenhum `.rbz`
existe (`No .rbz found in C:\archmcp-exp\repo\build.`) e instrui a construí-lo; o build imprime `Built ...\build\architectural_mcp-<version>.rbz`
seguido da lista de arquivos; depois da instalação pelo Extension Manager, `architectural_mcp.rb` e a pasta `architectural_mcp` aparecem na pasta
Plugins, o menu existe e o commit confere.

### E2. Reset final (duas vezes) e status

**Objetivo:** deixar a máquina limpa e confirmar que nada sobrou.

1. `🤖 Agente (terminal)`: confirme que o SketchUp e o LayOut estão fechados e rode:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
   powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
   codex mcp list
   claude mcp get architectural-mcp   # pule se o Claude Code estiver ausente
   ```
2. Opcional: acrescente `-ExperimentsOutDir C:\archmcp-exp\out` ao reset para apagar os `archmcp_exp_*`. O arquivo
   `validation-pack-1-results.md` não começa com `archmcp_exp_`, então o reset não o toca; **não o apague**.

**Esperado:** a segunda execução do reset não muda nada (`Removed 0 item(s)`); o status mostra loader e pasta `absent`, `bridge.json: absent`,
`config.json absent`, `.venv: absent`, `Claude Code: not registered (exit N)` e `Codex: not registered or list failed (exit N)`;
`claude mcp get architectural-mcp` falha (só com Claude Code); `codex mcp list` não lista `architectural-mcp`. Os arquivos em `C:\archmcp-exp\out` ficam, salvo a limpeza opcional.

### E3. Sem entrada antiga (V-023)

**Objetivo:** confirmar que o SketchUp não guarda entrada obsoleta da extensão depois do reset.

1. `👤 Você (SketchUp/LayOut)`: abra o SketchUp. Olhe o menu `Extensions` e o `Extension Manager`: existe `Architectural MCP`? Feche o SketchUp.
2. `👤 Você (SketchUp/LayOut)`: se mudou a política de carga de extensões no A6, volte-a ao valor original agora
   (`Extensions > Extension Manager`, engrenagem de configurações). Diga o que fez.

**Esperado:** não existe o menu `Extensions > Architectural MCP`; o Extension Manager não tem entrada Architectural MCP.

### Encerramento

1. `🤖 Agente (terminal)`: grave `PROGRESSO: concluído` no arquivo de resultados e confira que ele existe e tem um bloco para cada passo.
2. `🤖 Agente (terminal)`: diga à operadora, em linguagem simples: "Terminamos. Envie o arquivo
   `C:\archmcp-exp\out\validation-pack-1-results.md` ao dono do projeto (e, se quiser, os arquivos
   `C:\archmcp-exp\out\archmcp_exp_04_mvp.pdf` e `.layout` e capturas de tela de qualquer janela inesperada)." Lembre-a de não enviar
   o token.


---

## Tabela de cobertura

Os IDs dos passos não mudaram com a divisão em Partes; a Parte de cada um está no "Mapa da sessão".

Todo V-ID de `docs/research/validation-pending.md` e o passo que o verifica (33 de 33).

| V-ID | Passo | V-ID | Passo |
| --- | --- | --- | --- |
| V-001 | B0 a B6 | V-018 | A4, A5, E2 (metade Codex; Claude adiada) |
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
| V-017 | A4, A5, E2 (metade Codex; Claude adiada) | | |

No Modo Codex, a metade Claude Code de V-015, V-017, V-018, V-022, V-024 a V-033 (D1 via Claude, registro Claude, `claude mcp get`) fica pendente; ver "Modo Codex (sessão atual)". Os IDs com D1 contam como cobertos pelo Codex.

Dois itens só são verificáveis em parte agora porque dependem de ferramentas do LayOut: V-013 (só no pacote 2) e a forma completa de V-028.

---

## Notas

- Hipóteses desta versão do pacote, todas UNVERIFIED: que o registro do servidor no escopo local de `repo` não carrega em sessões abertas
  em `C:\archmcp-exp`; que `codex exec` carrega e chama ferramentas MCP; que o Ruby Console aceita `Ctrl+A`/`Ctrl+C`;
  que `claude mcp get architectural-mcp` mostra o estado de conexão; que o registro do Codex é global; que `/quit`, `/mcp` e `codex mcp list` funcionam como descrito; onde Codex e Claude Code gravam o log MCP.

