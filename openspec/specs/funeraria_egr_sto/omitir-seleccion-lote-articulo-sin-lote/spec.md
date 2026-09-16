# funeraria_egr_sto / omitir-seleccion-lote-articulo-sin-lote Specification

## Purpose

Evita el paso extra de seleccionar un lote de existencias cuando el artículo elegido en la grilla de
detalle del comprobante de Egreso de Stock (Funeraria) no maneja control de lote.

## Requirements

### Requirement: Omitir selección de lote según USA_LOTE del artículo
Al seleccionar un depósito en la columna `ddlDep` de la grilla `GRIDDETALLE` del formulario
`100384970-funeraria_egr_sto`, el sistema SHALL abrir el browser `BuscarLoteArticxDeposito` únicamente
cuando el artículo de la fila (`COD_ARTICULO`) tiene `ARTICULOS.USA_LOTE = true`. Cuando `USA_LOTE` es
`false` o `NULL`, el sistema SHALL continuar el flujo normal de la fila sin abrir dicho browser.

#### Scenario: Artículo con USA_LOTE = true abre el browser de lotes
- **WHEN** el usuario selecciona un depósito en `ddlDep_<ORDEN>` para una fila cuyo artículo tiene
  `ARTICULOS.USA_LOTE = true`
- **THEN** la función `cambioDeposito` invoca `BrowsersJKMT.Iniciar('BuscarLoteArticxDeposito', ...)` y
  exige la selección de un lote antes de continuar, igual que el comportamiento actual

#### Scenario: Artículo con USA_LOTE = false no abre el browser de lotes
- **WHEN** el usuario selecciona un depósito en `ddlDep_<ORDEN>` para una fila cuyo artículo tiene
  `ARTICULOS.USA_LOTE = false` (o el campo es `NULL`)
- **THEN** la función `cambioDeposito` NO invoca `BrowsersJKMT.Iniciar('BuscarLoteArticxDeposito', ...)`
  y la fila de la grilla continúa su flujo normal sin exigir lote

#### Scenario: El control de stock negativo no se ve afectado por USA_LOTE
- **WHEN** se ejecuta la validación de stock del comprobante (`PROC_CONTROL_STOCK`) para una fila con
  `ARTICULOS.USA_LOTE = false`
- **THEN** el resultado de esa validación depende únicamente de la configuración de stock negativo del
  comprobante, sin ninguna influencia del valor de `USA_LOTE`

### Requirement: Disponibilidad de USA_LOTE en los datos de la grilla
El webservice `Get_Art_Ser_Sep_EGS` (procedure `PROC_GET_ART_SERV_SEP_EG_ST`) SHALL incluir `USA_LOTE`
como columna de salida adicional, obtenida de `ARTICULOS.USA_LOTE` para el `COD_ARTICULO` de cada fila,
de forma análoga a como ya expone `LOTE_AUT` (`ARTICULOS.GENERA_LOTE_AUTOMATICO`).

#### Scenario: La respuesta del webservice incluye USA_LOTE por fila
- **WHEN** el formulario `100384970-funeraria_egr_sto` invoca `WebserviceJKMT.Ejecutar("Get_Art_Ser_Sep_EGS", ...)`
  para poblar `dataGrilla`
- **THEN** cada fila de la respuesta incluye el campo `USA_LOTE` con el valor de `ARTICULOS.USA_LOTE`
  correspondiente al `COD_ARTICULO` de esa fila
