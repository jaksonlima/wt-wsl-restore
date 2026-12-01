#!/usr/bin/env bash
# Aplica a configuracao do Windows Terminal + WSL para restaurar abas no diretorio correto.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DISTRO="${WSL_DISTRO_NAME:-Ubuntu}"
BASHRC="$HOME/.bashrc"
MARK_BEGIN="# >>> wt-wsl-restore >>>"
MARK_END="# <<< wt-wsl-restore <<<"

die() { echo "erro: $*" >&2; exit 1; }
log() { echo "==> $*"; }

command -v wslpath >/dev/null || die "execute dentro do WSL"
command -v cmd.exe >/dev/null || die "interop com Windows desabilitado (cmd.exe indisponivel)"

LOCALAPPDATA_WIN="$(cmd.exe /c 'echo %LOCALAPPDATA%' 2>/dev/null | tr -d '\r')"
LOCALAPPDATA="$(wslpath "$LOCALAPPDATA_WIN")"

# Localiza a pasta de settings do Windows Terminal (Store, Preview ou instalacao sem pacote)
if [[ -z "${WT_DIR:-}" ]]; then
    for d in \
        "$LOCALAPPDATA/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState" \
        "$LOCALAPPDATA/Packages/Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe/LocalState" \
        "$LOCALAPPDATA/Microsoft/Windows Terminal"; do
        [[ -d "$d" ]] && { WT_DIR="$d"; break; }
    done
fi
[[ -n "${WT_DIR:-}" && -d "$WT_DIR" ]] || die "pasta do Windows Terminal nao encontrada (defina WT_DIR)"

# 1. settings.json
log "Aplicando settings.json em: $WT_DIR (distro: $DISTRO)"
if [[ -f "$WT_DIR/settings.json" ]]; then
    backup="$WT_DIR/settings.json.bak-$(date +%Y%m%d%H%M%S)"
    cp "$WT_DIR/settings.json" "$backup"
    log "Backup: $backup"
fi
sed "s/wsl.exe -d Ubuntu/wsl.exe -d $DISTRO/" "$REPO_DIR/settings.json" > "$WT_DIR/settings.json"

# 2. ~/.bashrc: emite OSC 9;9 com o diretorio atual a cada prompt
if grep -q "__wsl_osc99_cwd" "$BASHRC" 2>/dev/null; then
    log "~/.bashrc ja contem o hook OSC 9;9, nada a fazer"
else
    log "Adicionando hook OSC 9;9 ao ~/.bashrc"
    cat >> "$BASHRC" <<EOF

$MARK_BEGIN
# Informa ao Windows Terminal o diretorio atual da aba (OSC 9;9)
__wsl_osc99_cwd() {
    printf '\e]9;9;%s\e\\\\' "\$(wslpath -w "\$PWD")"
}
case "\$PROMPT_COMMAND" in
    *"__wsl_osc99_cwd"*) ;;
    *)
        PROMPT_COMMAND="\${PROMPT_COMMAND%"\${PROMPT_COMMAND##*[![:space:]]}"}"
        PROMPT_COMMAND="\${PROMPT_COMMAND%;}"
        PROMPT_COMMAND="\${PROMPT_COMMAND:+\$PROMPT_COMMAND; }__wsl_osc99_cwd"
        ;;
esac
$MARK_END
EOF
fi

# 3. Abas ja salvas com ubuntu.exe (ignora diretorio) -> migra quando o Terminal fechar
STATE="$WT_DIR/state.json"
if [[ -f "$STATE" ]] && grep -q '"ubuntu.exe"' "$STATE"; then
    dest_dir="$LOCALAPPDATA/wt-wsl-restore"
    mkdir -p "$dest_dir"
    cp "$REPO_DIR/migrate-state.ps1" "$dest_dir/"
    ps1_win="$(wslpath -w "$dest_dir/migrate-state.ps1")"
    state_win="$(wslpath -w "$STATE")"
    powershell.exe -NoProfile -Command "Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','\"$ps1_win\"','-state','\"$state_win\"','-Distro','$DISTRO'" >/dev/null
    log "Migrador de abas agendado: roda quando o Windows Terminal fechar"
fi

cat <<EOF

Pronto. Proximos passos:
  1. Feche o Windows Terminal inteiro pelo X (ou Alt+F4), nao aba por aba.
  2. Abra novamente: as abas voltam com titulo, cor e diretorio.
EOF
