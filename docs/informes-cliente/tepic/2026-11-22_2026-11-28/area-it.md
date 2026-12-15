# Informe de actividades — IT — Desarrollo Urbano de Tepic

06/12/2026 · Lic. Andrés Peláez

**Para:** Licenciada Mireya, encargada de IT. **Período:** 22 al 28 de noviembre de 2026. Complementa el informe gerencial del mismo período: la numeración de los ítems es la misma.

## Resumen

En la semana se aplicaron en producción 14 mejoras y 3 correcciones que siguen en curso, todas con respaldo previo:

- notas de crédito refacturadas;
- alícuotas de notas de crédito rechazadas al timbrar;
- traslados de anticipos duplicados.

Todo se aplicó directo en producción, dentro de la excepción acordada, salvo el cambio de tipo de comprobante (3.4), que se pasó como formulario. Otros 6 cambios esperan la próxima actualización del sistema.

Para IT hay tres puntos a tener en cuenta:

- Cambió el tamaño de dos columnas de salida de `PROC_CONSULTA_ISR_TEPIC`.
- La pantalla de ISR ya no usa `PROC_COBROS_ACT`.
- Las herramientas temporales siguen en producción: la limpieza prevista para el 28/11 se postergó.

## Cambios en producción por ítem

"Directo" indica un cambio aplicado en producción por la excepción acordada. Esos cambios se suben después al repositorio de migraciones, para que desarrollo y producción queden iguales.

| Nº | Cambio | Objetos | Vía |
| --- | --- | --- | --- |
| 1.1 | ISR: folio fiscal por producto | `PROC_CONSULTA_ISR_TEPIC` (2 versiones, 23/11) | Directo |
| 1.2 | ISR: otorgamiento al corte | `PROC_CONSULTA_ISR_TEPIC` (25/11); `CONTRATOS.COD_ESTADO_OTORGAMIENTO` de 4 contratos (27/11) | Directo |
| 1.3 | ISR: fecha de baja por contrato | `PROC_CONSULTA_ISR_TEPIC` (27/11); fecha y motivo de baja de 457 contratos en `CONTRATOS` (27/11) | Directo |
| 1.4 | ISR: tipo de contrato, categoría y cesiones | `PROC_CONSULTA_ISR_TEPIC` (2 versiones, 27/11): las salidas `TIPO_CONTRATO` y `CATEGORIA` pasan de VARCHAR(50) a VARCHAR(1000) | Directo |
| 1.5 | ISR: sin ventas de contado en 2026 | `PROC_CONSULTA_ISR_TEPIC` (25/11) | Directo |
| 1.6 | Pantalla de ISR | Panel 913 "ISR" y webservice 111741876: el método pasa de `PROC_COBROS_ACT` a `PROC_CONSULTA_ISR_TEPIC`, con los mismos parámetros (`FECHA_HASTA`, `FECHA_CORTE`) (23/11) | Directo |
| 2.1 | Recupero de IVA: correcciones | `PROC_LIST_RECUPERO_IVA` (23/11 y 26/11, misma firma); `CREDITOS.COD_CONDICION_VENTA` de 427 créditos (24/11); IVA de 11 facturas de criptas migradas (23/11), con procedimiento y tabla de respaldo temporales ya borrados el 24/11 | Directo |
| 2.2 | Control del recupero contra el mayor | Nuevos: `PROC_LIST_CRUCE_RECUPERO_IVA` (25/11, ajustado el 26/11), tabla temporal global `TMP_CRUCES_RECUPERO_IVA`, webservice 1702012 y panel 929 del exportador de Excel | Directo |
| 3.1 | DIOT: comprobantes no deducibles | Bloque nuevo en la herramienta temporal `TMP_CORREGIR_IVA_FACTURAS_ART` (cambia sus salidas); corrección de 48 comprobantes de la planilla y 2 renglones de CAFE-1054; alícuota asociada a los proveedores 13040, 13491 y 13492 (24/11) | Directo |
| 3.4 | Cambio de tipo de comprobante | Formulario Modificar Comprobantes de Proveedores (solo código de pantalla), verificado en producción el 23/11 | Pase de formulario |
| 4.1 | Asientos de ajuste de notas de crédito | 19 asientos de ajuste (asientos 484011 a 484029); herramientas temporales `TMP_T7013_*` (27/11) | Directo |
| 4.2 | Refacturación de notas de crédito | 1,782 notas nuevas y cancelación de las originales (26/11); herramientas temporales `TMP_NCP_*` | Directo |
| 4.3 | Notas de crédito rechazadas al timbrar | `DET_COMPROBANTES_ALICUOTAS` de 1,743 notas (3,695 filas), con respaldo en `TMP_NCD_ALI_3DEC_BKP` (25/11) | Directo |
| 4.4 | Traslados de anticipos duplicados | Corrección de movimientos de fondos con `PROC_FIX_TRASLADOS_ANT_CLI`, `FIX_TRASL_ANT_CLI_CASOS` y `FIX_TRASL_ANT_CLI_RESP` (24/11) | Directo |
| 4.5 | Integración del saldo de Clientes Contado | Nuevos: `PROC_LIST_INTEG_CLI_CONTADO`, `PRV_GET_CARTERA_CREDITO`, `PRV_GET_CARTERA_COMPROBANTE`, webservice 1702013 y panel 930 del exportador de Excel (27/11) | Directo |
| 5.1 | Contratos sin estado al cargar inhumaciones | Macro nueva `ESTCONPARU` = 2001 en `CONFIGURACION_GENERAL`; estado de 191 contratos (25/11) | Directo |
| 5.3 | Parcela mal asignada | Contratos 133335 y 138286: parcela MODULO XV-E-002, lugares sobrantes y baja del 138286 (27/11) | Directo |

**Firmas.** Solo un procedimiento en producción cambió su firma: `PROC_CONSULTA_ISR_TEPIC`. Sus salidas `TIPO_CONTRATO` y `CATEGORIA` pasaron de VARCHAR(50) a VARCHAR(1000), y también cambió su contenido. Sus parámetros de entrada no cambian. El resto de los procedimientos modificados conserva sus parámetros y salidas.

## Cambios que llegan con la próxima actualización

Están terminados y aplicados en desarrollo. No tenemos confirmado que hayan llegado a producción.

| Nº | Cambio | Objetos | A tener en cuenta |
| --- | --- | --- | --- |
| 3.2 | Herramienta de corrección de IVA | Formulario nuevo Reclasificar artículos de comprobantes de proveedores. Tablas nuevas `SEMI_CORR_IVA_PROV`, `SEMI_CORR_IVA_RENG_PROV`, `CORRECCIONES_IVA_PROV`, `CORRECCIONES_IVA_PROV_RENG` y `CORRECCIONES_IVA_PROV_ALI`, con el generador `GEN_CORRECCIONES_IVA_PROV`. `PRV_DESGLOSE_RENG_PROV`, `PRV_APLICAR_DESGLOSE_RENG_PROV`, 7 procedimientos y los webservices 1708623 a 1708629 | Asignar el formulario al perfil de IT |
| 3.3 | Cambio de artículo en contabilizados | `PRV_ALI_CAMBIO_ART_PROV` (nuevo); `PRV_CALC_CAMBIO_ART_PROV` (nueva salida `TIPO_RECLASIF` al final); `PROC_UPD_CAMBIO_ART_RENG_PROV`; `PRV_CALC_DIV_RENGLON_PROV` | Lo verificamos en producción al llegar |
| 3.5 | Adjuntos en el listado de compras | Formulario Listado de comprobantes de compra (solo código de pantalla); usa los webservices existentes `guardarArchivoCompProv` y `eliminarArchivoCompProv` | — |
| 3.6 | Proveedor no identificado | Formulario nuevo Cambio de proveedor no identificado; macro `PROVNOIDEN`; excepción `EX_SALDO_PROV_NO_DISPONIBLE`; `PROC_LIST_SALDOS_PROV_NO_IDENT`, `PROC_INS_RECLASIF_SALDO_PROV` y `PRV_ACT_SALDO_FAVOR_PROV` (nuevos); `PROC_SET_REVERTIR_MOVF_CONTROL` y `PROC_SET_REVERTIR_MOV_FONDO_JK3` (misma firma) | La macro necesita el código del proveedor que dé de alta Contabilidad |
| 4.4 | Causa de los traslados duplicados | `PROC_GET_MOV_TRASL_CLI` y `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` (misma firma) | — |
| 5.2 | Inventario de criptas | `PROC_GET_INVENTARIO_MANZANA` (misma firma); títulos de la exportación a Excel | La columna pasa a llamarse "Vendidas / No disponibles". El procedimiento tarda alrededor de 44% menos |

A estos se suma la casilla "Omitir en DIOT" del formulario Artículos, que quedó pendiente del informe anterior. La columna `ARTICULOS.OMITIR_EN_DIOT` ya está en producción desde el 17/11.

## Correcciones de datos y respaldos

Antes de cada corrección se extrajo el estado anterior a un script de reversión o a una tabla de respaldo. Lo mismo se hizo con cada procedimiento existente antes de modificarlo.

| Nº | Corrección | Registros | Respaldo |
| --- | --- | ---: | --- |
| 1.2 | Estatus de otorgamiento de contratos sin servicio (130855, 130856, 132905 y 140713) | 4 | Script de reversión |
| 1.3 | Fecha y motivo de baja de contratos cancelados con fecha 01/01/1900 | 457 | Script de reversión |
| 2.1 | Condición de venta de créditos migrados, tomada de Intelisis | 427 | Script de reversión |
| 2.1 | IVA de facturas de criptas migradas con saldo (renglón exento, total sin cambio) | 11 | Volcado de respaldo |
| 3.1 | Comprobantes no deducibles según la planilla de Contabilidad | 48 | Script de reversión |
| 3.1 | Renglones corregidos por la herramienta temporal desde el 01/10 (15 comprobantes) | 17 | Script de reversión |
| 3.1 | Renglones de CAFE-1054 a tasa 0% | 2 | Script de reversión |
| 4.2 | Notas de crédito por descuento refacturadas por sustitución | 1,782 | Tablas de trabajo `TMP_NCP_*` |
| 4.3 | Alícuotas con 3 decimales de notas de crédito reemitidas | 1,743 | `TMP_NCD_ALI_3DEC_BKP` |
| 4.4 | Traslados de anticipos duplicados o excedidos (33 cuotas reapuntadas) | 11 | `FIX_TRASL_ANT_CLI_RESP` |
| 5.1 | Contratos sin estado | 191 | Script de reversión |
| 5.3 | Parcela y lugares de dos contratos | 2 | Reversión en el propio script; historial en `HIST_CONTRATOS_PARCELAS` |

Los scripts de reversión quedan en nuestro repositorio. Si necesitan alguno, lo enviamos.

## Objetos temporales en producción

| Objeto | Ítem | Se borra |
| --- | --- | --- |
| `PROC_COBROS_ACT` | 1.6 (antes 2.3) | Al cerrar la excepción. Ya no lo usa la pantalla de ISR; queda un respaldo para recrearlo |
| 18 objetos `TMP_` de la conciliación del ISR (5 procedimientos y 13 tablas) | Informe anterior, 2.1 y 2.2 | Al cerrar la excepción, después de copiar `TMP_CRUCE_ISR_CORRIDAS` y exportar `TMP_CUOTAS_INFLADAS` |
| `TMP_ISR_V2_EXCEL` y `TMP_ISR_V2_JK` | 1.1 | Al cerrar la excepción |
| 4 herramientas `TMP_CORREGIR_*` de la DIOT, entre ellas `TMP_CORREGIR_IVA_FACTURAS_ART` | 3.1 e informe anterior | Al cerrar la excepción, cuando la herramienta del ítem 3.2 esté en producción |
| `PROC_FIX_TRASLADOS_ANT_CLI`, `FIX_TRASL_ANT_CLI_CASOS` y `FIX_TRASL_ANT_CLI_RESP` | 4.4 | Cuando Contabilidad registre los asientos y llegue la corrección de la causa |
| `TMP_NCD_ALI_3DEC_BKP` | 4.3 | Cuando las 1,743 notas estén timbradas |
| `TMP_NCP_UNIVERSO`, `TMP_NCP_ORIGEN`, `TMP_NCP_ESPERADO`, `TMP_NCP_RELEVAR`, `TMP_NCP_REFACTURAR`, `TMP_NCP_REVERTIR` y la excepción `TMP_EX_NCP_CONTROL` | 4.2 | Cuando todas las notas refacturadas estén timbradas |
| `TMP_T7013_AJ_CUENTA`, `TMP_T7013_AJ_CC`, `TMP_T7013_CARGAR_AJUSTE` y la excepción `TMP_EX_T7013_CONTROL` | 4.1 | Cuando Contabilidad termine de revisar los asientos y ya no haga falta revertirlos |

**No se borra:** `TMP_CRUCES_RECUPERO_IVA` (2.2). A pesar del prefijo, es una tabla temporal global que usa el listado de control del recupero de IVA.

La limpieza prevista para el 28/11/2026 no se hizo. Se hará al cerrar la etapa de aplicación directa en producción, cuando terminen los timbrados y ajustes en curso.

## Cambios de comportamiento y qué monitorear

- **Consulta de ISR (1.4):** si algún reporte, planilla o proceso externo lee `PROC_CONSULTA_ISR_TEPIC`, ahora las columnas `TIPO_CONTRATO` y `CATEGORIA` pueden traer hasta 1,000 caracteres, con varios productos juntos.
- **Pantalla de ISR (1.6):** ya usa el procedimiento definitivo. En desarrollo el webservice sigue apuntando a `PROC_COBROS_ACT`; lo corregimos al subir los cambios a migraciones, para que una actualización no lo vuelva atrás.
- **Notas de crédito (4.1):** las notas incluidas en los asientos de ajuste no se tienen que regenerar ni volver a pasar a contabilidad, porque el ajuste quedaría duplicado.
- **Inhumaciones (5.1):** al cargar una inhumación, el contrato ahora queda en el estado 2001, "Parcialmente Otorgado". Si un contrato vuelve a quedar sin estado, hay que revisar la macro `ESTCONPARU`.
- **Cambio de tipo de comprobante (3.4):** si a un usuario no le graba el cambio, tiene que borrar la caché del navegador. El primer intento en producción falló por eso.
- **Excepción de aplicación directa:** los cambios marcados como "Directo" se suben al repositorio de migraciones al cerrar la etapa. Hasta entonces, una actualización de esos procedimientos desde otro origen podría pisarlos. Si hay una actualización del sistema programada, avísennos.

## Decisiones tomadas en conjunto

| Fecha | Tema | Decisión | Quién la tomó |
| --- | --- | --- | --- |
| 24/11/2026 | Recupero de IVA (2.1) | La condición de venta de los créditos migrados se toma de la tabla de Intelisis que aportó IT | IT |
| 26/11/2026 | ISR, otorgamiento (1.2) | CEN6084, CEN6364 y CEN7134 quedan "No Otorgado", como en Intelisis; en el resto de las diferencias vale JakeMate | IT |

## Pendientes y próximos pasos

| Qué | Ítem | Quién | Abierto desde |
| --- | --- | --- | --- |
| Configurar la condición de venta de los 1,154 créditos que no la tienen (lista entregada el 24/11) | 2.1 | IT | 22 al 28/11 |
| Confirmar el estado real de los contratos 91575, 107103 y 133820 (vigentes en JakeMate, con una cancelación concluida en Intelisis), y de 2 contratos vigentes con fecha de baja 01/01/1900 | 1.3 | IT | 22 al 28/11 |
| Revisar parcelas en "Propiedad vendida" sin contrato (2 en Roble y 1 en Jazmín) | 5.2 | IT y nosotros | 22 al 28/11 |
| Asignar al perfil de IT el formulario del ítem 3.2 cuando llegue la actualización | 3.2 | IT | 22 al 28/11 |
| Subir a migraciones los cambios aplicados directo y borrar los objetos temporales | Varios | Nosotros | 16 al 21/11 |

El pendiente del informe anterior sobre `PROC_COBROS_ACT` quedó resuelto de otra forma. El 23/11 encontramos nosotros a sus dos consumidores en producción (el panel 913 y el webservice 111741876) y los pasamos al procedimiento nuevo. Ya no hace falta la confirmación de IT; el procedimiento se borra en la limpieza.
