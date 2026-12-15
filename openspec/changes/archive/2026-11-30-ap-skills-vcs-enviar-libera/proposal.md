## Why

ADA 1.9.0 (change de ada-vfs `2026-11-26-enviar-formulario-con-dependencias`) cambió
`enviar_formulario_vcs` para que funcione como el IDE de JK3: primero sube los webservices, browsers y
reportes linkeados al formulario que el desarrollador tiene tomados, después hace el checkin y al final
**libera todo**. Los skills de VCS de formularios siguen diciendo lo contrario: que enviar no libera,
que hay que ofrecer liberar después, y que el primer envío deja el formulario BLOQUEADO a nombre del
desarrollador en la central. Un agente que los sigue le muestra al desarrollador una confirmación con un
efecto equivocado y le ofrece liberar algo que ya no está tomado.

## What Changes

- **Confirmación de enviar**: el efecto que se muestra pasa a decir que también sube las dependencias
  linkeadas que el desarrollador tiene tomadas, que **libera** el formulario y esas dependencias en la
  central y en la local, y que para seguir editando hay que volver a tomarlo. Se recomienda enviar solo
  al terminar el trabajo sobre el formulario.
- **Después de enviar**: se informan las dependencias subidas (tipo, código, nombre, resultado) y se
  verifica que la carpeta ya no esté en `JK3-ADA/Forms/`. **BREAKING** (para el flujo del skill): ya no
  se ofrece liberar después de un envío exitoso.
- **Fallas al enviar**: el skill distingue los cuatro casos que devuelve ADA: falla una dependencia
  (formulario no subido, sigue tomado), falta `VcsWsApiKey`/`VcsWsApiSecret` con dependencias tomadas,
  no se pudieron leer los linkeos o los tomados, o el formulario subió pero alguna base no lo liberó
  (único caso en que se ofrece `liberar_formulario_vcs`).
- **Primer envío de un formulario creado**: lo da de alta en la central y lo libera; ya no queda
  BLOQUEADO a nombre del desarrollador.
- **Liberar**: queda para descartar una toma sin enviar o reintentar una liberación que el envío dejó a
  medias.
- **jkmate-archive**: ofrece solo enviar (que ya libera) los formularios del change que siguen tomados.
- **Versión mínima de ADA**: 1.9.0 en los skills, `CLAUDE.md` y el aviso de `tools/setup-entorno.ps1`.
  Con 1.8.x las tools existen pero enviar no sube dependencias ni libera: se avisa una vez que conviene
  actualizar y se mantiene el comportamiento anterior (ofrecer liberar después de enviar).

## Capabilities

### New Capabilities

<!-- ninguna -->

### Modified Capabilities

- `flujo-agente/checkout-formularios`: versión mínima 1.9.0; enviar sube dependencias tomadas y libera,
  con su confirmación y manejo de fallas; liberar deja de ofrecerse tras un envío exitoso;
  `jkmate-archive` ofrece solo enviar.
- `flujo-agente/catalogo-formularios`: el primer envío de un formulario creado lo da de alta en la
  central y lo libera.

## Impact

- **Código afectado** (skills y docs del agente, no formularios):
  - `.claude/skills/_shared/vcs-formularios.md`
  - `.claude/skills/jkmate-form-checkout/SKILL.md`
  - `.claude/skills/jkmate-form-catalogo/SKILL.md`
  - `.claude/skills/jkmate-archive/SKILL.md` (paso 8.1)
  - `.claude/skills/jkmate-apply/SKILL.md` (solo la referencia a la versión de ADA)
  - `CLAUDE.md` (sección de skills y de MCP servers)
  - `tools/setup-entorno.ps1` (aviso de versión)
- **Tools MCP**: ninguna llamada estructural; el comportamiento nuevo es de `enviar_formulario_vcs` y
  `liberar_formulario_vcs` de `jk3-<Instancia>` (ADA 1.9.0).
- **BD**: sin cambios de esquema.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
