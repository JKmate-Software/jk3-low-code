## Purpose

Define el comportamiento de precarga automatica y condicional del combo Comercializadora en el
paso de Facturacion del alta de contrato CRM, a partir de la macro de configuracion general
CRMCOMERDF, sin pisar nunca una seleccion manual del usuario.

## ADDED Requirements

### Requirement: Precarga de Comercializadora desde macro CRMCOMERDF
Al cargar el formulario `abm/crm_facturacion`, el evento `FORM_ONLOAD` SHALL disparar la funcion
`precargarComercializadoraPorDefecto` (declarada en `FORM_SCRIPTS`), que SHALL completar el
control `COD_COMERCIALIZADORA` con la comercializadora configurada en la macro `CRMCOMERDF`
(resuelta via el webservice `PROC_GET_CONFIG_GENERAL_X_MACRO`, parametro
`MACRO_ENTRA="CRMCOMERDF"`, campo de salida `VALOR_ENTERO`) cuando ese control este vacio.

#### Scenario: Macro con valor configurado y comercializadora vigente
- **WHEN** el formulario `abm/crm_facturacion` carga, el control `COD_COMERCIALIZADORA` esta
  vacio, y `PROC_GET_CONFIG_GENERAL_X_MACRO` con `MACRO_ENTRA="CRMCOMERDF"` devuelve una fila con
  `VALOR_ENTERO` no nulo
- **THEN** se invoca `ws_comercializadora_x_cod` con `COD_ENTIDAD` = ese `VALOR_ENTERO`, y el
  control `COD_COMERCIALIZADORA` queda preseleccionado via
  `JKSelectInstances["COD_COMERCIALIZADORA"].selectItem(COD_ENTIDAD, NOMBRE)` con el codigo y
  nombre devueltos

#### Scenario: Macro sin valor configurado
- **WHEN** el formulario `abm/crm_facturacion` carga y `PROC_GET_CONFIG_GENERAL_X_MACRO` con
  `MACRO_ENTRA="CRMCOMERDF"` devuelve cero filas, o la fila devuelta tiene `VALOR_ENTERO` nulo
- **THEN** el control `COD_COMERCIALIZADORA` no se modifica y queda vacio, sin invocar
  `ws_comercializadora_x_cod` ni mostrar ningun error al usuario

#### Scenario: Codigo de macro sin comercializadora vigente
- **WHEN** `PROC_GET_CONFIG_GENERAL_X_MACRO` devuelve un `VALOR_ENTERO` valido pero
  `ws_comercializadora_x_cod` (con `COD_ENTIDAD` = ese valor) devuelve cero filas
- **THEN** el control `COD_COMERCIALIZADORA` no se modifica y queda vacio, sin mostrar ningun
  error al usuario

### Requirement: No pisar una seleccion manual del usuario
La funcion `precargarComercializadoraPorDefecto` SHALL no modificar el control
`COD_COMERCIALIZADORA` si este ya tiene un valor cargado al momento de evaluarse - ya sea porque
el usuario lo eligio a mano antes de que la precarga se dispare, o porque el valor recien
resuelto por `PROC_GET_CONFIG_GENERAL_X_MACRO`/`ws_comercializadora_x_cod` llega despues de que el
usuario ya selecciono algo a mano.

#### Scenario: Usuario ya selecciono una Comercializadora antes de que la precarga se dispare
- **WHEN** el evento `FORM_ONLOAD` de `abm/crm_facturacion` dispara
  `precargarComercializadoraPorDefecto` y el control `COD_COMERCIALIZADORA` ya tiene un valor
  (`$("#COD_COMERCIALIZADORA").val()` no vacio)
- **THEN** la funcion no invoca `PROC_GET_CONFIG_GENERAL_X_MACRO` ni modifica el control, y la
  seleccion del usuario permanece intacta

#### Scenario: Usuario selecciona a mano mientras las llamadas de precarga todavia estan en curso
- **WHEN** `precargarComercializadoraPorDefecto` ya disparo `PROC_GET_CONFIG_GENERAL_X_MACRO` y
  `ws_comercializadora_x_cod`, y antes de que la segunda responda el usuario selecciona a mano una
  Comercializadora en el control `COD_COMERCIALIZADORA`
- **THEN** al recibir la respuesta de `ws_comercializadora_x_cod`, la funcion vuelve a chequear
  `$("#COD_COMERCIALIZADORA").val()` y, al encontrarlo con un valor, no llama a
  `JKSelectInstances["COD_COMERCIALIZADORA"].selectItem(...)` - la seleccion manual del usuario
  permanece intacta
