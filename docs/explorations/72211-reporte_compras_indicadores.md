# Ticket 72211 — Reporte de Compras (indicadores de días transcurridos)

## Contexto del ticket

> REPORTE DE COMPRAS
>
> Se solicita un reporte con los días transcurridos entre la fecha de la requisición y la fecha
> de la orden de compra.

El ticket #72211 no está dado de alta en JKmate; esta exploración se hizo directamente sobre el
texto pegado por el usuario, sin usar el MCP de tickets.

## Adjunto analizado

`Proyecto de reporte para generar indicadores de compras 1(1).xlsx` — plantilla de columnas (sin
datos cargados) armada por el cliente como modelo del reporte deseado. 3 hojas: **Hoja1** con una
única fila de encabezados, **Hoja2** y **Hoja3** vacías. La ruta original del archivo (metadata
del workbook) es `C:\Users\EDITH1\Desktop\Respaldo_Gerente_Admvo\Edith\JKMATE\Compras\`.

El adjunto revela un alcance más amplio que el texto del ticket: encadena Requisición → Orden de
Compra → Entrada (recepción de mercadería) → Factura, con **dos** indicadores de días, no uno
solo. Columnas de Hoja1, en orden:

| Col | Encabezado | Col | Encabezado |
|---|---|---|---|
| A | Num de Requisic. | L | Fecha Compromiso Entrega |
| B | Fecha de Requisición | M | Estatus de Orden de Compra |
| C | Requisitador | N | **Dias Transc OC** |
| D | Depto. | O | Num de Entrada |
| E | Sucursal | P | Fecha de Entrada |
| F | Estatus de Requisic | Q | Importe Entrada |
| G | Num de Orden | R | Usuario que registró recepción |
| H | Fecha de Orden | S | Status de Entrada |
| I | Usuario Compras | T | **Dias Transc EC** |
| J | Proveedor | U | Fecha Factura |
| K | Importe OC | V | Num de Factura |
| | | W | Importe |

## Modelo de datos en JK3 (instancia local)

Se buscó en el catálogo de objetos de JK3 (`search_objects`, `query_database`) el equivalente a
"requisición" y "orden de compra": no existe ninguna tabla ni procedure con `REQUISIC` en el
nombre. El módulo de compras no modela estas etapas como entidades separadas — todo vive en una
única tabla de comprobantes, distinguidos por tipo:

```
COMPROBANTES_PROVEEDORES (una fila por comprobante, cualquier etapa)
  COD_TIPO_COMPROBANTE → TIPOS_COMPROBANTES  ("NOTA PEDIDO *", "ORDEN DE COMPRA *",
                                               "RECEPCION MERC *", "FAC COMPRAS *")
  FECHA, COD_SUCURSAL, COD_USUARIO, COD_SECTOR, COD_PROVEEDOR, ESTADO_COMPROBANTE, TOTAL, ...

DET_COMPROBANTES_PROV_ASOC  ← trazabilidad entre etapas, a nivel ARTÍCULO/RENGLÓN
  COD_COMPROBANTE_PROV_ORIGEN  ──▶ COD_COMPROBANTE_PROV_DESTINO
  (ej: Nota de Pedido)              (ej: Orden de Compra)
  + COD_ARTICULO, CANTIDAD, CANTIDAD_RECHAZADA
```

- "Requisición" = comprobante de tipo **Nota de Pedido** (confirmado con el usuario).
- El vínculo entre etapas es **a nivel renglón/artículo**, no de comprobante completo: una OC
  puede traer artículos de más de una Nota de Pedido, y viceversa.
- Filtrando `TIPOS_COMPROBANTES` por módulo `MOD_COMPRA` y por descripción, se detectó que **solo
  las sucursales CC y CDE emiten un comprobante de Orden de Compra propio**; el resto de las
  sucursales (COMPLEJO, SLORENZO, COMERCIAL, PARQUE, C.SERVICIOS, KYG) van directo de Nota de
  Pedido a Recepción de Mercadería, sin OC intermedia.
- No existe hoy un campo de "fecha de compromiso de entrega" en `COMPROBANTES_PROVEEDORES` ni en
  `DET_COMPROBANTES_PROVEEDORES` (el candidato más cercano, `FECHA_VENCIMIENTO` a nivel renglón,
  no fue confirmado como equivalente).

## Reglas de negocio definidas con el usuario

1. **Alcance**: el reporte cubre todas las sucursales, con la cadena completa Requisición → Orden
   de Compra → Entrada → Factura (no solo el indicador N pedido literalmente en el ticket).
2. **Un indicador por comprobante** (no por renglón/artículo). Cuando un comprobante tiene más de
   un origen (varias Notas de Pedido, por ejemplo), se toma la **fecha de origen más antigua**
   para calcular los días transcurridos.
3. **Sucursal (columna E)**: se hereda de la Nota de Pedido. Si el circuito arranca directamente
   en una Orden de Compra (sin Nota de Pedido origen), se usa la sucursal configurada para ese
   tipo de comprobante.
4. **Sucursales sin Orden de Compra** (todas menos CC/CDE): las columnas G–K, M y N (Num de
   Orden, Fecha de Orden, Usuario Compras, Proveedor, Importe OC, Estatus de Orden de Compra,
   Dias Transc OC) **se pisan con los datos de la propia Nota de Pedido** — en ese caso, Dias
   Transc OC = 0.
5. **Requisitador (columna C)** = `COD_USUARIO` de la Nota de Pedido (no el empleado).
6. **Depto. (columna D)** = `COD_SECTOR` de cabecera del comprobante (no el sector de apropiación
   del renglón).
7. **Fecha Compromiso Entrega (columna L)**: no existe ese dato en el modelo actual. Queda **fuera
   de alcance** de este reporte, pendiente de otro spec.

## Abierto / no verificado

- Para las columnas de Entrada (O–T) y Factura (U–W), no se confirmó explícitamente si la regla
  de "fecha de origen más antigua ante múltiples orígenes" (punto 2) aplica igual quel el cálculo
  de Dias Transc OC, o si necesita una variante propia.
- No se relevaron los nombres concretos de reporte/browser a crear en JK3 (`crear_reporte` vs.
  browser), ni parámetros de entrada (rango de fechas, sucursal, proveedor) — pendiente para la
  propuesta de OpenSpec.

## Próximos pasos

- Crear change de OpenSpec (`ticket-72211-<slug>`) con proposal/design/specs/tasks, formalizando
  las reglas de negocio ya definidas arriba.
- Confirmar la regla de "fecha más antigua" para las columnas de Entrada y Factura antes de
  cerrar el design.
- Evaluar cargar una tarea de desarrollo (`crear-tarea-dev`) una vez definido el alcance.
