# Spec Delta

## ADDED Requirements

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
