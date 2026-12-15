## Context

Ver `proposal.md` (Why). Estado relevado en la base de este checkout (AREVALO, 2026-11-17):

- `USUARIOS.REQUIERE_CONTROL_HORARIO` (`T_BOOLEAN_NULL`) **ya existe**: 742 usuarios, 1 con `1`, ninguno
  con `0`. La tarea #6792 se redactó contra ODONTOSDEV, donde todavía no existía.
- `USUARIOS.TIPO_OPTIMIZACION_REG_HORARIO`, que la tarea menciona, no existe en esta base. No cambia
  nada: queda fuera de alcance en cualquier caso.
- [JK3] Usuarios (`1111111512`) no tiene operaciones propias (`PROCESOS_SISTEMAS_OPERACIONES` = 0) y
  ninguno de sus 41 eventos menciona los campos de checks (`ES_ADMIN`, `REQUIERE_ARQUEO`,
  `GESTION_CONTRATOS`) ni `HORARIO`: el guardado estándar del ABM persiste todo control con `CAMPO`.
- El DIV `10084208` (dentro de la solapa `100203077`) tiene 26 checks, todos `COD_TIPO_CONTROL` 2 y
  `RESPONSIVE` `col-md-4 no-label`. El último por `ORDEN` es `GESTION_CONTRATOS` (`11183662`, orden 27).
- Ningún control del formulario usa hoy `REQUIERE_CONTROL_HORARIO`.
- El formulario no está montado en `JK3-ADA/Forms/` de esta instancia.

## Goals / Non-Goals

**Goals:**
- Que el flag sea editable desde el ABM con el guardado estándar, sin JS.
- Un script de BD que sirva igual para AREVALO (ya tiene la columna) y para las bases que no la tienen.

**Non-Goals:**
- Validar o reaccionar al flag en el cliente: no se agrega ningún evento.
- Desplegar la columna en otras bases: se hace por el mecanismo habitual de versionado de base (Issue
  con etiqueta Base / `JK3_VERSION_BASE`), fuera de este change.

## Decisions

- **Script idempotente con `EXECUTE BLOCK`.** Consulta `RDB$RELATION_FIELDS` y solo ejecuta
  `ALTER TABLE USUARIOS ADD REQUIERE_CONTROL_HORARIO T_BOOLEAN_NULL` (vía `EXECUTE STATEMENT`) si la
  columna falta. Alternativa descartada: el `ALTER` pelado de la tarea, que en AREVALO falla porque la
  columna ya existe y frena el grupo de scripts. Se mantiene el dominio `T_BOOLEAN_NULL` (no `SMALLINT`
  nativo) por coherencia con los flags hermanos (`ES_ASESOR_FUNERARIA`) y con la tarea; sin `DEFAULT`
  ni `NOT NULL`, para que los existentes queden en `NULL`.
- **`RESPONSIVE` `col-md-4 no-label`, no el `col-md-3` de la tarea.** El criterio de aceptación es "el
  mismo estilo que el resto de los checks"; en esta base todos usan `col-md-4 no-label` (el `col-md-3`
  viene de ODONTOSDEV).
- **`ORDEN` 28**, después de `GESTION_CONTRATOS` (27), no el 15 de la tarea (en esta base el 15 queda
  entre otros checks).
- **Modelo del control:** `ES_ASESOR_FUNERARIA` (`100842320`), mismo DIV y mismo tipo. `ACTIVO = 1`,
  `VISIBLE = 1` según la tarea. Nota: varios checks del DIV (y el propio DIV) tienen `VISIBLE = 0` y
  se ven igual; se verifica en la previsualización que el control nuevo se muestre.
- **Sin rollback aparte:** es una columna nueva (no destructivo); el `DROP` inverso va en el encabezado
  del script. Solo se ejecutaría en una base donde el script haya creado la columna: en AREVALO la
  columna preexistía y tiene datos.

## Risks / Trade-offs

- [El filtro `validateSql` de `firebird-escritura` rechaza el `EXECUTE BLOCK` / `EXECUTE STATEMENT`]
  → no se reescribe el script; lo corre el desarrollador a mano, según `db-scripts/README.md`.
- [La columna existente en AREVALO tuviera otro dominio] → verificado: `T_BOOLEAN_NULL`.
- [El check no se ve por `VISIBLE`/layout] → verificación en `compilar_y_previsualizar` y captura.
- [Otros formularios sobre `USUARIOS` (p. ej. Usuarios VCS `1000010240`)] → agregar una columna
  nullable no les afecta el guardado; no se tocan.

## Migration Plan

1. Aplicar el script idempotente (no-op en AREVALO).
2. Crear el control, compilar y verificar.
3. Rollback: eliminar el control con `eliminar_control`; el `DROP` de la columna solo donde la creó el script.
