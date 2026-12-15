# Spec Delta

## ADDED Requirements

### Requirement: Indicadores de recaudación legibles en cualquier ancho de pantalla
Los 3 HTMLBOX de recaudación (`11258235` `recaudacionTotalMes`, `11258236` `recaudacionDia`,
`11258265` `pendienteCobroBox`) SHALL verse completos (título e importe) y sin superponerse entre sí
ni con otros controles, en escritorio, tablet y celular. El ancho de cada recuadro se define solo
con la propiedad `RESPONSIVE` (clases Bootstrap), sin anchos fijos en línea.

#### Scenario: Tablet o celular apila los recuadros sin superposición
- **WHEN** el usuario abre `abm/funeraria_calendario_cierre` en un ancho menor al breakpoint `md`
  (tablet vertical, celular)
- **THEN** los 3 recuadros se muestran uno debajo del otro, en el orden "RECAUDACIÓN TOTAL DEL MES",
  "RECAUDACIÓN DEL DÍA", "PENDIENTE DE COBRO"
- **AND** el contenedor de cada recuadro tiene el alto de su tarjeta, de modo que ningún recuadro
  tapa al anterior y entre ellos queda la separación inferior del control (15px)
- **AND** se leen completos el título y el importe (`#recaudacionTotalMesValor`,
  `#recaudacionDiaValor`, `#pendienteCobroValor`) de los tres

#### Scenario: Tablet horizontal
- **WHEN** el usuario abre el formulario en una tablet en horizontal (ancho entre 768px y 1024px)
- **THEN** ningún recuadro se superpone con otro, sea que queden en fila o apilados

#### Scenario: Escritorio mantiene la fila de tres
- **WHEN** el usuario abre el formulario en un ancho igual o mayor al breakpoint `md`
- **THEN** los 3 recuadros se ven en una sola fila, cada uno con `RESPONSIVE` `col-md-4`, como antes
  de este change
