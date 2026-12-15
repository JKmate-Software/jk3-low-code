# Design

## Context

Estado actual de `1111210261-modificarComprobantesProveedores` (ver proposal.md, Why):

- **Búsqueda**: la lupa (`CONTROL_FORM_111122779`) abre `MODAL_VER_COMP_PROV` con un iframe a `/abm/ver_comprobantes_proveedores?modoabm=1`, que devuelve el comprobante llamando a `continuarCargarDatosComprobante(cod)` del padre.
- **Carga**: `PROC_GET_COMP_PROV_COM_X_COD` (cabecera), `PROC_GET_COMP_PROV_X_COD` (`DET_COMPROBANTES_PROVEEDORES` con `COD_CONCEPTO_COMPRA IS NULL`), `PROC_GET_CONC_X_COD_COMP_PRO`, `getCuotasCompProv`, `getPDFXMLCompProv`.
- **Guardar Cambios** (`CONTROL_FORM_111122803`): valida período cerrado (`getPeriodosCerrados`) y llama a `PROC_UPDATE_COMP_PROVEEDORES`, que solo toca la cabecera. Nada escribe el detalle hoy.
- **Totales**: 9 `<input>` sueltos dentro del HTMLBOX 111122800, formateados con `formatearNumeroinicio`. Las columnas de `GRIDARTICULOS` se formatean en `GRIDARTICULOS_ONPINTARCELDA` y el importe de cuotas con `toLocaleString('es-Ec')`.
- **Detalle**: PK `(COD_COMPROBANTE_PROVEEDOR, ORDEN)`, montos `NUMERIC(18,3)`, `DETALLE VARCHAR(100) NOT NULL`. Tablas con FK al detalle: `DET_COMPRO_PROV_COND_CC`, `RELACIONES_COSTOS` (x2), `CUENTAS_SECTORES`, `DET_COTIZACIONES_COMPRAS`, `ATRIBUTOS_DET_COTIZ_COMPRAS`.
- **Cálculo inverso en compras**: `JKMT_TOTAL_IMP_ART_PROV_INV(COD_ARTICULO, MONTO, COD_PROVEEDOR, FECHA_HASTA)` usa `ARTICULOS_TIPOS_ALICUOTAS.COD_ALICUOTA_COMPRA` cruzado con `PROVEEDORES_TIPOS_ALICUOTAS`. Devuelve `NETO_TOTAL`, `IVA`, `IMPUESTO`, `EXENTO`, `NO_GRAVADO` y trata `CONDICION_IMPUESTO_VENTA` 'Exento' / 'No gravado'.

## Goals / Non-Goals

**Goals:**
- Que la división sea atómica y no altere ningún total de cabecera, cuotas, crédito ni asiento.
- Que el cálculo de la previsualización y el de la grabación sean el mismo código.
- No modificar ningún objeto de BD existente: cero riesgo sobre otros consumidores.
- Que los artículos destino viajen al servidor por staging (una llamada por acción del operador), sin parámetros BLOB en ningún SP.

**Non-Goals:**
- Regenerar asientos o el libro de IVA. La regla de misma `COD_CUENTA_COMPRA` hace que el asiento siga siendo válido.
- Corregir `JKMT_TOTAL_IMP_ART_PROV_INV` (tiene un `SUSPEND; EXIT;` que solo procesa la primera alícuota). Se compensa de nuestro lado, ver Decisión 3.
- Tocar `ver_comprobantes_proveedores` o los SPs que usa (incluido el script pendiente 12, `PROC_GET_COMP_PROVEEDORES_FIL`).

## Decisions

### 1. Cálculo con `JKMT_TOTAL_IMP_ART_PROV_INV`, no con `CALCULAR_IMPUESTOS_ART_ALI`
`CALCULAR_IMPUESTOS_ART_ALI` (lo que se habló en la exploración) usa `COD_ALICUOTA_VENTA` y la categoría IVA del cliente: es de ventas. `JKMT_TOTAL_IMP_ART_PROV_INV` es el cálculo inverso (desde un total con impuestos) con la alícuota de compra del artículo para el proveedor, y además resuelve artículos exentos y no gravados.
Alternativa descartada: escribir un cálculo propio sobre `ARTICULOS_TIPOS_ALICUOTAS`. Duplicaría una regla que ya existe.

### 2. Validación y cálculo en privados compartidos
- `PRV_VAL_RENG_ORIG_DIV_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN)` → `MENSAJE_ERROR` (nulo = ok). Valida el comprobante, el renglón y sus dependencias (pasos 1 y 2 de la Decisión 5). No escribe nada.
- `PRV_CALC_DIV_RENGLON_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN)` llama a `PRV_VAL_RENG_ORIG_DIV_PROV`, lee los destinos del staging (Decisión 4), valida los pasos 3 a 5 de la Decisión 5 y calcula. Devuelve un renglón por destino (con `NRO_RENGLON`, `COD_ARTICULO`, `DETALLE`, montos e `IMPORTE`), numerados en el orden en que se agregaron (`COD_SEMI_DET_DIV_RENGLON_PROV`). Si una validación falla, devuelve una sola fila con `MENSAJE_ERROR`. No escribe nada.

Desvío de la convención (los privados señalizan con `EX_*`): Firebird 3 no permite leer el texto de una excepción atrapada, y los públicos tienen que devolver el mensaje concreto (qué artículo, qué diferencia). Queda documentado en el encabezado de cada privado.

Lo usan los públicos con contrato `RESULTADO`/`MENSAJE_ERROR`:
- `PROC_INS_SEMI_DIV_RENG_PROV`: usa `PRV_VAL_RENG_ORIG_DIV_PROV` para bloquear la apertura del modal (Decisión 4).
- `PROC_GET_CALC_DIV_RENG_PROV`: llama a `PRV_CALC_DIV_RENGLON_PROV` y devuelve sus filas. Lo usa `btnCalcularDivision` para mostrar el cálculo en `GRILLA_DIVISION`.
- `PROC_INS_DIV_RENGLON_PROV`: valida con `PRV_CALC_DIV_RENGLON_PROV` y después, en un bloque con `WHEN ANY`:
  1. inserta los renglones nuevos;
  2. borra el renglón original;
  3. vacía el lote de staging.

  Inserta antes de borrar porque los `ORDEN` nuevos son mayores al máximo, así que no chocan con la PK, y porque `PRV_CALC_DIV_RENGLON_PROV` necesita el original y el staging mientras se recorre. Si algo falla, el savepoint del bloque se deshace y el SP devuelve `RESULTADO` 0 sin cambios aplicados; el staging queda como estaba.

Alternativa descartada: calcular en JS. Duplicaría alícuotas y redondeo, y la grabación no podría confiar en lo que manda el cliente.

### 3. Fórmula por renglón destino
Para cada destino *i* con total `T_i`, siendo `T` el `TOTAL` del original y `k = T_i / T`:
1. `NO_GRAVADO_i`, `EXENTO_i`, `PERCEPCION_IVA_i` y `PERCEPCION_IMPUESTO_i` salen de `ROUND(original * k, 2)`. El último destino recibe el resto (original − suma de los anteriores).
2. `BASE_i = T_i − (NO_GRAVADO_i + EXENTO_i + PERC_IVA_i + PERC_IMP_i)`.
3. Se llama a `JKMT_TOTAL_IMP_ART_PROV_INV(COD_ARTICULO_i, BASE_i, COD_PROVEEDOR, FECHA)`. Se usa siempre `COMPROBANTES_PROVEEDORES.FECHA`, nunca `FECHA_IVA`, porque esta es nula en todas las órdenes y entradas de compra (MT/CT/VA) y con fecha nula el SP no encuentra alícuotas. Si devuelve `EXENTO`/`NO_GRAVADO`, se suma a lo del paso 1 y el neto queda en 0. Eso pasa cuando el artículo tiene `CONDICION_IMPUESTO_VENTA` 'Exento' o 'No gravado', y se acepta aunque el original tuviera IVA (decisión del desarrollador; ver Risks).
4. `IVA_i = ROUND(IVA, 2)`, `IMPUESTO_i = ROUND(IMPUESTO, 2)`, `NETO_i = BASE_i − IVA_i − IMPUESTO_i` (menos exento o no gravado del paso 3). El neto absorbe el redondeo, así que el renglón cierra exacto contra `T_i`.
5. `IMPORTE_i = NETO_i + NO_GRAVADO_i + EXENTO_i` (precio unitario con `CANTIDAD` 1, el mismo criterio que muestran los datos: `IMPORTE * CANTIDAD` = base sin impuestos).

Como `Σ T_i = T` se valida antes, los totales de la cabecera no cambian. Lo que sí puede cambiar es el reparto neto/IVA entre renglones, por la alícuota de cada artículo.

### 4. Staging de los destinos: `SEMI_DET_DIV_RENGLONES_PROV`
Mismo patrón que `SEMI_IMPUTACIONES_NC_PROV` (ap-ticket-73367): el operador arma la lista con una llamada por acción y el SP de grabación la lee de la tabla. Ningún SP recibe la lista como parámetro BLOB. Se descartan el CSV `COD_ARTICULO;TOTAL|...` y `SPLIT_STRING`.

Tabla nueva, solo de detalle. La cabecera es la de `COMPROBANTES_PROVEEDORES`, sin semi de cabecera: el comprobante ya está grabado.
- `COD_SEMI_DET_DIV_RENGLON_PROV INTEGER NOT NULL`: PK, `GEN_ID(GEN_SEMI_DET_DIV_RENGLONES_PROV, 1)`.
- `COD_COMPROBANTE_PROVEEDOR INTEGER NOT NULL` y `ORDEN INTEGER NOT NULL`: el renglón original, que identifica el lote.
- `COD_ARTICULO VARCHAR(50) NOT NULL`: FK a `ARTICULOS`.
- `TOTAL NUMERIC(18,3) NOT NULL`: total del destino con IVA incluido.
- `FECHA_ALTA TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL`: trazabilidad de lotes abandonados.
- Clave única `(COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO)`, que también sirve de índice del lote.

Sin FK a `DET_COMPROBANTES_PROVEEDORES`: así no se agrega una dependencia sobre la tabla real (Goal 3), y la existencia del renglón la valida `PRV_VAL_RENG_ORIG_DIV_PROV`.

Se descartó reutilizar `SEMI_DET_COMPROBANTES_PROV`, porque su FK a `SEMI_COMPROBANTES_PROVEEDORES` obliga a crear una cabecera semi para un comprobante ya grabado. Esa cabecera podría aparecer en los flujos de carga y en los listados de comprobantes en edición.

SPs públicos del staging (contrato `RESULTADO`/`MENSAJE_ERROR`):
- `PROC_INS_SEMI_DIV_RENG_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN)`: al abrir el modal. Valida con `PRV_VAL_RENG_ORIG_DIV_PROV`; si pasa, vacía el lote de ese renglón (descarta una apertura anterior sin confirmar). Con `RESULTADO` 0, el JS no abre el modal.
- `PROC_SET_SEMI_DIV_RENG_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN, P_COD_ARTICULO, P_TOTAL)`: lo usa `btnAgregarRenglonDiv`. Valida que el artículo exista y que `P_TOTAL > 0`; `UPDATE OR INSERT ... MATCHING (COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO)`: si el artículo ya estaba, reemplaza el total.
- `PROC_DEL_SEMI_DIV_RENG_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN, P_COD_ARTICULO)`: lo usa `btnQuitarRenglonDiv`.
- `PROC_LIST_SEMI_DIV_RENG_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN)`: solo lectura. Devuelve `COD_ARTICULO`, `DETALLE` (descripción del artículo) y `TOTAL` en orden de alta, para recargar `GRILLA_DIVISION` después de cada acción.

Las reglas de conjunto (al menos 2 destinos, la suma y la cuenta contable) no se validan al agregar, sino en `PRV_CALC_DIV_RENGLON_PROV`: al calcular y al confirmar.

### 5. Validaciones dentro de los privados (orden)
Pasos 1 y 2 en `PRV_VAL_RENG_ORIG_DIV_PROV`; 3 a 5 en `PRV_CALC_DIV_RENGLON_PROV` (que antes llama al primero).
1. El comprobante existe, no está anulado y el renglón existe con `COD_CONCEPTO_COMPRA IS NULL`.
2. Dependencias, todas confirmadas con el desarrollador. Cualquiera de estas da error:
   - Alguna fila en las 5 tablas con FK.
   - `COD_CIRCUITO IS NOT NULL` (pasó por el circuito de compras: 23% de los renglones).
   - `HIST_MOVIMIENTOS_ARTICULOS` con el mismo `COD_COMPROBANTE_PROVEEDOR` y `COD_ARTICULO` (stock ingresado: 800 comprobantes).
   - `DESCUENTO`/`RECARGO` distintos de 0 (hoy no hay ningún renglón así; se bloquea para no tener que repartir los 14 campos `DESCUENTO_*`/`RECARGO_*`).

   No se usa `CANTIDAD_PENDIENTE`: vale 0 en el 60% de los renglones y no indica un movimiento real.
3. Hay al menos 2 destinos en el staging del renglón, todos con artículo existente y total > 0.
4. `Σ T_i = T`; si no, el mensaje informa la diferencia.
5. Si existe `ASIENTOS_MODULOS` con ese `COD_COMPROBANTE_PROVEEDOR` y `COALESCE(COMPROBANTE_ANULADO,0) = 0`, todo destino tiene que tener `COD_CUENTA_COMPRA` igual al del original. El mensaje nombra el artículo que no cumple.
6. Si el original tiene base gravable, todo destino tiene que tener alícuota de compra para el proveedor: `JKMT_TOTAL_IMP_ART_PROV_INV` devuelve `COD_ALICUOTA`, o es exento o no gravado por condición. Sin alícuota, ese SP devuelve todo como neto con IVA 0, y eso se rechaza con un mensaje que nombra el artículo. Se valida antes de devolver ninguna fila.

El período cerrado se valida en JS antes de confirmar, con el mismo `getPeriodosCerrados` que usa hoy Guardar Cambios. Así se mantiene un único criterio en el formulario.

### 6. Columnas de los renglones nuevos
Se copian del original: `COD_DEPOSITO_INGRESO`, `COD_DEPOSITO_EGRESO`, `COD_SECTOR_APROPIACION`, `PORCENTAJE_APROPIACION`, `COD_CENTRO_COSTO`, `COTIZACION`, `LOTE`, `FECHA_VENCIMIENTO`, `PENDIENTE` y `OBSERVACIONES`. `COD_CENTRO_COSTO` es una columna del renglón, no una dependencia: está cargada en casi todos los renglones, así que bloquear por ella dejaría la función inutilizable.

Además: `CANTIDAD` = 1; `DETALLE` = `ARTICULOS.DESCRIPCION`; `CANTIDAD_REALIZADO` = 1 si el original tenía `CANTIDAD_PENDIENTE` 0 y 0 si no, y `CANTIDAD_RECHAZADO` = 0, para que el pendiente del renglón nuevo quede en 0 o 1. `TOTAL`, `NETO_CALC`, `IVA_CALC`, `DESCUENTO`, `RECARGO` y `CANTIDAD_PENDIENTE` son `COMPUTED BY`, así que no se insertan: `TOTAL` se recalcula de los montos, con `DESCUENTO_*`/`RECARGO_*` en su `DEFAULT 0`.

Descuentos, recargos, circuito y autorización quedan en NULL/0: el bloqueo garantiza que el original no los tenía.

`ORDEN_i` = `MAX(ORDEN)` del comprobante + i (calculado antes de insertar). Como todos son mayores al máximo, los nuevos se insertan antes de borrar el original sin conflicto de PK (ver Decisión 2).

### 7. Búsqueda: `PROC_LIST_COMP_PROV_X_NRO` y `BROW_PROC_LIST_COMP_PROV_X_NRO`
SP de listado con `P_NRO_COMPROBANTE VARCHAR(15)` (coincidencia parcial con `CONTAINING`; NULL/vacío lista todo, limitado a `FIRST 200` y ordenado por fecha descendente). Filtra `ANULADO = 0`.

Salida: `COD_COMPROBANTE_PROVEEDOR`, `NRO_COMPROBANTE`, `RAZON_SOCIAL`, `TIPO_COMPROBANTE` (descripción), `FECHA`, `TOTAL`.

El browser se crea con `crear_browser` (SSQL `SELECT * FROM PROC_LIST_COMP_PROV_X_NRO(@P_NRO_COMPROBANTE)`) y se le agregan las columnas de salida. En JS: `BrowsersJKMT.Iniciar("BROW_PROC_LIST_COMP_PROV_X_NRO", { P_NRO_COMPROBANTE: nro }, aceptado, cancelado)`, y `aceptado` llama a la función actual `continuarCargarDatosComprobante(fila.COD_COMPROBANTE_PROVEEDOR)` (se le saca lo del modal y la `Session`).

No se reusa `PROC_GET_COMP_PROV_TIPONROCOMP`: exige el tipo y filtra por usuario y circuito. Tampoco el browser `PROC_GET_COMP_PROV_X_DAT_COD`, que filtra por proveedor y fechas.

Supuesto: el número a buscar se toma del control `CONTROL_FORM_111122778` con `.getNroComprobante()`, igual que el código actual con `CONTROL_FORM_111122780`. Si con los tres segmentos vacíos devuelve ceros, el JS lo trata como "sin filtro".

### 8. Estructura del formulario
- **Totales**: se elimina el HTMLBOX 111122800 y se crean 9 controles `STATIC`/INPUT TEXT de solo lectura con `CLASE: jk_Moneda` y los mismos IDs (`txtNeto` … `txtTotal`), así el JS existente (`.val()`) sigue funcionando. Van en el DIV 111122799 con `RESPONSIVE` Bootstrap (no anchos fijos).
- **Conceptos**: `$("#TAB_CONTROL_FORM_111122797").hide()` en `FORM_ONLOAD`, el mismo patrón que ya se usa con el tab Adjuntos 111122796. No se elimina el control.
- **División**: botón `btnDividirRenglon` junto a `GRIDARTICULOS`; `GRIDARTICULOS` pasa a selección simple (hoy usa `ocultarSeleccion`). El modal `MODAL_DIVIDIR_RENGLON` (tipo 33) contiene:
  - STATICs del original.
  - Carga: `selDivArticulo` (SELECTDATASET, tipo 17, sobre artículos activos) y `txtDivTotal` (`jk_Numero`); botones `btnAgregarRenglonDiv` y `btnQuitarRenglonDiv`.
  - `GRILLA_DIVISION` de solo lectura, con selección simple: `COD_ARTICULO`, `DETALLE`, `TOTAL`, `NETO`, `IVA` e `IMPUESTO`, los importes con `jk_Numero`. Se llena con `PROC_LIST_SEMI_DIV_RENG_PROV` después de cada acción, y `btnCalcularDivision` le completa `NETO`/`IVA`/`IMPUESTO`.
  - Botones `btnCalcularDivision` y `btnConfirmarDivision`.

  No hace falta una columna de grilla editable con SELECTDATASET: cada acción del operador es un click de botón.
- **Grillas**: `modificar_columna_grilla` con `CLASE: jk_Numero` en las columnas numéricas; `GRIDARTICULOS_ONPINTARCELDA` queda en `return valor;`.

## Risks / Trade-offs

- [`JKMT_TOTAL_IMP_ART_PROV_INV` procesa solo la primera alícuota por el `EXIT` temprano] → si un artículo tiene IVA más otro impuesto, el segundo no se discrimina. Mitigación: el neto absorbe la diferencia, así que el total cierra igual. Queda anotado; es el mismo comportamiento que ya tiene la carga de compras que usa ese SP.
- [Un artículo destino exento o no gravado cambia la composición IVA del comprobante sin cambiar el total de cabecera] → la cabecera (`NETO`, `IVA`) puede quedar desalineada con la suma del detalle. Mitigación: alcance confirmado (el total con IVA se mantiene). Si el libro de IVA se arma desde la cabecera, no cambia. Ver Open Questions.
- [El bloqueo por circuito deja afuera el 23% de los renglones] → es una decisión confirmada por el desarrollador: priorizar la trazabilidad de aprobación sobre el alcance.
- [Dos usuarios dividen el mismo renglón a la vez] → comparten el lote de staging (la clave es comprobante + orden) y uno puede pisar lo del otro. Mitigación: la grabación revalida todo contra el staging del momento, y el primero que confirma borra el original, así que el segundo recibe "el renglón no existe". Caso muy improbable en este formulario.
- [Lotes abandonados (modal cerrado sin confirmar)] → quedan filas en `SEMI_DET_DIV_RENGLONES_PROV` hasta que se reabre la división de ese renglón. No afectan a nada más; `FECHA_ALTA` permite purgarlas si hiciera falta.
- [Borrar un renglón con PK compuesta por `ORDEN`] → se descartaron todas las FKs entrantes antes de borrar; si aparece una nueva FK en el futuro, el `DELETE` falla y la transacción se revierte, sin corrupción.

## Migration Plan

1. Aplicar los scripts `01` a `10` de `db-scripts/modificarComprobantesProveedores/pendientes/` en DESARROLLO, en orden: tabla y generador, privados, públicos del staging, públicos de cálculo y grabación, listado de búsqueda. Todos son objetos nuevos.
2. Crear los webservices y el browser y linkearlos al formulario.
3. Cambios estructurales y de eventos, compilar y verificar.

Rollback: los `DROP` de cada objeto nuevo figuran en el encabezado de su script (en orden inverso; la tabla y el generador al final). Del formulario, se restaura el HTMLBOX y el modal (los JS originales quedan en el historial de versiones de evento, `COD_MODIFICACION`).

## Open Questions

- Si el libro de IVA o algún reporte suma el detalle en lugar de la cabecera, un destino exento cambia lo que muestra. Se revisa en la verificación con datos reales; no cambia el alcance.
