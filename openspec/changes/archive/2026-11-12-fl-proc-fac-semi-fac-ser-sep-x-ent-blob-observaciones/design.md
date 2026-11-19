## Context

`PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` (fuente actual confirmada con `describe-procedure` contra
DESARROLLO) declara:

- Parámetro de entrada `OBSERVACION_USUARIO VARCHAR(9999)`.
- `DECLARE VARIABLE OBS VARCHAR(9999);` y `DECLARE VARIABLE TALONARIO_OBS VARCHAR(9999);`.
- `TALONARIO_OBS` se carga con `SELECT CAST(T.OBSERVACIONES AS VARCHAR(9999)) FROM TALONARIOS T ...`.
- `OBS` termina asignado a `COMPROBANTES.OBSERVACIONES` (`BLOB SUB_TYPE 1 SEGMENT SIZE 80`,
  confirmado por el desarrollador) con `UPDATE COMPROBANTES C SET ... C.OBSERVACIONES = :OBS`.
- `TALONARIOS.OBSERVACIONES` (origen de `TALONARIO_OBS`) es también `BLOB SUB_TYPE 1 SEGMENT SIZE 80`
  (confirmado consultando `RDB$RELATION_FIELDS`/`RDB$FIELDS`), por lo que el `CAST ... AS VARCHAR(9999)`
  convierte un BLOB a VARCHAR sin necesidad real.
- `PROC_INSERT_DETALLE_COMPRO_OBS.OBS_DETALLE` (único otro parámetro de texto largo en esta misma
  cadena de llamadas) ya fue corregido a `BLOB SUB_TYPE 1` (sin `SEGMENT SIZE` explícito) en
  `db-scripts/facturacion_masiva/aplicados/20261105-proc-insert-detalle-compro-obs-blob.sql` — es el
  precedente directo a seguir para el tipo de las tres variables/parámetro de este change.
- El webservice `generarFacturaSemiXEnt` (`COD_METODO_WEBSERVICE` 10020615, categoría 1000, tipo
  `DATASET_SQL`) expone este procedure con 7 parámetros registrados (`FILTRO`,
  `COD_TIPO_COMPROBANTE`, `COD_TALONARIO`, `COD_USUARIO`, `FECHA`, `EN_UNA_SOLA_LINEA`,
  `COD_CONDICION_VENTA`); `OBSERVACION_USUARIO` no está entre ellos ni en el SSQL de la cabecera,
  pese a que el evento `BTNGENERAR_CLICK.js` del formulario `1002011664-facturacion_masiva` ya lo
  envía (ver proposal.md - Why).
- Único consumidor confirmado con `JKMT_DONDE_SE_USA('PROC_FAC_SEMI_FAC_SER_SEP_X_ENT', NULL, NULL,
  NULL)`: el webservice `generarFacturaSemiXEnt`, usado por el formulario `abm/facturacion_masiva`
  (`1002011664-facturacion_masiva`). No hay otro consumidor conocido del procedure ni del webservice.

## Goals / Non-Goals

**Goals:**
- Que `OBSERVACION_USUARIO`/`OBS`/`TALONARIO_OBS` queden en un tipo que no trunque ni truene al
  manejar texto largo, consistente con el tipo real de las columnas que leen/escriben.
- Que el valor que el usuario carga en el formulario efectivamente llegue al procedure (hoy se
  descarta en el webservice).

**Non-Goals:**
- No se cambia el comportamiento de concatenación ni el formato de separador (doble salto de línea)
  ya especificado en `openspec/specs/facturacion_masiva/observaciones-comprobante-desde-talonario/spec.md`.
- No se audita ni corrige ningún otro `VARCHAR(9999)` del repositorio fuera de esta cadena de
  llamadas.
- No se toca el formulario ni ningún evento JS.

## Decisions

### 1. Tipo de `OBSERVACION_USUARIO`, `OBS` y `TALONARIO_OBS`: `BLOB SUB_TYPE 1` sin `SEGMENT SIZE` explícito
Sigue el precedente ya aplicado en `PROC_INSERT_DETALLE_COMPRO_OBS.OBS_DETALLE` (mismo tipo de dato,
mismo propósito: texto libre destinado a un `BLOB SUB_TYPE 1`) y la tabla de tipos preferidos de
`firebird-conventions` ("Texto largo → `BLOB SUB_TYPE 1`"). `SEGMENT SIZE` es solo una sugerencia de
tamaño de buffer en disco, no afecta corrección ni necesita coincidir entre variable/parámetro y
columna destino — se omite, como en el precedente, en vez de fijar `SEGMENT SIZE 80` a mano.

**Alternativa descartada:** `VARCHAR` más grande (ej. `VARCHAR(32000)`). Sigue siendo un límite
arbitrario que no coincide con el tipo real de ninguna columna involucrada (`COMPROBANTES.OBSERVACIONES`
ni `TALONARIOS.OBSERVACIONES`, ambas `BLOB SUB_TYPE 1`) y no resuelve el problema de fondo que motivó
esta tarea.

### 2. Lectura de `TALONARIO_OBS`: quitar el `CAST(... AS VARCHAR(9999))`
Con `TALONARIO_OBS` ya en `BLOB SUB_TYPE 1`, igual que `TALONARIOS.OBSERVACIONES`, el `CAST` a
VARCHAR es innecesario: `SELECT T.OBSERVACIONES FROM TALONARIOS T WHERE T.COD_TALONARIO =
:COD_TALONARIO INTO :TALONARIO_OBS` (asignación BLOB a BLOB, sin conversión).

**Alternativa descartada:** mantener el `CAST` pero a un `VARCHAR` más grande. Reintroduciría el
mismo problema de fondo (límite arbitrario) que esta tarea busca eliminar.

### 3. El resto del cuerpo del procedure no cambia
`IF (:TALONARIO_OBS IS NULL OR :TALONARIO_OBS = '')`, `COALESCE(:OBSERVACION_USUARIO, '')` y la
concatenación con `||` ya operan sobre un parámetro BLOB en el precedente
(`PROC_INSERT_DETALLE_COMPRO_OBS` recibe `OBS_DETALLE BLOB SUB_TYPE 1` y lo usa con
`COALESCE(:OBS_DETALLE,'')` sin problema) — Firebird 3 soporta estos operadores entre `BLOB SUB_TYPE 1`
y literales de texto sin cast adicional. No se reescribe esta lógica.

### 4. Webservice: agregar el parámetro faltante con tipo `Text`, sin modificar el `TIPO` de la cabecera
`agregar_parametro_webservice` con `tipo: "Text"`, `longitud: 0` (coherente con el catálogo real de
tipos de parámetro de webservice de `jk3-javascript-conventions`, que confirma `Text` como valor en
uso para texto libre/largo). Se actualiza el SSQL de la cabecera para incluir
`@OBSERVACION_USUARIO` como octavo argumento de `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`, reenviando sin
cambios el resto de los campos actuales de la cabecera (`TIPO: "DATASET_SQL"`,
`COD_CATEGORIA_WEBSERVICE: 1000`, `DESCRIPCION: ""`) — `modificar_webservice` exige reenviar el valor
completo de cada campo, y no hay motivo para tocar el `TIPO` existente aunque la descripción de la
tool mencione otros valores (`DATASET_PROCEDURE`/`EXECUTE_PROCEDURE`) que no coinciden con el valor
real ya configurado.

## Risks / Trade-offs

- [Cambiar el tipo de un parámetro de entrada existente de un SP (`OBSERVACION_USUARIO`) es, según
  `_shared/donde-se-usa.md`, riesgo ALTO por definición] → Mitigado: `JKMT_DONDE_SE_USA` confirma un
  solo consumidor (`generarFacturaSemiXEnt` ← `abm/facturacion_masiva`), que es el mismo formulario
  cuyo evento ya arma y envía el valor como string — compatible con `BLOB SUB_TYPE 1` sin cambios del
  lado JS.
- [Agregar un parámetro a un webservice existente y reescribir su SSQL es un cambio estructural sobre
  un objeto productivo] → Mitigado: confirmación explícita del desarrollador antes de aplicar
  (ver "Seguridad de datos" de `CLAUDE.md`), y verificación post-cambio con
  `compilar_y_previsualizar` + prueba manual de facturación con observaciones largas.
- [`CREATE OR ALTER PROCEDURE` interrumpe brevemente la disponibilidad del SP] → Mitigado: cambio
  aplicado fuera de picos de uso, en DESARROLLO primero, con rollback del `CREATE OR ALTER` actual
  guardado antes de aplicar.

## Migration Plan

1. Guardar el `CREATE OR ALTER` actual (ya obtenido con `describe-procedure`) como rollback antes de
   aplicar el nuevo.
2. Aplicar el `CREATE OR ALTER PROCEDURE PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` con los tres tipos
   corregidos, en DESARROLLO, con confirmación explícita del desarrollador.
3. Agregar el parámetro al webservice y actualizar su SSQL (tools MCP, no SQL crudo — no requiere
   script de `db-scripts/`).
4. Probar manualmente generando una factura con una observación de usuario larga (varios cientos de
   caracteres) combinada con observaciones de talonario, confirmando que `COMPROBANTES.OBSERVACIONES`
   guarda ambas sin truncar.

Rollback: restaurar el `CREATE OR ALTER PROCEDURE` guardado en el paso 1
(`db-scripts/facturacion_masiva/rollback/`). El webservice no tiene tool de "deshacer" un parámetro
agregado más que `eliminar_parametro_webservice`; si hace falta revertir, se vuelve a dejar el SSQL de
la cabecera igual al actual (sin `@OBSERVACION_USUARIO`) y se elimina el parámetro agregado.
