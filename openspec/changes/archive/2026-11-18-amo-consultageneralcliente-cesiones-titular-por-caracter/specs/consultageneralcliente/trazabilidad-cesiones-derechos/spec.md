## MODIFIED Requirements

### Requirement: Cedente y receptor de cada cesión
Para cada trámite de cesión y contrato, el carácter de cada fila de `HIST_CONTRATOS_CLIENTES` SHALL leerse de
`CARACTER_TITULARES.TIPO_CARACTER` (vía `COD_CARACTER_TITULAR`), y `ORDEN` SHALL NOT intervenir en la
identificación:

- El cedente SHALL ser el cliente de la fila Eliminación o Modificación con `TIPO_CARACTER = 'Titular'` (esas
  filas guardan el carácter anterior al trámite).
- El receptor SHALL ser el cliente de la fila Inserción con `TIPO_CARACTER = 'Titular'`, con
  `RECEPTOR_INFERIDO` = 0.
- Si no hay Inserción con carácter Titular, el receptor SHALL ser el cliente con fila Modificación en el trámite
  (distinto del cedente) cuyo carácter posterior al trámite es Titular, con `RECEPTOR_INFERIDO` = 1. El carácter
  posterior SHALL tomarse de la primera fila Eliminación o Modificación de ese cliente en el mismo contrato en un
  trámite posterior (de cualquier motivo) o, si no tiene ninguna, de `CONTRATOS_CLIENTES`. Si ningún cliente cumple, el receptor queda
  vacío.
- Un trámite sin fila de cedente con carácter Titular SHALL NOT considerarse cesión y no aparece en
  `GRILLA_CESIONES`.

La fecha de cesión SHALL ser la menor `FECHA_MODIFICACION` del trámite.

#### Scenario: Receptor insertado en ORDEN 1
- **WHEN** se consulta el contrato 7499 de Tepic, trámite 294 (250315 Eliminación con carácter Titular, 250318
  Inserción con carácter Titular en `ORDEN` 1, 250321/250322/250323 Inserción con otro carácter)
- **THEN** la fila del trámite 294 muestra Cedente 250315, Receptor 250318 y `RECEPTOR_INFERIDO` = 0

#### Scenario: Receptor insertado en ORDEN 2
- **WHEN** se consulta el contrato 44614 de Tepic, trámite 190 (25798 Eliminación con carácter Titular, 43372
  Inserción con carácter Titular en `ORDEN` 2, 123698 Modificación)
- **THEN** la fila del trámite 190 muestra Cedente 25798, Receptor 43372 y `RECEPTOR_INFERIDO` = 0, aunque la
  Inserción no esté en `ORDEN` 1

#### Scenario: Eliminación fuera de ORDEN 1
- **WHEN** un trámite tiene además filas de clientes sin carácter Titular (trámite 293 del contrato 7499: 59325
  Eliminación en `ORDEN` 255)
- **THEN** esas filas no se toman como cedente ni como receptor (trámite 293: Cedente 1254, Receptor 250315)

#### Scenario: Cotitular que pasa a titular
- **WHEN** se consulta el contrato 44613 de Tepic, trámite 191 (25798 Eliminación con carácter Titular; 43372 y
  123698 Modificación con su carácter anterior; sin Inserción con carácter Titular; hoy 43372 es el Titular del
  contrato)
- **THEN** la fila del trámite 191 muestra Cedente 25798, Receptor 43372 y `RECEPTOR_INFERIDO` = 1

#### Scenario: Titular que pasa a cotitular
- **WHEN** en un trámite de cesión el titular anterior sigue en el contrato con otro carácter (fila Modificación
  con carácter Titular) y otro cliente se inserta como Titular
- **THEN** el cedente es el cliente de esa fila Modificación y el receptor el insertado como Titular

#### Scenario: Trámite sin cambio de titular
- **WHEN** un trámite con motivo de transferencia no tiene ninguna fila Eliminación o Modificación con carácter
  Titular (solo cambió cotitulares o beneficiarios)
- **THEN** el trámite no aparece en `GRILLA_CESIONES` para ningún cliente consultado

#### Scenario: Receptor no identificable
- **WHEN** un trámite tiene cedente con carácter Titular pero ni Inserción con carácter Titular ni un cliente
  modificado cuyo carácter posterior sea Titular
- **THEN** el trámite aparece con el Receptor vacío
