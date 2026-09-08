## Why

El cliente pidió (ticket #72211) un reporte que muestre los días transcurridos entre la
requisición (Nota de Pedido) y la Orden de Compra. El adjunto que acompañó el pedido (plantilla de
columnas armada por el cliente) revela un alcance más amplio: la cadena completa Requisición →
Orden de Compra → Entrada (recepción de mercadería) → Factura, con **dos** indicadores de días
(no uno solo), y hoy no existe en JK3 ningún reporte que combine estas cuatro etapas del circuito
de compras en una sola fila por comprobante.

## What Changes

- Nuevo stored procedure de solo lectura en BD que arma una fila por Orden de Compra (o por Nota
  de Pedido, en sucursales que no emiten Orden de Compra propia) combinando, vía
  `DET_COMPROBANTES_PROV_ASOC`, sus comprobantes relacionados de Entrada y Factura. Requiere
  confirmación explícita del desarrollador humano antes de crearse en la base (regla de seguridad
  del proyecto para cambios de estructura).
- Nuevo webservice (`crear_webservice_desde_procedure`) sobre ese procedure, linkeado al
  formulario `111741696-reporte_proveedores`. **No** se implementa como Browser: los Browsers de
  JK3 son modales de búsqueda limitados a 100 filas (`FIRST 100` forzado por la tool
  `crear_browser`), inadecuados para un reporte que debe listar y exportar el total de filas de un
  rango de fechas.
- Grid en el formulario poblada mediante `WebserviceJKMT.Ejecutar()` + `FuncionesGrillas`.
- Cálculo de **Dias Transc OC** (días entre la Nota de Pedido y la Orden de Compra; 0 en
  sucursales que no emiten Orden de Compra propia, donde las columnas de OC se pisan con los datos
  de la propia Nota de Pedido) y **Dias Transc EC** (días entre el origen de la Entrada y la fecha
  de la Entrada).
- Cuando un comprobante tiene más de un origen (varias Notas de Pedido u Órdenes de Compra), se
  toma la fecha de origen más antigua para calcular ambos indicadores — misma regla ya validada
  por el usuario para Dias Transc OC, extendida por consistencia a Dias Transc EC.
- Filtros de entrada sobre el browser: rango de fechas (sobre la fecha del comprobante origen del
  circuito), sucursal y proveedor, todos opcionales salvo el rango de fechas.
- Grilla con las 22 columnas del adjunto del cliente, **excepto** "Fecha Compromiso Entrega"
  (columna L), que queda fuera de alcance por no existir ese dato en el modelo actual.
- Exportación a Excel de la grilla (capacidad ya estándar de `FuncionesGrillas` en este proyecto).

## Capabilities

### New Capabilities
- `reporte_proveedores/compras-dias-transcurridos`: reporte de compras que combina Requisición →
  Orden de Compra → Entrada → Factura en una fila por comprobante, con los indicadores Dias Transc
  OC y Dias Transc EC.

### Modified Capabilities
(ninguna — no existe hoy ningún reporte de compras con esta trazabilidad para modificar)

## Impact

- **Código/formulario afectado**: `DESARROLLO/Forms/111741696-reporte_proveedores/` (formulario
  vacío, sin controles/dependencias cargados aún) — se agrega el grid, los filtros de entrada y el
  botón de búsqueda/exportación.
- **Tools MCP para el cambio estructural**: creación del stored procedure en BD (con confirmación
  explícita previa al desarrollador humano), `crear_webservice_desde_procedure` (linkea el
  webservice al formulario), `crear_control` + `agregar_columna_grilla` (grid y filtros del
  formulario), `crear_evento_formulario`/`crear_evento_control` (búsqueda y exportación),
  `compilar_y_previsualizar` (verificación final).
- **Cambios de BD**: sí — un stored procedure nuevo, de solo lectura, que consulta tablas
  existentes (`COMPROBANTES_PROVEEDORES`, `DET_COMPROBANTES_PROV_ASOC`, `TIPOS_COMPROBANTES`); no
  se agregan ni modifican columnas o tablas.
- **Dependencias nuevas a declarar** en `dependencias/dependencias.json` del formulario: el nuevo
  webservice una vez creado.
