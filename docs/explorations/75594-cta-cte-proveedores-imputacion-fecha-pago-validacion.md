# Validación de ticket #75594 — Listado de cuenta corrientes de proveedores

**Veredicto:** Pedido bien planteado (reconfirmado 2026-12-11 con `flores-test` al día; Flores usa
una versión del reporte y del SP distinta de DESARROLLO)

Cliente: Parque del Descanso S.A. (Flores, `efsa.ddns.net`) · Contacto: Rosita (Nazar Rosa) ·
Asignado: Roberto · Estado: En trámite / En gestión · Tipo: Error · Proceso: Proveedores (410).
Adjunto: `workspace/75594/ADF7A3ADD73DA974CD91C9D2949EF41F.jpeg` (captura del reporte Stimulsoft
`cuentaCorrienteProveedorPorImputacion`, 02/12/2026).

## Pedido literal
> "necesito que en el listado de proveedores, cuenta corrientes de proveedores por imputacion,
> corrijan, que NO SALE LA FECHA QUE PAGO, sale la fecha de la factura" (02/12/2026)

Nota interna de Soporte (10/12/2026): "Revisar porque esto debe estar corregido ya."

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que en las filas de pago (OP) del reporte "Cuenta Corriente de Proveedores por Imputación" la columna Fecha muestre la fecha del pago, no la de la factura. |
| **Solución implícita** | Es un problema concreto (dato mal mostrado), no una solución rodeada. |
| **Objetivo / necesidad** | Saber cuándo se pagó cada factura de proveedor (inferido; consistente con el pedido). |
| **Contexto y motivo** | Uso habitual del reporte; sin caso excepcional. |
| **Reglas o restricciones citadas** | Ninguna. |
| **Apertura** | No. |

## Señales de alerta

- **Reporta un error que puede ser otra interpretación**: se descartó. El reporte agrupa cada pago
  bajo la factura que cancela y por eso arrastra la fecha de la factura, pero mostrarla en una fila
  de pago bajo el título "Fecha" es engañoso: el reclamo es correcto.
- **Supone 1 a 1**: no afecta. Un pago que cancela varias facturas aparece bajo cada una; mostrar su
  propia fecha en cada aparición sigue siendo correcto.
- **Cambia el comportamiento para todos**: el reporte y los SP son compartidos (Tepic también los usa,
  ver #72187). Es una corrección que beneficia a todos; igual medir con `JKMT_DONDE_SE_USA`.
- **"Debe estar corregido ya"** (nota interna): en DESARROLLO **no** está corregido (ver abajo).

## Verificación en el sistema

Cadena: reporte `cuentaCorrienteProveedorPorImputacion` (11112141) ← `PROC_GET_CTA_CTE_PROV_IMPU_FMT`
← `PROC_CTACTEPROVEEDOR_IMPUTACION` ← `CTA_CTE_PROVEEDOR_IMPUTACION` (+ `DET_CTA_CTE_PROV_IMPUTACION`).

Constatado en DESARROLLO:
- `CTA_CTE_PROVEEDOR_IMPUTACION` hace `FECHA = FECHA_COMP_IMPUTADO` al emitir la factura y no lo
  vuelve a tocar en las filas de pago/imputación: allí `FECHA` = fecha de la factura y la fecha del
  pago queda en **`FECHA_COMP_IMPUTADO`** (viene de `DET_CTA_CTE_PROV_IMPUTACION`). El dato existe.
- El reporte enlaza la columna Fecha a `{PROC_GET_CTA_CTE_PROV_IMPU_FMT.FECHA}`;
  `FECHA_COMP_IMPUTADO` solo está en el diccionario, no se muestra. Mismo patrón en el reporte
  hermano `ctaCteProvPorImputacion` (1118550), sin revisar en detalle.
- `FECHA` se usa en el `ORDER BY` para agrupar pago bajo factura: **no** hay que cambiar el valor de
  `FECHA` en el SP (rompería la agrupación), sino lo que se muestra.

La captura muestra la confirmación: OP P-0001-00002484 con fecha 12/11 y OP 00002485 (número
posterior) con 6/11, cada una con la fecha exacta de su factura.

Hallazgos adicionales (no reclamados, a revisar en la exploración):
- En la captura, el orden de filas no coincide con el del SP de DESARROLLO (OP antes que FAC, fechas
  12/11 antes que 6/11) y el **saldo es incoherente**: Debe = Haber = 98.000 pero Total Saldo 38.000
  (parece tomar el saldo de la última fila mostrada, no el final). El saldo corrido se calcula en el
  SP en un orden y el reporte muestra otro.
- `PROC_CTACTEPROVEEDOR_IMPUTACION` suma `SALDO_INICIAL` solo en la primera fila de **todo** el
  listado (`PRIMERO` no se reinicia por proveedor).

### Reverificación 2026-12-11 con `flores-test` actualizada a hoy

**El reclamo se confirma con los datos del cliente** (proveedor 9351, SUC. DE DOMINGO WEHBE):

| Factura | Fecha factura | OP que la paga | Fecha real de la OP | Fecha que muestra el reporte |
|---|---|---|---|---|
| A-0003-00002915 | 12/11/2026 | P-0001-00002484 | **18/11/2026** | 12/11/2026 |
| A-0003-00002909 | 06/11/2026 | P-0001-00002485 | **18/11/2026** | 06/11/2026 |

**Flores no corre la misma cadena que DESARROLLO** (dato nuevo, cambia el plan):
- En Flores, el reporte `cuentaCorrienteProveedorPorImputacion` (11112141, 70094 bytes) y su hermano
  `ctaCteProvPorImputacion` (1118550) usan el webservice `PROC_CTACTEPROVEEDOR_IMPUTACION` (111121428)
  **directo**, versión vieja del SP (2073 caracteres; en DESARROLLO tiene 5015 y la usa
  `PROC_GET_CTA_CTE_PROV_IMPU_FMT`, que en Flores **no existe**). `CTA_CTE_PROVEEDOR_IMPUTACION`
  también difiere (11856 vs 13340).
- Ambos reportes de Flores enlazan la columna Fecha a `{PROC_CTACTEPROVEEDOR_IMPUTACION.FECHA}` y no
  usan `FECHA_COMP_IMPUTADO`. En `CTA_CTE_PROVEEDOR_IMPUTACION` de Flores pasa lo mismo que en
  DESARROLLO: en las filas de pago (`DET_CTA_CTE_PROV_IMPUTACION`) `FECHA` queda con la fecha de la
  factura y la del pago va a `FECHA_COMP_IMPUTADO`. El primer bloque (`DET_IMPUTACION_FECHA_POST`,
  pagos en el período de facturas anteriores) sí carga la fecha del pago en `FECHA`.
- El `ORDER BY` del SP de Flores pone la factura (PRIORIDAD 1) antes que su pago (2); la captura
  muestra la OP antes que la FAC y un saldo total que no cuadra. El reporte reordena o agrupa por su
  cuenta: queda para la exploración (no se pudo leer el JSON del Stimulsoft por el filtro de
  seguridad de `firebird-clientes`).
- **"Debe estar corregido ya"**: no está corregido en ninguna de las dos bases ni en ninguno de los
  dos reportes.

No se ejecutó el SP en Flores: necesita cargar el filtro en `TABLA_TEMPORAL_FILTRO` (escritura). El
caso se reconstruyó con `COMPROBANTES_PROVEEDORES` + `CUOTAS_PROVEEDORES` + `MOVIMIENTOS_FONDOS`.

## Alternativas

| # | Alternativa | Resuelve | Riesgo | Afecta a |
|---|---|---|---|---|
| **A (recomendada)** | **Lo pedido: en el reporte, la columna Fecha muestra `FECHA_COMP_IMPUTADO` en las filas de pago/imputación y `FECHA` en las de factura (expresión en el Stimulsoft), sin tocar el orden del SP. Aprovechar para revisar saldo corrido/total por proveedor** | El reclamo; los números del saldo | Bajo; reporte compartido → publicarlo también en otros clientes que lo usen | Todos los que usan el reporte (mejora) |
| B | Cambiar `FECHA` en el SP para las filas de pago | El reclamo | Rompe la agrupación pago-bajo-factura (el `ORDER BY` usa `FECHA`) | Todos |
| C | Agregar una columna "Fecha pago" y dejar Fecha con la fecha de factura | El reclamo, con ambas fechas visibles | Ancho del reporte (ya está justo con Concepto); más trabajo | Todos |
| D | Sin desarrollo | — | No hay otra vista que muestre la fecha del pago agrupada por factura (salvo "por Fecha", que no agrupa) | — |

## Mensaje al cliente

No aplica (pedido bien planteado). Si se quiere avisar el inicio, basta un "Confirmamos el problema:
en las filas de pago el reporte muestra la fecha de la factura. Lo estamos corrigiendo".

## Pendiente

- ~~Constatar la versión de Flores~~ (2026-12-11, con `flores-test` al día): difiere de DESARROLLO,
  ver "Reverificación". **Decisión del desarrollador**: corregir la versión propia de Flores del
  reporte (expresión sobre `PROC_CTACTEPROVEEDOR_IMPUTACION`, sin tocar SPs) o llevar a Flores la
  cadena de DESARROLLO (`_IMPU_FMT` + SP nuevo + reporte), que es más cambio y riesgo. Recomendado: lo
  primero, y replicar la misma expresión en DESARROLLO.
- Ninguna de las dos bases tiene la corrección: avisar a Soporte que la nota "debe estar corregido ya"
  no se confirma (quizás confunden con otro reporte).
- Decidir si el arreglo del orden y del saldo total por proveedor entra en este ticket o va aparte.
