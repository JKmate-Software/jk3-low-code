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

**Non-Goals:**
- Regenerar asientos o el libro de IVA. La regla de misma `COD_CUENTA_COMPRA` hace que el asiento siga siendo válido.
- Corregir `JKMT_TOTAL_IMP_ART_PROV_INV` (tiene un `SUSPEND; EXIT;` que solo procesa la primera alícuota). Se compensa de nuestro lado, ver Decisión 3.
- Tocar `ver_comprobantes_proveedores` o los SPs que usa (incluido el script pendiente 12, `PROC_GET_COMP_PROVEEDORES_FIL`).

## Decisions

### 1. Cálculo con `JKMT_TOTAL_IMP_ART_PROV_INV`, no con `CALCULAR_IMPUESTOS_ART_ALI`
`CALCULAR_IMPUESTOS_ART_ALI` (lo que se habló en la exploración) usa `COD_ALICUOTA_VENTA` y la categoría IVA del cliente: es de ventas. `JKMT_TOTAL_IMP_ART_PROV_INV` es el cálculo inverso (desde un total con impuestos) con la alícuota de compra del artículo para el proveedor, y además resuelve artículos exentos y no gravados.
Alternativa descartada: escribir un cálculo propio sobre `ARTICULOS_TIPOS_ALICUOTAS`. Duplicaría una regla que ya existe.

### 2. Un privado de cálculo compartido por la previsualización y la grabación
`PRV_CALC_DIV_RENGLON_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN, P_RENGLONES BLOB)` valida y calcula sin escribir nada. Devuelve un renglón por destino (con `COD_ARTICULO`, `DETALLE`, montos e `IMPORTE`). Si una validación falla, devuelve una sola fila con `MENSAJE_ERROR`.

Desvío de la convención (los privados señalizan con `EX_*`): Firebird 3 no permite leer el texto de una excepción atrapada, y los públicos tienen que devolver el mensaje concreto (qué artículo, qué diferencia). Queda documentado en el encabezado del SP.

Lo usan dos públicos con contrato `RESULTADO`/`MENSAJE_ERROR`:
- `PROC_GET_CALC_DIV_RENG_PROV`: llama al privado y devuelve sus filas. Lo usa `btnCalcularDivision` para mostrar el cálculo en `GRILLA_DIVISION`.
- `PROC_INS_DIV_RENGLON_PROV`: valida con el privado, borra el renglón original e inserta los nuevos. El `DELETE` y los `INSERT` van en un bloque con `WHEN ANY`: si algo falla, el savepoint del bloque se deshace y el SP devuelve `RESULTADO` 0 sin cambios aplicados.

Alternativa descartada: calcular en JS. Duplicaría alícuotas y redondeo, y la grabación no podría confiar en lo que manda el cliente.

### 3. Fórmula por renglón destino
Para cada destino *i* con total `T_i`, siendo `T` el `TOTAL` del original y `k = T_i / T`:
1. `NO_GRAVADO_i`, `EXENTO_i`, `PERCEPCION_IVA_i` y `PERCEPCION_IMPUESTO_i` salen de `ROUND(original * k, 2)`. El último destino recibe el resto (original − suma de los anteriores).
2. `BASE_i = T_i − (NO_GRAVADO_i + EXENTO_i + PERC_IVA_i + PERC_IMP_i)`.
3. Se llama a `JKMT_TOTAL_IMP_ART_PROV_INV(COD_ARTICULO_i, BASE_i, COD_PROVEEDOR, FECHA_IVA)`. Si devuelve `EXENTO`/`NO_GRAVADO` (artículo exento o no gravado), se suman a los del paso 1 y el neto queda en 0.
4. `IVA_i = ROUND(IVA, 2)`, `IMPUESTO_i = ROUND(IMPUESTO, 2)`, `NETO_i = BASE_i − IVA_i − IMPUESTO_i` (menos exento o no gravado del paso 3). El neto absorbe el redondeo, así que el renglón cierra exacto contra `T_i`.
5. `IMPORTE_i = NETO_i + NO_GRAVADO_i + EXENTO_i` (precio unitario con `CANTIDAD` 1, el mismo criterio que muestran los datos: `IMPORTE * CANTIDAD` = base sin impuestos).

Como `Σ T_i = T` se valida antes, los totales de la cabecera no cambian. Lo que sí puede cambiar es el reparto neto/IVA entre renglones, por la alícuota de cada artículo.

### 4. Formato del BLOB de renglones
Formato CSV `COD_ARTICULO;TOTAL` con renglones separados por `|` y punto decimal (el JS manda el valor de `.val()` de las celdas `jk_Numero`, que ya viene sin formato). Se parte con `SPLIT_STRING(P_RENGLONES, '|')`, que ya existe, y `POSITION(';', ...)`. Se manda una sola llamada por operación; no hay webservices en loop (convención JK3).

### 5. Validaciones dentro del privado (orden)
1. El comprobante existe, no está anulado y el renglón existe con `COD_CONCEPTO_COMPRA IS NULL`.
2. Dependencias, todas confirmadas con el desarrollador. Cualquiera de estas da error:
   - Alguna fila en las 5 tablas con FK.
   - `COD_CIRCUITO IS NOT NULL` (pasó por el circuito de compras: 23% de los renglones).
   - `HIST_MOVIMIENTOS_ARTICULOS` con el mismo `COD_COMPROBANTE_PROVEEDOR` y `COD_ARTICULO` (stock ingresado: 800 comprobantes).
   - `DESCUENTO`/`RECARGO` distintos de 0 (hoy no hay ningún renglón así; se bloquea para no tener que repartir los 14 campos `DESCUENTO_*`/`RECARGO_*`).

   No se usa `CANTIDAD_PENDIENTE`: vale 0 en el 60% de los renglones y no indica un movimiento real.
3. Hay al menos 2 destinos, todos con artículo existente y total > 0.
4. `Σ T_i = T`; si no, el mensaje informa la diferencia.
5. Si existe `ASIENTOS_MODULOS` con ese `COD_COMPROBANTE_PROVEEDOR` y `COALESCE(COMPROBANTE_ANULADO,0) = 0`, todo destino tiene que tener `COD_CUENTA_COMPRA` igual al del original. El mensaje nombra el artículo que no cumple.

El período cerrado se valida en JS antes de confirmar, con el mismo `getPeriodosCerrados` que usa hoy Guardar Cambios. Así se mantiene un único criterio en el formulario.

### 6. Columnas de los renglones nuevos
Se copian del original: `COD_DEPOSITO_INGRESO`, `COD_DEPOSITO_EGRESO`, `COD_SECTOR_APROPIACION`, `PORCENTAJE_APROPIACION`, `COD_CENTRO_COSTO`, `COTIZACION`, `LOTE`, `FECHA_VENCIMIENTO`, `PENDIENTE` y `OBSERVACIONES`. `COD_CENTRO_COSTO` es una columna del renglón, no una dependencia: está cargada en casi todos los renglones, así que bloquear por ella dejaría la función inutilizable.

Además: `CANTIDAD` = 1; `CANTIDAD_PENDIENTE` = 0 si el original estaba en 0, si no 1; `DETALLE` = `ARTICULOS.DESCRIPCION`; `NETO_CALC`/`IVA_CALC` = `ROUND(NETO_i, 0)` / `ROUND(IVA_i, 0)`. Este último es el patrón observado en los datos (632/101 para 631,60/101,06); es un supuesto no confirmado (ver Open Questions).

Descuentos, recargos, circuito y autorización quedan en NULL/0: el bloqueo garantiza que el original no los tenía.

`ORDEN_i` = `MAX(ORDEN)` del comprobante + i. Se borra el original antes de insertar, así no hay conflicto de PK.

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
  - `GRILLA_DIVISION` editable: columna `COD_ARTICULO` (SELECTDATASET sobre artículos activos), columnas `TOTAL`, `NETO`, `IVA` e `IMPUESTO` con `jk_Numero` (solo `TOTAL` editable).
  - Botones `btnAgregarRenglonDiv`, `btnCalcularDivision` y `btnConfirmarDivision`.
- **Grillas**: `modificar_columna_grilla` con `CLASE: jk_Numero` en las columnas numéricas; `GRIDARTICULOS_ONPINTARCELDA` queda en `return valor;`.

## Risks / Trade-offs

- [`JKMT_TOTAL_IMP_ART_PROV_INV` procesa solo la primera alícuota por el `EXIT` temprano] → si un artículo tiene IVA más otro impuesto, el segundo no se discrimina. Mitigación: el neto absorbe la diferencia, así que el total cierra igual. Queda anotado; es el mismo comportamiento que ya tiene la carga de compras que usa ese SP.
- [Un artículo destino exento o no gravado cambia la composición IVA del comprobante sin cambiar el total de cabecera] → la cabecera (`NETO`, `IVA`) puede quedar desalineada con la suma del detalle. Mitigación: alcance confirmado (el total con IVA se mantiene). Si el libro de IVA se arma desde la cabecera, no cambia. Ver Open Questions.
- [El bloqueo por circuito deja afuera el 23% de los renglones] → es una decisión confirmada por el desarrollador: priorizar la trazabilidad de aprobación sobre el alcance.
- [Borrar un renglón con PK compuesta por `ORDEN`] → se descartaron todas las FKs entrantes antes de borrar; si aparece una nueva FK en el futuro, el `DELETE` falla y la transacción se revierte, sin corrupción.

## Migration Plan

1. Aplicar los scripts `01` a `04` de `db-scripts/modificarComprobantesProveedores/pendientes/` en DESARROLLO, en orden: privado, públicos, listado. Todos son objetos nuevos.
2. Crear los webservices y el browser y linkearlos al formulario.
3. Cambios estructurales y de eventos, compilar y verificar.

Rollback: los `DROP` de cada objeto nuevo figuran en el encabezado de su script. Del formulario, se restaura el HTMLBOX y el modal (los JS originales quedan en el historial de versiones de evento, `COD_MODIFICACION`).

## Open Questions

- `NETO_CALC`/`IVA_CALC`: se completan con el redondeo a enteros observado en los datos. Si algún proceso los usa con otro criterio, se ajusta en la implementación sin cambiar specs.
- Si el libro de IVA o algún reporte suma el detalle en lugar de la cabecera, un destino exento cambia lo que muestra. Se revisa en la verificación con datos reales; no cambia el alcance.
