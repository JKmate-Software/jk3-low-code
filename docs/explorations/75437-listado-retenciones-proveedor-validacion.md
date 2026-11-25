# Validación de ticket #75437 — Listado de retenciones

**Veredicto:** Pedido bien planteado (mostrar el nombre del proveedor en el reporte del Listado de Retenciones)

Cliente del ticket: PARQUE DEL DESCANSO S.A. (contacto: Rosita), pero el adjunto es de **Empresa Flores S.A.**:
base analizada **`flores-test`** (mismo patrón que el #75424). Historial completo leído el 2026-11-24: solo el
mensaje inicial, el análisis automático y la asignación; no hay respuestas del cliente.

## Pedido literal
> "el listado de retenciones emitidas, no salen los datos de los proveedores. Tal vez esta todo relacionandon
> con el otro tiket donde no salen los datos de los prroveedores en la orden con cuando se graba una factura"

Adjunto: PDF "LISTADO DE RETENCIONES - COMPROBANTE COMPRAS/PAGOS" del 17/11/2026, Impuesto Gananciales,
período 01/11/2026 - 30/11/2026. En la columna "Proveedor" figura solo un número (31, 38, 70, 182), sin nombre.

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | "No salen los datos de los proveedores" en el listado de retenciones emitidas. |
| Solución implícita | Ninguna: reporta un problema. Sospecha que es el mismo del otro ticket. |
| Objetivo / necesidad | Identificar a qué proveedor corresponde cada retención al leer el listado impreso (hoy solo ven el código interno y el CUIT). |
| Contexto y motivo | Todas las retenciones, cualquier impuesto. Recurrente (listado de control mensual). |
| Reglas citadas | Ninguna. |
| Apertura | No. |

## Señales de alerta
- **Reporta un error, pero puede ser otra interpretación**: no es una falla de datos. El reporte fue diseñado
  así: la columna "Proveedor" imprime el código. El nombre llega al reporte pero no se usa.
- **Supone que es el mismo problema que otro ticket** (#75424, proveedor en los asientos de compra): no lo es.
  Allí faltaba una versión de dos pantallas; acá el reporte es igual en DESARROLLO y nunca mostró el nombre.
  Actualizar Flores no lo resuelve.
- **El cambio alcanza a todos los clientes** que usan este reporte estándar. Agregar el nombre es aditivo y no
  rompe a nadie, pero hay que respetar el ancho de página.

## Verificación en el sistema

Formulario `abm/config_listado_retenciones` (proceso 111741409, "Configuración para Listado de Retenciones"),
botón Imprimir → reporte Stimulsoft `reporteConfigListadoRetenciones` (1117490) con los webservices
`wsListRetenciones` (`PROC_LIST_RETENCIONES`) y `datosReporteConfigListadoRetenciones`.

- `PROC_LIST_RETENCIONES('2026-11-01','2026-11-30', 2, 3, 0)` en `flores-test` devuelve `RAZON_SOCIAL`
  cargada en todas las filas (DIM TOLEDO S.R.L., GALENO ARGENTINA S.A., JUAREZ ALBERTO ANTONIO,
  PETRONORTE S.A., ...). Los cuatro casos del PDF coinciden en código, CUIT, comprobantes e importes.
- La plantilla del reporte declara `RAZON_SOCIAL` en el diccionario de `wsListRetenciones`, pero ningún
  componente la imprime: la celda de detalle `Text18` (ancho 1,8 cm) muestra
  `{wsListRetenciones.CODIGO_PROVEEDOR}`, y el grupo "Total Proveedor" agrupa por esa misma columna.
- DESARROLLO tiene la **misma** plantilla (mismo largo, 54.611 caracteres, `COD_MODIFICACION` 1, sin
  `RAZON_SOCIAL` impresa): no hay versión corregida para llevar a Flores.
- Observación adicional del PDF: los importes de millones salen cortados en "Total P." y "Base" (p. ej.
  "2.953.076,21" se ve como "?.953.076,21") y el título está recortado. Conviene corregirlo en el mismo cambio.
- No verificado: la pestaña "Datos Exportar" (grilla `GRILLA_DATOS_EXPORTAR`) y el archivo de exportación. El
  archivo sigue el formato del organismo (columna `LINEA`) y no debe cambiar.

## Alternativas

| Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|
| Lo pedido tal cual / **recomendada**: agregar la razón social del proveedor en el reporte (p. ej. "31 - DIM TOLEDO S.R.L." en la columna ensanchada, o el nombre en el pie "Total Proveedor"), y corregir el ancho de los importes y del título | Identificar al proveedor en el listado impreso | Bajo: cambio de plantilla, sin tocar SP ni datos. Hay que reacomodar columnas para no cortar el nombre | Todos los clientes que usan el reporte (cambio aditivo) |
| Sin desarrollo: buscar el proveedor por código o CUIT en otra pantalla | Nada de fondo | Trabajo manual por cada fila | Solo al cliente |
| Actualizar Flores como en el #75424 | No resuelve: DESARROLLO tiene el mismo reporte | Falsa expectativa | — |

## Mensaje al cliente
No aplica (pedido bien planteado). Si se quiere avisar en el ticket, borrador opcional:

> Hola Rosita, revisamos el listado de retenciones: el reporte hoy muestra en la columna "Proveedor" solo el
> código interno, aunque el sistema sí tiene el nombre. No está relacionado con el otro ticket de las facturas.
> Vamos a agregar el nombre del proveedor al listado y, de paso, corregir los importes grandes que salen
> cortados. Les avisamos cuando esté disponible.

## Pendiente
- Desarrollador: decidir el diseño (nombre en la misma columna o en el pie de grupo) y si se publica el
  mensaje opcional.
- Desarrollador: confirmar con soporte si el ticket es de Flores (el cliente figura como Parque del Descanso).
