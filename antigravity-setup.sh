#!/usr/bin/env bash
#
# antigravity-setup.sh — prepara o Antigravity CLI (`agy`), que substituiu o
# Gemini CLI para planos individuais (AI Pro/Ultra) em 18/06/2026.
# Idempotente. Requer o ai-clis.sh antes (precisa do `agy`).
#
#   1) Skills: symlinks de ~/.agents/skills em ~/.gemini/antigravity-cli/skills
#      (pasta que só o agy CLI lê). Pula gsd-*, que dependem do runtime do
#      Claude/Codex.
#   2) ai-memory (se instalado): hooks de captura (junto com os do Orca, sem
#      apagar), skills próprias e o MCP na porta 49375.
#   3) MCP cloudflare-api (sem chave; pede OAuth no primeiro uso dentro do agy).
#
# Fica de fora (manual, tem caminho ou chave local):
#   - ~/.gemini/GEMINI.md — regras globais, espelho do ~/.codex/AGENTS.md.
#   - MCPs com wrapper local (firecrawl, dokploy, executor, playwright):
#     `agy mcp add <nome> <comando>` copiando do ~/.codex/config.toml.
#
# Login: rode `agy` e entre com a conta Google no navegador (fica no Keychain).
# Para trocar de conta: `/logout` dentro do agy e rode `agy` de novo.
#
set -uo pipefail

if ! command -v agy >/dev/null 2>&1; then
  echo "agy não encontrado. Rode antes: bash ai-clis.sh" >&2
  exit 1
fi

SRC="$HOME/.agents/skills"
DEST="$HOME/.gemini/antigravity-cli/skills"
mkdir -p "$DEST"

echo "==> Skills de $SRC → agy"
n=0
if [ -d "$SRC" ]; then
  for skill in "$SRC"/*/; do
    skill="${skill%/}"
    name="$(basename "$skill")"
    [ -f "$skill/SKILL.md" ] || continue
    case "$name" in gsd-*) continue ;; esac
    # Não mexe em skill instalada por outro caminho (ex.: ai-memory, hyperframes
    # do skills.sh): só cria link novo ou re-aponta um que já vinha de $SRC.
    if [ -e "$DEST/$name" ] || [ -L "$DEST/$name" ]; then
      case "$(readlink "$DEST/$name")" in "$SRC"/*) ;; *) continue ;; esac
    fi
    ln -sfn "$skill" "$DEST/$name"
    n=$((n + 1))
  done
  echo "  ✅ $n skills ligadas"
else
  echo "  ⚠️  $SRC não existe (rode o skills-sh-install.sh / agent-toolkit antes)"
fi

echo ""
echo "==> ai-memory"
if command -v ai-memory >/dev/null 2>&1; then
  ai-memory install-hooks --agent antigravity-cli --apply >/dev/null 2>&1 \
    && echo "  ✅ hooks" || echo "  ⚠️  hooks (rode: ai-memory install-hooks --agent antigravity-cli --apply)"
  ai-memory install-skills --scope global --agent antigravity >/dev/null 2>&1 \
    && echo "  ✅ skills" || echo "  ⚠️  skills (rode: ai-memory install-skills --agent antigravity)"
  agy mcp add --type http ai-memory "${AI_MEMORY_SERVER_URL:-http://127.0.0.1:49375}/mcp" >/dev/null 2>&1 \
    && echo "  ✅ MCP" || echo "  ⚠️  MCP"
  echo "  Obs.: o agy não tem evento de fim de sessão; para fechar na hora:"
  echo "        ai-memory finalize-session --agent antigravity-cli"
else
  echo "  ⚠️  ai-memory não instalado — pulando"
fi

echo ""
echo "==> MCP cloudflare-api"
agy mcp add --type http cloudflare-api https://mcp.cloudflare.com/mcp >/dev/null 2>&1 \
  && echo "  ✅ (autorize no primeiro uso dentro do agy)" || echo "  ⚠️  falhou"

echo ""
echo "MCPs no agy:"
agy mcp list 2>/dev/null | sed 's/^/  /'
