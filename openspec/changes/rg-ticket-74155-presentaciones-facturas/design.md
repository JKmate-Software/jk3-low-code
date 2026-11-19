## Context

Ver proposal.md (Why). Fuentes de escritorio en `workspace/74155/` (`PresentacionesFacturas*.pas/.dfm`)
y documento de Sebastian Flores (`workspace/74155/Folios de Presentaciones de facturas.docx`).

Estado de la BD en DESARROLLO (verificado 2026-11-12):

- Tablas `PRESENTACIONES_FACTURAS` (PK `COD_PRESENTACION_FACTURA` VARCHAR(50), `GEN_PRESENTACION_FACTURA`)
  y `DET_PRESENTACIONES_FACTURAS` (PK presentación + talonario + nro; campos de rechazo
  `FECHA_RECHAZO`, `COD_MOTIVO_RECHAZO`, `OBSERVACION_RECHAZO` BLOB, `COD_USUARIO_RECHAZA`).
- `PROC_GET_FACTURAS_A_PRESENTAR(PCOD_CLIENTE, PCOD_ENTIDAD, PCOD_USUARIO)`: devuelve `SELECCION`
  y las columnas de la grilla. Solo filtra por `PCOD_CLIENTE`; los otros dos se envían igual.
- `PROC_GET_FACTURAS_PRESENTADAS(PCOD_PRESENTACION_FACTURA)`: facturas de una presentación con datos
  de rechazo y de cabecera (`COD_TALONARIO_PRESENTACION`, `NRO_COMPROBANTE_PRESENTACION`,
  `FECHA_PRESENTACION`, `COD_CLIENTE`, `COD_TIPO_COMPROBANTE_PRESENTA`). `SELECCION` = 1.
- `TABLA_TEMPORAL_FILTRO_COMP` es una tabla común (no GTT): las filas persisten entre llamadas a
  webservice, separadas por `FILTRO`.
- `PROC_INS_PRESENTACION_FACT` hoy **no funciona** (no asigna `NRO_COMPROBANTE_PRESENTACION`,
  inserta `DET_COMPROBANTES` sobre la factura y excluye facturas libres). Lo corrige Sebastian; el
  formulario se construye contra su firma actual:
  `(PCOD_CLIENTE, PCOD_USUARIO, PCOD_TALONARIO_PRESENTACION, PCOD_TIPO_COMPROBANTE,
  PFECHA_PRESENTACION, PFILTRO) → (COD_PRESENTACION_FACTURA, NRO_COMPROBANTE_PRESENTACION)`.

## Goals / Non-Goals

**Goals:**
- Un único formulario no-ABM (sin `NOMBRE_TABLA`) que cubre alta y modificación.
- Reusar los SPs existentes, sin SPs nuevos.

**Non-Goals:**
- Tocar `PROC_INS_PRESENTACION_FACT` (Sebastian) ni el reporte de impresión (change aparte).
- Validar en el formulario reglas de negocio que ya resuelven los SPs.

## Decisions

### D1 — Selector de modo con SELECT fijo
SELECT (`COD_TIPO_CONTROL` 15) con dos opciones cargadas en `FORM_ONLOAD` (excepción de CTRL-01:
lista fija que nunca cambia). Alternativa descartada: dos formularios como en escritorio (el pedido
es uno solo). Según el modo se muestran/ocultan "Buscar facturas" y "+ Factura libre" (alta) o
"Buscar presentación" (modificación), y las columnas de rechazo.

### D2 — Combos SELECT AJAX
Todos SELECT AJAX (17) con `DATASET` a SP (CTRL-01, BD-01), eventos con `onSelectItem`:

| Control | SP | Parámetros |
|---|---|---|
| Entidad | SQL directo: `SELECT CL.NOMBRE, CL.COD_CLIENTE FROM CLIENTES CL INNER JOIN ENTIDADES E ON E.COD_CLIENTE = CL.COD_CLIENTE ORDER BY CL.NOMBRE` (valor `COD_CLIENTE`) | — |
| Tipo comprobante | `PROC_GET_TIPO_COMP_X_TCUSUMOD` | `PTIPO_COMPROBANTE='Remito Presentación Fac.'`, `PCOD_USUARIO`, `PMODULO` |
| Talonario | `PROC_GET_TALONARIOS_ACT_X_TC` | `COD_TIPO_COMPROBANTE` |

El combo de entidades usa la consulta del documento de Sebastian directamente en el `DATASET`:
excepción a CTRL-01 y BD-01 por decisión del desarrollador. Alternativas descartadas:
`PROC_GET_ENTIDADES_CLIENTES` (devuelve `COD_ENTIDAD` y no `COD_CLIENTE`, que es la clave de
`PROC_GET_FACTURAS_A_PRESENTAR`, del browser y de `PROC_INS_PRESENTACION_FACT`) y un SP nuevo. Como
la consulta no trae `COD_ENTIDAD`, `PCOD_ENTIDAD` de `PROC_GET_FACTURAS_A_PRESENTAR` se envía vacío
(el SP no lo usa). Entidad, tipo de comprobante y talonario son SELECT AJAX (17); el selector de modo
(D1) y la columna Motivo Rechazo (D3) no cambian. El valor de `PMODULO`
y que `PROC_GET_TIPO_COMP_X_TCUSUMOD` equivalga a `TIPOS_COMP_USUARIOS_ASIG` de escritorio se
verifica al implementar (task 2.2).

### D3 — Grilla de facturas: SELGRID
SELGRID (20) llenada con `FuncionesGrillas.llenarGrilla` (GRID-01: formulario sin tabla). Columnas:
Sel (`SELECCION`, checkbox), Apellido y Nombre, Nro. Certificado (`NRO_SOCIO`), Fecha
Fallecimiento, Tipo Doc., Nro. Doc., Fecha, Talonario, Nro Comprobante, Total (`jk_Numero`, GRID-02),
Observación Comprobante, Fecha Rechazo, Motivo Rechazo (combo con `PROC_GET_MOTIVOS_RECHAZOS`),
Observación Rechazo; ocultas `COD_SERVICIO_SEPELIO`, `COD_COBERTURA`. El memo de observación de
escritorio se reemplaza por la columna Observación Comprobante. La edición por columna depende del
modo (spec "Registrar rechazos").

### D4 — Guardado con filtro (definido por Sebastian)
Ambos modos: `PROC_GENERAR_FILTRO` (nuevo código + limpieza de temporales con ese código) → una
llamada por fila a la temporal → SP definitivo con `PFILTRO`.

| Modo | Filas | Temporal | Definitivo |
|---|---|---|---|
| Nueva | solo tildadas | `PROC_INS_TABLA_TEMP_FILCOMP_ADC(COD_TALONARIO, NRO_COMPROBANTE, FILTRO, ADICIONAL=null)` | `PROC_INS_PRESENTACION_FACT` |
| Modificar | todas | `PROC_INS_TABLA_TEMP_FILCOAD_CL1(..., ADICIONAL=obs. rechazo, COD_CLAVE1=motivo, FECHA=fecha rechazo)` | `PROC_UPD_PRESENTACION_FACT(PCOD_PRESENTACION_FACTURA, PFILTRO, PCOD_USUARIO)` |

Las llamadas por fila se encadenan (cada una espera a la anterior) y el definitivo se llama solo si
todas devolvieron `RESULTADO = 1`. **Excepción a la convención** "no invocar el mismo webservice en
loop" (`jk3-javascript-conventions`): decisión de Sebastian para reusar los SPs de temporal
existentes. Alternativa descartada: SP nuevo con BLOB.

### D5 — Browsers con SQL directo
Decisión del desarrollador (excepción a "acceso vía SP"):
- `BROW_PRESENTACIONES_FACTURAS`: `SELECT * FROM PRESENTACIONES_FACTURAS WHERE COD_CLIENTE = :COD_CLIENTE`
  (consulta de Sebastian). Devuelve `COD_PRESENTACION_FACTURA` para `PROC_GET_FACTURAS_PRESENTADAS`.
- `BROW_FACTURAS_LIBRES_CLIENTE`: comprobantes del cliente cuyo tipo es `Factura` y que no están en
  `SERVICIO_SEPELIO_ENTIDADES` (condición del documento). Devuelve talonario, número, fecha, total y
  observaciones para agregar la fila.

### D6 — Exportar a Excel desde la grilla
Se exporta la SELGRID visible con el mecanismo de exportación de grillas de JK3 (a confirmar en la
task 5.3); sin consulta propia.

## Risks / Trade-offs

- [`PROC_INS_PRESENTACION_FACT` sin corregir] → el alta no se puede probar de punta a punta; la task
  de prueba del alta queda bloqueada hasta que Sebastian avise. Si cambia la firma, se ajusta el
  evento de guardar.
- [Guardado no atómico: temporales en N llamadas] → si falla una fila no se llama al definitivo; las
  filas huérfanas quedan con un `FILTRO` que nadie reusa (`PROC_GENERAR_FILTRO` limpia por código).
- [Muchas facturas por folio (obra social grande) → N llamadas al guardar] → aceptado por la decisión
  D4; si resulta lento, migrar a un SP con BLOB en otro change.
- [Talonario sin `NUMERACION_AUTOMATICA` o tipo comprobante sin asignar al usuario] → el combo queda
  vacío; se informa al usuario como en escritorio.

## Open Questions

- Mecanismo exacto de exportación de SELGRID a Excel disponible en JK3 (no cambia el alcance).
