# busqueda-cuit-proveedor Specification

## Purpose

Permite filtrar comprobantes de proveedores por CUIT como alternativa excluyente al filtro
existente por razón social, resolviendo automáticamente 0/1/N proveedores encontrados sin abrir
ningún modal cuando hay una sola coincidencia.

## Requirements

### Requirement: Filtro excluyente por CUIT en el tab Comprobante
El formulario `ver_comprobantes_proveedores` SHALL ofrecer, en el tab "Comprobante", un checkbox
`CHECK_CUIT` y un control `CUIT` (con lupa), como alternativa al checkbox `CHECK_PROVEEDOR` y al
control `PROVEEDOR` existentes. `CHECK_CUIT` y `CHECK_PROVEEDOR` SHALL ser mutuamente excluyentes:
tildar uno SHALL destildar y deshabilitar el otro (y su campo asociado). El checkbox `CHECK_CUIT`
SHALL mostrar el título "Identificación" y el control `CUIT` SHALL mostrar el título "Buscar por
identificación".

#### Scenario: Tildar CHECK_CUIT deshabilita el filtro por razón social
- **WHEN** el usuario tilda `CHECK_CUIT` estando `CHECK_PROVEEDOR` tildado
- **THEN** `CHECK_PROVEEDOR` se destilda y se deshabilita, junto con el control `PROVEEDOR`, y el
  control `CUIT` queda habilitado

#### Scenario: Tildar CHECK_PROVEEDOR deshabilita el filtro por CUIT
- **WHEN** el usuario tilda `CHECK_PROVEEDOR` estando `CHECK_CUIT` tildado
- **THEN** `CHECK_CUIT` se destilda y se deshabilita, junto con el control `CUIT`, y el control
  `PROVEEDOR` queda habilitado

### Requirement: Resolución automática de proveedor por CUIT
Al perder el foco (o presionar Enter) en el control `CUIT` con un valor no vacío, el sistema SHALL
ejecutar un webservice (`DATASET_PROCEDURE` sobre `PROC_GET_PROVEEDORES_X_CUIT`) que busca
proveedores por CUIT (`CONTAINING`, `SOLO_HABILITADOS = 0` — incluye proveedores inactivos) y SHALL
resolver según la cantidad de resultados, sin requerir ninguna acción adicional del usuario cuando
hay exactamente una coincidencia.

#### Scenario: Un solo proveedor encontrado
- **WHEN** el usuario sale del control `CUIT` con un CUIT que coincide con exactamente un proveedor
- **THEN** el sistema completa el control `PROVEEDOR` con la `RAZON_SOCIAL` de ese proveedor y
  guarda su `COD_PROVEEDOR` en la variable JS global usada por el filtro final, sin abrir ningún
  modal

#### Scenario: Ningún proveedor encontrado
- **WHEN** el usuario sale del control `CUIT` con un CUIT que no coincide con ningún proveedor
- **THEN** el sistema muestra una alerta (`BSAlert`) indicando que no se encontró ningún proveedor
  con ese CUIT, y no completa el control `PROVEEDOR` ni la variable `COD_PROVEEDOR`

#### Scenario: Más de un proveedor encontrado
- **WHEN** el usuario sale del control `CUIT` con un CUIT que coincide con más de un proveedor
- **THEN** el sistema abre el browser `getProveedoresXCuit` prefiltrado por ese CUIT, para que el
  usuario elija manualmente entre las coincidencias, y al elegir una fila completa el control
  `PROVEEDOR` con su `RAZON_SOCIAL`, el control `CUIT` con su `CUIT` y la variable `COD_PROVEEDOR`
  con su `COD_PROVEEDOR`

#### Scenario: Proveedor inactivo encontrado por CUIT
- **WHEN** el usuario sale del control `CUIT` con un CUIT que coincide con un proveedor inactivo
- **THEN** el sistema lo resuelve igual que a uno activo (autocompleta `PROVEEDOR` y
  `COD_PROVEEDOR`), sin excluirlo por su estado

### Requirement: Búsqueda manual por CUIT vía lupa
El control `CUIT` SHALL exponer el mismo mecanismo de búsqueda manual (botón de lupa /
`CLICKBUSCAR`) que el control `PROVEEDOR`, abriendo el browser `getProveedoresXCuit` (también con
`SOLO_HABILITADOS = 0`, incluyendo proveedores inactivos) para elegir un proveedor de una lista
filtrada por CUIT parcial.

#### Scenario: Click en la lupa del control CUIT
- **WHEN** el usuario hace click en el botón de búsqueda del control `CUIT`
- **THEN** el sistema abre el browser `getProveedoresXCuit`, y al elegir una fila completa el
  control `PROVEEDOR` con su `RAZON_SOCIAL`, el control `CUIT` con su `CUIT` y la variable
  `COD_PROVEEDOR` con su `COD_PROVEEDOR`, igual que la resolución automática

### Requirement: Sincronización del control CUIT al resolver proveedor por razón social
El control `CUIT` SHALL quedar sincronizado con el proveedor resuelto también cuando la resolución
ocurre por el filtro existente de razón social (control `PROVEEDOR`, evento
`PROVEEDOR_CLICKBUSCAR`, browser `BrowserProveedores`), no solo cuando se resuelve por el filtro de
CUIT.

#### Scenario: Selección de proveedor por razón social vía lupa
- **WHEN** el usuario hace click en el botón de búsqueda del control `PROVEEDOR` y elige una fila
  del browser `BrowserProveedores`
- **THEN** el sistema completa el control `PROVEEDOR` con su `RAZON_SOCIAL`, el control `CUIT` con
  su `CUIT` y la variable `COD_PROVEEDOR` con su `COD_PROVEEDOR`, igual que al resolver un proveedor
  por el filtro de CUIT

### Requirement: Limpieza del filtro por CUIT
El control `CUIT` SHALL exponer el mismo mecanismo de limpieza (botón de escoba / `CLICKLIMPIAR`)
que el control `PROVEEDOR`.

#### Scenario: Click en el botón de limpiar del control CUIT
- **WHEN** el usuario hace click en el botón de limpiar del control `CUIT`
- **THEN** el sistema limpia el valor de `CUIT`, el valor de `PROVEEDOR` y la variable
  `COD_PROVEEDOR`

### Requirement: El filtro final de comprobantes no cambia
El filtro final de comprobantes por proveedor SHALL seguir recibiendo el mismo parámetro
`COD_PROVEEDOR_ENTRA` (vía `getComprobanteProveedorXFiltrado` → `PROC_GET_COMP_PROVEEDORES_FIL`)
sin importar si ese código se resolvió a través del filtro por razón social o del nuevo filtro por
CUIT.

#### Scenario: Filtrar comprobantes tras resolver el proveedor por CUIT
- **WHEN** el usuario resuelve un proveedor mediante `CHECK_CUIT`/`CUIT` y ejecuta la búsqueda de
  comprobantes
- **THEN** `getComprobanteProveedorXFiltrado` recibe el mismo `COD_PROVEEDOR_ENTRA` que recibiría
  si el proveedor se hubiese resuelto mediante `CHECK_PROVEEDOR`/`PROVEEDOR`
