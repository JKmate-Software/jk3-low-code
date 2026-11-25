# configuracion-contable-impositiva Specification

## Purpose

Campos contables e impositivos del artículo que el usuario carga desde el formulario de Artículos
(`1111111731-articulos`) y que leen procesos fuera del ABM: exportación DIOT, centro de costo
externo y cuenta de descuento.

## Requirements

### Requirement: Marca Omitir en DIOT
El formulario `1111111731-articulos` SHALL mostrar en la solapa *Información Contable*
(`container_info_contable`) un checkbox **Omitir en DIOT** ligado a `ARTICULOS.OMITIR_EN_DIOT`
(`T_BOOLEAN_NULL`). Tildado graba 1; destildado graba 0 (o NULL, según el binding del checkbox). Al abrir un artículo, el checkbox refleja
el valor guardado (NULL y 0 se ven destildados).

#### Scenario: Marcar un artículo para omitirlo
- **WHEN** el usuario abre un artículo, tilda *Omitir en DIOT* y guarda
- **THEN** `ARTICULOS.OMITIR_EN_DIOT` queda en 1 para ese `COD_ARTICULO`
- **AND** `PROC_EXPORTAR_DIOT` deja de informar los renglones de ese artículo

#### Scenario: Desmarcar un artículo
- **WHEN** el usuario abre un artículo con `OMITIR_EN_DIOT = 1`, destilda el checkbox y guarda
- **THEN** `ARTICULOS.OMITIR_EN_DIOT` queda en 0 o NULL
- **AND** `PROC_EXPORTAR_DIOT` vuelve a informar sus renglones

#### Scenario: Artículo ya marcado por SQL
- **WHEN** el usuario abre un artículo marcado antes a mano (p. ej. `COMB-0003`)
- **THEN** el checkbox *Omitir en DIOT* aparece tildado

#### Scenario: Artículo sin valor
- **WHEN** el usuario abre un artículo con `OMITIR_EN_DIOT` en NULL
- **THEN** el checkbox aparece destildado y guardar sin tocarlo no da error

### Requirement: Centro de costo externo
El formulario SHALL mostrar en *Información Contable* un desplegable **Centro Costo Externo** ligado
a `ARTICULOS.COD_CENTRO_COSTO_EXTERNO`, con la misma lista de centros de costo que *Centro Costo* y
*Centro Costo Interno* (`PROC_GET_CENTROS_COSTOS`). Es opcional y admite quedar vacío.

#### Scenario: Ver el centro de costo externo cargado
- **WHEN** el usuario abre un artículo con `COD_CENTRO_COSTO_EXTERNO` cargado (p. ej. 143)
- **THEN** *Centro Costo Externo* muestra la descripción de ese centro de costo

#### Scenario: Cambiar o quitar el centro de costo externo
- **WHEN** el usuario elige otro centro de costo, o lo deja vacío, y guarda
- **THEN** `ARTICULOS.COD_CENTRO_COSTO_EXTERNO` queda con el código elegido, o NULL

### Requirement: Cuenta de descuento del artículo
El formulario SHALL mostrar en la sub-solapa *Cuentas Ventas* un desplegable **Cuenta Descuento**
ligado a `ARTICULOS.COD_CUENTA_DESCUENTO`, con la misma lista de cuentas que *Cuenta Venta 1..4*
(`PROC_GET_CUENTAS`). Es opcional; si está cargada, `PROC_GET_CUENTA_X_COND_REGLA` la usa como
cuenta de descuento del artículo antes que las reglas condicionales.

#### Scenario: Ver la cuenta de descuento cargada
- **WHEN** el usuario abre `CMTO-0001` (con `COD_CUENTA_DESCUENTO = 4794`)
- **THEN** *Cuenta Descuento* muestra la cuenta 4794

#### Scenario: Cargar o quitar la cuenta de descuento
- **WHEN** el usuario elige una cuenta, o la deja vacía, y guarda
- **THEN** `ARTICULOS.COD_CUENTA_DESCUENTO` queda con la cuenta elegida, o NULL
