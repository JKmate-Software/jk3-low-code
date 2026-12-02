# entidades/gastos-cementerio Specification

## Purpose

Permite cargar, desde el ABM de Entidades abierto para cementerios, los gastos del cementerio según
lugar de inhumación, cantidad de móviles y registro civil, que después usa
`CONSULTA_GASTOS_SERV_SEPELIO` para armar los gastos del servicio de sepelio.

## Requirements

### Requirement: Gastos según lugar en Datos para Cementerios
El formulario `abm/ENTIDADES` SHALL mostrar, en la solapa "Datos para Cementerios"
(`datos_cementerios`) y debajo del check "Es cementerio propio" (`CONTROL_FORM_4451`), un panel
titulado "Gastos según lugar" con la grilla `CONTROL_FORM_4487`, ligada a `ENTIDADES_GASTOS_LUGAR`
(columnas Gasto, Lugar inhumación, Monto, Por Reintegro, Por Cuenta y Orden).

#### Scenario: El panel aparece al abrir para cementerios
- **WHEN** el usuario abre `abm/ENTIDADES` con macro `CEMENTERI` y va a "Datos para Cementerios"
- **THEN** ve, debajo de "Es cementerio propio", el panel "Gastos según lugar" con la grilla
  `CONTROL_FORM_4487`

#### Scenario: Alta de un gasto según lugar
- **WHEN** el usuario agrega en `CONTROL_FORM_4487` una fila con gasto, lugar de inhumación y monto,
  y graba la entidad
- **THEN** queda una fila en `ENTIDADES_GASTOS_LUGAR` con el `COD_ENTIDAD` de la entidad, el
  `COD_GASTO`, el `COD_LUGAR_INHUMACION` y el `MONTO` cargados

### Requirement: Gastos según móviles en Datos para Cementerios
El formulario `abm/ENTIDADES` SHALL mostrar, en "Datos para Cementerios" y debajo del panel "Gastos
según lugar", un panel titulado "Gastos según móviles" con la grilla `CONTROL_FORM_4489`, ligada a
`ENTIDADES_GASTOS_MOVILES` (columnas Orden, Gasto, Desde Móvil, Hasta Móvil, Monto, Por Reintegro,
Por Cuenta y Orden), con el orden autonumerado al agregar fila.

#### Scenario: El panel aparece debajo de Gastos según lugar
- **WHEN** el usuario abre `abm/ENTIDADES` con macro `CEMENTERI` y va a "Datos para Cementerios"
- **THEN** ve el panel "Gastos según móviles" con la grilla `CONTROL_FORM_4489` debajo del panel
  "Gastos según lugar"

#### Scenario: Orden autonumerado al agregar fila
- **WHEN** el usuario agrega una fila en `CONTROL_FORM_4489` y la grilla ya tiene N filas
- **THEN** la fila nueva trae `ORDEN` = N + 1 (`CONTROL_FORM_4489_ANTESAGREGARFILAFORM`)

#### Scenario: Alta de un gasto según móviles
- **WHEN** el usuario agrega en `CONTROL_FORM_4489` una fila con gasto, desde/hasta móvil y monto, y
  graba la entidad
- **THEN** queda una fila en `ENTIDADES_GASTOS_MOVILES` con el `COD_ENTIDAD` de la entidad y los
  valores cargados

### Requirement: Grillas de gastos fuera de Adicionales Servicios Sepelio
La solapa "Adicionales Servicios Sepelio" (`container_sepelios`) SHALL dejar de tener la solapa
"Gastos" (`CONTROL_FORM_100012286`). Las grillas `CONTROL_FORM_4487` y `CONTROL_FORM_4489` SHALL
existir una sola vez en el formulario, en "Datos para Cementerios".

#### Scenario: Sin solapa Gastos en sepelios
- **WHEN** el usuario abre `abm/ENTIDADES` con una macro que muestra "Adicionales Servicios Sepelio"
- **THEN** esa solapa solo tiene las pestañas "Formatos Cartas", "Categoria Descuento" y "Acciones"

### Requirement: Solapa Gastos según registro civil
El formulario `abm/ENTIDADES` SHALL tener una solapa "Gastos según registro civil" (ID
`datos_reg_civil`) con la grilla `CONTROL_FORM_4491` ligada a `ENTIDADES_GASTOS_REG_CIVIL`: Gasto (de
`PROC_GET_GASTOS`), Registro civil (entidades de `PROC_GET_ENTIDAD_X_MACRO` con macro `REG_CIVIL`),
Monto, Por Reintegro y Por Cuenta y Orden. `COD_ENTIDAD` es la entidad abierta.

#### Scenario: La solapa se ve al abrir para cementerios
- **WHEN** el usuario abre `abm/ENTIDADES` con macro `CEMENTERI`
- **THEN** ve la solapa "Gastos según registro civil" (`#TAB_datos_reg_civil`) junto a "Datos para
  Cementerios"

#### Scenario: El desplegable de registro civil solo lista registros civiles
- **WHEN** el usuario despliega la columna Registro civil de la grilla
- **THEN** solo ve entidades cuya categoría tiene macro `REG_CIVIL`

#### Scenario: Alta de un gasto según registro civil
- **WHEN** el usuario agrega una fila con gasto, registro civil y monto, y graba la entidad
- **THEN** queda una fila en `ENTIDADES_GASTOS_REG_CIVIL` con el `COD_ENTIDAD` de la entidad abierta,
  el `COD_GASTO`, el `COD_ENT_REG_CIVIL` y el `MONTO` cargados

### Requirement: Solapa Gastos según registro civil oculta sin macro
Cuando el formulario se abre sin macro (`configurarFormEstandar`), la solapa `datos_reg_civil` SHALL
quedar oculta, igual que `datos_cementerios`.

#### Scenario: Apertura estándar
- **WHEN** el usuario abre `abm/ENTIDADES` sin macro en `#MACRO` ni en la URL
- **THEN** no ve las solapas "Datos para Cementerios" ni "Gastos según registro civil"

#### Scenario: Macros que ya la ocultan
- **WHEN** el usuario abre `abm/ENTIDADES` con macro `IGLESIA`, `SINDICATOS`, `OBRAS_SOCI`, `TARJETAS`
  o `BANCOS`
- **THEN** no ve la solapa "Gastos según registro civil"
