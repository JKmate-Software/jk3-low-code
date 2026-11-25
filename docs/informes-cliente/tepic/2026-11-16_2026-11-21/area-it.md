# Informe de actividades — IT — Desarrollo Urbano de Tepic

22/11/2026 · Lic. Andrés Peláez

**Para:** Licenciada Mireya, encargada de IT. **Período:** 16 al 21 de noviembre de 2026. Complementa el informe gerencial del mismo período: la numeración de los ítems es la misma.

## Resumen

En la semana se aplicaron en producción 15 mejoras y 3 correcciones de datos masivas (5,459 cuotas migradas, 118 facturas de construcción y 85 cuotas con recibos descuadrados), todas con respaldo previo. Los cambios fiscales (DIOT, ISR y recupero de IVA) se aplicaron directo en producción por la urgencia de las declaraciones; el resto llegó por el circuito habitual de migraciones. Hay un cambio de comportamiento a comunicar a los usuarios de caja (ítem 4.2) y una limpieza de objetos temporales prevista para alrededor del 28/11/2026.

## Cambios en producción por ítem

"Directo" indica un cambio aplicado en producción por excepción acordada hasta alrededor del 01/12/2026. Esos cambios se suben después al repositorio de migraciones, para que desarrollo y producción queden iguales. "Migración" indica el circuito habitual.

| Nº | Cambio | Objetos | Vía |
| --- | --- | --- | --- |
| 1.1 | DIOT: tasa 0%, exento y no objeto | `PROC_EXPORTAR_DIOT`, `PROC_EXPORTAR_DIOT_BORRADOR`; herramienta temporal `TMP_CORREGIR_TASA0_PROVEEDOR` | Directo |
| 1.2 | DIOT: artículos que no se informan | Columna nueva `ARTICULOS.OMITIR_EN_DIOT`; `PROC_EXPORTAR_DIOT`, `PROC_EXPORTAR_DIOT_BORRADOR`. La casilla en el formulario Artículos llega con la migración de alrededor del 01/12/2026 | Directo |
| 1.3 | DIOT: facturas de construcción | Columna nueva `TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT` y su casilla en Tipos de comprobantes (solo Tepic); tipo de comprobante nuevo 10941 "Factura Construccion"; `PROC_EXPORTAR_DIOT`, `PROC_EXPORTAR_DIOT_BORRADOR`; herramienta temporal `TMP_CORREGIR_IVA_CONSTRUCCION` | Directo |
| 1.4 | IVA no computable | `PROC_GEN_SEMI_MOVIMIENTOS_TRAS`, `PROC_GET_CUENTAS_A_TRASLADAR`, `PROC_GEN_MOVI_FONDOS_IVA_TRAS`, `GENERAR_ASIENTO_PROV`, `PROC_GET_CUENTA_X_COND_REG_PROV`; nuevo `PROC_ACT_TERCERO` y columnas `DET_ASIENTOS_MODULOS.TERCERO` y `NRO_DOCUMENTO`; casilla "IVA no computable" en Tipos de comprobantes | Migración |
| 2.1, 2.2 | Conciliación del ISR | 18 objetos temporales con prefijo `TMP_` (tablas y procedimientos de cruce) | Directo |
| 2.3 | Consulta definitiva de ISR | Tablas nuevas `ISR_AJUSTES` (3,444 filas) e `ISR_ABONOS_MIG` (1,252,761 filas, 4 índices); procedimiento nuevo `PROC_CONSULTA_ISR_TEPIC`, que reemplaza a `PROC_COBROS_ACT` | Directo |
| 3.1 a 3.3 | Dividir renglón, cambiar artículo y reclasificar contabilizados | Formulario Modificar Comprobantes de Proveedores; tabla de trabajo `SEMI_DET_DIV_RENGLONES_PROV`; procedimientos de validación y grabado de la división (`PRV_VAL_RENG_ORIG_DIV_PROV` y relacionados) | Migración |
| 3.4 | RFC genérico del extranjero | `PROC_VALIDAR_INSERT_PROVEEDORES` | Migración |
| 4.1 | Pago parcial con descuento | `PROC_PROCESAR_PAGOS_YF` | Migración |
| 4.2 | Cobros por el importe exacto | Formulario Movimientos de fondos (validación al grabar); `PROC_PROCESAR_PAGOS_YF` | Migración |
| 5.1 | Recupero de IVA | `PROC_LIST_RECUPERO_IVA` (2 versiones el 21/11/2026) | Directo |
| 6.1 | Catálogo de artículos | Formulario Catálogo de artículos (filtros y exportación con la función estándar); `PROC_DATOS_ARTICULOS` (3 parámetros y 3 columnas nuevas); `PRV_GET_TIPOS_IMP_ARTICULO` | Migración |
| 6.2 | Cuentas en Tipos de comprobantes | Formulario Tipos de comprobantes (dos selectores de cuenta) | Migración |
| 6.3 | Consulta de parcelas | Formulario Consulta de parcelas (grilla); `LIST_CONSULTA_PARCELAS` con el costo de la parcela | Migración |

Solo dos procedimientos cambiaron su firma: `PROC_DATOS_ARTICULOS` (3 parámetros opcionales y 3 columnas de salida al final) y `PROC_EXPORTAR_DIOT_BORRADOR` (una columna de salida al final). El resto conserva sus parámetros y salidas.

## Correcciones de datos y respaldos

Antes de cada corrección se extrajo el estado anterior a un script de reversión. Lo mismo se hizo con cada procedimiento existente antes de modificarlo.

| Nº | Corrección | Registros | Respaldo |
| --- | --- | ---: | --- |
| 1.1 | Renglones de CAFE-0899 y CAFE-0909, y del proveedor 10258 (11 artículos, 202 renglones, 103 comprobantes), pasados a tasa 0% | — | Script de reversión |
| 1.2 | Artículos COMB-0003 e IMP-0009 marcados como omitidos en la DIOT | 2 | Script de reversión |
| 1.3 | Comprobantes pasados al tipo Factura Construccion, con el IVA discriminado | 110 | Script de reversión |
| 1.3 | Alícuotas de los conceptos CPRO-0002, CPRO-0003 y CPRO-0004 | 3 | Script de reversión |
| 2.1 | Estado de contratos, contrato MA9593 y condición de venta de ventas migradas | — | Un script de reversión por corrección |
| 2.2 | Cuotas migradas de Intelisis con importe inflado (`CUOTAS.MONTO` y `CAPITAL`), -$5,133,121.16 | 5,459 | Tabla `TMP_CUOTAS_INFLADAS`, que se exporta antes de la limpieza del 28/11 |
| 4.1 | Cuotas mal partidas en pagos parciales con descuento (`CUOTAS.MONTO` y `CAPITAL`) | 85 | Script de reversión |

Los scripts de reversión quedan en nuestro repositorio. Si necesitan alguno, lo enviamos.

## Cambios de comportamiento y qué monitorear

- **Cobros por el importe exacto (ítem 4.2):** al abrir un movimiento de fondos desde otra pantalla (por ejemplo, Imputación y Facturación), el sistema rechaza un importe distinto al de las cuotas, tanto menor como mayor. Antes aceptaba uno mayor. Conviene avisar a los usuarios de caja; si alguien reporta que "no deja grabar" un cobro, el motivo es este.
- **Facturas de construcción (ítem 1.3):** los usuarios de compras tienen que elegir el tipo "Factura Construccion" para estas facturas. Si se cargan con otro tipo, la DIOT no las trata como construcción.
- **Consulta de ISR (ítem 2.3):** `PROC_COBROS_ACT` se elimina en la limpieza del 28/11/2026 y su reemplazo es `PROC_CONSULTA_ISR_TEPIC`, con la misma firma. Si algún proceso, reporte o planilla externa lo llama, hay que cambiarlo antes de esa fecha. Queda un respaldo para recrearlo.
- **Tamaño de la base:** `ISR_ABONOS_MIG` suma 1,252,761 filas con 4 índices. Son datos migrados que no cambian, así que no crecen.
- **Excepción de aplicación directa:** los cambios marcados como "Directo" se suben al repositorio de migraciones al terminar la etapa (alrededor del 01/12/2026). Hasta entonces, una actualización de esos procedimientos desde otro origen podría pisarlos; si hay una actualización del sistema programada antes, avísennos.

## Pendientes y próximos pasos

| Fecha estimada | Qué | Quién |
| --- | --- | --- |
| Antes del 28/11/2026 | Confirmar que ningún proceso externo usa `PROC_COBROS_ACT` | IT de Tepic |
| Alrededor del 28/11/2026 | Eliminar los 18 objetos temporales `TMP_` de la conciliación del ISR y `PROC_COBROS_ACT`, exportando antes `TMP_CUOTAS_INFLADAS` | JakeMate |
| Alrededor del 01/12/2026 | Subir al repositorio de migraciones los cambios aplicados directo; llega la casilla "Omitir en DIOT" en Artículos | JakeMate |
| En desarrollo | Pantalla de reasignación de anticipos de proveedor no identificado, y protección de la reversión de movimientos con saldos a favor de proveedor | JakeMate |
| En desarrollo | Listado de cruce del recupero de IVA contra el mayor contable (procedimiento, tabla temporal y webservice nuevos) | JakeMate |
