# carga-inicial-combos Specification

## Purpose

Define cómo se completan los combos `perfil`, `tipo_comp` y `talonario` al abrir el formulario
`recepcion_mercaderia` (1002011643), cuándo se carga sola la grilla `ORDENES_COMPRAS` y cómo se
filtra el combo `talonario`.

## Requirements

### Requirement: La grilla se carga sola al completarse los tres combos en la apertura

Durante la apertura del formulario, cuando `perfil` queda seleccionado desde la sesión, el
webservice `getTipoComprXPerfilEmpresa` devuelve un único tipo de comprobante (autoseleccionado en
`tipo_comp`) y `getTalonarioXTipoCbte` devuelve un único talonario (autoseleccionado en
`talonario`), el formulario SHALL ejecutar la misma carga que `BTN_CARGAR_DATOS_CLICK`
(`CargarDatosGenerales()`) sin intervención del operador.

La carga automática MUST ejecutarse como máximo una vez por apertura del formulario, y MUST
ejecutarse solo si `perfil`, `tipo_comp` y `talonario` tienen valor al momento de dispararse.

#### Scenario: Los tres combos se autocompletan al abrir

- **WHEN** el operador abre `recepcion_mercaderia` con un perfil de facturación en sesión, y
  `getTipoComprXPerfilEmpresa` y `getTalonarioXTipoCbte` devuelven exactamente una fila cada uno
- **THEN** `talonario` queda seleccionado con ese único talonario
- **AND** la grilla `ORDENES_COMPRAS` se carga mediante `CargarDatosGenerales()` sin que el
  operador presione `BTN_CARGAR_DATOS`

#### Scenario: El tipo de comprobante tiene varias opciones

- **WHEN** al abrir el formulario `getTipoComprXPerfilEmpresa` devuelve cero o más de una fila
- **THEN** `tipo_comp` no se autoselecciona y la grilla `ORDENES_COMPRAS` no se carga sola
- **AND** si luego el operador elige un `tipo_comp` cuyo `getTalonarioXTipoCbte` devuelve un único
  talonario, el talonario se autoselecciona pero la grilla no se carga hasta presionar
  `BTN_CARGAR_DATOS`

#### Scenario: El talonario tiene varias opciones

- **WHEN** al abrir el formulario `tipo_comp` se autoselecciona pero `getTalonarioXTipoCbte`
  devuelve cero o más de una fila
- **THEN** `talonario` queda sin seleccionar y la grilla `ORDENES_COMPRAS` no se carga sola
- **AND** si luego el operador elige un talonario, la grilla no se carga hasta presionar
  `BTN_CARGAR_DATOS`

#### Scenario: El perfil no viene de sesión

- **WHEN** al abrir el formulario `sesion_CodPerfilFacSeleccionado` está vacío y `perfil` queda sin
  seleccionar
- **THEN** la grilla `ORDENES_COMPRAS` no se carga sola, aunque `tipo_comp` y `talonario` se
  autoseleccionen

### Requirement: Los cambios manuales de combos requieren BTN_CARGAR_DATOS

Después de la apertura del formulario, ningún cambio de `perfil`, `tipo_comp` o `talonario`, sea
manual o una autoselección derivada de un cambio manual, SHALL cargar la grilla `ORDENES_COMPRAS`
por sí solo. La carga MUST ocurrir solo al presionar `BTN_CARGAR_DATOS`, que sigue visible y
conserva su comportamiento actual.

#### Scenario: El operador cambia el tipo de comprobante después de la carga automática

- **WHEN** la grilla ya se cargó sola en la apertura y el operador elige otro `tipo_comp` cuyo
  `getTalonarioXTipoCbte` devuelve un único talonario
- **THEN** `talonario` se autoselecciona con ese talonario
- **AND** la grilla `ORDENES_COMPRAS` no se recarga hasta que el operador presiona
  `BTN_CARGAR_DATOS`

#### Scenario: Recarga manual con el botón

- **WHEN** el operador presiona `BTN_CARGAR_DATOS` en cualquier momento
- **THEN** se ejecuta `CargarDatosGenerales()` con los valores actuales de `perfil`, `tipo_comp` y
  `talonario`, igual que antes de este change

### Requirement: El combo talonario se filtra por el tipo de comprobante seleccionado

Los filtros de búsqueda del combo `talonario` SHALL enviar `COD_TIPO_COMPROBANTE` con el valor
actual del control `tipo_comp` y `COD_USUARIO_CAJA` con el usuario logueado, tanto los que fija
`FORM_ONLOAD` como los que fija `TIPO_COMP_ONSELECTITEM` antes de consultar
`getTalonarioXTipoCbte`.

#### Scenario: Búsqueda manual de talonario tras abrir el formulario

- **WHEN** al abrir el formulario `tipo_comp` quedó seleccionado y el operador despliega el combo
  `talonario` para buscar a mano
- **THEN** la consulta de `talonario` recibe `COD_TIPO_COMPROBANTE` igual al valor de `tipo_comp`
- **AND** solo lista talonarios de ese tipo de comprobante para el usuario de caja logueado
