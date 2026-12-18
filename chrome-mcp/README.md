# chrome-mcp

Servidor MCP `chrome` que deixa qualquer agente usar o Chrome de verdade (abas, cookies, sites
logados) pela [Playwright Extension](https://chromewebstore.google.com/detail/playwright-extension/mmlmfjhmonkocbjadbfplnigmagldckm).
Grátis e local.

## Por que não o Claude in Chrome

A extensão Claude in Chrome se liga à conta claude.ai em que está logada. Com o rodízio de contas
(`claude-auto`), a sessão cai em outra conta e o navegador some (`list_connected_browsers` volta
vazio). Codex, opencode e agy nem usam essa extensão. A Playwright Extension conversa com o agente
por uma ponte local, sem conta, então a mesma configuração vale para todos.

## Instalar

1. No Chrome, no perfil que os agentes vão usar, instale a Playwright Extension.
2. Abra a extensão e copie o token (`PLAYWRIGHT_MCP_EXTENSION_TOKEN=...`).
3. Rode `bash chrome-mcp/install.sh --from-clipboard`.

O script:

- instala o `@playwright/mcp` em `~/.local/share/mcp-servers`, se faltar;
- liga `~/.local/bin/chrome-mcp` a este diretório;
- salva o token em `~/.config/chrome-mcp/token` (chmod 600, nunca no repo);
- registra o MCP `chrome` nas contas do Claude Code (`CLAUDE_PROFILES`), no Codex, no agy e no
  opencode;
- desliga o Claude in Chrome nas contas do Claude (`claudeInChromeDefaultEnabled: false`).

Perfil do Chrome: `CHROME_MCP_PROFILE`, padrão `Profile 1`. O nome da pasta aparece em
`chrome://version`, campo "Profile Path".

## Como se comporta

- Com o token, a conexão é aprovada sozinha: trocar de conta não pede nada.
- Cada sessão abre a própria aba no Chrome, e duas sessões ao mesmo tempo funcionam.
- O Chrome precisa estar aberto.
- Codex e agy pedem aprovação para as ferramentas do MCP. No modo sem tela (`codex exec`,
  `agy -p`) a chamada é negada até você liberar: no Codex, `default_tools_approval_mode` em
  `[mcp_servers.chrome]`; no agy, `mcp(chrome)` em `permissions.allow`.

## Problemas

- **"Playwright extension did not connect"**: Chrome fechado, extensão fora do perfil configurado
  ou token trocado. Copie o token de novo e rode o install com `--from-clipboard`.

## Segurança

Todo agente com esse MCP enxerga tudo o que está logado no perfil escolhido (e-mail, banco,
cookies). Se quiser isolar, use um perfil do Chrome só para os agentes.
