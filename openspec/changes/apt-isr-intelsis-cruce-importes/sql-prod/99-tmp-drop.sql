/*
  Change: apt-isr-intelsis-cruce-importes
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok propio del desarrollador. Limpieza final de TODOS los objetos TMP_ del cruce ISR: los de
  este change y los heredados de apt-isr-intelsis-cruce-cobros-act (design D1 y D8), en orden
  inverso de dependencias. Antes de correrlo, copiar al documento de diferencias el contenido de
  TMP_CRUCE_ISR_CORRIDAS.
  Ejecucion por MCP: una sentencia por llamada a execute-query, en este orden.
*/

DROP PROCEDURE TMP_REGENERAR_COBROS_ACT;

DROP PROCEDURE TMP_CRUCE_IMPORTES;

DROP PROCEDURE TMP_EMPAREJAR_ISR;

DROP PROCEDURE TMP_PROC_COBROS_ACT;

DROP PROCEDURE TMP_CRUCE_ISR;

DROP TABLE TMP_CUOTAS_INFLADAS;

DROP TABLE TMP_CRUCE_IMP_HIST;

DROP TABLE TMP_ISR_PAR;

DROP TABLE TMP_CRUCE_ISR_HIST;

DROP TABLE TMP_CRUCE_ISR_CORRIDAS;

DROP TABLE TMP_COBROS_ACT_RES;

DROP TABLE TMP_ISR_INTELSIS;
