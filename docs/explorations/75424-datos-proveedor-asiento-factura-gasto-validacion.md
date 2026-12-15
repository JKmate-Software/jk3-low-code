# Validación de ticket #75424 — DATOS DEL PROVEEDOR AL GRABAR UNA FACTURA DE GASTO

**Veredicto:** Se resuelve sin desarrollo (actualizar Flores a la versión vigente de dos formularios)

Reanálisis desde cero del 2026-11-18. Reemplaza la versión anterior de este archivo, que proponía completar
la Descripción del asiento con el proveedor y quedó descartada.

Cliente del ticket: PARQUE DEL DESCANSO S.A. (contacto: Rosita). La captura es de `efsa.ddns.net` (marcador
"FLORES NUEVO") y el comprobante de la captura existe en **`flores-test`**, base analizada. Historial del ticket
leído hoy temprano; al reanalizar, el MCP de tickets pedía reautenticación (no se verificó si hay mensajes nuevos).

## Pedido literal
> "al grabar una factura de gasto en cualquier proveedor, no salen los datos del proveedor: por ejemplo: la
> gaceta sa. lo que en los listado de trabajo no salga datos del proveedor"

Respuestas de Rosita por chat (2026-11-18): "Necesitamos que salga el nombre del proveedor porque los datos de la
factura sí salen"; el listado que consultan es `abm/generadorAsientosCompras`.

Adjunto: ventana "Asientos Modulos" abierta desde `abm/facturaproveedor?MODULO=MOD_COMPRA`, comprobante
`A-0009-00017730` (proveedor CJ ELECTRICIDAD S.H.), sin ningún dato del proveedor en pantalla.

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | Que "salgan los datos del proveedor" al grabar una factura de gasto y en los listados de trabajo. |
| Solución implícita | Ninguna: reporta un problema. |
| Objetivo / necesidad | Identificar a qué proveedor corresponde cada asiento de compra al revisarlo: en el Generador de Asientos de Compras y al abrir el asiento. |
| Contexto y motivo | Todas las facturas de gasto, todos los proveedores. Recurrente. |
| Reglas citadas | Ninguna. |
| Apertura | No. |

## Señales de alerta
- **Reporta un error, pero puede ser otra interpretación**: no es un error de grabación. El proveedor sí queda
  registrado (comprobante y detalle del asiento contable); lo que falta es mostrarlo en las pantallas que usa.
- **Pide un dato que ya existe**: el mismo reclamo ya se resolvió para otro cliente (ver abajo).

## Verificación en el sistema

**El problema ya se resolvió en DESARROLLO** con el ticket **#74703** (Campos de Paz, "Asientos de compras sin
nombre del Proveedor"), mediante dos changes archivados:

| Change | Tarea | Qué agrega |
|---|---|---|
| `2026-10-07-amo-generador-asientos-compras-proveedor-imprimir` | #6249 | Columnas "NIT" y "Proveedor" en la grilla del Generador de Asientos de Compras (`PROC_TRAER_ASIENTOS_COMPRAS` devuelve `CUIT` y `RAZON_SOCIAL`), ver comprobante, imprimir asiento y reorden de la grilla. |
| `2026-10-09-rg-asientos-modulos-mostrar-tercero` | #6251 | "Proveedor / CUIT" (o "Cliente / Nro. Documento") de solo lectura al abrir un asiento en Asientos Modulos (`PROC_GET_TERCERO_X_ASIENTO_MOD`). |

**Flores tiene las versiones anteriores** (`flores-test`):
- Grilla `GRILLA_LISTADO_COMPROBANTES` del Generador (1002011603): sin columnas Proveedor ni NIT, y
  `PROC_TRAER_ASIENTOS_COMPRAS` no devuelve `RAZON_SOCIAL`/`CUIT`. Coincide con lo que dice Rosita: "los datos
  de la factura sí salen" (número, tipo, fechas, total), el proveedor no.
- Asientos Modulos (1111111530): no existen los controles `terceroAsiento`/`documentoTercero` ni el SP
  `PROC_GET_TERCERO_X_ASIENTO_MOD`. Coincide con la captura.

**El proveedor sí se registra**: el detalle de los asientos contables de compra tiene `DET_ASIENTOS.COD_PROVEEDOR`
cargado en todas las líneas (sep-2025 a oct-2026: 1 línea sin proveedor sobre ~7.100).

**Descartado**: completar la Descripción del asiento con el proveedor. La descripción es texto libre (hoy la
escriben a mano en ~40 % de los casos) y el change #74703 ya decidió resolverlo en las pantallas, no en la
generación del asiento.

Sin verificar:
- Si al abrir "Asientos Modulos" **desde la carga de la factura** (`abm/facturaproveedor`, pantalla web fija
  sin eventos Low-Code) el asiento llega con clave. Si se abre como alta nueva, el change #6251 no muestra el
  proveedor ahí (solo al abrir un asiento ya grabado). A probar después de actualizar.
- Si en Flores hay otros "listados de trabajo" (diario, mayor) donde también lo esperan.

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo / a quién afecta |
|---|---|---|---|
| 1 | Lo pedido como se interpretó antes: completar la Descripción del asiento con el proveedor | Proveedor en el texto del asiento | Desarrollo nuevo que duplica lo ya resuelto; pisa una descripción de texto libre; afecta a todos los clientes. **Descartada.** |
| 2 | **Recomendada — sin desarrollo**: actualizar Flores con las versiones vigentes del Generador de Asientos de Compras y de Asientos Modulos (formularios, SPs y webservices de los changes de #74703) | Columna Proveedor (y NIT) en el listado que usan y el proveedor al abrir el asiento | Es una publicación: incluye el reorden de la grilla y los botones nuevos (ver comprobante, imprimir asiento), cambios visibles para los usuarios de Flores. |
| 3 | Si después de actualizar el popup desde la carga de la factura sigue sin mostrar el proveedor | Proveedor en el popup de la carga | Desarrollo acotado en otro ticket/change, solo si se confirma el caso. |

## Mensaje al cliente

> Hola Rosita, ¿cómo estás?
>
> Revisamos el caso: el proveedor queda bien registrado en cada factura y en su asiento, pero la versión de las
> pantallas que tienen hoy no lo muestra. Ya existe una versión actualizada del "Generador de asientos de
> compras" que agrega las columnas **Proveedor** y **CUIT/NIT** en el listado, y de la pantalla "Asientos
> Módulos", que muestra el proveedor al abrir un asiento.
>
> Vamos a coordinar la actualización de esas dos pantallas en su sistema. Además de las columnas nuevas, el
> listado trae dos botones (ver el comprobante e imprimir el asiento) y las columnas de estado pasan al principio.
>
> Cuando esté actualizado les avisamos para que lo prueben. Saludos.

## Cierre (2026-11-24)
- Rosita confirmó que el ticket quedó resuelto.
- Publicación en Flores: formularios 1002011603 y 1111111530, webservice `PROC_GET_TERCERO_X_ASIENTO_MOD` y
  script `db-scripts/generadorAsientosCompras/otras-bases/flores-75424-publicacion.sql` (rollback en
  `flores-75424-rollback.sql`). Instructivo de prueba: `docs/tickets/75424-instructivo-prueba-flores.md`.
- El change y el script del análisis anterior se borraron (2026-11-18, a pedido del desarrollador).
