## Context

`abm/proyectos` (`JK3-ADA/Forms/170771188-proyectos/`) es hoy un stub de 18 líneas de HTML sin
controles de negocio. Las tres tablas que necesita ya existen y no requieren DDL nuevo:

- `PROYECTOS` (cabecera) — `COD_PROYECTO` lo asigna el trigger `CRE_PROYECTOS` vía el generador
  `GEN_PROYECTOS` cuando viene `NULL`. Ninguna de sus columnas de cliente/usuario
  (`COD_CLIENTE`, `COD_USUARIO_*`) tiene FK física.
- `PROYECTOS_MODULOS` (`COD_PROYECTO`, `COD_MODULO`) — con FK reales hacia `PROYECTOS`,
  `MODULOS_MODELOS` y `USUARIOS` (`COD_USUARIO_RESP_JKMATE`, `COD_USUARIO_DUENO_CLIENTE`).
- `PROYECTOS_VERTICALES` (`COD_PROYECTO`, `COD_VERTICAL`) — con FK reales hacia `PROYECTOS` y
  `VERTICALES_JKMATE`.
- `GEN_PROYECTOS` está en `0` en PLENITEST con el proyecto `1` ya cargado: la primera alta desde
  el formulario chocaría con esa PK si no se corrige antes.

Ver proposal.md - Why / Impact para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Definir cómo evitar altas con `COD_CLIENTE`/referentes inválidos pese a que esas columnas no
  tienen FK física (requirement "Alta de proyecto con cabecera completa", escenario de cliente o
  referente inexistente).
- Definir qué controles/grillas se crean y de qué fuente de datos se alimentan los selectores.

**Non-Goals:**
- No se toca el 1002011598 (Administrador de Proyectos) ni su lógica de sprints/tareas.
- No se corrigen las FK de `PROYECTOS_TAREAS_ACTIVI_USUAR`/`SPRINTS_TAREAS_ACTIVI_USUARIOS` que
  hoy apuntan a `PROCESOS_PROYECTOS` en vez de a `PROYECTOS` (ver Avisos de la tarea #6972 — queda
  registrado como riesgo conocido, no como algo a resolver acá).
- No se crea ningún DDL de tabla/procedure nuevo más allá del ajuste del generador.

## Decisions

### Validación de cliente/referentes sin FK: selección forzada vía SELECT AJAX, no un SP de validación nuevo
`COD_CLIENTE` y los 6 `COD_USUARIO_*` no tienen FK física en `PROYECTOS`, así que un `INPUT` libre
permitiría guardar un código inexistente. En vez de agregar un `PROC_VAL_PROYECTO` nuevo
(complejidad de un SP + su propio ADR de por qué no hay FK), la cabecera usa controles `SELECT
AJAX` (convención vigente del IDE JK3 para selectores) alimentados por los browsers ya existentes
de `CLIENTES` y `USUARIOS`: el usuario solo puede elegir un valor ya existente, nunca tipear un
código a mano. Mismo criterio para `COD_MODULO` (browser de `MODULOS_MODELOS`, FK real) y
`COD_VERTICAL` (browser de `VERTICALES_JKMATE`, FK real) en las grillas de detalle.

**Alternativa descartada**: `PROC_VAL_PROYECTO` que valide `COD_CLIENTE`/`COD_USUARIO_*` contra
`CLIENTES`/`USUARIOS` antes del alta. Se descarta porque duplica una validación que el propio
control ya garantiza al no dejar tipear un código inválido, y porque agregar FK reales a
`PROYECTOS` está explícitamente fuera de alcance de la tarea #6972.

### Grillas de detalle bindeadas directo a `PROYECTOS_MODULOS`/`PROYECTOS_VERTICALES`
Ambas tablas de detalle tienen PK compuesta (`COD_PROYECTO`, `COD_MODULO`/`COD_VERTICAL`) y FK
reales, por lo que se puede usar el flujo estándar de grilla del IDE JK3 (`agregar_columna_grilla`
+ eventos de alta/baja de fila) sin necesidad de un webservice custom de validación — el motor de
grilla ya restringe a lo elegido en el `SELECT AJAX` de cada columna.

### Ajuste de `GEN_PROYECTOS` vía script en `db-scripts/`, no directo
Es un cambio de generador (clasificado como DDL a efectos de este repo), así que sigue el
protocolo estándar: script en `db-scripts/proyectos/pendientes/`, nunca ejecutado directo contra
la base sin confirmación explícita del desarrollador (ver `CLAUDE.md` - Seguridad de datos).

## Risks / Trade-offs

- [El generador `GEN_PROYECTOS` en `0` bloquea la primera alta si el script no se aplica antes de
  probar] → el script de ajuste es un prerequisito explícito en tasks.md, no una tarea opcional.
- [La FK rota de `PROYECTOS_TAREAS_ACTIVI_USUAR`/`SPRINTS_TAREAS_ACTIVI_USUARIOS` hacia
  `PROCESOS_PROYECTOS` puede hacer fallar el alta de participantes en el 1002011598 para un
  proyecto creado acá] → fuera de alcance (Non-Goals), pero se deja anotado para que quien pruebe
  el flujo end-to-end no lo confunda con un bug de este change.
- [Dejar `COD_CLIENTE`/`COD_USUARIO_*` sin FK física en `PROYECTOS`] → mitigado por el `SELECT
  AJAX` obligatorio en el formulario, pero un alta hecha por otra vía (script manual, otro
  formulario futuro) seguiría sin protección a nivel de base.
