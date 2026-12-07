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

### Requirement: Aviso de titular fallecido por propuesta
Al cargar `GRILLAHOJA2` de `consultageneralcliente`, el formulario SHALL mostrar arriba de la grilla el HTMLBOX `AVISO_TITULAR_FALLECIDO` con un `alert alert-danger` que lista cada propuesta del resultado de `contratosClientesPar` con una fila de `TIPO_CARACTER = 'Titular'` y `FECHA_FALLECIMIENTO` no nula, una línea por propuesta: "La propuesta <PROPUESTA> tiene el titular fallecido (<DD/MM/YYYY>)".

#### Scenario: Cliente buscado es el titular fallecido
- **WHEN** se busca el cliente 6627231 y `contratosClientesPar` devuelve la propuesta 14922 con su fila `TIPO_CARACTER = 'Titular'` y `FECHA_FALLECIMIENTO` = 2026-07-06
- **THEN** `AVISO_TITULAR_FALLECIDO` se ve con el texto "La propuesta 14922 tiene el titular fallecido (06/07/2026)"

#### Scenario: Cliente buscado no es el titular
- **WHEN** se busca un cliente que es beneficiario de un contrato cuyo titular tiene `CLIENTES.FECHA_FALLECIMIENTO` cargada
- **THEN** `AVISO_TITULAR_FALLECIDO` se ve y lista la propuesta de ese contrato

#### Scenario: Varias propuestas con titular fallecido
- **WHEN** el resultado de `contratosClientesPar` tiene dos o más propuestas con una fila `TIPO_CARACTER = 'Titular'` y `FECHA_FALLECIMIENTO` no nula
- **THEN** `AVISO_TITULAR_FALLECIDO` lista todas esas propuestas, una línea cada una, sin repetir una propuesta

#### Scenario: Fallecido que no es titular
- **WHEN** la única fila con `FECHA_FALLECIMIENTO` no nula de una propuesta tiene `TIPO_CARACTER` distinto de 'Titular' (ej. 'Co-Titular', 'Beneficiario') o nulo
- **THEN** esa propuesta no aparece en `AVISO_TITULAR_FALLECIDO`

### Requirement: Aviso oculto sin titulares fallecidos
El HTMLBOX `AVISO_TITULAR_FALLECIDO` SHALL quedar vacío y oculto cuando ninguna propuesta del resultado tiene el titular fallecido, y SHALL vaciarse y ocultarse al iniciar una búsqueda nueva, para no mostrar el aviso del cliente anterior.

#### Scenario: Cliente sin titular fallecido
- **WHEN** se busca el cliente 4792238, cuyas propuestas no tienen titular con `FECHA_FALLECIMIENTO` cargada
- **THEN** `AVISO_TITULAR_FALLECIDO` no se ve

#### Scenario: Búsqueda nueva tras un cliente con aviso
- **WHEN** se busca el cliente 6627231 (aviso visible) y después el cliente 4792238
- **THEN** `AVISO_TITULAR_FALLECIDO` deja de verse y no conserva el texto de la propuesta 14922
