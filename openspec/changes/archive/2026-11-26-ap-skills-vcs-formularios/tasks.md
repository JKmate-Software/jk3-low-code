# Tasks

Prerrequisito: release de ADA 1.8.1 publicado (changes de ADA `2026-11-23-mcp-vcs-formularios`,
`2026-11-24-autorizacion-tomar-formularios-vcs`, `2026-11-25-listado-forms-tras-crear-formulario` y
`2026-11-25-liberar-con-falla-en-central`), con `PROC_CHECKIN_FORM` corregido en la central
(`2026-11-25-checkin-alta-formulario-queda-tomado`), e instalado en la máquina donde se implementa y prueba
este change. Verificar con `Get-Content "C:\jakemate\ADA_VFS\ada-release.json"` y, en `/mcp`, que
`jk3-DESARROLLO` exponga `solicitar_formulario_vcs` y `tomar_formulario_vcs`.

## 0. Revalidación contra el MCP real de ADA

- [x] 0.1 Revalidar que este change se ajusta a lo que implementa `D:\Desarrollo\_Repos\ada-vfs`
  (change `2026-11-23-mcp-vcs-formularios` y código de `ADA-JK3-FS`):
  - Nombres, parámetros (obligatorios/opcionales, tipos) y respuestas de `buscar_formulario_vcs`,
    `tomar_formulario_vcs`, `enviar_formulario_vcs` y `liberar_formulario_vcs`, y los campos de
    estado (`ESTADO`, `TOMADO_POR`, `FECHA_CHECKOUT`).
  - Lo que el change asume de `crear_formulario`, `buscar_tablas_abm`, `tomar_formulario_inspeccion`
    y el refresco de `JK3-ADA/Forms/` después de tomar o liberar.
  - Versión mínima (ADA 1.7.0 / ADA-JK3-FS 1.6.0) contra el release instalado.
  - Si hay diferencias, corregir design.md, specs y tasks (con `jkmate-update`) antes de seguir con
    el grupo 1.
- [x] 0.2 Revalidar contra el change de ADA `2026-11-24-autorizacion-tomar-formularios-vcs` (commit
  `e984bbd`): tomar exige `SOLICITUD APROBADA` (o `BLOQUEADO` propio), tool nueva
  `solicitar_formulario_vcs(formId, motivo)` y ADA mínimo 1.8.0. Reflejado en design.md (decisión 9),
  specs y tasks.

## 1. Setup

- [x] 1.1 En `tools/setup-entorno.ps1`, junto al aviso de versión de ADA ≥ 1.5.1 (requisitos, línea
  ~355):
  - Sumar un segundo umbral: con ADA < 1.8.0, `Aviso` diciendo que `jk3-<Instancia>` no trae las tools
    de solicitar, tomar, enviar y liberar con autorización, y que hay que instalar el release ≥ 1.8.0.
    Nunca `Falla`.
  - Verificar con `-SoloVerificar` en esta máquina: sale `Ok` con 1.8.0.
- [x] 1.2 En `tools/setup-entorno.ps1`, junto a `enabledMcpjsonServers` (línea ~821):
  - Asegurar que `permissions.allow` de `.claude/settings.local.json` incluya
    `mcp__jk3-$Instancia__buscar_formulario_vcs`, sin tocar las demás entradas.
  - Verificar con `-SoloVerificar` (reporta lo que falta) y después sin él: la regla queda escrita y el
    JSON es válido.

## 2. Reglas compartidas

- [x] 2.1 Crear `.claude/skills/_shared/vcs-formularios.md` con:
  - Cómo detectar que faltan las tools `*_formulario_vcs` en `jk3-<Instancia>` y el mensaje de
    "actualizá ADA a ≥ 1.8.0".
  - Buscar siempre antes de actuar, y cómo leer `ESTADO`/`TOMADO_POR`/`FECHA_CHECKOUT`.
  - Tabla de estados (`LIBRE`, `SOLICITUD PENDIENTE`/`APROBADA`/`RECHAZADA`, `BLOQUEADO` propio o
    ajeno, desconocido) y qué ofrece cada uno (design.md, decisión 9).
  - El error de configuración de `solicitar_formulario_vcs` (`VcsWsApiKey`/`VcsWsApiSecret`): remitir
    al Configurador de ADA y sugerir solicitar desde el IDE.
  - Cómo ubicar la carpeta montada (`JK3-ADA/Forms/<cod>-*` y `JK3-ADA/Inspect/<cod>-*`).
  - Que `JK3-ADA/Inspect/` se vacía al reiniciar el servicio ADAJK3FS.
  - El criterio de ok explícito (design.md, decisión 3).

## 3. Skill jkmate-form-checkout

- [x] 3.1 Crear `.claude/skills/jkmate-form-checkout/SKILL.md`:
  - **Frontmatter:** `name` y `description` con disparadores ("tomá el formulario X", "pedí
    autorización / solicitá X", "enviá/subí los cambios de X", "liberá X", "hacé checkin/checkout"),
    aunque no se nombre el skill.
  - **Solicitar:** buscar → armar el `motivo` (change, tarea o ticket) → confirmar →
    `solicitar_formulario_vcs` → si quedó pendiente, recordar avisar a los aprobadores; si quedó
    aprobada, ofrecer tomar.
  - **Tomar:** buscar → según `ESTADO` (decisión 9): ofrecer solicitar, informar pendiente, o
    confirmar → `tomar_formulario_vcs` → verificar la carpeta montada.
  - **Enviar:** buscar → ofrecer compilar si corresponde → armar la `descripcion` (qué se hizo, con el
    change, la tarea o el ticket si los hay) y mostrarla en la confirmación → confirmar →
    `enviar_formulario_vcs` →
    ofrecer liberar.
  - **Liberar:** buscar → advertir sobre cambios sin enviar → confirmar → `liberar_formulario_vcs`.
  - Remite a `_shared/vcs-formularios.md` para las reglas comunes.
  - Cubrir los requirements de `specs/flujo-agente/checkout-formularios/spec.md`, salvo el primero
    (setup) y los dos últimos (integración con `jkmate-apply` y `jkmate-archive`).

## 4. Skill jkmate-form-catalogo

- [x] 4.1 Crear `.claude/skills/jkmate-form-catalogo/SKILL.md`:
  - **Frontmatter:** disparadores "buscá/listame formularios de X", "¿quién tiene tomado X?",
    "mostrame/inspeccioná X", "creá un formulario nuevo".
  - **Buscar:** tabla con la marca de montado o inspeccionado.
  - **Inspeccionar:** `tomar_formulario_inspeccion` y `liberar_inspeccion_formulario`.
  - **Crear:** plantilla y módulos (categoría por `categoriaVcs`) → mostrar parámetros → confirmar →
    `crear_formulario` sin `nombreTabla` → informar código, que quedó tomado y que existe solo en la
    base local.
  - Cubrir `specs/flujo-agente/catalogo-formularios/spec.md`.

## 5. Verificación en vivo (instancia DESARROLLO)

Cada ítem con confirmación del desarrollador. Usar un formulario de prueba que nadie esté usando y
dejarlo liberado al final.

- [x] 5.1 Con el skill de catálogo, buscar un formulario: sale la tabla sin pedir permiso.
  Inspeccionarlo y liberar la inspección.
- [x] 5.2 Solicitar autorización sobre el formulario de prueba (le llega una solicitud real a un
  aprobador): el skill arma el motivo y pide ok, y la respuesta indica pendiente o aprobada. Con la
  aprobación, tomarlo: el skill pide ok, y la carpeta aparece en `Z:\DESARROLLO\JK3-ADA\Forms\` en la
  verificación inmediata.
- [x] 5.3 Crear un formulario común de prueba (nombre y módulo que defina el desarrollador) y verificar:
  - Que queda tomado y aparece en `JK3-ADA/Forms/`.
  - Si `enviar_formulario_vcs` lo sube a la central, y si no, qué hace falta.
  - Liberarlo y documentar el flujo correcto en el skill (design.md, riesgo 3).
  - Borrarlo después, según indique el desarrollador.
- [x] 5.4 Enviar sin cambios y liberar: se ofrece liberar después de enviar, y al liberar se advierte
  sobre cambios sin enviar. Responder "seguí" a una confirmación y verificar que no ejecuta.
- [x] 5.5 Pedir tomar un formulario tomado por otro desarrollador: el skill lo informa, ofrece
  inspeccionarlo y no llama la tool.
- [x] 5.6 Pedir tomar un formulario `LIBRE` sin solicitud: el skill ofrece solicitar y no llama
  `tomar_formulario_vcs`. Con `SOLICITUD PENDIENTE`: informa que falta la aprobación y no vuelve a
  solicitar.

## 6. Integración con jkmate-apply y jkmate-archive

- [x] 6.1 En `.claude/skills/jkmate-apply/SKILL.md`, sección "1. Arrancar": por cada formulario del
  change sin carpeta en `JK3-ADA/Forms/`, buscar su estado y ofrecer solicitar o tomar según el
  `ESTADO` (flujo de `jkmate-form-checkout`). Con la solicitud pendiente, tratar las tasks de ese
  formulario como bloqueadas y seguir con las demás. Sin las tools, una línea y seguir.
- [x] 6.2 En `.claude/skills/jkmate-archive/SKILL.md`, antes de "9. Commit": ofrecer enviar y liberar los
  formularios del change tomados por el desarrollador. Sin las tools, una línea y seguir.
- [x] 6.3 Verificar ambos en una sesión nueva sobre un change de prueba (o releyendo los skills contra
  los escenarios de los dos últimos requirements de `checkout-formularios`, si no hay un change a mano).

## 7. Documentación

- [x] 7.1 En `CLAUDE.md`:
  - Sección "MCP servers": en `jk3-<Instancia>`, mencionar las tools de checkout (con la autorización
    previa para tomar) y la versión mínima de ADA 1.8.0.
  - Lista de skills de la capa de planificación: agregar los dos skills nuevos.
- [x] 7.2 En `README.md`, "Setup inicial": mencionar el requisito de ADA ≥ 1.8.0 para el checkout desde
  el agente.

## 8. Integración

- [x] 8.1 `openspec validate ap-skills-vcs-formularios --strict` pasa.

Testing automatizado (Playwright): no aplica. El change no toca formularios, solo skills, el script de
setup y documentación.

## 9. Ajustes por ADA 1.8.1

- [x] 9.1 En `.claude/skills/jkmate-form-catalogo/SKILL.md`, alta (pasos 5 y 6):
  - Quitar la nota del caché de `Forms/` y la sugerencia de reiniciar ADAJK3FS: la carpeta aparece en
    la siguiente lectura (si no, releer una vez y reportar).
  - Reemplazar el flujo crear → enviar → liberar → solicitar → tomar: el primer envío lo deja tomado
    por el desarrollador en la central y en la local (design.md, decisión 10).
- [x] 9.2 En `.claude/skills/jkmate-form-checkout/SKILL.md` y `_shared/vcs-formularios.md`:
  - Enviar (pasos 1 y 6): el primer envío de un formulario creado acá queda BLOQUEADO propio; liberar
    solo como opción.
  - Liberar (pasos 1 y 4): resultado por base y caso del formulario nunca enviado (design.md,
    decisión 11).
  - Tabla de estados: la fila "LIBRE con la carpeta en `Forms/`" queda para formularios dados de alta
    antes de la corrección de la central.
  - Nota del listado tras crear (sección 5) y el mensaje "actualizá ADA a ≥ 1.8.1".
- [x] 9.3 Subir el umbral a 1.8.1 en `tools/setup-entorno.ps1` (verificar con `-SoloVerificar`: `Ok`
  con 1.8.1), en `CLAUDE.md` (sección "MCP servers" y la descripción de `jkmate-form-checkout`) y en
  `README.md`.
- [x] 9.4 Verificación en vivo (DESARROLLO, con ok del desarrollador en cada operación): crear un
  formulario común de prueba → aparece en `Forms/` sin reiniciar → enviar → `buscar_formulario_vcs` lo
  muestra BLOQUEADO propio. Crear otro sin enviarlo y liberarlo: el skill informa el resultado parcial
  como esperable. Borrar los dos según indique el desarrollador.
- [x] 9.5 `openspec validate ap-skills-vcs-formularios --strict` pasa.

## Workflow follow-up

- Archivar con `jkmate-archive`, que sincroniza `flujo-agente/checkout-formularios` y
  `flujo-agente/catalogo-formularios` en `openspec/specs/`.
