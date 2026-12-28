# playwright-cli

Navegador para agentes pelo terminal, com o [CLI oficial do Playwright](https://github.com/microsoft/playwright-cli).
Substitui os MCPs `playwright` e `chrome` no Claude Code.

## Por que não os MCPs

Cada sessão do Claude sobe um servidor para cada MCP, mesmo sem abrir página. Em 28/12/2026 eram
24 processos e cerca de 1,5 GB. O CLI só ocupa memória com uma página aberta.

## Instalar

```sh
bash playwright-cli/install.sh
```

O script instala a versão fixada em `~/.local/share/playwright-cli`, cria os comandos em
`~/.local/bin` e liga a skill `navegador` em `~/.claude/skills`.

- `playwright-cli`: navegador isolado, sem janela, usando o Google Chrome instalado.
- `chrome-cli`: o Chrome real, já logado, pela Playwright Extension. Usa o token e o perfil do
  [`chrome-mcp`](../chrome-mcp/). Para outro perfil: `CHROME_MCP_PROFILE` e `CHROME_MCP_TOKEN_FILE`.

## O que o wrapper acrescenta

- **Sessão própria por agente.** As sessões do CLI são globais. O nome sai de `CLAUDE_CODE_SESSION_ID`.
- **Encerramento em 10 minutos sem uso.** Mude com `PLAYWRIGHT_MCP_IDLE_TIMEOUT` (ms).
- **Arquivos fora dos repos**, em `~/.cache/playwright-cli`. São apagados no `close`.
- **`close-all` e `kill-all` recusados**, porque derrubam as sessões dos outros.
- **No Chrome real**, cookies, armazenamento, cabeçalhos, `run-code` e gravações recusados. É proteção
  contra descuido, não uma sandbox: quem tem Bash consegue chamar o CLI direto.

## Tirar os MCPs de uma conta

```sh
CLAUDE_CONFIG_DIR=~/.claude-contato claude mcp remove playwright -s user
CLAUDE_CONFIG_DIR=~/.claude-contato claude mcp remove chrome -s user
```

O `chrome-mcp/install.sh` registra o MCP de novo em todas as contas. Se precisar rodá-lo, limite com
`CLAUDE_PROFILES`.

## Voltar atrás

```sh
CLAUDE_CONFIG_DIR=~/.claude-contato claude mcp add chrome -s user -- ~/.local/bin/chrome-mcp
CLAUDE_CONFIG_DIR=~/.claude-contato claude mcp add playwright -s user -- \
  node ~/.local/share/mcp-servers/node_modules/@playwright/mcp/cli.js
```

## Testar depois de atualizar

```sh
playwright-cli open https://example.com && playwright-cli find Domain && playwright-cli close
chrome-cli open https://github.com && chrome-cli close
chrome-cli cookie-list   # tem que recusar
```
