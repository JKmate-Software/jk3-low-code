# Jk3OpenSpec

Workspace de desarrollo **JakeMate/JK3**: la plataforma Low-Code expone su base de datos como un
VFS (Virtual File System) vía un servidor MCP propio (`jk3-DESARROLLO` en [.mcp.json](.mcp.json)).
No es un repo de código tradicional — no hay build/lint/test como tal, y la fuente de verdad de
cada formulario es la base de datos, no los archivos que se ven en disco.

Ver [CLAUDE.md](CLAUDE.md) para la guía completa de cómo trabajar en este repo (capas de
planificación vs. implementación, reglas de MCP, seguridad de datos, etc.).

## Estructura

```
openspec/            # planificación spec-driven (OpenSpec): changes/, specs/
JK3-ADA/Forms/        # formularios Low-Code montados, uno por checkout de desarrollador
db-scripts/           # scripts SQL pendientes/aplicados (ver db-scripts/README.md)
docs/                 # documentación (notas de tickets, guías, resúmenes)
playwright/           # suite de testing E2E (ver docs/testing/)
```

## Setup

### Plugins de Claude Code

Este repo tiene habilitado el plugin `convenciones-jkmate` del marketplace
[Jk3PluginClaude](https://github.com/JKmate-Software/Jk3-plugin-claude) (ver
`.claude/settings.json`, clave `extraKnownMarketplaces` + `enabledPlugins`). El marketplace se
agrega solo, pero cada desarrollador tiene que instalar el plugin una vez en su sesión de Claude
Code:

```
/plugin install convenciones-jkmate@Jk3PluginClaude
```

Ver el [README de Jk3PluginClaude](https://github.com/JKmate-Software/Jk3-plugin-claude) para más
detalle sobre qué trae el plugin y cómo actualizarlo cuando cambian las skills.

### Testing (Playwright)

El toolchain (Node + `@playwright/test` + Chromium) se instala una sola vez por máquina fuera del
repo — **nunca correr `npm install` dentro de `playwright/`** (el disco está montado por WinFsp y
corrompe los paquetes). Ver `docs/testing/instalador-playwright.md` y
`docs/testing/playwright-config.md`.

## MCP servers

- **`jk3-DESARROLLO`**: VFS/API de la plataforma Low-Code (formularios, browsers, reportes,
  webservices) más acceso directo a Firebird.
- **`mcp-tickets-jakemate`**: tickets de soporte JKmate, usado por la skill `jkmate-explore`.
