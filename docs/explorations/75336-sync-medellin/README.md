# Sincronización de Factura proveedor a Medellín (ticket #75336)

Lleva a Medellín (Fundación Pía Autónoma Cementerios Campos de Paz) la versión de DESARROLLO del
formulario `abm/ordenescompra` (1002011537), que usa "Factura proveedor" (111161068). Los scripts los
corre el desarrollador **a mano**, primero en la base de **testing** de Medellín. Los de `db-scripts/`
nunca se aplican en un cliente.

Armado el 2026-11-26 contra `medellin-nueva-test`, con el DDL de DESARROLLO.

## Situación de partida

- Medellín tiene los eventos del formulario del 2026-05-11. DESARROLLO tiene los del 2026-11-04, que
  suman la carga masiva, los archivos adjuntos, la imputación de NC a varias facturas (73367) y la
  moneda extranjera (74481).
- **Lo que pidió Milton (validación del Nro. Timbrado y refresco completo) no está en DESARROLLO**, ni
  en el JS ni en `PROC_CTRL_NRO_COMPPROV` / `PROC_CTRL_INSERT_COMPPROV` (este último es igual en las
  dos bases). Andrés dice que el arreglo es "solo SP": falta que diga cuál y dónde está.

## Pasos

| # | Qué | Cómo |
|---|---|---|
| 1 | 5 tablas, 1 columna y 4 generadores nuevos | `01-estructura.sql` |
| 2 | 14 SP nuevos (no existen en Medellín) | `02-procedures.sql` |
| 3 | 12 webservices nuevos: `PROC_GET_SEMI_COMP_PROV_TOT_MON`, `PROC_INS/SET/LIST_SEMI_IMPUT_NC_PROV`, `PROC_INS/DEL_SEM_DET_COMP_PROV_ARCH`, `PROC_GET_TMP_COMP_PROV_X_ESTADO/_DET/_DET_IMP/_IMP`, `PROC_UPD/DEL_TMP_COMP_PROV_DET` | Herramienta de JK3. **No por SQL**: `METODOS_WEBSERVICES` es versionada |
| 4 | Formulario 1002011537 (eventos, controles y vínculos a los webservices) | Herramienta de JK3 |

Los otros 49 webservices que usa el formulario ya existen en Medellín con el mismo SQL.

## No incluido: SP que existen en las dos bases con distinto código

Hay 14 SP que no se tocan porque en varios **Medellín tiene lógica propia de Colombia**. Si se pisan
con la versión de DESARROLLO, se puede romper el cálculo de retenciones:

- Medellín más grande o con más parámetros: `PROC_CTRL_NRO_COMPPROV`, `PROC_GET_RETENCIONES_X_TIPO`,
  `PROC_INS_SEMI_RETENCIONES`, `PROC_GET_SEMI_DET_COMPPROV_CALC`, `PROC_GET_ARTICULOS_X_CODIGO`,
  `PROC_SET_SEMI_PROV_UPD`.
- DESARROLLO más grande o con más parámetros: `PROC_GUARDAR_SEMI_COMPPROVEEDOR`,
  `PROC_AFECTAR_CBTE_CIRCUITO`, `PROC_INGRESAR_STOCK_CBTE_PROV`, `PROC_EXISTE_FACTURA_PROVEEDOR`,
  `PROC_GET_FORMATO_COMPROBANTE`, `PROC_GEN_SEMI_RETENCIONES_JK3`, `JKMT_TOTAL_IMPORTE_ART_PROV_NET`,
  `PROC_INSERT_NOTAS_PEDIDOS`.

**Impacto de no llevarlos:** la imputación de NC, los adjuntos y la conversión de moneda extranjera
**se cargan en las tablas SEMI pero no se graban** al confirmar el comprobante. Quien los aplica es
`PROC_GUARDAR_SEMI_COMPPROVEEDOR` de DESARROLLO, junto con `PRV_APLICAR_IMPUT_NC_PROV`,
`PRV_VAL_IMPUT_NC_PROV`, `PRV_CONV_SEMI_COMP_PROV_MON` y `PROC_GET_SEM_DET_COMP_PROV_ARCH`, que
Medellín no tiene. Para llevar esas funciones hay que comparar línea por línea los dos
`PROC_GUARDAR_SEMI_COMPPROVEEDOR` y fusionarlos.

En Medellín, con moneda local (cotización 1), el total en moneda local que calcula la pantalla
coincide con el total: el paso de 74481 no cambia nada. Con una factura en otra moneda y cotización
mayor que 1, las cuotas se arman en moneda local pero el detalle se graba sin convertir. **Evitar
facturas en moneda extranjera en testing** hasta resolver el punto anterior.

## Antes de empezar

1. Backup de la base de testing.
2. Confirmar que nadie esté cargando facturas de proveedor durante el paso 4.

## Verificación en testing

- Cargar una factura de proveedor de punta a punta (contado y cuenta corriente) y revisar la ventana
  de retenciones y el asiento.
- Cargar una nota de crédito y abrir la imputación a facturas (se carga, aunque no se grabe; ver
  arriba).
- Repetir una factura con el mismo número del mismo proveedor: tiene que avisar como hoy.

## Rollback

`00-rollback.sql` borra todo lo agregado. Antes, volver el formulario y los webservices a la versión
anterior con la herramienta de JK3. El historial de eventos queda en `PROCESOS_SISTEMAS_EVENTOS`.
