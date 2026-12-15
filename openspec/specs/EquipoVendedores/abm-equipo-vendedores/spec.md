# abm-equipo-vendedores Specification

## Purpose

Define qué campos muestra el ABM de equipos de vendedores (`abm/EquipoVendedores`) y con qué tipo,
obligatoriedad, longitud y lista de valores, de modo que cada control coincida con una columna de la
tabla `EQUIPO_VENDEDORES`.

## Requirements

### Requirement: Columnas de EQUIPO_VENDEDORES
La tabla `EQUIPO_VENDEDORES` SHALL tener, además de sus columnas actuales, `COD_CAT_VENDEDORX_DEF`
(`T_CLAVE_UNICA`, nullable) y `CANT_CUOTAS_ADELANTADAS` (`INTEGER`, nullable).

#### Scenario: Columnas nuevas presentes
- **WHEN** se consulta la estructura de `EQUIPO_VENDEDORES` en DESARROLLO
- **THEN** existen `COD_CAT_VENDEDORX_DEF` con dominio `T_CLAVE_UNICA` y `CANT_CUOTAS_ADELANTADAS`
  `INTEGER`, ambas aceptando `NULL`

#### Scenario: Registros existentes intactos
- **WHEN** se agregan las columnas sobre una tabla con equipos ya cargados
- **THEN** los registros existentes conservan sus datos y quedan con `NULL` en las dos columnas nuevas

### Requirement: Un control por cada columna editable
El formulario SHALL tener exactamente un control por cada columna de `EQUIPO_VENDEDORES` salvo la
clave `COD_EQUIPO`, que no se muestra ni la edita el usuario. Ningún control SHALL apuntar a un
`CAMPO` que no exista en la tabla.

#### Scenario: Correspondencia control-columna
- **WHEN** se compila el formulario y se revisa `form.json`
- **THEN** existen controles con `CAMPO` `DESCRIPCION` (`txtnombre`), `COD_JEFE_EQUIPO`
  (`ddlcod_jefe`), `COD_GERENCIA_VENTA` (`ddlcod_gerencia`), `COD_EMPRESA` (`ddlcod_empresa`),
  `COD_SUCURSAL` (`ddlcod_sucursal`), `FECHA_BAJA` (`txtfecha_baja`), `ULT_FECHA_CAMBIO_JEFE`
  (`txtfecha_vigencia`), `OBSERVACION` (`txtobservacion`), `LEG` (`txtleg`), `COD_CAT_VENDEDORX_DEF`
  (`ddlcod_cat_vendedor`) y `CANT_CUOTAS_ADELANTADAS` (`txtcant_cuotas_adelantadas`), y ninguno con
  `CAMPO` `COD_EQUIPO`

### Requirement: Obligatoriedad según la tabla
Solo `txtnombre` (`DESCRIPCION`) y `ddlcod_sucursal` (`COD_SUCURSAL`) SHALL ser obligatorios
(`REQUERIDO` 1); el resto de los controles SHALL ser opcionales, incluido `ddlcod_jefe`.

#### Scenario: Alta sin jefe de equipo
- **WHEN** el usuario da de alta un equipo con nombre y sucursal, sin elegir jefe
- **THEN** el registro se graba en `EQUIPO_VENDEDORES` con `COD_JEFE_EQUIPO` en `NULL`

#### Scenario: Alta sin sucursal
- **WHEN** el usuario intenta grabar un equipo sin elegir sucursal en `ddlcod_sucursal`
- **THEN** el formulario no graba y marca el campo como obligatorio

### Requirement: Longitudes de texto
`txtnombre` SHALL aceptar como máximo 50 caracteres y `txtleg` como máximo 20, definidos por
`LONGITUD` del control. `txtobservacion` SHALL aceptar texto multilínea sin límite de 80 caracteres.

#### Scenario: Observación larga
- **WHEN** el usuario escribe más de 80 caracteres en `txtobservacion` y graba
- **THEN** `EQUIPO_VENDEDORES.OBSERVACION` guarda el texto completo

#### Scenario: Legajo excedido
- **WHEN** el usuario intenta escribir más de 20 caracteres en `txtleg`
- **THEN** el control no admite más de 20 caracteres

### Requirement: Categoría de vendedor por defecto
`ddlcod_cat_vendedor` SHALL ser un SELECT AJAX que lista las categorías de `PROC_GET_CAT_VENDEDORES`
(clave `COD_CAT_VENDEDOR`, descripción `CATEGORIA`) y graba la elegida en `COD_CAT_VENDEDORX_DEF`.

#### Scenario: Elegir categoría
- **WHEN** el usuario elige una categoría en `ddlcod_cat_vendedor` y graba
- **THEN** `EQUIPO_VENDEDORES.COD_CAT_VENDEDORX_DEF` queda con el `COD_CAT_VENDEDOR` elegido

#### Scenario: Editar un equipo con categoría
- **WHEN** el usuario abre un equipo que tiene `COD_CAT_VENDEDORX_DEF` cargado
- **THEN** `ddlcod_cat_vendedor` muestra la `CATEGORIA` correspondiente

### Requirement: Cantidad de cuotas adelantadas
`txtcant_cuotas_adelantadas` SHALL ser un INPUT INT que acepta solo enteros y graba en
`CANT_CUOTAS_ADELANTADAS`.

#### Scenario: Cargar cantidad
- **WHEN** el usuario ingresa `3` en `txtcant_cuotas_adelantadas` y graba
- **THEN** `EQUIPO_VENDEDORES.CANT_CUOTAS_ADELANTADAS` queda en `3`

### Requirement: Títulos de los controles
`ddlcod_gerencia` SHALL mostrar el título "Gerencia", `txtleg` "Legajo", `ddlcod_cat_vendedor`
"Categoría de vendedor por defecto", `txtcant_cuotas_adelantadas` "Cant. cuotas adelantadas", y
`txtfecha_vigencia` SHALL conservar "Fecha Vigencia".

#### Scenario: Títulos visibles
- **WHEN** se abre el formulario compilado
- **THEN** los controles muestran los títulos indicados
