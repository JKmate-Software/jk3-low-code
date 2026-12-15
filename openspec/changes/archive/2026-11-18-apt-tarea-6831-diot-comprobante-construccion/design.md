# Design

## Context

Ver proposal.md (Why). Estado relevado en tepic-prod el 2026-11-17:

- **Selección de la DIOT**: `PROC_EXPORTAR_DIOT_BORRADOR` toma todo comprobante con
  `TIPO_COMPROBANTE` = 'Factura' y `PASAJE_CONTABLE` = 1. `PROC_EXPORTAR_DIOT` agrupa por
  `COD_PROVEEDOR` (un renglón por proveedor), y el tipo de operación sale del proveedor
  (`PRV_CLASIFICAR_TERCERO`). `PRV_FORMATEAR_RENGLON_DIOT` devuelve `P_COL_16` y `P_COL_38` fijas en 0.
- **Versiones vigentes**: `PROC_EXPORTAR_DIOT` (6270 caracteres) es igual a
  `aplicados/20261117-03-proc_exportar_diot_omitir_articulos.sql`, y `PROC_EXPORTAR_DIOT_BORRADOR` (18713)
  es igual a `aplicados/20261116-proc_exportar_diot_borrador_tipo_iva.sql`. Los scripts de este change
  parten de esos archivos.
- **Tipos de salida**: `P_COL_16` y `P_COL_38` son `INTEGER`; `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36`,
  `NUMERIC(18,2)`.
- **Tipo base**: "Factura Gastos" (10700, `CODIGO` 'FACG', asiento modelo 71). Tiene 18 usuarios
  autorizados, 1 módulo, 1 talonario y 1 tipo asociado. Ningún tipo tiene hoy `IVA_NO_COMPUTABLE` = 1, y
  no existen el código 'FCON' ni una descripción con "construc".
- **`TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT`** (dominio `T_BOOLEAN_NULL`, `SMALLINT` nullable) ya existe en
  tepic-prod, con los 378 tipos en NULL. La creó el change `apt-tipos-comprobantes-es-construccion-diot`, junto
  con su checkbox en el ABM (solo con `PRJ_TEPIC`).
- **`IVA_NO_COMPUTABLE`** ya lo leen el traslado de IVA de compras (change archivado
  `apt-tarea-6831-traslado-iva-no-computable`, que excluye esos tipos) y `GENERAR_ASIENTO_PROV` (change
  `apt-asiento-prov-iva-no-computable`, que suma el IVA al gasto).
- **Asiento modelo 88** (`ASIENTOS_MODELOS_MODULOS`, código 110, "FAC COMPRAS NO DEDUCIBLES",
  `MOD_COMPRA`): debe con la variable 44 y haber con la 19, sin renglón de IVA. El 71 tiene además la
  variable 45 (IVA) al debe.
- **`PROC_DUPLIC_TIPOS_COMPROBANTES`** no sirve para el alta: en varias tablas hijas inserta con el código
  original (`:PCOD_TIPO_COMPROBANTE`) en vez del nuevo. Duplicaría filas o fallaría por clave.
- **Los 6 comprobantes de prueba** (proveedor 10352): tipo 10700, a crédito, un renglón de CPRO-0004 con
  todo el total en `EXENTO`, sin filas de alícuota, asiento generado, cuota única pagada en octubre de
  2026 y sin traslado de IVA (`COD_MOVIMIENTO_TRAS_IVA` nulo).
- **Artículos CPRO en tepic-prod**: ninguno tiene filas en `ARTICULOS_TIPOS_ALICUOTAS`. CPRO-0004, 0005,
  0007 y 0011 están en 'Gravado', CPRO-0001 en 'No gravado' y el resto en 'Exento'. El modelo del 16% es
  tipo de alícuota 1 / alícuota 77 / `LIQUIDA_AUTOMATICAMENTE` 1; el del 0%, 55 / 102 / 1 (CAFE-0909).
  El proveedor 10352 tiene el tipo 1 con `LIQUIDA` 1.
- **Filas de alícuota cargadas por el sistema** (ejemplo 22905): `COD_ALICUOTA` 77, `COD_TIPO_ALICUOTA` 1,
  `IMPORTE` = IVA del renglón, `DETALLE` 'IVA 16%', `ES_IVA` 1, `ES_PERCEPCION` 0, `ORDEN` =
  `ORDEN_DETALLE` y cuentas de traslado nulas. `ALICUOTAS` no guarda el porcentaje.
- `DET_COMPROBANTES_PROVEEDORES` y `DET_COMPROBANTES_PROV_ALICUOTAS` no tienen triggers, y los de
  `COMPROBANTES_PROVEEDORES` son de inserción: corregir el detalle o el tipo no regenera el asiento.

## Goals / Non-Goals

**Goals:**
- La marca es un dato del tipo (`ES_CONSTRUCCION_DIOT`), no un código en el SQL.
- La corrección es idempotente y se puede reejecutar a medida que se pasen comprobantes al tipo nuevo.

**Non-Goals:**
- El traslado de IVA (change `apt-tarea-6831-traslado-iva-no-computable`).
- Cambiar el tipo de los comprobantes que no sean los 6 de prueba: lo hace el desarrollador.
- Regenerar asientos de los comprobantes corregidos.
- Pasar a exento los renglones de artículos exentos cargados con `NETO`, ni tocar `PROVEEDORES_TIPOS_ALICUOTAS`.

## Decisions

### D1. Base destino: tepic-prod
Los cambios de la DIOT se hacen directo en tepic-prod hasta ~2026-12-01. El desarrollador después los
sube al repositorio de migraciones. Los scripts persistentes van a `db-scripts/exportar_diot/pendientes/`,
con "Base destino: tepic-prod" en el encabezado. Los aplica el agente por `firebird-clientes` con el ok
puntual del desarrollador para cada grupo.

El SP descartable y su corrida van en `otras-bases/`, como en T6818. Se corren a mano en
IBExpert/isql, porque hay que revisar antes del `COMMIT` y `execute-query` confirma cada sentencia. El
tipo de comprobante, la configuración de artículos y los datos corregidos son datos del cliente: no
van a DESARROLLO.

### D2. Una marca por regla: `ES_CONSTRUCCION_DIOT` para la DIOT, `IVA_NO_COMPUTABLE` para la contabilidad
- **`ES_CONSTRUCCION_DIOT` = 1**: decide las columnas 16 y 38 de la DIOT (D5), la salida nueva del
  borrador (D4) y qué comprobantes corrige el SP descartable (D6).
- **`IVA_NO_COMPUTABLE` = 1**: es una regla contable (IVA neteado, sin traslado). La usan el traslado de
  IVA y el asiento (otros changes); la DIOT no la lee.
- **FCON lleva las dos en 1** (D3).

Alternativas descartadas:
- **Reusar `IVA_NO_COMPUTABLE` también para la DIOT**: así estaba antes este change. Ataba dos reglas que
  pueden divergir; por ejemplo, un tipo "Factura Gastos No Deducible" es no computable pero no es
  construcción. Es el mismo motivo de D1 en `apt-tipos-comprobantes-es-construccion-diot`.
- **Una constante con el código del tipo**, como 10701 en comisiones: el código recién se conoce al dar
  el alta.

Si algún día otro tipo se marca con `ES_CONSTRUCCION_DIOT`, recibe el mismo tratamiento en la DIOT, y es
lo esperado.

### D3. Alta del tipo con `EXECUTE BLOCK` propio
Se copia 10700 con un `INSERT ... SELECT` de las mismas columnas que `PROC_DUPLIC_TIPOS_COMPROBANTES`,
con estos cambios: nuevo código de `GEN_TIPOS_COMPROBANTES`, `CODIGO` 'FCON', `DESCRIPCION` 'Factura
Construccion', `COD_ASIENTO_ASOCIADO` 88, `IVA_NO_COMPUTABLE` 1 y `ES_CONSTRUCCION_DIOT` 1.
`ES_CONSTRUCCION_DIOT` no está en la lista de columnas de `PROC_DUPLIC_TIPOS_COMPROBANTES`, así que se
agrega de forma explícita al `INSERT`.

También se copian, con el código nuevo, las filas de `TIPOCOMPROB_USUARIOSAUTORIZADOS`,
`TIPOS_COMPROBANTES_MODULOS`, `TALONARIOS_TIPOS_COMPROBANTES` y `TIPOS_COMPROBANTES_ASOCIADOS`.

Si ya existe un tipo con `CODIGO` 'FCON', el bloque no hace nada. Al final devuelve el código.

Se parte de 10700 y no de 10432 porque las facturas de construcción se cargan hoy como "Facturas
Gastos": así hereda los mismos usuarios, talonario y asociados. El código y la descripción se pueden
cambiar después desde el ABM de tipos.

### D4. Borrador: salida `ES_CONSTRUCCION_DIOT`
En las dos ramas de facturas se lee `COALESCE(TC.ES_CONSTRUCCION_DIOT, 0)` al principio del cursor (en
cuotas, por comprobante) y sale como última columna. En la rama de comisiones vale 0.

La llamada a `PRV_ACT_CTAS_PROV_ALI` no cambia: se ejecuta sobre todo comprobante con filas de IVA sin
`COD_CUENTA_TRASLADO_IVA_1`, también en los no computables. El traslado de IVA es el otro lugar que la llama,
y el borrador puede correrse antes de generarlo (decisión del desarrollador, 2026-11-18). Alternativa
descartada: saltearla si `IVA_NO_COMPUTABLE` = 1, porque dejaría el dato incompleto.

Agregar la columna al final no rompe a `PROC_EXPORTAR_DIOT`, que lee por nombre.

### D5. DIOT: dos sumas nuevas y `P_COL_38` decimal
En el `SELECT ... GROUP BY` se agregan:

- `V_BASE_CONSTRUCCION` = suma de `IMPORTE_BASE` y `V_IVA_CONSTRUCCION` = suma de `IMPORTE_IVA`, ambas de los
  renglones con `IMPORTE_IVA` <> 0 y `ES_CONSTRUCCION_DIOT` = 1.

Las sumas existentes de valor de actos e IVA (identificado y no identificado) pasan a exigir
`ES_CONSTRUCCION_DIOT` = 0. La suma de la base sin IVA (`V_EXENTO`) y la de tasa 0% no cambian.

Después de `PRV_FORMATEAR_RENGLON_DIOT`:

- `P_COL_16 = CAST(TRUNC(V_BASE_CONSTRUCCION) AS INTEGER)`, entero como la 12;
- `P_COL_38 = ROUND(V_IVA_CONSTRUCCION, 2)`, con 2 decimales como la 22, la 23 y la 36.

`P_COL_38` pasa a `NUMERIC(18,2)`. No se toca `PRV_FORMATEAR_RENGLON_DIOT`: se pisa su valor, como ya se
hace con la 51.

### D6. SP descartable `TMP_CORREGIR_IVA_CONSTRUCCION(P_FECHA_DESDE)`
Recorre los renglones de comprobantes no anulados de tipos con `ES_CONSTRUCCION_DIOT` = 1, cuya fecha o la de algún
pago (contado o cuota) sea >= `P_FECHA_DESDE`. El criterio de fecha es el mismo de T6818, porque la
DIOT agrupa por fecha de pago. Solo toma renglones con `IVA` = 0, sin filas de alícuota de IVA, con
`NETO + EXENTO + NO_GRAVADO` > 0 y artículo "Gravado" con una fila en `ARTICULOS_TIPOS_ALICUOTAS`.

Según la alícuota de compra del artículo:

- **77 (16%)**: con T = `NETO + EXENTO + NO_GRAVADO` queda `NETO = ROUND(T / 1.16, 2)`,
  `IVA = T - NETO` y `EXENTO = NO_GRAVADO = 0`. Se inserta una fila 77 / tipo 1 con `IMPORTE` = IVA,
  `ES_IVA` 1, `ES_PERCEPCION` 0, cuentas nulas y `DETALLE` 'IVA 16% AJUSTE T6831'.
- **102 (0%)**: `NETO = T`, `EXENTO = NO_GRAVADO = 0`. Se inserta una fila 102 / tipo 55 con `IMPORTE`
  0 y `DETALLE` 'IVA 0% AJUSTE T6831'.
- **Otra alícuota**: no se toca y se cuenta como excluido.

En las filas nuevas, `ORDEN` es el máximo del comprobante + 1 y `ORDEN_DETALLE` es el renglón. El
`TOTAL` del renglón no cambia. La cabecera recalcula `NETO`, `IVA`, `EXENTO` y `NO_GRAVADO` como suma
del detalle, sin tocar `TOTAL`.

Devuelve `RESULTADO`, `MENSAJE_ERROR`, `RENGLONES`, `COMPROBANTES`, `IMPORTE_IVA` y
`RENGLONES_EXCLUIDOS`. Las tasas 1.16 y 0 son constantes con comentario, porque `ALICUOTAS` no guarda
el porcentaje.

Alternativa descartada: un SP permanente. El desarrollador lo quiere descartable y lo borra él en dos
semanas.

### D7. Configuración de artículos antes de corregir
El SP lee la alícuota del artículo, así que la configuración de CPRO-0001 a CPRO-0012 se aplica antes.
Queda `CONDICION_IMPUESTO_VENTA` = 'Gravado' y una única fila en `ARTICULOS_TIPOS_ALICUOTAS`: (1, 77, 77, 1)
para los 11 artículos al 16% y (55, 102, 102, 1) para CPRO-0003. El estado previo se guarda en
`rollback/`.

## Risks / Trade-offs

- **[Traslado de IVA pendiente]** Al corregir los 6 comprobantes quedan con `IVA` > 0, y el formulario
  `abm/traslados_iva_compras` los listaría como pendientes de traslado de octubre hasta que el change
  `apt-tarea-6831-traslado-iva-no-computable` llegue a tepic-prod. -> La corrida en tepic-prod espera
  a que ese change esté aplicado ahí (task 4.1). Si el desarrollador decide no esperar, nadie debe
  generar traslados de octubre mientras tanto.
- **[Redondeo]** `ROUND(T / 1.16, 2)` puede diferir en un centavo del CFDI. -> Es la misma regla de
  2 decimales de la DIOT. Si el cliente compara contra el XML, se ajusta a mano.
- **[Cambio de tipo de `P_COL_38`]** Riesgo ALTO por la tabla de `JKMT_DONDE_SE_USA`: el archivo
  se genera con el exportador genérico `abm/exportador_excel` sobre el webservice `PROC_EXPORTAR_DIOT`. -> El precedente de 20261110 (22, 23 y 36 a decimal) se exportó sin cambios en el
  formulario. Se verifica generando la DIOT de octubre.
- **[CPRO-0003 en cargas nuevas]** Si el 10352 no tiene el tipo de alícuota 55, la carga podría no
  generar la fila 102. -> El SP la corrige en la próxima corrida. Si se repite, se asocia el 55 al
  proveedor como en T6818 (fuera de este change).
- **[Marca compartida]** Si otro tipo se marca con `ES_CONSTRUCCION_DIOT`, entra en las columnas 16 y 38.
  -> Es intencional (D2) y queda en la spec.
- **[Marcas inconsistentes]** Un tipo con `ES_CONSTRUCCION_DIOT` = 1 e `IVA_NO_COMPUTABLE` = 0 iría a las
  columnas 16 y 38, pero tendría traslado de IVA, cuentas de traslado y asiento con IVA aparte. -> Es un
  error de configuración del ABM. FCON se da de alta con las dos marcas, y la verificación de 1.1 lo
  controla.

## Migration Plan

1. Alta del tipo, configuración de artículos, borrador y DIOT en tepic-prod (scripts 01 a 04, con ok).
2. Change del traslado aplicado en tepic-prod.
3. SP descartable, cambio de tipo de los 6 comprobantes, respaldo y corrección (a mano).
4. Verificación con el borrador y la DIOT de octubre de 2026.

Reversión: los `rollback/` de 03 y 04 restauran los SP. El de artículos restaura la configuración. El
respaldo del paso 2 de `otras-bases` restaura el detalle y la cabecera de los comprobantes y su tipo. El
tipo nuevo se borra con el `DELETE` del encabezado de 01, solo si no tiene comprobantes.
