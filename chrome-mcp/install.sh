#!/usr/bin/env bash
#
# install.sh: instala o MCP "chrome" (Playwright MCP + Playwright Extension)
# para todos os agentes: contas do rodízio do Claude Code, Codex, agy e opencode.
#
# Antes: instale a Playwright Extension no perfil do Chrome que os agentes vão
# usar e copie o token que ela mostra (linha PLAYWRIGHT_MCP_EXTENSION_TOKEN=...).
#
# Uso:  bash chrome-mcp/install.sh --from-clipboard   (salva o token copiado)
#       bash chrome-mcp/install.sh                    (só registra; token já salvo)
#
# Variáveis: CLAUDE_PROFILES (pastas das contas, separadas por espaço) e
# CHROME_MCP_PROFILE (pasta do perfil do Chrome, padrão "Profile 1").
# Seguro rodar várias vezes (idempotente).
#
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
info(){ printf "\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n" "$1"; }
ok(){   printf "\033[1;32m✔\033[0m %s\n" "$1"; }
warn(){ printf "\033[1;33m⚠\033[0m %s\n" "$1"; }

BIN="$HOME/.local/bin/chrome-mcp"
CONF="$HOME/.config/chrome-mcp"
MCP_DIR="$HOME/.local/share/mcp-servers"
CLAUDE_PROFILES="${CLAUDE_PROFILES:-$HOME/.claude $HOME/.claude-contato $HOME/.claude-orca $HOME/.claude-ranielli $HOME/.claude-juliano}"

# --- 1. Playwright MCP ---
info "Playwright MCP"
if [ ! -f "$MCP_DIR/node_modules/@playwright/mcp/cli.js" ]; then
  mkdir -p "$MCP_DIR"
  npm install --prefix "$MCP_DIR" @playwright/mcp@latest >/dev/null
fi
ok "@playwright/mcp em $MCP_DIR"

# --- 2. Script ---
mkdir -p "$HOME/.local/bin"
chmod +x "$DIR/chrome-mcp"
ln -sf "$DIR/chrome-mcp" "$BIN"
ok "$BIN -> $DIR/chrome-mcp"

# --- 3. Token (nunca vai para o repo) ---
info "Token da Playwright Extension"
mkdir -p "$CONF"
chmod 700 "$CONF"
if [ "${1:-}" = "--from-clipboard" ]; then
  pbpaste | (umask 077; python3 -c '
import sys
s = sys.stdin.read().strip()
k, sep, v = s.partition("=")
token = (v if sep else s).strip().strip("\"").strip("\x27")
if not token or any(c.isspace() for c in token):
    sys.exit("clipboard sem token válido")
open(sys.argv[1], "w").write(token)
' "$CONF/token")
  ok "token salvo em $CONF/token"
elif [ -s "$CONF/token" ]; then
  ok "token já existe em $CONF/token"
else
  warn "sem token: copie o token da extensão e rode de novo com --from-clipboard"
fi

# --- 4. Claude Code (cada conta do rodízio) ---
info "Claude Code"
if command -v claude >/dev/null 2>&1; then
  for d in $CLAUDE_PROFILES; do
    [ -d "$d" ] || { warn "conta $d não existe, pulando"; continue; }
    CLAUDE_CONFIG_DIR="$d" claude mcp remove chrome -s user >/dev/null 2>&1 || true
    CLAUDE_CONFIG_DIR="$d" claude mcp add chrome -s user -- "$BIN" >/dev/null
    # Desliga o Claude in Chrome: ele só funciona na conta em que a extensão está logada.
    python3 - "$d/.claude.json" <<'EOF'
import json, os, sys
p = sys.argv[1]
c = json.load(open(p))
c["claudeInChromeDefaultEnabled"] = False
tmp = p + ".tmp-chrome-mcp"
open(tmp, "w").write(json.dumps(c, indent=2))
os.replace(tmp, p)
EOF
    ok "$(basename "$d"): MCP chrome, Claude in Chrome desligado"
  done
else
  warn "claude não encontrado, pulando"
fi

# --- 5. Codex ---
if command -v codex >/dev/null 2>&1; then
  codex mcp remove chrome >/dev/null 2>&1 || true
  codex mcp add chrome -- "$BIN" >/dev/null
  ok "Codex: MCP chrome"
fi

# --- 6. agy (Antigravity CLI) ---
if command -v agy >/dev/null 2>&1; then
  agy mcp add chrome "$BIN" >/dev/null
  ok "agy: MCP chrome"
fi

# --- 7. opencode ---
OC="$HOME/.config/opencode/opencode.jsonc"
if command -v opencode >/dev/null 2>&1; then
  mkdir -p "$(dirname "$OC")"
  [ -f "$OC" ] || echo '{ "$schema": "https://opencode.ai/config.json" }' > "$OC"
  if python3 - "$OC" "$BIN" <<'EOF'
import json, sys
p, bin_ = sys.argv[1], sys.argv[2]
try:
    c = json.load(open(p))
except json.JSONDecodeError:
    sys.exit(1)  # jsonc com comentários: edite à mão
c.setdefault("mcp", {})["chrome"] = {"type": "local", "command": [bin_], "enabled": True}
open(p, "w").write(json.dumps(c, indent=2) + "\n")
EOF
  then ok "opencode: MCP chrome"
  else warn "opencode: $OC tem comentários; adicione o MCP chrome à mão (ver README)"
  fi
fi

echo
ok "Pronto. Sessões já abertas só veem o MCP chrome depois de reabrir."
echo "  As regras para os agentes (usar o MCP chrome, não o Claude in Chrome) ficam fora do repo:"
echo "  ~/.claude/CLAUDE.md, ~/.codex/AGENTS.md e ~/.gemini/GEMINI.md."
