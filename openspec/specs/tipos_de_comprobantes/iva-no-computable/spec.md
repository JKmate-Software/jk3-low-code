# iva-no-computable Specification

## Purpose

Permite ver y editar desde el ABM de tipos de comprobantes la marca `IVA_NO_COMPUTABLE`, que usan la DIOT y
el traslado de IVA de compras, sin tener que cargarla por SQL.

## Requirements

### Requirement: Checkbox "IVA no computable" en el ABM
El formulario `abm/tipos_de_comprobantes` (proceso 100841006) SHALL mostrar un checkbox "IVA no computable"
ligado a `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE`, que refleje el valor guardado al abrir un tipo y lo grabe al
insertar o modificar (1 tildado, 0 destildado). Un valor nulo se muestra destildado.

#### Scenario: Tipo con la marca
- **WHEN** se abre en `abm/tipos_de_comprobantes` un tipo con `IVA_NO_COMPUTABLE` = 1
- **THEN** el checkbox "IVA no computable" aparece tildado

#### Scenario: Tipo sin la marca
- **WHEN** se abre un tipo con `IVA_NO_COMPUTABLE` = 0 o nulo
- **THEN** el checkbox aparece destildado

#### Scenario: Cambiar la marca
- **WHEN** se destilda el checkbox de un tipo marcado y se graba, y después se lo vuelve a tildar y se graba
- **THEN** `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE` queda en 0 después del primer grabado y en 1 después del segundo
