## Purpose

Define el formato de impresión del contrato de Mantención Perpetua de Valles Unidos (reporte
`contratoMantencionPerpetuaVU`) para cumplir el estándar de contratos exigido por la regulación
chilena: papel, márgenes, tipografía, interlineado, alineación y paginación.

## ADDED Requirements

### Requirement: Papel y márgenes del contrato
Todas las páginas del reporte `contratoMantencionPerpetuaVU` SHALL imprimirse en papel Carta
(21,59 × 27,94 cm, vertical) con margen izquierdo 3,0 cm, derecho 2,0 cm, superior 2,5 cm e inferior
2,5 cm. Ningún componente (texto, imagen, línea o rectángulo) SHALL quedar fuera del área útil.

#### Scenario: Contrato impreso en Carta con los márgenes pedidos
- **WHEN** se genera `contratoMantencionPerpetuaVU` para un contrato de Mantención Perpetua
- **THEN** cada página del PDF mide 21,59 × 27,94 cm
- **AND** el contenido empieza a 3,0 cm del borde izquierdo y 2,5 cm del superior y termina a 2,0 cm
  del borde derecho y 2,5 cm del inferior

### Requirement: Tipografía, tamaños e interlineado
Todo el texto del reporte SHALL usar Arial. El cuerpo (cláusulas y grilla de datos del titular, precio
y forma de pago) SHALL ir en 12 pt; los títulos (título del documento, títulos de cláusula como
"PRIMERO: Antecedentes." y de sección como "1. TITULAR") SHALL ir en 14 pt negrita. El interlineado
del cuerpo SHALL ser 1,5. Se exceptúan el pie de página (dirección y teléfono de la empresa), que
puede quedar en un tamaño menor.

#### Scenario: Cláusula en el formato estándar
- **WHEN** se imprime la cláusula "SEGUNDO: Mantención Perpetua (Pago Liberador de Mantención Anual)."
- **THEN** el título se ve en Arial 14 pt negrita
- **AND** el texto de la cláusula se ve en Arial 12 pt con interlineado 1,5

#### Scenario: Grilla de datos en 12 pt
- **WHEN** se imprime la sección "1. TITULAR" con los datos de `wsListarDatosPreContratos`
  (`APEYNOMBRE_TITULAR`, `TITU_RUT`, `TITU_DPART_CALLE`, etc.)
- **THEN** etiquetas y valores se ven en Arial 12 pt sin cortarse ni superponerse

### Requirement: Alineación justificada
El texto de todas las cláusulas SHALL estar justificado.

#### Scenario: Cláusula de antecedentes justificada
- **WHEN** se imprime la cláusula "PRIMERO: Antecedentes."
- **THEN** sus líneas están alineadas a ambos márgenes, salvo la última de cada párrafo

### Requirement: Paginación continua sin pérdida de contenido
Las cláusulas SHALL fluir de una página a la siguiente cuando no entran, sin truncarse, superponerse
ni dejar texto oculto. El contenido (texto de cláusulas, datos y firmas) SHALL ser el mismo que el del
reporte anterior al cambio; solo cambia su formato.

#### Scenario: Cláusula larga que no entra en la página
- **WHEN** una cláusula queda al final de una página y su texto no entra completo
- **THEN** el texto continúa en la página siguiente sin perder ninguna línea

#### Scenario: Mismo contenido que antes del cambio
- **WHEN** se compara el texto del PDF generado con el formato nuevo contra el generado con el
  respaldo del JSON anterior, para el mismo contrato
- **THEN** contienen las mismas cláusulas, datos y espacios de firma, en el mismo orden
