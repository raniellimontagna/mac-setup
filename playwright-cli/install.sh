#!/usr/bin/env bash
#
# install.sh: instala playwright-cli e chrome-cli (navegador para agentes, sem
# servidor MCP parado) e a skill "navegador" das contas do Claude Code.
#
# Antes, para o Chrome logado: chrome-mcp/install.sh já salvou o token da
# Playwright Extension em ~/.config/chrome-mcp/token. É o mesmo token.
#
# Uso:  bash playwright-cli/install.sh
# Atualizar a versão: troque VERSION, rode de novo e repita os testes do README.
# Seguro rodar várias vezes (idempotente).
#
set -euo pipefail

VERSION="0.1.27"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHARE="$HOME/.local/share/playwright-cli"
ok(){   printf "\033[1;32m✔\033[0m %s\n" "$1"; }
warn(){ printf "\033[1;33m⚠\033[0m %s\n" "$1"; }

mkdir -p "$SHARE" "$HOME/.local/bin" "$HOME/.claude/skills"
[ -f "$SHARE/package.json" ] || echo '{"name":"playwright-cli-local","private":true}' > "$SHARE/package.json"
npm install --prefix "$SHARE" --ignore-scripts --no-audit --no-fund --save-exact "@playwright/cli@$VERSION" >/dev/null
ok "@playwright/cli $VERSION em $SHARE"

chmod +x "$DIR/playwright-cli"
for name in playwright-cli chrome-cli; do
  ln -sf "$DIR/playwright-cli" "$HOME/.local/bin/$name"
  ok "~/.local/bin/$name"
done

SKILL="$HOME/.claude/skills/navegador"
if [ -e "$SKILL" ] && [ ! -L "$SKILL" ]; then
  warn "$SKILL já existe e não é link; não mexi"
else
  ln -sfn "$DIR/skill" "$SKILL"
  ok "skill navegador"
fi

[ -d "/Applications/Google Chrome.app" ] || warn "sem Google Chrome: rode 'playwright-cli install-browser chromium'"
[ -s "$HOME/.config/chrome-mcp/token" ] || warn "sem token da extensão: o chrome-cli precisa dele (ver chrome-mcp/README.md)"
