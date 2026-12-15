# Design

## Context

La pestaña "Datos generales" (`CONTROL_FORM_111748073`) tiene 21 controles con `ORDEN` hasta 20
(`COD_WEBSERVICE_EXCEL`) y `RESPONSIVE` `col-md-3`/`col-md-4`. Los combos existentes que cargan
desde SQL son SELECT AJAX (`COD_TIPO_CONTROL` 17), y los flags enteros (`ACTIVO`, `GENERA_EXCEL`,
`ES_CARTA_RECLAMO`) son INPUT CHECK (`COD_TIPO_CONTROL` 2). La motivación está en proposal.md (Why).

## Goals / Non-Goals

**Goals:** seguir el patrón de los controles existentes de la misma pestaña, sin JS nuevo.

**Non-Goals:** cambiar el SP de envío; validar combinaciones entre flags (por ejemplo, CC y CCO a la
vez), porque esa decisión la toma `cFirebirdListener`; modificar eventos JS; tocar las otras
pestañas ("Mensaje", "Parametros", "Reportes asociados").

## Decisions

- **`COD_CORREO` como SELECT AJAX (17)**, igual que `COD_TIPO_NOTIFICACION`. Dataset:
  `SELECT COD_CORREO, DESCRIPCION FROM CORREOS_REMITENTES ORDER BY DESCRIPCION`, con
  `CAMPO_CLAVE_DATASET = COD_CORREO` y `CAMPO_DESC_DATASET = DESCRIPCION`. Va sin filtro de
  `ACTIVO`, por decisión del desarrollador. Se seleccionan solo las dos columnas para no traer al
  navegador `SMTP_USUARIO_PASSWORD` ni `SMTP_PASSWORD_AUTENT` (con `SELECT *` viajarían en la
  respuesta del dataset). Alternativa descartada: SELECT estático (15), porque se mantiene el mismo
  tipo que los demás combos de la pestaña.
- **Flags como INPUT CHECK (2)**, igual que `GENERA_EXCEL` (que también es SMALLINT).
- **Ubicación y orden**: dentro de `CONTROL_FORM_111748073`, `ORDEN` 21 a 24 (`COD_CORREO`,
  `USA_CORREO_USUARIO`, `ENVIA_CC_REMITENTE`, `ENVIA_CCO_REMITENTE`), con `RESPONSIVE`
  `col-md-3`, como la mayoría de los campos de la pestaña.
- **Títulos**: "Cuenta remitente", "Usa correo del usuario", "Envía CC al remitente" y "Envía CCO al
  remitente". `AYUDA` en el combo: "Vacío: usa la cuenta global".
- **Longitudes**: `modificar_control` con `LONGITUD = 300` en los tres controles de destinatarios.
- **Paneles PANEL (11), no DIV (10)**: el PANEL muestra título, que es lo que ordena visualmente la
  pestaña. Cuatro paneles `col-md-12` hijos de `CONTROL_FORM_111748073`, con `ORDEN` 1 a 4:

  | Panel | Controles (ORDEN dentro del panel) |
  |---|---|
  | 1. Identificación | `CODIGO` 100011641, `EVENTO` 100011016, `NOMBRE` 100011014, `COD_TIPO_NOTIFICACION` 100011013, `ACTIVO` 100011017, `EDITABLE` 112332637, `ES_CARTA_RECLAMO` 111748122 |
  | 2. Destinatarios y remitente | `CAMPO_DESTINATARIO` 100012344, `CAMPO_DESTINATARIO_COPIA` 11239775, `COPIA` 100012295, `COD_CORREO` 1117412358, `USA_CORREO_USUARIO` 1117412362, `ENVIA_CC_REMITENTE` 1117412363, `ENVIA_CCO_REMITENTE` 1117412364 |
  | 3. Datos y adjuntos | `COD_METODO_WEBSERVICE` 100011012, `COD_REPORTE_WEB` 111122654, `CAMPO_ADJUNTO` 1004251, `COD_INTEGRACION_WEB` 111122655, `GENERA_EXCEL` 11239774, `COD_WEBSERVICE_EXCEL` 11239776 |
  | 4. Intervalos de envío | `INTERVALO_CON_EVENT` 112332638, `TIPOINTERVALO_CON` 112332640, `INTERVALO_SIN_EVENT` 112332639, `TIPOINTERVALO_SIN` 112332641, `CANT_INTERVALO` 112332642 |

  Se mueven con `mover_control` (solo reparenta) y el orden final se fija con `modificar_control`
  `ORDEN`, como indica `skills/move_control.md` (no se usa `nuevoControlAnteriorId`).
- **Anchos**: `INTERVALO_CON_EVENT`, `TIPOINTERVALO_CON`, `INTERVALO_SIN_EVENT`, `TIPOINTERVALO_SIN`
  y `EDITABLE` pasan de `col-md-4` a `col-md-3`, para que cada intervalo quede en la misma fila que
  su tipo y las filas cierren en 12 columnas. El resto conserva su `RESPONSIVE`.
- **Control "Codigo"**: `modificar_control` sobre `100011641` con `CAMPO = COD_PLANTILLA_NOTIFICACION`
  e `ID = COD_PLANTILLA_NOTIFICACION`. Con `CAMPO`, el STATIC (input readonly) recibe `name` y el ABM
  lo llena al abrir el registro; con el `ID` en mayúsculas, el `FORM_ONLOADRECORD` existente también
  lo encuentra. No se toca JS.

## Risks / Trade-offs

- [Se listan cuentas inactivas y se puede elegir una que no envía] → Es la decisión del
  desarrollador. La `DESCRIPCION` permite distinguirlas.
- [Los checks graban 0 donde antes había NULL al reguardar una plantilla] → Es inocuo, porque el SP
  ya aplica `COALESCE(...,0)`.
- [Reparentar controles podría afectar el grabado del ABM] → El enlace con la tabla es por `CAMPO`,
  no por el contenedor padre. Se confirma en la verificación manual guardando la plantilla 23 y
  comparando sus valores antes y después.
- [Al crear un control con `ORDEN` la plataforma renumera hermanos] (pasó con `COD_WEBSERVICE_EXCEL`,
  20 → 25) → El `ORDEN` final de cada control se fija explícitamente y se verifica en `form.json`.
