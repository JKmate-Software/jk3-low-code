# Design

## Context

El motivo está en proposal.md, en "Why". El 2026-11-23 el desarrollador eligió:
- Dos skills agrupados por riesgo, en vez de uno por acción o uno solo con subcomandos.
- Ofrecer la integración en `jkmate-apply`/`jkmate-archive`.
- Usar el MCP actual (`jk3-<Instancia>`) extendido en ADA, en vez de sumar el MCP de `ADA-JK3-CLI`
  como un segundo server. Esa última decisión reemplaza a la primera versión de esta propuesta, que
  declaraba un server `ada-vcs` en `.mcp.json`.

Las tools nuevas de `jk3-<Instancia>` (change de ADA `2026-11-23-mcp-vcs-formularios`) tienen los
mismos nombres y respuestas que las de `ADA-JK3-CLI`, pero con los parámetros del resto de `jk3-*`.
Todos son obligatorios, y no hay `grupos`:
- `buscar_formulario_vcs(filtro)`
- `solicitar_formulario_vcs(formId, motivo)`: crea en la central la solicitud de autorización para
  tomar, con `motivo` como observación (change de ADA `2026-11-24-autorizacion-tomar-formularios-vcs`).
  No toma. Solo la crea con `ESTADO` `LIBRE` o `SOLICITUD RECHAZADA`. Si quien solicita es admin, puede
  quedar aprobada en el momento. Necesita `VcsWsApiKey`/`VcsWsApiSecret` en la configuración de ADA.
- `tomar_formulario_vcs(formId)`: solo hace el checkout con `ESTADO` `SOLICITUD APROBADA` o
  `BLOQUEADO` por el mismo desarrollador; en otro estado rechaza sin tocar nada.
- `enviar_formulario_vcs(formId, descripcion)`: `descripcion` es obligatoria y queda como
  observación del checkin en la central.
- `liberar_formulario_vcs(formId)`

`formId` es el `COD_PROCESO_SISTEMA` como texto, igual que en `tomar_formulario_inspeccion` y en las
tools de edición.

Después de tomar, liberar o crear, ADA hace que el listado de `JK3-ADA/Forms/` lo refleje en la
siguiente lectura (crear desde ADA 1.8.1, change `2026-11-25-listado-forms-tras-crear-formulario`; ya
no hace falta reiniciar el servicio ADAJK3FS). Liberar también refresca el listado si falla en una de
las dos bases.

Desde ADA 1.8.1 (change `2026-11-25-liberar-con-falla-en-central`), `liberar_formulario_vcs` es
exitoso solo si libera en la central y en la local. Si una falla, el mensaje dice qué base quedó
liberada y cuál no, y `Datos` trae `liberaCentral` y `liberaLocal`.

El `ESTADO` que devuelve `buscar_formulario_vcs` lo calcula la central para el desarrollador
configurado: `LIBRE`, `SOLICITUD PENDIENTE`, `SOLICITUD APROBADA`, `SOLICITUD RECHAZADA` o
`BLOQUEADO`. Una aprobación sigue vigente aunque se libere el formulario. ADA no notifica ni consulta
aprobaciones: el aviso al admin y su respuesta van por la mensajería interna.

## Goals / Non-Goals

**Goals:**
- Que el ciclo completo de un formulario (tomar → implementar → enviar → liberar) se pueda hacer
  desde el agente sin salir del repo.
- Que ninguna operación que bloquee o publique algo para otros desarrolladores corra sin un ok
  explícito.
- Que no haga falta configurar ningún server MCP nuevo.

**Non-Goals:**
- VCS de browsers, webservices, reportes y funciones externas.
- Cambiar el comportamiento de ADA o de sus tools.

## Decisions

1. **Un solo server: `jk3-<Instancia>`.**
   - A favor: no hay que configurar nada nuevo, no hay tools duplicadas entre servers, y el refresco
     de `Forms\` después de tomar está resuelto en ADA.
   - Descartado: sumar `ADA-JK3-CLI.exe --mcp` como `ada-vcs`. Exigía editar `.mcp.json` en cada
     máquina, sumaba unas 40 tools al contexto y no resolvía el caché del listado de `Forms\`.
   - Costo aceptado: depende del release de ADA 1.8.1.
2. **Dos skills por riesgo:**
   - `jkmate-form-checkout` agrupa lo que afecta a otros: solicitar le llega a un aprobador, tomar
     bloquea, enviar publica en la central y liberar descarta.
   - `jkmate-form-catalogo` agrupa lo que no los afecta: búsqueda, inspección, catálogos y creación
     solo local.
   - Descartados: 5 skills (descripciones parecidas que compiten en el contexto, reglas repetidas) y
     1 skill con subcomandos (se dispara con menos precisión y se carga entero para una búsqueda).
   - Las reglas comunes (detectar que faltan las tools, buscar antes de actuar, cómo leer
     `ESTADO`/`TOMADO_POR`) van en `_shared/vcs-formularios.md`, como los demás `_shared/`.
3. **Confirmación explícita por operación.**
   - Solicitar, tomar, enviar, liberar y crear muestran instancia, `COD_PROCESO_SISTEMA`, nombre y
     efecto (y el `motivo` al solicitar), y esperan un ok que nombre la operación.
   - Valen un "tomalo" o "sí, enviá el 1234". No valen la aprobación del change ni un "seguí"
     genérico (mismo criterio que los scripts de BD en `jkmate-apply`).
   - Los permisos acompañan: solo `buscar_formulario_vcs` se permite sin preguntar.
4. **Permisos en `settings.local.json`, escritos por `setup-entorno.ps1`.** El nombre del server
   depende de la instancia (`mcp__jk3-DESARROLLO__buscar_formulario_vcs`), y `.claude/settings.json`
   es el mismo para todos los checkouts. El script ya escribe `enabledMcpjsonServers` en
   `settings.local.json` con `jk3-$Instancia`, y suma la regla ahí.
5. **Enviar no libera, y liberar avisa.**
   - Enviar no libera: después de enviar se ofrece liberar, como una pregunta aparte.
   - Antes de liberar, se pregunta si hay cambios sin enviar, porque liberar los deja fuera de la
     central.
   - Antes de enviar se recomienda haber corrido `compilar_y_previsualizar` con `exitoso: true` (regla
     de compilación de `CLAUDE.md`). Si la última tanda de cambios no se compiló, se ofrece compilar
     primero.
6. **Ver sin bloquear = inspección.** Para mirar un formulario, `jkmate-form-catalogo` ofrece
   `tomar_formulario_inspeccion` (aparece en `JK3-ADA/Inspect/`) y `liberar_inspeccion_formulario`.
   No se usa `descargar_formulario_vcs`, que no está en `jk3-*`.
7. **Integración ofrecida, nunca automática.**
   - `jkmate-apply` revisa si cada formulario del change está montado en `JK3-ADA/Forms/<cod>-*`. Si
     no lo está, busca su estado con `buscar_formulario_vcs` y ofrece solicitar o tomar según el
     `ESTADO` (decisión 9), con el flujo y la confirmación de `jkmate-form-checkout`. Si la solicitud
     queda pendiente, las tasks de ese formulario quedan bloqueadas hasta la aprobación.
   - `jkmate-archive` revisa con `buscar_formulario_vcs` si los formularios del change siguen tomados
     por el desarrollador, y ofrece enviar y liberar.
   - Si las tools no están (ADA < 1.8.0), se muestra una línea y el flujo sigue, sin bloquearse.
8. **Alta solo común.**
   - `jkmate-form-catalogo` llama `crear_formulario` sin `nombreTabla`: el formulario nace vacío y el
     agente arma los controles según el change, con las tools de estructura.
   - Descartado: el ABM autogenerado (`nombreTabla`), que arma controles por la estructura de la tabla
     con `JKMT_GENERAR_ABM_ABM`. No es lo que se busca y, además, hoy falla en DESARROLLO (ver el change
     de ADA `2026-11-23-mcp-vcs-formularios`). Por eso tampoco se usa `buscar_tablas_abm`.
   - La categoría va solo por `categoriaVcs`: `listar_categorias_proceso` falla en DESARROLLO (falta
     el procedure `disCatProcesosJK3`).
9. **Solicitar y tomar son dos pasos.** Antes de tomar, el skill lee el `ESTADO`:
   - `LIBRE` o `SOLICITUD RECHAZADA`: ofrece solicitar, con un `motivo` armado desde el change, la
     tarea o el ticket (y, si hubo rechazo, mostrando su motivo). No llama `tomar_formulario_vcs`.
   - `SOLICITUD PENDIENTE`: informa que falta la aprobación; no solicita de nuevo ni toma.
   - `SOLICITUD APROBADA`: ofrece tomar.
   - `BLOQUEADO` por el desarrollador: ya es suyo, no hace falta tomarlo.
   - `BLOQUEADO` por otro: informa el dueño y ofrece inspeccionar.
   - Estado desconocido: lo muestra tal cual y no hace nada.
   - Después de solicitar: si quedó pendiente, recuerda avisar a los aprobadores por la mensajería
     interna y volver a pedir tomar cuando respondan; si quedó aprobada (solicitante admin), ofrece
     tomar enseguida. Sin polling.
   - Descartado: solicitar y tomar en un solo paso. ADA las separa a propósito para que el
     desarrollador vea el motivo antes de mandarlo.
10. **Alta y primer envío (verificado en la task 5.3, corregido en la central).**
    - Al crear, la carpeta `JK3-ADA/Forms/<cod>-<nombre>/` aparece en la siguiente lectura.
    - El primer `enviar_formulario_vcs` de un formulario creado acá lo da de alta en la central
      BLOQUEADO por su creador (`PROC_CHECKIN_FORM` corregido, change de ADA
      `2026-11-25-checkin-alta-formulario-queda-tomado`). Queda tomado en las dos bases: no hace falta
      liberar, y el creador sigue editándolo sin solicitar autorización.
    - Descartado: mantener el flujo crear → enviar → liberar → solicitar → tomar, que era el
      workaround cuando la central lo daba de alta LIBRE.
    - Los formularios dados de alta LIBRES antes de la corrección (LIBRE en la central, carpeta en
      `Forms/`) siguen existiendo: para esos, liberar deja las dos bases consistentes.
11. **Liberar con resultado parcial.**
    - Si `liberar_formulario_vcs` falla en una base, el skill muestra el mensaje tal cual, dice qué
      base quedó liberada y cuál no, y lo confirma con un listado nuevo de `Forms/`.
    - Caso esperable: un formulario creado y nunca enviado. La central lo rechaza porque no lo tiene, y
      alcanza con que quede liberado en la local. Se informa como liberado, aclarando el motivo.
    - Cualquier otro resultado parcial no se informa como "liberado": se dice qué base sigue
      tomándolo y se sugiere revisarlo en la central con `buscar_formulario_vcs`.

## Risks / Trade-offs

- [Solicitar sin `VcsWsApiKey`/`VcsWsApiSecret` configurados] → La tool falla con un error que
  remite al Configurador de ADA. El skill lo muestra y sugiere solicitar desde el IDE de JK3; una vez
  aprobado, se toma desde el agente.
- [Implementar antes del release de ADA] → Este change no se aplica hasta que el release 1.8.1 esté
  publicado e instalado en la máquina de prueba. El aviso de `setup-entorno.ps1` y la detección en
  los skills cubren a quien quede con un ADA viejo.
- [Tomar con la base local desactualizada pisa trabajo local no enviado] → `tomar_formulario_vcs` hace
  el checkout completo sobre la base local. El skill avisa antes de tomar un formulario que ya está
  montado (si ya está tomado por el mismo desarrollador, no hace falta volver a tomarlo).
- [Formulario común recién creado] → Hasta el primer envío existe solo en la base local: el skill lo
  avisa al crear. Lo que estaba sin confirmar quedó resuelto (decisión 10).
- [Central sin `PROC_CHECKIN_FORM` corregido] → El primer envío lo daría de alta LIBRE. Se detecta
  porque `buscar_formulario_vcs` lo muestra LIBRE con la carpeta en `Forms/`, y se trata como un
  formulario dado de alta antes de la corrección (ofrecer liberar).
- [La inspección no se conserva] → `JK3-ADA/Inspect/` se vacía al reiniciar el servicio ADAJK3FS. El
  skill lo aclara al inspeccionar.
