# Spec Delta

## ADDED Requirements

### Requirement: Entidades HTML en el texto de la cartola
Antes de recortar y separar las columnas de cada línea, la lectura de la cartola SHALL decodificar las
entidades HTML `&lt;`, `&gt;`, `&quot;`, `&#39;` y `&amp;` (esta última al final, sin decodificar dos
veces), de modo que el `;` de una entidad no se tome como separador de columnas y el texto se grabe con
el carácter original.

#### Scenario: Concepto con "&" que llega como "&amp;"
- **WHEN** una línea trae en el concepto `De villafa&amp;e/juan marcelo` y el formato separa columnas con `;`
- **THEN** la línea se lee con las mismas columnas que sin entidad, el importe se convierte bien y el
  concepto queda `De villafa&e/juan marcelo`

#### Scenario: Texto sin entidades
- **WHEN** la línea no contiene entidades HTML
- **THEN** se lee exactamente igual que antes

#### Scenario: Varias entidades en la misma línea
- **WHEN** el concepto trae `Pago de honorarios - &amp;&amp;000000000000004`
- **THEN** el concepto queda `Pago de honorarios - &&000000000000004` y el importe se lee bien
