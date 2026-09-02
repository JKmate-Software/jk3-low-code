**Tarea JKmate:** #5849 -- Búsqueda directa por CUIT en ver_comprobantes_proveedores (Compras, Plenitud)
**Ticket JKmate:** #74219 -- Ver Comprobantes Proveedores: búsqueda directa por CUIT (empresa Plenitud)

## Why

La búsqueda alternativa por CUIT del formulario `ver_comprobantes_proveedores` (capability
`ver_comprobantes_proveedores/busqueda-cuit-proveedor`, ya implementada y archivada) resuelve el
proveedor por el browser `getProveedoresXCuit` en dos casos: click en la lupa del control `CUIT`, o
resolución automática al perder foco cuando el CUIT tipeado matchea más de un proveedor. En ambos
casos, al elegir una fila del browser, el callback completa el control `PROVEEDOR` con la
`RAZON_SOCIAL` pero nunca escribe el `CUIT` del proveedor elegido en el control `CUIT`. El cliente
mostró una captura donde, tras resolver un proveedor por esta vía, se ve "CREART SAS" en el campo
Proveedor pero el campo "Buscar por identificación" queda vacío -- quiere ver ahí la identificación
del proveedor que efectivamente quedó seleccionado.

## What Changes

- El callback de selección de fila del browser `getProveedoresXCuit`, invocado tanto desde
  `CUIT_CLICKBUSCAR` (lupa) como desde el evento `CUIT_BLUR` cuando la resolución automática abre el
  browser por encontrar más de un proveedor, ahora también completa `$("#CUIT").val(CUIT)` con el
  CUIT del proveedor elegido (además de `PROVEEDOR` y la variable `COD_PROVEEDOR`, que no cambian).
- No se modifica el caso de "1 resultado" de la resolución automática en `CUIT_BLUR` (el usuario ya
  tiene el CUIT tipeado en el campo en ese caso, así que ya queda visible sin cambios).
- Simétricamente, el callback de selección de fila del browser `BrowserProveedores` (invocado desde
  `PROVEEDOR_CLICKBUSCAR`, único punto de entrada del filtro por razón social -- no tiene resolución
  automática por blur/Enter como `CUIT`) ahora también completa `$("#CUIT").val(CUIT)` con el CUIT
  del proveedor elegido, además de `PROVEEDOR` y `COD_PROVEEDOR` que no cambian. `BrowserProveedores`
  ya expone `CUIT` como columna de salida (confirmado en `FORMULARIOS_BROWSERS_SALIDAS`, título
  "Clave Fiscal", `ORDEN` 4) -- no hace falta agregar ninguna columna nueva al browser.
- No se crea ningún control, webservice ni objeto de base nuevo: el webservice
  `PROC_GET_PROVEEDORES_X_CUIT` y los browsers `getProveedoresXCuit`/`BrowserProveedores` ya exponen
  la columna `CUIT` necesaria.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `ver_comprobantes_proveedores/busqueda-cuit-proveedor`: los requirements "Búsqueda manual por CUIT
  vía lupa" y "Resolución automática de proveedor por CUIT" (escenario "Más de un proveedor
  encontrado") pasan a exigir que, al elegir una fila del browser `getProveedoresXCuit`, también se
  complete el control `CUIT` con el CUIT del proveedor elegido. Se agrega además un nuevo requirement
  ("Sincronización del control CUIT al resolver proveedor por razón social") que exige el mismo
  comportamiento para el flujo existente por razón social (`PROVEEDOR`/`PROVEEDOR_CLICKBUSCAR` vía
  `BrowserProveedores`).

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011707-ver_comprobantes_proveedores/` —
  eventos existentes `eventos/1002011707-1117412207-CUIT_CLICKBUSCAR.js`,
  `eventos/1002011707-1117412207-CUIT_BLUR.js` y `eventos/1002011707-100203771-PROVEEDOR_CLICKBUSCAR.js`
  (o el nombre real que tengan una vez montado el formulario; confirmar contra `form.json`/VFS antes
  de editar) — se ajusta únicamente el callback de selección de fila del browser dentro de esos tres
  archivos, sin tocar el resto de su lógica.
- **Tools MCP para el cambio estructural**: ninguna — no hay controles, eventos ni webservices/
  browsers nuevos que crear, ni columnas de salida que agregar (`CUIT` ya está expuesta como columna
  de salida en ambos browsers: `getProveedoresXCuit` desde el change del ticket #74219, y
  `BrowserProveedores` ya la tenía de antes, título "Clave Fiscal"). El único cambio es edición
  directa del `.js` de tres eventos ya existentes (excepción prevista por `CLAUDE.md` para eventos ya
  creados). Se corre igual `compilar_y_previsualizar` al final para confirmar que el formulario sigue
  compilando (`exitoso: true`), aunque no se toque `form.json`/estructura.
- **Cambios de BD**: sin cambios de esquema — `PROC_GET_PROVEEDORES_X_CUIT` (columna `CUIT` ya
  expuesta, confirmado en `consultar_webservice_por_nombre`), `PROC_GET_PROVEEDORES` (columna `CUIT`
  ya expuesta, confirmado en `extract_ddl`) y los browsers `getProveedoresXCuit`/`BrowserProveedores`
  no se modifican.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna — el webservice y
  ambos browsers ya están linkeados al formulario desde antes de este change.
