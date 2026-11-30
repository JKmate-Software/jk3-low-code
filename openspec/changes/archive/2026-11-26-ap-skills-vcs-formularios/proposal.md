# Proposal

**Tarea JKmate:** #6929 -- Implementar integración de skills con el VCS de ADA (jkmate-form-checkout / jkmate-form-catalogo)

Origen: pedido del desarrollador (2026-11-23), sin ticket asociado. Depende de dos changes de ADA
(repo `ada-vfs`): `2026-11-23-mcp-vcs-formularios`, que agrega las tools de VCS al MCP
`jk3-<Instancia>`, y `2026-11-24-autorizacion-tomar-formularios-vcs`, que exige autorización para
tomar y agrega `solicitar_formulario_vcs`.

## Why

El checkout y checkin de formularios contra el VCS de JK3 (tomar, enviar, liberar) hoy se hace por
fuera del repo: con `ADA-JK3-CLI.exe` en una terminal o desde la interfaz de ADA. El agente que trabaja
en Jk3OpenSpec no tiene acceso a esas operaciones. Hoy el MCP `jk3-<Instancia>` solo trae inspección
de solo lectura (`tomar_formulario_inspeccion`) y alta de formularios (`crear_formulario`).

Resultado: el ciclo de un change (tomar el formulario → implementar → enviar → liberar) se corta dos
veces para que el desarrollador lo haga a mano. Por eso es fácil dejar un formulario tomado, bloqueando
a otros, o archivar un change sin haber subido los cambios a la central.

Desde ADA 1.8.0 (instalador; `ADA-JK3-FS` 1.7.0), `jk3-<Instancia>` expone `buscar_formulario_vcs`,
`solicitar_formulario_vcs`, `tomar_formulario_vcs`, `enviar_formulario_vcs` y
`liberar_formulario_vcs`. Con eso, un solo server cubre el ciclo completo, sin configuración nueva en
cada máquina. Igual que en el IDE de JK3, tomar exige una solicitud aprobada por un admin (o que el
formulario ya sea del desarrollador). Con ADA 1.7.0, tomar se salteaba esa aprobación. ADA 1.8.1
(`ADA-JK3-FS` 1.7.1) agrega que el formulario creado aparece enseguida en `JK3-ADA/Forms/` y que liberar
informa el resultado de cada base; y la corrección de `PROC_CHECKIN_FORM` en la central hace que el
primer envío de un formulario nuevo lo deje tomado por su creador, sin tener que liberarlo.

## What Changes

- **Skill nuevo `jkmate-form-checkout`** (operaciones que afectan a otros desarrolladores):
  - **Solicitar:** pide autorización para tomar, con un motivo que el desarrollador aprueba. No toma:
    la aprobación llega por la mensajería interna.
  - **Tomar:** checkout completo que marca el formulario como tomado en la central y en la local. Solo
    con la solicitud aprobada, o si el formulario ya es del desarrollador.
  - **Enviar:** checkin de los cambios locales a la central.
  - **Liberar:** suelta el formulario sin enviar.
  - Cada una se confirma explícitamente, y antes de actuar siempre se busca en la central el estado y
    el dueño del formulario.
- **Skill nuevo `jkmate-form-catalogo`** (consultas y alta local):
  - Buscar formularios en la central, con estado y quién lo tiene tomado.
  - Ver un formulario sin tomarlo (inspección).
  - Listar plantillas y módulos.
  - Crear un formulario común (vacío, sin `nombreTabla`) con confirmación. Queda tomado por el
    desarrollador y después el agente arma los controles según el change. `proceso` siempre `abm/` +
    snake_case, `modulos` obligatorio y la categoría por `categoriaVcs` (por defecto 270 = Archivo).
- **Integración sugerida en los skills existentes** (siempre ofrecida, nunca automática):
  - `jkmate-apply`, al arrancar: si un formulario del change no está montado en `JK3-ADA/Forms/`,
    ofrece tomarlo.
  - `jkmate-archive`, al cerrar: si un formulario del change sigue tomado por el desarrollador,
    ofrece enviarlo y liberarlo.
- **Versión mínima de ADA:**
  - `tools/setup-entorno.ps1` avisa (no falla) si el ADA instalado es anterior a 1.8.1.
  - Los skills detectan que faltan las tools y piden actualizar ADA.
- **Permisos:** `setup-entorno.ps1` agrega a `.claude/settings.local.json` las tools de solo lectura
  (`buscar_formulario_vcs`), con el nombre de server de cada instancia.
- **Documentación:** `CLAUDE.md` (sección "MCP servers" y lista de skills) y `README.md`.

**Fuera de alcance:**

- Checkout y checkin de browsers, webservices, reportes y funciones externas por VCS (siguen solo en
  `ADA-JK3-CLI`).
- Declarar en `.mcp.json` el MCP de `ADA-JK3-CLI`: ya no hace falta.
- Tomar o enviar de forma automática sin confirmación, en cualquier flujo.
- ABM autogenerado (`crear_formulario` con `nombreTabla`, que arma controles por la estructura de la
  tabla con `JKMT_GENERAR_ABM_ABM`) y `buscar_tablas_abm`: el formulario lo arma el agente con las
  tools de estructura.
- Consultar o notificar aprobaciones (polling) y aprobar o rechazar solicitudes desde el agente: van
  por la mensajería interna, como en el IDE.

## Capabilities

### New Capabilities

- `flujo-agente/checkout-formularios`: solicitar autorización, tomar, enviar y liberar formularios contra el VCS de JK3 desde
  el agente, con verificación previa en la central, confirmación explícita y su integración con
  `jkmate-apply`/`jkmate-archive`.
- `flujo-agente/catalogo-formularios`: buscar e inspeccionar formularios, consultar los catálogos para
  dar de alta uno nuevo, y crearlo.

### Modified Capabilities

Ninguna.

## Impact

- **Código y archivos afectados:**
  - Nuevos: `.claude/skills/jkmate-form-checkout/SKILL.md`, `.claude/skills/jkmate-form-catalogo/SKILL.md`
    y `.claude/skills/_shared/vcs-formularios.md` (reglas compartidas).
  - `.claude/skills/jkmate-apply/SKILL.md` (sección "1. Arrancar") y
    `.claude/skills/jkmate-archive/SKILL.md` (antes de "9. Commit").
  - `tools/setup-entorno.ps1`: aviso de versión de ADA (requisitos, línea ~355) y permisos en
    `settings.local.json` (junto a `enabledMcpjsonServers`, línea ~821).
  - `CLAUDE.md` y `README.md`.
- **Formularios:** ninguno.
- **Tools MCP** (todas de `jk3-<Instancia>`):
  - Nuevas: `buscar_formulario_vcs`, `solicitar_formulario_vcs`, `tomar_formulario_vcs`,
    `enviar_formulario_vcs` y `liberar_formulario_vcs`.
  - Existentes: `tomar_formulario_inspeccion`, `liberar_inspeccion_formulario`, `crear_formulario`,
    `listar_subcategorias_proceso`, `listar_plantillas_jk3`, `listar_modulos_disponibles` y
    `compilar_y_previsualizar`.
- **BD:** sin cambios de esquema. Las tools escriben en `PROCESOS_SISTEMAS` (local y central) mediante
  la lógica ya existente de ADA.
- **Dependencias nuevas:** ninguna en `dependencias.json`.
- **Compatibilidad:**
  - Requiere ADA ≥ 1.8.1 en cada máquina (las tools están desde 1.8.0; 1.8.1 agrega el listado de
    `Forms/` tras crear y el resultado por base al liberar, de los que dependen los skills).
  - Que el primer envío deje el formulario tomado por su creador depende de `PROC_CHECKIN_FORM`
    corregido en la base central del VCS (change de ADA `2026-11-25-checkin-alta-formulario-queda-tomado`),
    no de la versión de ADA. Los formularios dados de alta LIBRES antes de esa corrección siguen así.
  - Solicitar requiere `VcsWsApiKey` y `VcsWsApiSecret` en la configuración de ADA (los provee
    JakeMate). Sin ellos, se solicita desde el IDE y se toma desde el agente una vez aprobado.
  - Con un ADA anterior, los skills de checkout no funcionan y lo dicen. Buscar, inspeccionar y crear
    también dependen de `buscar_formulario_vcs` para buscar; el resto sigue andando.
  - Este change no se implementa hasta que esté publicado el release de ADA.
