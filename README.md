# wsl-acess

Faz o **Windows Terminal** reabrir as abas do **WSL** exatamente onde estavam — título, cor e diretório — tanto em **Duplicar guia** quanto ao fechar e abrir o Terminal.

## Instalação

Dentro do WSL:

```bash
git clone <url-deste-repo> wsl-acess
cd wsl-acess
./install.sh
```

Depois:

1. Feche o Windows Terminal inteiro pelo **X** (ou `Alt+F4`) — não aba por aba.
2. Abra novamente.

## O que o `install.sh` faz

| Passo | Ação |
|---|---|
| 1 | Faz backup do `settings.json` atual (`settings.json.bak-<timestamp>`) e aplica o deste repo, ajustando `wsl.exe -d <distro>` para a distro em uso (`$WSL_DISTRO_NAME`). |
| 2 | Adiciona ao `~/.bashrc` o hook que envia o diretório atual ao Terminal via sequência **OSC 9;9** (idempotente; não duplica se rodar de novo). |
| 3 | Se houver abas salvas usando `ubuntu.exe`, agenda o `migrate-state.ps1`, que corrige o `state.json` assim que o Terminal for fechado. |

## Por que funciona

São necessárias três peças:

- **`firstWindowPreference: persistedLayoutAndContent`** — o Terminal salva as abas ao fechar e as restaura ao abrir.
- **Hook OSC 9;9 no shell** — a cada prompt o bash informa ao Terminal o diretório atual (`\\wsl.localhost\<distro>\...`). Sem isso o Terminal não sabe onde a aba está.
- **Perfil com `wsl.exe -d <distro>`** — o perfil gerado pela Microsoft Store usa `ubuntu.exe`, e o gerado pelo WSL usa `--cd ~`; ambos **ignoram** o diretório informado e sempre abrem em `~`. Por isso o `settings.json` define um perfil próprio e desativa os gerados via `disabledProfileSources`.

## Arquivos

| Arquivo | Descrição |
|---|---|
| `settings.json` | Configuração do Windows Terminal (perfil Ubuntu, restauração de sessão, atalhos). |
| `install.sh` | Aplica tudo. Variáveis opcionais: `WT_DIR` (pasta do `settings.json` do Terminal). |
| `migrate-state.ps1` | Migração única das abas já salvas com `ubuntu.exe`. Log em `%TEMP%\wt-migrate-state.log`. |

## Requisitos

- Windows Terminal 1.18+ (testado na 1.25).
- WSL 2 com bash e interop habilitado (`cmd.exe` acessível).
- Distro com o nome usado em `wsl -l` (padrão `Ubuntu`).

## Limitações

- Fechar aba por aba até a janela sumir **descarta** a sessão.
- Processos em execução (servidores, `tail -f`, etc.) não são retomados — só layout, texto da tela e diretório. Para isso use `tmux` + `tmux-resurrect`/`tmux-continuum`.
- Abas abertas antes da instalação voltam em `~` na primeira vez; basta dar `cd` nelas uma vez.
- Apenas bash. Para zsh, adapte o hook usando `precmd_functions`.

## Reverter

Restaure o backup gerado pelo instalador na pasta do Terminal (`%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json.bak-*`) e remova do `~/.bashrc` o bloco entre `# >>> wt-wsl-restore >>>` e `# <<< wt-wsl-restore <<<`.
