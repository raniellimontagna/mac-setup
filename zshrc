# ~/.zshrc — gerenciado pelo repo mac-setup (symlink)

# --- Powerlevel10k instant prompt (precisa ficar no topo) ---
# Só age se o tema estiver instalado; nada que pede input pode vir antes.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# --- PATH sem repetição: o zsh ignora pasta já presente (zshenv, instaladores) ---
typeset -U path PATH

# --- Segredos locais (NÃO versionados — ver ~/.secrets.zsh) ---
[ -f "$HOME/.secrets.zsh" ] && source "$HOME/.secrets.zsh"

# --- Homebrew (Apple Silicon) ---
if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# --- fnm (Fast Node Manager) ---
# No Mac vem do Homebrew; no Linux o instalador oficial deixa em ~/.local/share/fnm.
[ -x "$HOME/.local/share/fnm/fnm" ] && export PATH="$HOME/.local/share/fnm:$PATH"
if command -v fnm >/dev/null 2>&1; then
  eval "$(fnm env --use-on-cd)"
fi

# --- pnpm / corepack ---
if [[ $OSTYPE == darwin* ]]; then
  export PNPM_HOME="$HOME/Library/pnpm"
else
  export PNPM_HOME="$HOME/.local/share/pnpm"
fi
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

# --- Android / mobile ---
# JDK 17 (para Gradle / React Native run-android)
[ -x /opt/homebrew/opt/openjdk@17/bin/java ] && export JAVA_HOME="/opt/homebrew/opt/openjdk@17"
# Android SDK (instalado pelo Android Studio)
export ANDROID_HOME="$HOME/Library/Android/sdk"
if [ -d "$ANDROID_HOME" ]; then
  export PATH="$PATH:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$ANDROID_HOME/cmdline-tools/latest/bin"
fi

# --- Go ---
command -v go >/dev/null 2>&1 && export PATH="$PATH:$(go env GOPATH)/bin"

# --- Editor padrão ---
export EDITOR="code --wait"

# --- agent-toolkit ---
# Skills de linguagens que não uso ficam fora de qualquer reinstalação e --repair.
export SKILLS_EXCLUDE="backend/go,backend/java,backend/kotlin"

# --- Histórico melhor ---
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_ALL_DUPS
setopt SHARE_HISTORY
setopt INC_APPEND_HISTORY

# --- Oh My Zsh + Powerlevel10k (quando instalados) ---
# Instalação: ver "Oh My Zsh" no README. Sem ~/.oh-my-zsh, o fim do arquivo
# cai no fallback antigo (compinit + Starship + plugins do brew/apt).
# Carrega ANTES dos aliases abaixo: o OMZ define ls/ll próprios e os nossos
# (eza, git) precisam sobrescrever.
export ZSH="$HOME/.oh-my-zsh"
if [ -d "$ZSH" ]; then
  if type brew &>/dev/null; then
    FPATH="$(brew --prefix)/share/zsh/site-functions:${FPATH}"
  fi
  # zsh-completions entra no fpath antes do compinit que o OMZ roda
  fpath+=("${ZSH_CUSTOM:-$ZSH/custom}/plugins/zsh-completions/src")
  [ -d "$ZSH/custom/themes/powerlevel10k" ] && ZSH_THEME="powerlevel10k/powerlevel10k"
  zstyle ':omz:update' mode reminder   # avisa de update, não atualiza sozinho
  plugins=(
    git                     # aliases e completion do git
    sudo                    # Esc Esc repete o último comando com sudo
    extract                 # `x arquivo.zip|tar.gz|...` descompacta qualquer coisa
    colored-man-pages
    command-not-found       # sugere o pacote quando o comando não existe
    docker docker-compose
    you-should-use          # lembra do alias quando você digita o comando longo
    fzf-tab                 # Tab abre o fzf nas sugestões (antes dos dois abaixo)
    zsh-autosuggestions     # sugere do histórico (aceita com ->)
    zsh-syntax-highlighting # precisa ser o último plugin
  )
  source "$ZSH/oh-my-zsh.sh"
  [ -f "$HOME/.p10k.zsh" ] && source "$HOME/.p10k.zsh"
fi

# --- CLI modernas ---
# eza (ls moderno). Se não existir, cai no ls normal.
# Só com terminal na entrada: sem ele, `eza` sem caminho espera a lista de
# arquivos pela entrada padrão e trava (acontecia no shell do Claude).
if [[ -t 0 ]] && command -v eza >/dev/null 2>&1; then
  alias ls='eza --icons --group-directories-first'
  alias ll='eza -lah --icons --git --group-directories-first'
  alias lt='eza --tree --level=2 --icons'
else
  alias ll='ls -lah'
fi
# bat (cat com syntax highlight). No Ubuntu, bat e fd vêm como batcat e fdfind.
command -v bat >/dev/null 2>&1 || { command -v batcat >/dev/null 2>&1 && alias bat='batcat'; }
command -v fd >/dev/null 2>&1 || { command -v fdfind >/dev/null 2>&1 && alias fd='fdfind'; }
export BAT_THEME="ansi"
# zoxide (cd inteligente: use `z <parte-do-nome>`)
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"
# fzf (Ctrl+R histórico, Ctrl+T arquivos)
command -v fzf >/dev/null 2>&1 && source <(fzf --zsh) 2>/dev/null

# --- Aliases úteis ---
alias lg='lazygit'
alias gs='git status'
alias gc='git commit'
alias gco='git checkout'
alias gp='git push'
alias gl='git pull'
alias gd='git diff'
alias gb='git branch'
alias projetos='cd ~/Projetos'
alias ios='open -a Simulator'                    # abre o iOS Simulator
alias ios-list='xcrun simctl list devices'       # lista os simuladores

# --- Fallback sem Oh My Zsh: completion, Starship e plugins do brew/apt ---
if [ ! -d "$ZSH" ]; then
  # --- Autocompletion do git/brew ---
  if type brew &>/dev/null; then
    FPATH="$(brew --prefix)/share/zsh/site-functions:${FPATH}"
  fi
  autoload -Uz compinit && compinit

  # --- Prompt: Starship ---
  if command -v starship >/dev/null 2>&1; then
    eval "$(starship init zsh)"
  fi

  # --- Plugins do zsh ---
  # Homebrew no Mac, apt (/usr/share) no Linux.
  _zsh_plugin() {
    local d
    for d in /opt/homebrew/share /usr/share; do
      [ -f "$d/$1/$1.zsh" ] && { source "$d/$1/$1.zsh"; return; }
    done
  }
  # autosuggestions: sugere comandos do histórico (aceita com ->)
  _zsh_plugin zsh-autosuggestions
  # syntax-highlighting: colore o comando enquanto você digita.
  # IMPORTANTE: precisa ser o ÚLTIMO source do arquivo.
  _zsh_plugin zsh-syntax-highlighting
fi

# LM Studio CLI (lms)
[ -d "$HOME/.lmstudio/bin" ] && export PATH="$PATH:$HOME/.lmstudio/bin"

export PATH="$HOME/.local/bin:$PATH"

# gh multi-conta: dentro da pasta (ou da org) de trabalho usa a conta de
# trabalho; pessoal em todo o resto. Só shells interativos têm a função — a
# conta ativa do keyring fica na pessoal como default seguro para sessões
# não-interativas (scripts, IDEs, agentes).
#
# Este repo é PÚBLICO: nome de empresa, org e usuário de trabalho ficam em
# ~/.secrets.zsh (carregado lá em cima). Defina lá o que se aplicar:
#
#   WORK_PROJECT_DIR="$HOME/Projetos/empresa/<empresa>"
#   WORK_GH_ORG="<org-do-github>"
#   WORK_GH_USER="<usuario-github-de-trabalho>"
#   PERSONAL_GH_USER="<usuario-github-pessoal>"
#
# Sem essas variáveis nada quebra: tudo cai na conta pessoal.

# Só caminho — barato, roda a cada chpwd.
_is_work_dir() {
  [ -n "${WORK_PROJECT_DIR:-}" ] && [[ "$PWD" == "$WORK_PROJECT_DIR"* ]]
}
# Caminho OU remote — o `git remote` só vale a pena na chamada do gh.
_is_work_repo() {
  _is_work_dir && return 0
  [ -n "${WORK_GH_ORG:-}" ] \
    && command git remote get-url origin 2>/dev/null | grep -q "${WORK_GH_ORG}/"
}

gh() {
  # GITHUB_TOKEN é só pro npm (GitHub Packages); gh usa keyring
  local _acct="${PERSONAL_GH_USER:-}"
  if [ -n "${WORK_GH_USER:-}" ] && _is_work_repo; then
    _acct="$WORK_GH_USER"
  fi
  [ -n "$_acct" ] && env -u GITHUB_TOKEN command gh auth switch -u "$_acct" >/dev/null 2>&1
  env -u GITHUB_TOKEN command gh "$@"
}

# GitHub Packages de registry privado — o token só existe dentro da pasta de
# trabalho; fora dela a env var some para não vazar a conta de trabalho para
# ferramentas que honram GITHUB_TOKEN (gh, act, octokit...).
_work_github_token_hook() {
  if [ -n "${WORK_GH_USER:-}" ] && _is_work_dir; then
    if [ -z "${GITHUB_TOKEN:-}" ]; then
      export GITHUB_TOKEN=$(env -u GITHUB_TOKEN command gh auth token --user "$WORK_GH_USER" 2>/dev/null)
    fi
  else
    unset GITHUB_TOKEN
  fi
}
autoload -U add-zsh-hook
add-zsh-hook chpwd _work_github_token_hook
_work_github_token_hook

# AWS SSO do trabalho: os nomes das variáveis são específicos do CLI interno do
# empregador e os valores identificam a conta — os dois ficam em ~/.secrets.zsh.

# Claude Code multi-conta: cada perfil aponta para um CLAUDE_CONFIG_DIR
# próprio, então config, login, MCPs, skills/plugins e histórico ficam
# isolados. Para criar um perfil novo basta uma linha `claude_profile <nome>`
# — vira o comando `claude-<nome>` usando ~/.claude-<nome>. O segundo
# argumento (opcional) força outro diretório.
claude_profile() {
  local nome="$1" dir="${2:-$HOME/.claude-$1}"
  alias "claude-$nome"="CLAUDE_CONFIG_DIR='$dir' claude"
}
# `claude` puro = perfil pessoal. Sem este export ele usaria ~/.claude.json
# (config antiga, na raiz do home) e cairia numa terceira configuração,
# separada dos dois perfis. Os aliases sobrescrevem a variável na chamada.
export CLAUDE_CONFIG_DIR="$HOME/.claude"
claude_profile pessoal "$HOME/.claude"   # explícito; equivale ao `claude` puro
# Perfil de trabalho: o nome vem de ~/.secrets.zsh (WORK_PROFILE_NAME), porque
# identifica o empregador e este repo é público. Vira `claude-<nome>`.
[ -n "${WORK_PROFILE_NAME:-}" ] && claude_profile "$WORK_PROFILE_NAME"
# Contas extras do pessoal para rotacionar quando bate limite. Cada uma tem
# login próprio (.claude.json/.credentials.json no seu dir), mas config,
# skills, plugins, hooks e projects/ são symlinks para ~/.claude — então
# `claude-<nome> --continue` retoma a mesma sessão que estava no pessoal.
claude_profile_shared() {
  local nome="$1" dir="$HOME/.claude-$1" item
  mkdir -p -m 700 "$dir"
  for item in CLAUDE.md RTK.md settings.json agents skills plugins hooks scripts projects; do
    [ -e "$HOME/.claude/$item" ] && [ ! -e "$dir/$item" ] && ln -s "$HOME/.claude/$item" "$dir/$item"
  done
  # MCPs de usuário moram no .claude.json (junto do login): copia só na criação.
  [ ! -e "$dir/.claude.json" ] && [ -r "$HOME/.claude/.claude.json" ] && command -v jq >/dev/null &&
    ( umask 077; jq '{mcpServers}' "$HOME/.claude/.claude.json" > "$dir/.claude.json" ) 2>/dev/null
  claude_profile "$nome"
}
claude_profile_shared contato
claude_profile_shared ranielli
claude_profile_shared orca   # conta dedicada da VM orca-dev, também usável no Mac
claude_profile_shared juliano  # conta do Juliano: reservada no claude-auto (só com as outras cheias)
# No WSL (Windows) a orca-dev não é alcançável: sem leitura remota, a orca fica
# reservada fixa (o claude-auto só a usa com as outras cheias).
[ -n "${WSL_DISTRO_NAME:-}" ] && export CLAUDE_AUTO_REMOTES=""
# `claude-auto` (script deste repo, linkado em ~/.local/bin) roda nessa fila
# (pessoal → ranielli → contato → orca → juliano) e, quando a conta bate o limite, reabre
# a mesma sessão na próxima. Veja "Troca automática de conta" no README.
# `claude-seek` = Claude Code falando com a API compatível Anthropic do DeepSeek.
# Perfil isolado em ~/.claude-seek e variáveis só no escopo da chamada, então o
# `claude` normal não é afetado. A chave mora no Keychain (serviço deepseek-api-key)
# e só é lida quando o comando roda.
claude-seek() {
  local key
  key=$(security find-generic-password -s deepseek-api-key -w 2>/dev/null) || {
    echo "claude-seek: chave ausente no Keychain (serviço deepseek-api-key)" >&2
    return 1
  }
  CLAUDE_CONFIG_DIR="$HOME/.claude-seek" \
  ANTHROPIC_BASE_URL="https://api.deepseek.com/anthropic" \
  ANTHROPIC_AUTH_TOKEN="$key" \
  ANTHROPIC_MODEL="deepseek-flash[1m]" \
  ANTHROPIC_DEFAULT_FABLE_MODEL="deepseek-v4-pro[1m]" \
  ANTHROPIC_DEFAULT_OPUS_MODEL="deepseek-flash[1m]" \
  ANTHROPIC_DEFAULT_SONNET_MODEL="deepseek-flash[1m]" \
  ANTHROPIC_DEFAULT_HAIKU_MODEL="deepseek-flash" \
  CLAUDE_CODE_SUBAGENT_MODEL="deepseek-flash" \
  CLAUDE_CODE_EFFORT_LEVEL="max" \
  CLAUDE_CODE_AUTO_COMPACT_WINDOW="786432" \
  claude "$@"
}

# Codex CLI multi-conta: mesmo padrão do claude_profile, só que via CODEX_HOME
# (config.toml, auth.json, sessions e histórico ficam dentro do diretório).
# `codex_profile <nome>` vira o comando `codex-<nome>` usando ~/.codex-<nome>.
# O Codex recusa CODEX_HOME inexistente (não cria sozinho), por isso o mkdir.
codex_profile() {
  local nome="$1" dir="${2:-$HOME/.codex-$1}"
  [ -d "$dir" ] || mkdir -p "$dir"
  alias "codex-$nome"="CODEX_HOME='$dir' codex"
}
export CODEX_HOME="$HOME/.codex"
codex_profile pessoal "$HOME/.codex"     # explícito; equivale ao `codex` puro
codex_profile gui                        # conta do Gui, isolada em ~/.codex-gui
codex_profile tala                       # conta da Tala, isolada em ~/.codex-tala

# Chave do MCP do catálogo Tala: o valor mora no Keychain, não neste arquivo.
# No Linux (WSL), o mesmo valor fica em ~/.config/mcp-secrets/tala (chmod 600).
if [[ $OSTYPE == darwin* ]]; then
  export TALA_API_KEY=$(security find-generic-password -s tala-api-key -w 2>/dev/null)
else
  export TALA_API_KEY=$(cat "$HOME/.config/mcp-secrets/tala" 2>/dev/null)
fi


# Added by Antigravity IDE
export PATH="$HOME/.antigravity-ide/antigravity-ide/bin:$PATH"
export TYPESAFE_API_KEY="$(security find-generic-password -a "$USER" -s typesafe-api-key -w 2>/dev/null)"
export NODE_AUTH_TOKEN="$(security find-generic-password -a "$USER" -s NODE_AUTH_TOKEN -w 2>/dev/null)"

# ai-memory (memória compartilhada Claude/Codex): servidor LaunchAgent
# com.github.akitaonrails.ai-memory na 49375 — a 49374 padrão é do OpenCode.
export AI_MEMORY_SERVER_URL=http://127.0.0.1:49375
