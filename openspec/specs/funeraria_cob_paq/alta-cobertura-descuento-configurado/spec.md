# alta-cobertura-descuento-configurado Specification

## Purpose

Al agregar una cobertura de una entidad a un servicio de sepelio, el monto que la entidad cubre
debe respetar el descuento configurado por artículo en `COBERTURAS_ARTICULOS_FACTURAR`, y el alta
no debe insertar el registro para luego revertirlo cuando resulta duplicado.

## Requirements

### Requirement: Registro del descuento configurado en el campo DESCUENTO
El procedure `PROC_INSERT_COBERTURA_X_CODIGO` (invocado por el webservice `Insertar_Cob_Sep` desde
el evento `BTNAGREGAR_CLICK` de `abm/funeraria_cob_paq`) SHALL calcular e insertar en el campo
`DESCUENTO` de `SERVICIO_SEPELIO_ENTIDADES` la suma de `COBERTURAS_ARTICULOS_FACTURAR.DESCUENTO` de
los artículos asociados a la cobertura, **sin alterar** el cálculo de `MONTO_CUBRE` (que sigue
siendo la suma de `MONTO`, sin descontar).

#### Scenario: Alta de cobertura con artículos que tienen descuento configurado
- **WHEN** se agrega una cobertura de entidad cuyos artículos en `COBERTURAS_ARTICULOS_FACTURAR`
  tienen `DESCUENTO` mayor a 0
- **THEN** el campo `DESCUENTO` insertado en `SERVICIO_SEPELIO_ENTIDADES` es la suma de `DESCUENTO`
  de esos artículos, y `MONTO_CUBRE` sigue siendo la suma de `MONTO` sin descontar (sin cambios)

#### Scenario: Alta de cobertura con artículos sin descuento configurado
- **WHEN** se agrega una cobertura de entidad cuyos artículos en `COBERTURAS_ARTICULOS_FACTURAR`
  tienen `DESCUENTO` igual a 0
- **THEN** el campo `DESCUENTO` insertado es 0 (hoy queda sin valor porque el insert ni siquiera
  incluye la columna) y `MONTO_CUBRE` no cambia

### Requirement: Validación de duplicado antes de insertar
El evento `BTNAGREGAR_CLICK` de `abm/funeraria_cob_paq` SHALL validar si la cobertura ya está
agregada para la misma entidad y el mismo servicio de sepelio **antes** de invocar
`Insertar_Cob_Sep`, en vez de insertar primero y revertir después con `Elim_Cob_Sep` cuando detecta
el duplicado.

#### Scenario: Cobertura con entidad ya agregada previamente
- **WHEN** el usuario intenta agregar una cobertura que ya está agregada con la misma entidad para
  el mismo servicio de sepelio
- **THEN** el sistema muestra el mensaje "No puede volver a insertar la misma cobertura con
  Entidad" sin llegar a insertar un registro duplicado en `SERVICIO_SEPELIO_ENTIDADES`

#### Scenario: Cobertura nueva sin duplicado
- **WHEN** el usuario agrega una cobertura de entidad que todavía no está agregada para ese
  servicio de sepelio
- **THEN** el sistema la inserta normalmente en `SERVICIO_SEPELIO_ENTIDADES` en un único paso, sin
  pasar por un insert seguido de un delete
