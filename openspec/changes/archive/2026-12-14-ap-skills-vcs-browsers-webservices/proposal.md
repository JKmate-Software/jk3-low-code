## Why

ADA 1.11.0 (change de ada-vfs `2026-12-12-mcp-vcs-browsers-webservices`) suma al server
`jk3-<Instancia>` diez tools para tomar, enviar y liberar **métodos de webservice y browsers**, con
los mismos nombres que las del CLI: `buscar_metodos_webservice_disponibles_vcs`,
`tomar_metodo_webservice_vcs`, `enviar_metodo_webservice_vcs`, `liberar_metodo_webservice_vcs`,
`listar_metodos_webservice_tomados_vcs` y sus equivalentes `*_browser(s)_vcs`. Hasta ahora el agente
podía modificarlos (`modificar_webservice`, `modificar_browser`, sus tools de parámetros) pero no
tomarlos ni subirlos solos: los skills lo mandan a `ADA-JK3-CLI` (`jkmate-form-checkout`, guardrail
"Solo formularios") y `jkmate-apply` modifica un webservice existente sin ofrecer tomarlo antes. Un
cambio hecho así queda solo en la base local, y el próximo checkout lo pisa con la versión de la
central.

## What Changes

- **Skill nuevo `jkmate-dep-checkout`**: buscar, tomar, enviar y liberar métodos de webservice y
  browsers desde el agente, con un ok explícito por operación (mismo criterio que la sección 6 de
  `_shared/vcs-formularios.md`). Triggers: "tomá / enviá / subí / liberá el webservice (o browser) X".
  - **Sin solicitud de autorización**: el IDE de JK3 no la pide para estos objetos, y ADA tampoco.
  - **Tomar pisa la base local** con la versión de la central: la confirmación lo dice y, si el
    desarrollador ya modificó ese objeto en local sin tomarlo, se avisa que esos cambios se pierden.
  - **Tomar es el chequeo de la central**: `buscar_*_disponibles_vcs` informa la toma según la base
    local (puede mostrar libre algo que en la central tiene otro). Si lo tiene otro, `tomar_*` rechaza
    sin tocar nada y dice quién: el skill lo informa y no reintenta.
  - **Enviar sube y libera** (no se ofrece liberar después); **liberar descarta** lo no enviado. Las
    dos rechazan si el desarrollador no lo tiene tomado en la instancia.
  - **Bug heredado del IDE**: enviar un método pierde el `CAMPO_TOKEN_ACCESO` de sus parámetros. La
    confirmación de enviar lo avisa cuando algún parámetro lo usa.
- **`jkmate-apply`**: antes de la primera task que modifique un webservice o browser **existente**
  (`modificar_webservice`, `*_parametro_webservice`, `modificar_browser`, `*_parametro_entrada_browser`,
  `*_columna_salida_browser`), ofrece tomarlo con `jkmate-dep-checkout`.
- **`jkmate-archive`** (nuevo paso 8.2, después de 8.1): los métodos y browsers que el change modificó
  y siguen tomados por el desarrollador (después de enviar los formularios, que ya suben los linkeados)
  se ofrecen para enviar, cada uno con su confirmación.
- **`jkmate-form-checkout`**: el guardrail "Solo formularios" deja de remitir a `ADA-JK3-CLI` para
  webservices y browsers y remite a `jkmate-dep-checkout`. Reportes y funciones externas siguen fuera
  del agente.
- **Versión mínima de ADA para dependencias: 1.11.0**. El de formularios sigue en 1.9.0. Sin las tools
  de dependencias, los skills lo dicen en una línea y el flujo de formularios sigue igual.
- **`tools/setup-entorno.ps1`**: aviso (nunca falla) si ADA < 1.11.0, y permisos de solo lectura para
  `buscar_*_disponibles_vcs` y `listar_*_tomados_vcs`.
- **`CLAUDE.md` y `README.md`**: el skill nuevo en la lista de skills y las tools en "MCP servers".

## Capabilities

### New Capabilities

- `flujo-agente/checkout-dependencias`: tomar, enviar y liberar métodos de webservice y browsers desde
  el agente, con confirmación por operación, y su integración con `jkmate-apply` y `jkmate-archive`.

### Modified Capabilities

<!-- ninguna: checkout-formularios no cambia de comportamiento; el guardrail que remite al CLI es texto
del skill, no un requirement -->

## Impact

- **Código afectado** (skills y docs del agente, no formularios):
  - `.claude/skills/jkmate-dep-checkout/SKILL.md` (nuevo)
  - `.claude/skills/_shared/vcs-formularios.md` (sección 6: el criterio de ok vale también para
    dependencias; tabla de tools con un puntero al skill nuevo)
  - `.claude/skills/jkmate-form-checkout/SKILL.md` (guardrail "Solo formularios")
  - `.claude/skills/jkmate-apply/SKILL.md` (ofrecer tomar antes de modificar un existente)
  - `.claude/skills/jkmate-archive/SKILL.md` (paso 8.2)
  - `CLAUDE.md`, `README.md`
  - `tools/setup-entorno.ps1`
- **Tools MCP**: ninguna llamada estructural. Usa las tools nuevas de `jk3-<Instancia>` (ADA 1.11.0)
  y las existentes `modificar_webservice`, `modificar_browser`, `consultar_webservice_por_codigo`,
  `consultar_parametros_webservice`, `consultar_browser_por_nombre`.
- **BD**: sin cambios de esquema.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
