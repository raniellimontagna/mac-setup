#!/usr/bin/env bash
#
# gsd-install.sh — instala o GSD oficial (@opengsd/gsd-core) no Claude Code, só no
# projeto da pasta atual. Rode dentro do projeto (ou do worktree) e de novo para atualizar.
#
# Não instale na global: desde 26/12/2026 o GSD fica só no projeto que usa.
# Os arquivos vão para .claude/ e entram no .git/info/exclude, fora do git.
#
set -euo pipefail
eval "$(/opt/homebrew/bin/brew shellenv)" 2>/dev/null || true
command -v fnm >/dev/null 2>&1 && eval "$(fnm env)" 2>/dev/null || true

VERSAO="${GSD_VERSION:-1.25.0}"

raiz="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "❌ Rode dentro do repositório do projeto."
  exit 1
}
cd "$raiz"

exclude="$(git rev-parse --path-format=absolute --git-common-dir)/info/exclude"
mkdir -p "$(dirname "$exclude")"
touch "$exclude"
for item in .claude/.gsd-profile .claude/.gsd-staging/ '.claude/agents/gsd-*' \
  '.claude/commands/gsd-*' .claude/gsd-core/ '.claude/gsd-*.json' \
  .claude/gsd-migration-journal/ .claude/hooks/ .claude/scripts/ \
  .claude/settings.local.json; do
  grep -qxF -- "$item" "$exclude" || printf '%s\n' "$item" >>"$exclude"
done

# CLAUDE_CONFIG_DIR e CODEX_HOME mudam o destino do instalador: ficam de fora.
env -u CLAUDE_CONFIG_DIR -u CODEX_HOME \
  npx --yes "@opengsd/gsd-core@$VERSAO" --claude --local --relative-includes --no-legacy-cleanup

echo "Pronto em $raiz. Abra uma sessão nova do Claude aqui para usar o /gsd-quick e os outros."
