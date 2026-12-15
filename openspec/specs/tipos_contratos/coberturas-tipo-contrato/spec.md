# tipos_contratos/coberturas-tipo-contrato Specification

## Purpose

Permitir administrar desde el ABM `abm/tipos_contratos` las coberturas asociadas a cada tipo de contrato
(`TIPOS_CONTRATOS_COBERTURAS`) y ubicar el tipo de servicio de sepelio en la solapa de configuración.

## Requirements

### Requirement: Tipo de servicio de sepelio en la solapa Configuración
El combo "Tipo Servicios Sepelio" (`CONTROL_FORM_100203459`, `CAMPO = COD_TIPO_SERVICIO`) SHALL ubicarse
en la solapa Configuración (panel `CONTROL_FORM_100203312`) y no en la solapa Coberturas, y SHALL seguir
grabando `TIPOS_CONTRATOS.COD_TIPO_SERVICIO`, y SHALL tener `RESPONSIVE = col-md-4`.

#### Scenario: El combo aparece en Configuración
- **WHEN** el usuario abre `abm/tipos_contratos`
- **THEN** `CONTROL_FORM_100203459` se muestra dentro de la solapa Configuración, inmediatamente después de "Color Web" (`COLOR_PICKER_WEB`), con ancho `col-md-4`, y la solapa Coberturas no lo contiene

#### Scenario: Se graba el tipo de servicio desde Configuración
- **WHEN** el usuario edita un `TIPOS_CONTRATOS` existente, elige un valor en `CONTROL_FORM_100203459` y guarda
- **THEN** la fila de `TIPOS_CONTRATOS` queda con `COD_TIPO_SERVICIO` igual al valor elegido

### Requirement: Grilla de coberturas del tipo de contrato
La solapa Coberturas (panel `CONTROL_FORM_100203313`) SHALL contener una grilla DATAGRID con
`TABLA_ASOCIADA = TIPOS_CONTRATOS_COBERTURAS` que muestre las filas cuyo `COD_TIPO_CONTRATO` es el del
registro en edición, con las columnas visibles "Cobertura" (`COD_COBERTURA`, `DESCRIPCION` de
`COBERTURA`), "Tipo Servicio Sepelio" (`COD_TIPO_SERVICIO`, `DESCRIPCION` de `PROC_GET_TIPO_SERVICIO`) y
"Empresa" (`COD_EMPRESA`, `RAZON_SOCIAL` de `PROC_GET_EMPRESAS`).

#### Scenario: Ver las coberturas de un tipo de contrato existente
- **WHEN** el usuario abre en DESARROLLO el tipo de contrato `COD_TIPO_CONTRATO = 2` (LOTES)
- **THEN** la grilla de la solapa Coberturas muestra una fila con la cobertura 39 "TITULO IMNOMINADO"

#### Scenario: Tipo de contrato sin coberturas
- **WHEN** el usuario abre un `TIPOS_CONTRATOS` sin filas en `TIPOS_CONTRATOS_COBERTURAS`
- **THEN** la grilla se muestra vacía y el registro carga sin errores

### Requirement: Alta, baja y modificación de coberturas
La grilla SHALL permitir agregar, quitar y cambiar coberturas del tipo de contrato en edición; los
cambios SHALL persistirse en `TIPOS_CONTRATOS_COBERTURAS` al guardar el registro, con `COD_TIPO_CONTRATO`
tomado de la cabecera. El desplegable de la columna "Cobertura" SHALL listar todas las filas de
`COBERTURA`, sin filtro de vigencia. Las columnas "Tipo Servicio Sepelio" (`COD_TIPO_SERVICIO`) y
"Empresa" (`COD_EMPRESA`) SHALL ser editables y opcionales.

#### Scenario: Cargar tipo de servicio y empresa en una fila
- **WHEN** el usuario elige un tipo de servicio y una empresa en una fila de la grilla y guarda el tipo de contrato
- **THEN** la fila de `TIPOS_CONTRATOS_COBERTURAS` queda con esos `COD_TIPO_SERVICIO` y `COD_EMPRESA`

#### Scenario: Fila sin tipo de servicio ni empresa
- **WHEN** el usuario deja vacíos tipo de servicio y empresa en una fila y guarda
- **THEN** la fila se graba con `COD_TIPO_SERVICIO` y `COD_EMPRESA` en `NULL`, sin error

#### Scenario: Agregar una cobertura
- **WHEN** el usuario agrega una fila en la grilla, elige una cobertura y guarda el tipo de contrato
- **THEN** existe una fila en `TIPOS_CONTRATOS_COBERTURAS` con ese `COD_TIPO_CONTRATO` y ese `COD_COBERTURA`

#### Scenario: Quitar una cobertura
- **WHEN** el usuario elimina una fila de la grilla y guarda el tipo de contrato
- **THEN** la fila correspondiente ya no existe en `TIPOS_CONTRATOS_COBERTURAS`

#### Scenario: Cambiar la cobertura de una fila
- **WHEN** el usuario cambia la cobertura de una fila existente y guarda
- **THEN** `TIPOS_CONTRATOS_COBERTURAS` tiene la fila con la cobertura nueva y no la anterior

#### Scenario: Cobertura repetida
- **WHEN** el usuario intenta cargar dos veces la misma cobertura para el mismo tipo de contrato
- **THEN** la grabación no duplica la fila (lo impide `PK_TIPOS_CONTRATOS_COBERTURAS`) y el usuario ve el error del guardado
