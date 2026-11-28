## ADDED Requirements

### Requirement: Artículo y agrupación del contrato
Para todas las ventas, `PROC_CONSULTA_ISR_TEPIC` SHALL informar en `TIPO_CONTRATO` los artículos
(`COD_ARTICULO`) de `DET_COMPROBANTES` del comprobante del contrato, sin repetir, ordenados por código
y separados por ", ". En `CATEGORIA` SHALL informar la descripción de `AGRUPACIONES` de esos artículos
(`ARTICULOS.COD_SUBGRUPO` -> `SUBGRUPOS.COD_AGRUPACION`), sin repetir, en el orden del primer artículo
de cada agrupación. Las dos columnas son `VARCHAR(1000)`.

#### Scenario: Contrato con un solo artículo
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **AND** el comprobante del contrato tiene solo el artículo `SERV-0007`
- **THEN** el contrato sale con `TIPO_CONTRATO` = 'SERV-0007' y `CATEGORIA` = 'SERVICIOS FUNERARIOS'

#### Scenario: Comprobante con varios artículos
- **WHEN** el comprobante del contrato tiene los artículos `SERV-0005` y `ATAU-4820`
- **THEN** el contrato sale con `TIPO_CONTRATO` = 'ATAU-4820, SERV-0005' y `CATEGORIA` = 'URNAS, SERVICIO CREMACION'

#### Scenario: Igual a Intelisis en ventas migradas
- **WHEN** se cruza el resultado de `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` con `TMP_ISR_INTELSIS` en los contratos cuyo comprobante tiene un solo artículo
- **THEN** `TIPO_CONTRATO` y `CATEGORIA` son iguales a los de Intelisis, salvo el artículo `ATAU-5000`, que Intelisis informa como `ATAU-4820` (misma agrupación, 'URNAS')

#### Scenario: Sin cambios en filas ni importes
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` después del cambio
- **THEN** devuelve las mismas 21.367 filas, con la misma suma de `SALDO_TOTAL`, `IMPORTECANCELACIONSINIVA` e `IMPORTECANCELACIONIVA` que antes
