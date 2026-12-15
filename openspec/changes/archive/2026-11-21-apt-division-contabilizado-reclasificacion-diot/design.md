# Design

## Context

Estado vigente (después de la 6854, la 6886 y la 6892):

- `PRV_VAL_RENG_ORIG_DIV_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN, P_ES_CAMBIO_ART)` bloquea por `DET_COMPRO_PROV_COND_CC` cuando `P_ES_CAMBIO_ART = 0` y el comprobante está contabilizado (`PRV_GET_CONTAB_COMP_PROV`).
- `PRV_CALC_DIV_RENGLON_PROV(..., P_MIN_DESTINOS)`:
  - Paso 5: misma `COD_CUENTA_COMPRA` si está contabilizado.
  - Paso 5b: alícuota configurada para cada destino.
  - Paso 6: recalcula IVA e impuesto con `JKMT_TOTAL_IMP_ART_PROV_INV` y prorratea solo no gravado, exento y percepciones.
  - Centro de costo: el del original si está contabilizado.
  - Lo llaman `PROC_GET_CALC_DIV_RENG_PROV` (2), `PROC_INS_DIV_RENGLON_PROV` (2) y `PRV_CALC_CAMBIO_ART_PROV` (1).
- `PRV_CALC_CAMBIO_ART_PROV`: en un contabilizado, sobre el resultado anterior, exige la misma alícuota contra lo grabado y devuelve los importes del original. El mensaje es "El comprobante está contabilizado y el artículo X no tiene la misma alícuota que el renglón del artículo Y."
- `PROC_INS_DIV_RENGLON_PROV` inserta los renglones nuevos en `MAX(ORDEN) + i`, borra el original (la FK `FK_DET_COMPRO_PROV_COND_CC2` es `CASCADE`), vacía el staging y, si no está contabilizado, borra el asiento de módulo.
- `DET_COMPRO_PROV_COND_CC`:
  - Columnas: `COD_DET_COMP_PROV_CONDI_CC` (PK), `COD_COMPROBANTE_PROVEEDOR`, `ORDEN`, `COD_CONDICIONAL`, `IMPORTE_REFERENCIA` (`DOUBLE PRECISION`) y `ORIGEN`.
  - El trigger `CRE_DET_COMPRO_PROV_COND_CC` está **inactivo**: la PK se asigna con `GEN_ID(GEN_DET_COMPRO_PROV_COND_CC, 1)`, igual que en `PROC_ACT_COND_DET_COMP_PROV`.
  - `IMPORTE_REFERENCIA` es el `NETO` del renglón al generarse.
- `DET_COMPRO_PROV_ALI_COND_CC` (PK `COD_DET_COMPPROV_ALI_CONDI_CC`, generador `GEN_DET_COMPRO_PROV_ALI_COND_CC`, trigger inactivo, `ORIGEN` 'ALICUOTAS', `IMPORTE_REFERENCIA` ≈ `IMPORTE` de su fila de alícuota) cuelga de **`DET_COMPROBANTES_PROV_ALICUOTAS`** por `FK_DET_COMPPRV_ALI_COND_CC2` (`COD_COMPROBANTE_PROVEEDOR`, `ORDEN`, CASCADE), no del detalle de artículos. La generan `PROC_ACT_CONDICIONAL_COMP_PROV` y `PROC_ACT_CONDI_DETALI_COMPPROV`.
- `DET_COMPROBANTES_PROV_ALICUOTAS` (PK `COD_COMPROBANTE_PROVEEDOR` + `ORDEN`, sin generador) tiene una fila por alícuota de cada renglón (IVA con `ES_IVA` 1; retenciones con `ES_PERCEPCION` 1; hasta 5 por renglón), vinculada al renglón por `ORDEN_DETALLE` (sin FK; en el 13% de las filas `ORDEN` ≠ `ORDEN_DETALLE`). El `IMPORTE` de la fila de IVA coincide con el `IVA` del renglón (15317 de 15318 en DESARROLLO).
- `PROC_EXPORTAR_DIOT_BORRADOR` lee por `ORDEN_DETALLE` el tipo de IVA (`COD_CUENTA_TRASLADO_IVA_1`), las retenciones ISR/IVA/cedular y la tasa 0 de cada renglón.

## Goals / Non-Goals

**Goals:**
- Que dividir un renglón de un contabilizado deje intactos, comprobante por comprobante, la suma de cada importe del detalle, el centro de costo, la cuenta de compra, las condicionales (en total) y el asiento.
- Reusar la regla de alícuota de la 6892 con el mismo mensaje.
- Mantener las firmas: ni el formulario ni los webservices cambian.

**Non-Goals:**
- Las filas de `DET_COMPROBANTES_PROV_ALICUOTAS` que la división no contabilizada deja con `ORDEN_DETALLE` huérfano (9 en DESARROLLO): ahí los importes se recalculan con otra alícuota, así que la fila de alícuota no se puede prorratear; se regenera al grabar el comprobante.
- Tocar `PRV_CALC_CAMBIO_ART_PROV` ni `PROC_UPD_CAMBIO_ART_RENG_PROV`.

## Decisions

### 1. El bloqueo por condicionales se elimina del todo
En `PRV_VAL_RENG_ORIG_DIV_PROV` sale la condición sobre `DET_COMPRO_PROV_COND_CC`. Ya no bloqueaba en el cambio de artículo ni en el no contabilizado, y ahora tampoco en la división de un contabilizado. `P_ES_CAMBIO_ART` queda en la firma, porque se sigue usando para el texto de los mensajes, y `V_ES_CONTAB` deja de usarse. El mensaje de dependencias deja de nombrar "centros de costo".

Alternativa descartada: que el bloqueo quede detrás de un flag. No queda ningún caso que bloquear.

### 2. Rama contabilizada en `PRV_CALC_DIV_RENGLON_PROV`
Con `V_ES_CONTAB = 1`:
- **5b (nuevo comportamiento)**: si la base gravable del original (`TOTAL - NO_GRAVADO - EXENTO - PERC_IVA - PERC_IMP`) es > 0, para cada destino del staging se suma `IVA`, `IMPUESTO`, `EXENTO` y `NO_GRAVADO` de `JKMT_TOTAL_IMP_ART_PROV_INV(destino, base_original, proveedor, FECHA)`, redondeados a 2 decimales. El IVA y el impuesto tienen que diferir en no más de 0,01 de lo grabado en el original, y el exento y el no gravado tienen que dar 0. Si no, una fila con el mismo mensaje que la 6892. Reemplaza al control de "alícuota configurada", que queda solo para el no contabilizado: la nueva regla es más estricta y lo incluye.
- **6 (nuevo comportamiento)**: `k = TOTALᵢ / TOTAL`. `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA` y `PERCEPCION_IMPUESTO` = `ROUND(original × k, 2)`, y el último destino recibe `original - acumulado`. `NETO = TOTALᵢ - (los seis)` e `IMPORTE = NETO + NO_GRAVADO + EXENTO`. Como `Σ TOTALᵢ = TOTAL` y los seis suman exacto, `Σ NETOᵢ = NETO` original.

El no contabilizado queda igual que hoy.

**Cambio de artículo** (`P_MIN_DESTINOS = 1`): un solo destino es el último, así que recibe exactamente los importes del original. Es lo mismo que después fija `PRV_CALC_CAMBIO_ART_PROV`. La regla de alícuota es la misma y con el mismo mensaje, así que el error sale antes pero el texto es idéntico. Por eso no hace falta tocar `PRV_CALC_CAMBIO_ART_PROV`.

Alternativa descartada: recalcular con la alícuota y validar que el total de IVA coincida. Tendría diferencias de redondeo entre renglones y no garantiza la suma exacta.

### 3. Traslado de condicionales en `PROC_INS_DIV_RENGLON_PROV`
Si `V_ES_CONTAB = 1`, después de insertar los renglones nuevos y **antes** del `DELETE` del original:
1. Para cada fila de `DET_COMPRO_PROV_COND_CC` del original (orden por PK), se recorren los renglones nuevos (`ORDEN > V_MAX_ORDEN`, por `ORDEN`) y se inserta una copia con `GEN_ID(GEN_DET_COMPRO_PROV_COND_CC, 1)`, el mismo `COD_CONDICIONAL` y `ORIGEN`, y `IMPORTE_REFERENCIA = ROUND(original × TOTALᵢ / TOTAL, 2)`. El último renglón recibe `original - acumulado`.
2. Para cada fila de `DET_COMPROBANTES_PROV_ALICUOTAS` con `ORDEN_DETALLE = P_ORDEN` (por `ORDEN`) y cada renglón nuevo (por `ORDEN`), se inserta una fila con `ORDEN = MAX(ORDEN) + 1` de las alícuotas del comprobante, `ORDEN_DETALLE` = el renglón nuevo, `IMPORTE = ROUND(original × TOTALᵢ / TOTAL, 2)` (el último renglón recibe el resto) y el resto de las columnas copiadas (`COD_ALICUOTA`, `COD_TIPO_ALICUOTA`, `DETALLE`, `ES_IVA`, `ES_PERCEPCION`, `DESCUENTO_RECARGO`, cuentas de traslado). A cada fila de alícuota nueva se le copian las `DET_COMPRO_PROV_ALI_COND_CC` de la fila original (`GEN_ID(GEN_DET_COMPRO_PROV_ALI_COND_CC, 1)`, mismo `COD_CONDICIONAL` y `ORIGEN`, `IMPORTE_REFERENCIA` prorrateado igual).
3. Se borran las filas originales de `DET_COMPROBANTES_PROV_ALICUOTAS` (`ORDEN_DETALLE = P_ORDEN` y `ORDEN` ≤ el máximo previo): sus condicionales se van por la cascada de `FK_DET_COMPPRV_ALI_COND_CC2`. No hay `DELETE` sobre `DET_COMPRO_PROV_ALI_COND_CC`. Las de `DET_COMPRO_PROV_COND_CC` se van con la cascada del `DELETE` del renglón.

Con el mismo `k = TOTALᵢ / TOTAL` y redondeo que `PRV_CALC_DIV_RENGLON_PROV`, la fila de IVA de cada renglón nuevo da su `IVA`, y la DIOT sigue encontrando el tipo de IVA y las retenciones por `ORDEN_DETALLE`.

Se prorratea el `IMPORTE_REFERENCIA` original en vez de usar el `NETO`/`IVA` de cada renglón nuevo. Así el total de cada condicional se conserva aunque el original no coincidiera con el neto (pasa en el 35% de las filas). `TOTALᵢ` se lee de los renglones ya insertados (`TOTAL` es `COMPUTED BY`) y `TOTAL` del original antes de borrarlo.

Es un acceso directo a tablas reales dentro de un SP de negocio, el mismo patrón que `PROC_UPD_CAMBIO_ART_RENG_PROV` (6892): no hay ningún SP que copie condicionales. No necesita un ADR porque no es acceso directo desde la app.

### 4. Orden de aplicación
Los tres son `CREATE OR ALTER` con la misma firma: 01 `PRV_VAL_RENG_ORIG_DIV_PROV`, 02 `PRV_CALC_DIV_RENGLON_PROV`, 03 `PROC_INS_DIV_RENGLON_PROV`. Los respaldos van antes en `rollback/`. El 03 (ya aplicado) resolvía mal el traslado de alícuotas (copiaba `DET_COMPRO_PROV_ALI_COND_CC` con el `ORDEN` del renglón): lo corrige el 04, otro `CREATE OR ALTER` de `PROC_INS_DIV_RENGLON_PROV` con la misma firma y respaldo = la versión del 03. Después se verifica `RDB$VALID_BLR` de los tres y de `PRV_CALC_CAMBIO_ART_PROV`, `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_SEMI_DIV_RENG_PROV`.

### 5. Impresión del comprobante y sus asientos
Pedido agregado al change el 2026-11-21. No toca la lógica de la división.
- **Comprobante**: se reusa el webservice `PROC_GET_FORMATO_COMPROBANTE` tal cual está. Se lo llama como en `ver_comprobantes_proveedores` (`1002011707-100203848-ACEPTAR_CLICK.js`), con `COD_TALONARIO` y `COD_COMPROBANTE_PROVEEDOR`. El SP elige el reporte (el del formato del talonario o, por defecto, `FacturaProv`) y arma `JSON_PARAMETROS`, y el JS abre `ReporteJKMT.stimulsoft(REPORTE_JK3, JSON.parse(JSON_PARAMETROS), '', false)`. El JS no decide nada (BD-01).
- **Asientos**: `PROC_GET_COMP_PROV_COM_X_COD`, que ya carga la cabecera en `cargarDatosBasicosComprobante`, agrega al final las salidas `COD_ASIENTO_MODULO` (`ASIENTOS_MODULOS.COD_ASIENTO` del comprobante) y `COD_ASIENTO_CONTABLE` (con `LEFT JOIN ASIENTOS`, así que solo viene si el asiento existe). Si hubiera más de una fila en `ASIENTOS_MODULOS` (en DESARROLLO no hay ninguna), toma primero la contabilizada. Las variables se ponen en nulo antes del `SELECT ... INTO`. La empresa para `crAsientosContablesModulos` es el `COD_EMPRESA` que el SP ya devuelve (`TIPOS_COMPROBANTES.COD_EMPRESA`). Se eligió esto en lugar de un SP nuevo, a pedido del desarrollador. Riesgo bajo: los dos webservices que lo consumen usan `SELECT *`.
- **Habilitación**: `actualizarBotonesImpresion(datos)` en `FORM_SCRIPTS.js` recibe la fila de `PROC_GET_COMP_PROV_COM_X_COD`, guarda los códigos en variables del formulario y habilita o deshabilita los botones.
  - Se llama desde `cargarDatosBasicosComprobante`.
  - Después de confirmar una división o un cambio de artículo, `refrescarBotonesImpresion(codComprobante)` vuelve a pedir la fila con `WebserviceJKMT.Ejecutar("PROC_GET_COMP_PROV_COM_X_COD", ...)` sin recargar el resto de los datos, para no pisar lo que el usuario tenga cargado en pantalla.
  - `FORM_ONLOAD.js` deshabilita los tres botones con `actualizarBotonesImpresion(null)`. Lo usan Limpiar y también Guardar, porque `actualizarNroComprobanteNuevo` limpia el formulario al terminar: por eso después de guardar no hace falta refrescar.
  - Hallazgo de la implementación: `mover_control` deja el control antes del indicado en `nuevoControlAnteriorId`, no después.
- **Parámetros de los reportes**:
  - `reporteAsientoModulos`: `{ COD_ASIENTO_MODULO, P_COD_ASIENTO_MODULO }`, como `BTN_VER_ASIENTO_CLICK` de `ver_comprobantes_proveedores`.
  - `crAsientosContablesModulos`: `{ PCOD_ASIENTO, COD_EMPRESA_ENTRADA }`. Sus webservices son `PROC_GET_ASIE_CONT_X_FILTRO(PCOD_ASIENTO, COD_FILTRO)`, que con `COD_FILTRO` nulo devuelve solo ese asiento, y `PROC_GET_EMPRESA_REPORT(COD_EMPRESA_ENTRADA)`.
- **Estructura**:
  - Tres BUTTON (`COD_TIPO_CONTROL` 25) en `CONTROL_FORM_111122733`, después de `btnArchivos`, con `RESPONSIVE` `col-md-2` como los botones vecinos.
  - Un `click` por botón con `crear_evento_control`. La lógica de cada uno es una llamada a una función de `FORM_SCRIPTS.js` (`imprimirComprobante`, `imprimirAsientoModulo`, `imprimirAsientoContable`), que antes valida que haya comprobante cargado.

## Risks / Trade-offs

- [**BREAKING**: un contabilizado sin condicionales que hoy se divide en destinos de otra alícuota pasa a rechazarse] → Es el criterio pedido: la reclasificación no altera la contabilidad. Para otra alícuota, se borra el asiento y se regenera.
- [`JKMT_TOTAL_IMP_ART_PROV_INV` procesa solo la primera alícuota] → La comparación usa la suma de lo que devuelve, igual que la 6892, así que tiene la misma limitación que el cambio de artículo.
- [Condicionales de `ORIGEN` 'ARTICULO' copiadas a un artículo distinto] → Se conservan a propósito (decisión del desarrollador): corresponden al asiento vigente. Si se regenera el asiento, se recalculan.
- [La PK de las copias depende de generadores con triggers inactivos] → Se usa `GEN_ID` explícito, como el generador original. En DESARROLLO `GEN_DET_COMPRO_PROV_COND_CC` = `MAX(PK)` = 10808.
- [Dos destinos con el mismo artículo] → No pueden existir: el staging tiene clave única por artículo.
- [La DIOT compara el IVA del renglón con el `DEBE` del asiento para corregir el tipo de IVA] → Con el IVA prorrateado no encuentra la línea del asiento y conserva el tipo de IVA copiado de la fila de alícuota original, que es el correcto.
- [03 aplicado en DESARROLLO con el traslado de alícuotas mal resuelto] → Falla por FK en contabilizados con condicionales de alícuota sin grabar nada; el 04 lo reemplaza.

## Migration Plan

1. Respaldar los tres SPs en `rollback/` con `extract_ddl`.
2. Aplicar 01 a 04 en DESARROLLO con `jkmate-apply`.
3. Verificar con datos: un contabilizado con condicionales (división), uno sin condicionales con otra alícuota (rechazo), uno no contabilizado (sin cambios) y un cambio de artículo contabilizado (sin cambios).

4. Impresión: aplicar el 05 (`PROC_GET_COMP_PROV_COM_X_COD`), linkear las dependencias, crear los botones y sus eventos, y compilar.

Rollback: aplicar los `rollback/*.sql` en orden inverso (05, 04, 03, 02, 01). No hay cambios de esquema. Los botones de impresión se pueden dejar ocultos si hiciera falta (no hay tool para borrar eventos).

Producción: viaja como migración de los cuatro SPs (`PRV_VAL_RENG_ORIG_DIV_PROV`, `PRV_CALC_DIV_RENGLON_PROV`, `PROC_INS_DIV_RENGLON_PROV` y `PROC_GET_COMP_PROV_COM_X_COD`), más el formulario por el circuito habitual de formularios.
