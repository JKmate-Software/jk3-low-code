**Ticket JKmate:** #74219 -- Ver Comprobantes Proveedores: búsqueda directa por CUIT (empresa Plenitud)

## Why

Hoy el filtro "Proveedor" del formulario `ver_comprobantes_proveedores` (Módulo Compras, empresa
Plenitud) solo permite buscar por razón social: el usuario debe abrir un modal, tipear parte del
nombre y elegir de una lista. No existe ninguna forma de filtrar directamente por CUIT, aunque el
procedure y el browser que resuelven esa búsqueda ya existen en el sistema. El cliente pidió poder
ubicar comprobantes por identificación fiscal sin pasar por la búsqueda por nombre.

## What Changes

- Nueva fila de filtro en el tab "Comprobante": checkbox `CHECK_CUIT` (título "Identificación") +
  control `CUIT` (título "Buscar por identificación", `COD_TIPO_CONTROL` 34, con lupa), con el mismo
  patrón que los filtros existentes (`CHECK_PROVEEDOR` + `PROVEEDOR`).
- `CHECK_CUIT` y `CHECK_PROVEEDOR` son mutuamente excluyentes: tildar uno destilda y deshabilita el
  otro (ambos alimentan el mismo parámetro final `COD_PROVEEDOR_ENTRA`). Se ajusta el evento
  existente `CHECK_PROVEEDOR_CHANGE` y se crea el evento simétrico `CHECK_CUIT_CHANGE`.
- Nuevo webservice (`DATASET_PROCEDURE`, sin DDL) que envuelve el procedure ya existente
  `PROC_GET_PROVEEDORES_X_CUIT(CUIT_ENTRA, SOLO_HABILITADOS)`.
- Nuevo evento de resolución automática en el control `CUIT` (blur/Enter) que ejecuta ese
  webservice: 1 resultado autocompleta `PROVEEDOR` y la variable `COD_PROVEEDOR`; 0 resultados
  muestra una alerta; más de 1 resultado abre el browser `getProveedoresXCuit` (ya existente)
  prefiltrado por ese CUIT.
- Nuevo evento `CLICKBUSCAR` en el control `CUIT` que abre el mismo browser `getProveedoresXCuit`
  para búsqueda manual.
- La búsqueda por CUIT (automática al perder foco/Enter y manual por lupa) incluye proveedores
  inactivos: el parámetro `SOLO_HABILITADOS` se envía en `0` en vez de `1`, tanto en el default del
  webservice como en las llamadas JS que lo invocan directamente o vía el browser
  `getProveedoresXCuit`.
- Nuevo evento `CLICKLIMPIAR` en el control `CUIT`, análogo a `PROVEEDOR_CLICKLIMPIAR`, que limpia
  `CUIT`, `PROVEEDOR` y `COD_PROVEEDOR`.
- Corrección de layout: `CHECK_CUIT`/`CUIT` deben quedar en su propia fila debajo de
  `CHECK_PROVEEDOR`/`PROVEEDOR`, no compartiendo fila con ellos (el compilador recompactó el
  `ORDEN` de los controles existentes al agregar los nuevos, y `CHECK_CUIT` terminó sumando en la
  misma fila que `CHECK_PROVEEDOR`+`PROVEEDOR` — 2+8+2=12 columnas).
- Se linkean como dependencias del formulario (con confirmación explícita antes de linkear): el
  webservice nuevo y el browser `getProveedoresXCuit`.

## Capabilities

### New Capabilities
- `ver_comprobantes_proveedores/busqueda-cuit-proveedor`: filtro alternativo de comprobantes por
  CUIT del proveedor, excluyente con el filtro existente por razón social, resolviendo 0/1/N
  coincidencias sin romper el filtro final por `COD_PROVEEDOR_ENTRA`.

### Modified Capabilities
(ninguna — no existe spec previo de este formulario; el comportamiento del filtro por razón social
no cambia, solo se ajusta el checkbox `CHECK_PROVEEDOR_CHANGE` para hacerlo excluyente con el nuevo)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011707-ver_comprobantes_proveedores/` —
  contenedor `CONTROL_FORM_100203770` (tab Comprobante); evento existente
  `eventos/1002011707-100203783-CHECK_PROVEEDOR_CHANGE.js` (se ajusta).
- **Tools MCP para el cambio estructural**: `crear_control` (checkbox `CHECK_CUIT` + input `CUIT` +
  DIV espaciador para forzar fila propia), `crear_evento_control` (`CHECK_CUIT_CHANGE`,
  `CUIT_CLICKBUSCAR`, `CUIT_CLICKLIMPIAR`, evento de blur/Enter en `CUIT`),
  `modificar_control`/edición directa del `.js` existente para `CHECK_PROVEEDOR_CHANGE`,
  `crear_webservice_desde_procedure` (envoltorio de `PROC_GET_PROVEEDORES_X_CUIT`),
  `modificar_parametro_webservice` (default de `SOLO_HABILITADOS` de `1` a `0`),
  `linkear_webservice_formulario`, `linkear_browser_formulario`, y `compilar_y_previsualizar` al
  final de la tanda de cambios estructurales.
- **Cambios de BD**: sin cambios de esquema — `PROC_GET_PROVEEDORES_X_CUIT` y el browser
  `getProveedoresXCuit` (`COD_FORMULARIO_BROWSER` 100201010) ya existen completos y no se modifican.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**: el webservice nuevo
  (envoltorio de `PROC_GET_PROVEEDORES_X_CUIT`) y el browser `getProveedoresXCuit` — ambos requieren
  confirmación explícita antes de linkear, según protocolo del repo.
