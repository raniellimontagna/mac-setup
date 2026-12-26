#!/usr/bin/env bash
#
# ai-clis.sh — instala os CLIs de IA que uso, pelos canais oficiais.
# Rode manualmente:  bash ai-clis.sh
#
# Observação: eu uso o app **Orca** (instalado pelo site, ver README) como
# IDE/hub que agrupa esses agentes. O Orca apenas ENVOLVE os CLIs reais — ele
# não os instala. Rode este script para ter os CLIs reais no PATH (funcionam
# soltos e também são detectados pelo Orca).
#
set -euo pipefail

eval "$(/opt/homebrew/bin/brew shellenv)" 2>/dev/null || true
command -v fnm >/dev/null 2>&1 && eval "$(fnm env)" 2>/dev/null || true

echo "==> Claude Code (Anthropic)"
# Instalação nativa, em ~/.local/bin/claude. Não use o pacote do npm: ele cria
# uma segunda cópia, que fica para trás porque só a nativa se atualiza sozinha.
if [ -x "$HOME/.local/bin/claude" ]; then
  "$HOME/.local/bin/claude" update
else
  curl -fsSL https://claude.ai/install.sh | bash
fi

echo "==> Codex (OpenAI)"
npm install -g @openai/codex

echo "==> Antigravity CLI (Google) — comando agy"
# Substitui o Gemini CLI, que parou de atender planos individuais (AI Pro/Ultra)
# em 18/06/2026. Instalador oficial; binário vai para ~/.local/bin/agy.
# Login: rode `agy` e entre com a conta Google no navegador (fica no Keychain).
command -v agy >/dev/null 2>&1 && agy update || curl -fsSL https://antigravity.google/cli/install.sh | bash

echo "==> opencode (SST)"
npm install -g opencode-ai

echo ""
echo "==> Rodando scripts de pós-instalação"
# O npm 11 bloqueia postinstall por padrão (allowlist "trusted identity"), então
# disparamos manualmente os scripts nativos/necessários dos pacotes globais.
GROOT="$(npm root -g)"
run_pi() { # <dir> <comando> <nome>
  if [ -d "$1" ]; then
    ( cd "$1" && eval "$2" ) >/dev/null 2>&1 && echo "  ✅ $3" || echo "  ⚠️ $3 (rode manualmente se der problema)"
  fi
}
run_pi "$GROOT/opencode-ai" "node ./postinstall.mjs" "opencode"

echo ""
echo "Instalados. Versões:"
for c in claude codex agy opencode; do
  command -v "$c" >/dev/null 2>&1 && printf "  %-9s %s\n" "$c" "$($c --version 2>/dev/null | head -1)" || printf "  %-9s (rode 'hash -r' ou reabra o terminal)\n" "$c"
done

echo ""
echo "Dica: como os globais do npm ficam atrelados à versão do Node (fnm),"
echo "rode este script de novo se trocar a versão default do Node."
