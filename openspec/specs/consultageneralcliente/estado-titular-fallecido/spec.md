# estado-titular-fallecido Specification

## Purpose

Mostrar en la grilla de contratos de "Consulta General de Cliente" si la persona de cada fila del contrato falleció, para que quien atiende detecte de un vistazo cuándo el titular de un contrato ya no está vivo.

## Requirements

### Requirement: Indicador de fallecimiento en la grilla de contratos
La grilla `GRILLAHOJA2` del formulario `consultageneralcliente` SHALL mostrar, para cada fila (persona asociada a un contrato), si esa persona tiene `CLIENTES.FECHA_FALLECIMIENTO` cargada.

#### Scenario: Titular con fallecimiento registrado
- **WHEN** se consulta un cliente/propuesta y una de las filas de `GRILLAHOJA2` corresponde a una persona con `CARACTER` = "Titular" cuyo `CLIENTES.FECHA_FALLECIMIENTO` no es nulo
- **THEN** la columna nueva de esa fila muestra el indicador de fallecido (con la fecha de fallecimiento)

#### Scenario: Persona sin fallecimiento registrado
- **WHEN** una fila de `GRILLAHOJA2` corresponde a una persona cuyo `CLIENTES.FECHA_FALLECIMIENTO` es nulo
- **THEN** la columna nueva de esa fila queda vacía (sin indicador)

### Requirement: Campo de salida nuevo en PROC_CONTRATOS_CLIENTES_PAR
El stored procedure `PROC_CONTRATOS_CLIENTES_PAR` SHALL devolver un campo de salida nuevo `FECHA_FALLECIMIENTO` derivado de `CLIENTES.FECHA_FALLECIMIENTO` del cliente de cada fila (`CLI`, ya joineado por `CL.COD_CLIENTE = CLI.COD_CLIENTE`), en los 4 bloques de consulta que tiene la SP (búsqueda por parcela sin fila en `CONTRATOS_PARCELAS`, búsqueda por parcela con fila en `CONTRATOS_PARCELAS`, búsqueda por cliente, búsqueda por propuesta).

#### Scenario: Cualquier vía de búsqueda devuelve el campo nuevo
- **WHEN** el webservice `contratosClientesPar` se invoca con `COD_CLIENTE_ENT`, con `COD_PROPUESTA_ENT`, o con `COD_PARCELA_ING`
- **THEN** cada fila del resultado incluye el campo `FECHA_FALLECIMIENTO` (nulo si la persona de esa fila no tiene fallecimiento registrado)
