# Ticket #75336: análisis de Factura proveedor en medellin-test (2026-12-18)

Base: `medellin-test` (copia nueva de producción de Campos de Paz, datos hasta el 2026-12-16), comparada
con DESARROLLO. Formulario `abm/ordenescompra` (1002011537), usado por "Factura proveedor" (111161068,
`MODALIDAD=FACTURACIONPROVEEDORES`). Volcado completo de eventos, webservices y SP de las dos bases en el
scratchpad de la sesión (no versionado).

## Veredicto: los 3 acuerdos del 26/11 (msj 24648) NO están resueltos en Medellín

Medellín no recibió ningún cambio del formulario después del **2026-05-11** (fecha de todos sus
eventos). En DESARROLLO tampoco hay nada dirigido a Colombia/Campos de Paz: los cambios de
noviembre-diciembre son de 74481, 73367, 75203, 75646, 75774, 75240 y la tarea #7220.

| # | Acuerdo | Medellín hoy | DESARROLLO |
|---|---|---|---|
| 1 | Validar si el número de factura ya existe ("Nro de Timbrado") | `ValidarNroComp` → `PROC_CTRL_NRO_COMPPROV` y `existefacturaProveedor` controlan **proveedor + número completo + tipo de comprobante**. `NRO_CAI` (titulado "Nro. Timbrado") solo se usa con `PRJ_PARAGUAY`. | Igual (solo formato y `CODIGO_COMP` en la salida). |
| 2 | Refresco completo al terminar | `seguirEjecutando()` termina en `limpiar()`, que no limpia `NRO_CAI`, `FECHA_VENCIMIENTO_CAI`, fechas, `stNroDocumentoSoporte`, cuotas, retenciones ni alícuotas. | `limpiar()` algo más completo (botones de búsqueda, proveedor, rótulos), mismas omisiones. |
| 3 | Que se guarde cualquier tipo de alícuota/impuesto | `PROC_INSERT_SEMI_DET_PROV_ALI` graba como `MONTO_IVA` el IVA de la línea para **todos** los tipos de alícuota (impuestos y percepciones incluidos). `grabarSemiDetCompProvAlicuota()` ignora errores (callback vacío, `result` sin declarar, el retorno no se mira). | Ticket 75240 (07/12) corrige el SP (IVA / IMPUESTO / percepción según el tipo). #7220 valida la alícuota nueva sin neto gravado. El bug de JS sigue igual. |

### Evidencia en datos (punto 1)

- Hasta el 27/10 cargaban el número real de la factura en "Nro. Timbrado" (`NRO_CAI` = 9903) y armaban
  `NRO_COMPROBANTE` como `C-<correlativo>-<número>` (C-0243-00009903). Desde entonces `NRO_CAI` va vacío.
- Como el control compara el número completo y el tipo, una misma factura entra dos veces si cambia el
  segmento del medio o el tipo (hay tres "Factura": 1144 administración, 1145 ventas, 1146 costos).
  Casos de 2026 con mismo proveedor y mismo número final, algunos con igual total:
  - prov. 169: C-0175-84686349 (1146) y C-0045-84686349 (1144), ambas por 187.000, 15/12.
  - prov. 1474: C-0257-00002390 y C-0402-00002390, ambas por 695.243,22.
  - prov. 2908: seis cargas de 56919338 por 8.600 (C-0315 … C-0328).
  - prov. 6084: C-0454-00000454 en 1144 y 1146 (02/12, después del acuerdo).

## Hallazgo extra: el Rete IVA del reclamo original

En Medellín, `GenRetencionesSemi` → `PROC_GEN_SEMI_RETENCIONES_JK3` → `PROC_GEN_SEMI_ASIE_RET_IVA` /
`PROC_GEN_SEMI_ASI_RETIVA_TEO` leen `COMPROBANTES_PROVEEDORES` (tabla definitiva) con el código del
comprobante **semi**, que en ese momento todavía no existe ahí: no encuentra el proveedor,
`LIQUIDA_RET_IVA` queda vacío y no se genera el Rete IVA. DESARROLLO tiene las versiones `_JK3`
(`PROC_GEN_SEMI_ASIE_RET_IVA_JK3`, `PROC_GEN_SEMI_ASI_RETIVA_TEOJK3`, `PROC_CALCULAR_RET_IVA_COL_JK3`,
`PROC_CALC_IVA_TEORICO_JK3`) que leen `SEMI_COMPROBANTES_PROVEEDORES`, y borran `SEMI_RETENCIONES`
antes de regenerar. Falta confirmarlo con una factura real de un proveedor con `LIQUIDA_RET_IVA = 1`.

## Qué tan desactualizado está Medellín

| Objeto | Medellín vs DESARROLLO |
|---|---|
| Eventos | 68 en Medellín (todos del 2026-05-11), 90 en DESARROLLO. 22 solo en DESARROLLO (carga masiva, imputación de NC, adjuntos, `tipoAlicuota`, `concepto`). 24 distintos; `FORM_SCRIPTS` 3.616 → 4.966 líneas (~1.600 líneas de diferencia). 22 iguales. |
| Controles | 156 vs 195. |
| Webservices | 101 encontrados en Medellín, todos con el mismo SQL que DESARROLLO. 19 que usa DESARROLLO no existen en Medellín (carga masiva `TMP_COMP_PROV_*`, `SEMI_IMPUT_NC_PROV`, archivos `SEM_DET_COMP_PROV_ARCH`, `PROC_GET_SEMI_COMP_PROV_TOT_MON`, `PROC_GET_ULT_CAI_COMP_PROV`, `PROC_SET_SEMI_PROV_AUT_IMP`, `GeneraAsientoProv`, `GeneraDistribucionCentro`). |
| SP (alcanzables desde los webservices) | 102 iguales, 43 distintos, 36 solo en DESARROLLO, 7 solo en Medellín (los de Rete IVA/retención en la fuente sin `_JK3`, `PROC_GRABAR_MOV_FONDOS`, `PROC_SET_SEMI_PROV_UPD_JK3SR`). |

SP distintos con lógica propia de Medellín (no pisar sin fusionar): `PROC_GET_RETENCIONES_X_TIPO` (calcula
el importe de la retención), `PROC_INS_SEMI_RETENCIONES`, `PROC_GET_SEMI_DET_COMPPROV_CALC`,
`PROC_GET_ARTICULOS_X_CODIGO`, `PROC_SET_SEMI_PROV_UPD`, `PROC_INS_DET_AYUDAS_ASIS`.
Más grandes en DESARROLLO: `PROC_GUARDAR_SEMI_COMPPROVEEDOR` (311 → 459), `PROC_INGRESAR_STOCK_CBTE_PROV`
(55 → 257), `PROC_GETDATOS_COMP_PROV`, `PROC_GET_FORMATO_COMPROBANTE`, `GENERAR_ASIENTO_PROV`,
`PROC_GET_CUENTA_X_COND_REG_PROV`, `PROC_GET_PROX_NRO_COMP_PRV_REAL`, `PROC_INSERT_SEMI_DET_PROV_ALI` (75240).

El plan de sincronización de `75336-sync-medellin/` (armado el 26/11 contra `medellin-nueva-test`) sigue
siendo la base, pero quedó corto: no contempla 75240, #7220, 75203, 75646, 75774 ni las versiones `_JK3`
de Rete IVA.

## Para decidir

1. Punto 1: qué número compara el control. Opciones: el número real de la factura (último segmento de
   `NRO_COMPROBANTE` o `NRO_CAI` si vuelven a cargarlo) por proveedor, sin distinguir entre los tres
   tipos "Factura". Hay que confirmarlo con Milton.
2. Alcance: arreglo puntual en Medellín (SP de control + `limpiar()` + Rete IVA `_JK3` + 75240) o
   sincronización completa del formulario (mucho más grande y con SP a fusionar).
3. Antes de tocar SP compartidos: `JKMT_DONDE_SE_USA` sobre `PROC_CTRL_NRO_COMPPROV`,
   `PROC_EXISTE_FACTURA_PROVEEDOR` y `PROC_INSERT_SEMI_DET_PROV_ALI`.
