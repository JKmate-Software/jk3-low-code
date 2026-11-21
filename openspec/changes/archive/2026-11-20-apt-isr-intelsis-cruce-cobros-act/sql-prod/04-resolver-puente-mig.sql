/*
  Change: apt-isr-intelsis-cruce-cobros-act
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok explicito del desarrollador (grupo de carga: lotes carga-NNN.sql + este script).
  Se corre una vez, despues de cargar TMP_ISR_INTELSIS. Idempotente: se puede repetir.
  Escribe solo en TMP_ISR_INTELSIS.
  Busca por MIG_CONTRATO.MOVID (indice IDX_MIG_CONTRATOMO) y confirma con el contrato completo
  normalizado. MIG_CANT_COINCIDENTES > 1 marca MOVID repetidos (ambiguo: MIG_ID toma el menor ID).
*/

UPDATE TMP_ISR_INTELSIS T
SET T.MIG_ID = (SELECT MIN(MC.ID)
                FROM MIG_CONTRATO MC
                WHERE MC.MOVID = T.MOVID_EXCEL
                  AND UPPER(TRIM(MC.CONTRATO)) = T.CONTRATO_NORM),
    T.MIG_CANT_COINCIDENTES = (SELECT COUNT(*)
                               FROM MIG_CONTRATO MC
                               WHERE MC.MOVID = T.MOVID_EXCEL
                                 AND UPPER(TRIM(MC.CONTRATO)) = T.CONTRATO_NORM);
