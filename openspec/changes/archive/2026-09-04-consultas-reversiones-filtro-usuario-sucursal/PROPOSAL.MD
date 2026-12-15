**Tarea JKmate:** #5892 -- Consultas_reversiones: filtro real de usuario/sucursal, columna sucursal y botones de reportes

## Why

El formulario `consultas_reversiones` pide Usuario y Sucursal como obligatorios pero nunca los usa
para filtrar: el stored procedure `PROC_MOVIMIENTOS_REVERSION` recibe `COD_USUARIO` y `COD_SUCURSAL`
como parámetros de entrada, pero su `WHERE` interno solo filtra por `TIPO_COMPROBANTE` y `FECHA` —
es un bug de backend, no de frontend. Además la grilla no muestra la sucursal del movimiento, y no
hay forma de imprimir el comprobante de una reversión puntual ni de ver el movimiento original que
fue revertido sin salir del formulario.

## What Changes

- `PROC_MOVIMIENTOS_REVERSION` empieza a aplicar de verdad los filtros opcionales de usuario y
  sucursal: el de usuario matchea contra `COD_USUARIO` (usuario de caja) o `COD_USUARIO_CREO` (quien
  creó el movimiento), indistintamente.
- El SP resuelve y devuelve el nombre de sucursal del movimiento (vía join
  `MOVIMIENTOS_FONDOS` → `COMPROBANTES` → `SUCURSALES`) y el `COD_MOVIMIENTO_FONDO` del comprobante
  original revertido (hoy solo expone `NRO_COMPROBANTE_REVERTIDO`/`FECHA_COMPROBANTE_REVERTIDO`).
- El evento `CONTROL_FORM_1117412096_CLICK` (botón "Consultar") deja de exigir Usuario y Sucursal
  (las validaciones de fecha_desde/fecha_hasta se mantienen) y envía `null` al SP cuando esos campos
  quedan vacíos.
- La grilla `grillita` agrega una columna "Sucursal" y una columna oculta
  `COD_MOVIMIENTO_FONDO` marcada como clave primaria (hoy ninguna columna lo es, por lo que
  `FuncionesGrillas.seleccionado("grillita")` no funciona).
- Se agregan dos botones nuevos al pie del formulario: "Imprimir" (reporte Stimulsoft de la
  reversión seleccionada, vía `PROC_GET_FORMATO_COMPROBANTE` con el `COD_MOVIMIENTO_FONDO`
  seleccionado) y "Ver movimiento original" (mismo mecanismo, pero con el
  `COD_MOVIMIENTO_FONDO_ORIGINAL` de la fila seleccionada — imprime el reporte del comprobante
  original revertido, sin salir del formulario).

## Capabilities

### New Capabilities
- `consultas_reversiones/filtro-usuario-sucursal-opcional`: filtro real y opcional por usuario
  (OR entre `COD_USUARIO`/`COD_USUARIO_CREO`) y sucursal en `PROC_MOVIMIENTOS_REVERSION`, con la
  columna "Sucursal" visible en la grilla de resultados.
- `consultas_reversiones/imprimir-reversion-seleccionada`: botón que imprime el reporte Stimulsoft
  de la reversión seleccionada en la grilla.
- `consultas_reversiones/ver-movimiento-original`: botón que abre `ver_movimientos_fondos` con el
  movimiento original que fue revertido.

### Modified Capabilities
(ninguna — el formulario no tiene specs archivadas previas bajo `openspec/specs/consultas_reversiones/`)

## Impact

- **Formulario:** `JK3-ADA/Forms/abm/111741693-consultas_reversiones/` (VFS, montado como
  `abm/consultas_reversiones`).
  - Control existente a modificar: filtros Usuario y Sucursal (quitar `RESPONSIVE`/validación
    obligatoria), evento `eventos/CONTROL_FORM_1117412096_CLICK.js` (botón "Consultar").
  - Grilla `grillita`: tool MCP `crear_columna_grilla` para la columna "Sucursal" y la columna
    oculta `COD_MOVIMIENTO_FONDO` (clave primaria).
  - Dos controles de botón nuevos + sus eventos `crear_evento_control`. "Imprimir seleccion" toma
    el patrón de `100841265-ver_movimientos_fondos` (evento `IMPRIMIR_CLICK`, ya declarado como
    dependencia de referencia, no se linkea como dependencia funcional de este formulario);
    "Ver movimiento original" reutiliza el mismo patrón que "Imprimir seleccion" (no navega a
    `ver_movimientos_fondos` — ver `design.md`, Decisions).
- **Stored procedure:** `PROC_MOVIMIENTOS_REVERSION` (Firebird). Único consumidor confirmado con
  `JKMT_DONDE_SE_USA`: el webservice homónimo, invocado desde el control `btnConsultar` de este
  mismo formulario — sin impacto en otros formularios.
- **Cambios de BD:** modificación de `PROC_MOVIMIENTOS_REVERSION` (agregar filtros opcionales y dos
  outputs nuevos). Se redacta como script en
  `db-scripts/consultas_reversiones/pendientes/modificar_proc_movimientos_reversion.sql` y no se
  ejecuta hasta confirmación explícita del desarrollador.
- **Dependencias:** ninguna dependencia nueva de webservice/browser/reporte a declarar — el SP
  modificado ya está linkeado al formulario vía el webservice existente.
