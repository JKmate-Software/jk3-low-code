## Context

Ver `proposal.md` (Why) y los dos specs del change. Estado actual que condiciona el diseño (verificado en
DESARROLLO el 2026-10-20 con `extract_ddl`, `get_indices` y `query_database`):

- **Vínculo pago → factura.** `CUOTAS_PROVEEDORES` tiene una fila por cancelación de cada cuota de un crédito de
  proveedor:
  - PK `COD_CREDITO_PROVEEDOR, CUOTA, PAGO`.
  - Lleva `COD_MOVIMIENTO_FONDO` (pago) o `COD_COMPROBANTE_PROVEEDOR` (NC), más `MONTO_PAGADO` y `ANULADO`.
  - Índice FK `FK_CUOTAS_PROVEEDORES5` sobre `COD_MOVIMIENTO_FONDO`.
  - La factura se llega por `CREDITOS_PROVEEDORES.COD_COMPROBANTE_PROVEEDOR` → `COMPROBANTES_PROVEEDORES`.
- **Retenciones.** `PROVEEDORES_RET_IVA_FUENTE` lleva:
  - `COD_MOVIMIENTO_FONDO`, `COD_COMPROBANTE_PROVEEDOR`, `RETENCION_FUENTE`, `RETENCION_ICA` y `RETENCION_IVA`.
  - Índices sobre `COD_MOVIMIENTO_FONDO` y `COD_COMPROBANTE_PROVEEDOR`.
  - `PROC_LIST_CONTROL_MOV_CONTABLE` ya la cruza por movimiento.
  - **En Plenitud** (prechequeo 1.1, 2026-10-20) todas sus filas están en movimientos propios: "Retencion
    Fuente", "Retencion ICA" y "RETENCION DE IVA", de categoría "Pago". Esos movimientos cancelan cuotas de la
    factura en `CUOTAS_PROVEEDORES`, igual que el pago.
  - No hay campo que vincule la retención con su pago: `COD_MOVIMIENTO_FONDO_ASOC`, `_REF`,
    `ID_PAGO_MASIVO_PROV` y `COD_PROPUESTA` vienen nulos. Solo comparten la factura.
  - 351 facturas de 2026 se cancelaron con más de un pago tipo 128.
- **Reversiones.** El movimiento original apunta a su reversión con `MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO`;
  las reversiones lo tienen nulo. Se verificó en DESARROLLO el 2026-10-20: P-0001-00800008 apunta a
  R-0001-12345679, y ninguna "Reversión de fondos" lo tiene informado. `MOVIMIENTOS_FONDOS.FECHA` es `TIMESTAMP`,
  con índice `IDX_MOVIMIENTOS_FONDOS_FECHA`.
- **Empresa.** El patrón existente (`PROC_LIST_CONTROL_MOV_CONTABLE`) es
  `COALESCE(TC.COD_EMPRESA, -1) = COALESCE(:COD_EMPRESA, TC.COD_EMPRESA, -1)`. `MOVIMIENTOS_FONDOS` no tiene
  sucursal propia.
- **Filtro por claves.** El webservice `PROC_LLENAR_TABLA_TEMP_FILTRO` (111121135) recibe `CLAVES` separadas
  por `|`, inserta en `TABLA_TEMPORAL_FILTRO (FILTRO, CLAVE_UNICA)` y devuelve `FILTRO`. Usa `SPLIT_STRING2`.
- **Base.** DESARROLLO es `ISO8859_1`, así que los scripts van solo en ASCII. Los datos de DESARROLLO no son de
  Plenitud: no existen los tipos 128, 130 ni 10368 de los criterios de aceptación.
- **Grilla.** En `cFuncionesGrillas.js`:
  - `FuncionesGrillas.seleccionado(id)` devuelve, en multiselección, el array de claves marcadas (`_valores`).
  - `FuncionesGrillas.seleccion(indice, id, estado, evento)` marca o desmarca una fila por índice.
  - `seleccionarNinguno(id)` desmarca todas.
- **SELECT AJAX y mensajes.** `$("#X").SelectJKMT().selectItem(valor, texto)` fija un SELECT AJAX. No hay
  prompt: solo `BSAlert`, `BSConfirm` y `BSNotify`.

## Goals / Non-Goals

**Goals:**
- Un único SP de listado set-based por movimiento. Las reglas de motivo se resuelven en la base (BD-01) y el JS
  solo junta filtros y muestra.
- Tablas de selecciones genéricas (formulario + nombre de control). Una pieza de plataforma futura las reutiliza
  sin migrar datos.

**Non-Goals:**
- Cuadrar con el Informe Control Contable Módulo o con saldos contables.
- Mostrar NC aplicadas a la factura: el informe lista egresos y la NC no es un egreso.
- Tomar como tercero el `COD_CLIENTE`/`COD_EMPLEADO` de las líneas al DEBE. La tarea solo pide `TERCERO`,
  `NRO_DOCUMENTO` y `COD_PROVEEDOR`; se puede sumar después sin cambiar el contrato.
- Eliminar selecciones, versiones por usuario y permisos por creador.

## Decisions

### D1. Modelo de selecciones

- **`GRILLA_SELECCIONES`**:
  - `COD_GRILLA_SELECCION INTEGER` (PK, `GEN_GRILLA_SELECCIONES`).
  - `NOMBRE VARCHAR(100)`.
  - `COD_PROCESO_SISTEMA INTEGER` (FK `PROCESOS_SISTEMAS`).
  - `CONTROL_GRILLA VARCHAR(50)`: el ID del control, p. ej. `GRILLA_TIPOS_COMP`.
  - Auditoría: `COD_USUARIO_CREA INTEGER` (FK `USUARIOS`), `FECHA_HORA_ALTA TIMESTAMP`,
    `COD_USUARIO_MODIFICA INTEGER` (FK `USUARIOS`) y `FECHA_HORA_MODIFICACION TIMESTAMP`.
  - Índice único por expresión `UQ_GRILLA_SELECCIONES_NOMBRE`, `COMPUTED BY` formulario + `|` +
    `UPPER(CONTROL_GRILLA)` + `|` + `UPPER(TRIM(NOMBRE))`. Firebird 3 no indexa columnas computadas, pero sí
    expresiones. Respalda en la base la validación de nombre repetido que hace `PROC_INS_GRILLA_SELECCION`, sin
    distinguir mayúsculas ni espacios.
- **`DET_GRILLA_SELECCIONES`**:
  - `COD_GRILLA_SELECCION INTEGER` (FK con `ON DELETE CASCADE`).
  - `VALOR BIGINT`: la clave de la fila de la grilla. Es numérica, como pide la tarea, y `BIGINT` cubre claves
    de otras grillas.
  - PK `(COD_GRILLA_SELECCION, VALOR)`.
- **Alternativas descartadas**:
  - Guardar el `COD_PROCESO_SIST_CONTROL_MOD` del control: cambia con cada modificación del control. El ID de
    texto es estable y legible.
  - Guardar los valores en un BLOB: impide consultar por `JOIN`.

### D2. SPs de selecciones

Siguen el contrato `RESULTADO`/`MENSAJE_ERROR` y el envío en bloque por BLOB.

- **`PROC_INS_GRILLA_SELECCION`** ("Guardar como"):
  - Parámetros: `P_NOMBRE`, `P_COD_PROCESO_SISTEMA`, `P_CONTROL_GRILLA`, `P_COD_USUARIO` y `P_VALORES` (BLOB, `|`).
  - Valida nombre vacío, nombre repetido y valores vacíos.
  - Inserta la cabecera, delega el detalle y devuelve el `COD_GRILLA_SELECCION` nuevo.
- **`PROC_MOD_GRILLA_SELECCION`** ("Guardar"):
  - Parámetros: `P_COD_GRILLA_SELECCION`, `P_COD_USUARIO` y `P_VALORES`.
  - Valida que la selección exista y que haya valores.
  - Actualiza la auditoría de modificación y delega el detalle.
- **`PRV_SET_DET_GRILLA_SELECCION`** (privado): borra el detalle de la selección e inserta los valores con
  `SPLIT_STRING2` (`GROUP BY` para descartar repetidos).
- **`PROC_LIST_GRILLA_SELECCIONES(P_COD_PROCESO_SISTEMA, P_CONTROL_GRILLA)`**: devuelve código, nombre, alias del
  creador y fecha. Lo usa el `DATASET` de `SEL_SELECCION`, con los dos parámetros como literales en el SQL
  porque el formulario y el control son fijos.
- **Por qué dos SPs públicos y no un `PROC_SET_` único**: las convenciones solo listan `INS`/`DEL`/`GET`/`LIST`
  /`VAL`. `MOD` ya se usa en la base (`PROC_MOD_SEMI_COMP_SELECCIONA`) y cada SP queda con una validación clara.
- **Nombres**: todos tienen 31 caracteres o menos (el más largo, `PRV_SET_DET_GRILLA_SELECCION`, tiene 28).

### D3. Grilla de tipos de comprobante

**`PROC_LIST_TIPOS_COMP_EGRESOS(P_COD_GRILLA_SELECCION)`**:
- Devuelve `COD_TIPO_COMPROBANTE`, `DESCRIPCION`, `CATEGORIA` (= `TIPO_COMPROBANTE`), `EMPRESA` y
  `SELECCIONADO` (1 si el tipo está en `DET_GRILLA_SELECCIONES` de esa selección).
- Lista los tipos con al menos un `MOVIMIENTOS_FONDOS`, por `EXISTS` sobre el índice `FK_MOVIMIENTOS_FONDOS07`,
  sin la categoría que empieza con `Reversi`.
- No filtra por empresa. Si la grilla dependiera de `SEL_EMPRESA`, "Guardar" con una empresa elegida borraría de
  la selección los tipos de las otras empresas.

En el JS, `cargarTiposComprobante(codSeleccion)` hace tres pasos:
1. Llena `GRILLA_TIPOS_COMP` (clave primaria `COD_TIPO_COMPROBANTE`, multiselección activada en `onLoad`).
2. Desmarca todo con `seleccionarNinguno`.
3. Marca con `FuncionesGrillas.seleccion(indice, id, true, false)` las filas con `SELECCIONADO = 1`.

**Alternativa descartada**: una columna de checkbox editable. Duplica la multiselección que ya tiene la
SELGRID, y `seleccionado()` ya devuelve las claves marcadas.

### D4. Pasaje de la selección al informe

Es el mismo patrón que el Informe Control Contable:
1. `FuncionesGrillas.seleccionado("GRILLA_TIPOS_COMP").join("|")` → `PROC_LLENAR_TABLA_TEMP_FILTRO` → `FILTRO`.
2. `FILTRO` → `PROC_LIST_EGRESOS_MOTIVO.P_FILTRO_TIPOS_COMP`.

Se pasa lo marcado en pantalla, no el código de la selección guardada, para poder emitir un listado puntual sin
guardar (spec, escenario "Usar una selección modificada sin guardarla").

### D5. `PROC_LIST_EGRESOS_MOTIVO`

**Firma**: `P_FECHA_DESDE DATE`, `P_FECHA_HASTA DATE`, `P_COD_EMPRESA INTEGER` y `P_FILTRO_TIPOS_COMP INTEGER`.

**Salida**:
- Contrato: `RESULTADO` y `MENSAJE_ERROR`.
- Clave de la grilla: `NRO_FILA`.
- Columnas: `COD_MOVIMIENTO_FONDO`, `FECHA`, `NRO_COMPROBANTE`, `TIPO_COMPROBANTE`, `MOTIVO`, `TERCERO`,
  `NRO_DOCUMENTO`, `CONCEPTO`, `TOTAL_EGRESO`, `NRO_FACTURA`, `FECHA_FACTURA`, `MONTO_APLICADO`,
  `RETENCION_FUENTE`, `RETENCION_ICA`, `RETENCION_IVA` y `EMPRESA`.
- Los importes son `DECIMAL(18,3)`.

**Validaciones** (una fila con `RESULTADO = 0`): fechas vacías, rango invertido y filtro vacío.

**Cursor principal**:
- Fecha: `MF.FECHA >= :P_FECHA_DESDE AND MF.FECHA < DATEADD(1 DAY TO :P_FECHA_HASTA)`. Así usa el índice de
  fecha e incluye el día completo; `CAST(MF.FECHA AS DATE) BETWEEN` no usaría el índice.
- Además, `MF.ANULADO = 0`, `JOIN TABLA_TEMPORAL_FILTRO` por `COD_TIPO_COMPROBANTE` y el filtro de empresa del
  patrón existente.
- Excluye las reversiones con `TC.TIPO_COMPROBANTE NOT STARTING WITH 'Reversi'`. Es ASCII y en la base solo
  "Reversión de fondos" empieza así (verificado para Plenitud en `amo-saldos-pasivos-fecha-corte`).
- Excluye los revertidos con `MF.COD_MOVIMIENTO_REVERTIDO IS NULL`. La misma condición se aplica a `PM` (primer
  pago) y a `RM` (retenciones). El script 07 lo tenía invertido (`NOT EXISTS` de otro movimiento que apunte a
  este) y lo corrige el script 08.
- Orden: `MF.FECHA, NRO_COMPROBANTE`.

**Por cada movimiento**, gana la primera regla que devuelva filas:
1. **Factura**: `FOR SELECT` agrupado por factura sobre `CUOTAS_PROVEEDORES` → `CREDITOS_PROVEEDORES` →
   `COMPROBANTES_PROVEEDORES` → `PROVEEDORES`, con `COALESCE(CP.ANULADO, 0) = 0` y `SUM(CP.MONTO_PAGADO)`.
   Retenciones, por cada factura:
   - **Primer pago**: `SELECT FIRST 1` sobre las cuotas de los créditos de la factura (`CREDITOS_PROVEEDORES` por
     `COD_COMPROBANTE_PROVEEDOR`). Cuenta solo movimientos vigentes (`ANULADO = 0`, no reversión, no revertidos)
     y que no sean de retención (`NOT EXISTS` en `PROVEEDORES_RET_IVA_FUENTE` por `COD_MOVIMIENTO_FONDO`).
     Ordena por `FECHA, COD_MOVIMIENTO_FONDO`.
   - Si ese primer pago es el egreso actual, se suman las retenciones de la factura: `PROVEEDORES_RET_IVA_FUENTE`
     por `COD_COMPROBANTE_PROVEEDOR`, unida a `MOVIMIENTOS_FONDOS` vigentes. Si no, van en 0.
   - Que la retención sea un movimiento de retención se decide por los datos (tiene filas en
     `PROVEEDORES_RET_IVA_FUENTE`) y no por el nombre del tipo. Así no depende de cómo se llamen los tipos en
     cada base.
   - **Alternativas descartadas**:
     - Repetir las retenciones en cada pago de la factura: duplica la suma en las 351 facturas con varios pagos.
     - Calcular el primer pago solo dentro del listado: al listar dos períodos seguidos, la retención sale en los
       dos. Lo decidió el desarrollador.
2. **Proveedor o cliente** del movimiento: proveedor (`RAZON_SOCIAL`, `CUIT`) o cliente (`NOMBRE`,
   `COALESCE(CUIT, NRO_DOCUMENTO)`, como en `PROC_LIST_CONTROL_MOV_CONTABLE`).
3. **Tercero del detalle**: `FOR SELECT` agrupado sobre `DET_MOVIMIENTOS_FONDOS` con `DEBE > 0` y tercero:
   - Nombre: `COALESCE(NULLIF(TRIM(D.TERCERO), ''), P.RAZON_SOCIAL)`.
   - Documento: `COALESCE(NULLIF(TRIM(D.NRO_DOCUMENTO), ''), P.CUIT)`.
   - Monto: `SUM(D.DEBE)`.
4. **Sin tercero**: una fila con `CONCEPTO`.

En 2 a 4, las retenciones van en 0: sin factura no hay retenciones que atribuir.

**Por qué un solo SP sin privado**: no hay otro consumidor. El sibling `PROC_LIST_SALDOS_PASIVOS_CORTE` se partió
porque el privado se reutilizaba; acá no hay totales que calcular.

**Alternativa descartada**: un `UNION` de cuatro `SELECT` con `NOT EXISTS` encadenados. Repite las mismas
subconsultas por movimiento y la precedencia entre reglas queda menos explícita.

### D6. Formulario

`abm/informe_egresos_motivo`: categoría 415, plantilla 1, módulo Contabilidad, sin `NOMBRE_TABLA`, así que las
grillas son SELGRID (GRID-01).

**Controles**:

| Grupo | Controles |
|---|---|
| Filtros | `FECHA_DESDE` y `FECHA_HASTA` (FECHA, 27, requeridas) y `SEL_EMPRESA` (SELECT AJAX, 17, `DATASET` `SELECT * FROM PROC_GET_EMPRESAS`, clave `COD_EMPRESA`, descripción `RAZON_SOCIAL`) |
| Selecciones | `SEL_SELECCION` (17, `DATASET` `PROC_LIST_GRILLA_SELECCIONES`), `NOMBRE_SELECCION` (INPUT TEXT, 1), `BTN_GUARDAR_SELECCION` y `BTN_GUARDAR_COMO` (25) |
| Tipos de comprobante | `GRILLA_TIPOS_COMP` (20, multiselección) |
| Acciones | `BTN_BUSCAR` y `BTN_EXPORTAR` (25) |
| Resultado | `GRILLA_EGRESOS` (20, clave `NRO_FILA`, importes con `jk_Numero`, GRID-02) |

**JS**:
- Funciones en `SCRIPTS`: `cargarTiposComprobante`, `guardarSeleccion`, `guardarSeleccionComo`,
  `buscarEgresos`, `limpiarResultado` y `exportarExcel`.
- Los eventos solo llaman a esas funciones.
- El Excel sale con `XLSX.utils.json_to_sheet` + `XLSX.writeFile`, como `consulta_saldos_pasivos`.
- El usuario sale de `_usuario.COD_USUARIO`.
- **Alternativa descartada para el nombre en "Guardar como"**: un modal propio. El IDE no tiene prompt, y un
  INPUT TEXT visible es más simple.

## Risks / Trade-offs

- **[Retenciones que no se muestran]** Hay dos casos en que una factura no muestra sus retenciones en el
  listado: cuando se canceló sin ningún pago (solo con retención y NC), o cuando su primer pago cae fuera del
  período listado.
  → La guía de usuario (7.1) lo explica. Para verlas igual, el usuario marca los tipos de retención en
  `GRILLA_TIPOS_COMP` y salen como filas "Pago de factura".
- **[Rendimiento]** Por cada movimiento hay hasta tres subconsultas indexadas, y en las filas de factura se
  suman dos más (primer pago y retenciones). Un período largo con todos los tipos marcados puede tardar.
  → Medir en Plenitud con un mes completo (task 5.2). Si tarda, acotar el rango máximo en la validación del SP.
- **[`seleccion()` antes del redibujo]** Si `llenarGrilla` redibuja la grilla en forma asincrónica, marcar filas
  justo después no tiene efecto.
  → Verificarlo en la prueba 4.2. Si falla, marcar dentro del callback de `recargarGrilla` (`onComplete`) en vez
  de después de `llenarGrilla`. **Confirmado en 4.2** (DataTables carga el idioma desde una URL e inicializa en
  forma asincrónica): se marca en el `onComplete` de `FuncionesGrillas.llenarGrillaConPost`.
- **[Selecciones compartidas sin dueño]** Cualquiera puede pisar una selección ajena con "Guardar". Es lo que
  pide la tarea.
  → `COD_USUARIO_MODIFICA` deja rastro de quién la cambió.

## Migration Plan

1. En DESARROLLO, aplicar los scripts 01 a 07 de `db-scripts/informe_egresos_motivo/pendientes/` en orden, con
   la confirmación del programador (`jkmate-apply`).
2. Crear el formulario y probar.
3. En el pase a Plenitud, correr los mismos scripts a mano, porque producción no tiene escritura habilitada, y
   pasar el formulario.
4. **Rollback**: no hay objetos existentes modificados. Revertir es correr los `DROP` del encabezado de cada
   script en orden inverso (07 → 01) y dar de baja el formulario.
