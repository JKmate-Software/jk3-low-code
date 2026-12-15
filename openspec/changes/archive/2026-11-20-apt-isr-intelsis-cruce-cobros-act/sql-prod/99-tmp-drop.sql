/*
  Change: apt-isr-intelsis-cruce-cobros-act
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok propio del desarrollador. Limpieza final (y rollback en cualquier momento):
  elimina todos los objetos TMP_ del change, en orden inverso de dependencias.
  Ejecucion por MCP: una sentencia por llamada a execute-query, en este orden.
*/

DROP PROCEDURE TMP_REGENERAR_COBROS_ACT;

/* Solo si se creo durante el ciclo (design D2b); si no existe, saltear esta sentencia */
DROP PROCEDURE TMP_PROC_COBROS_ACT;

DROP PROCEDURE TMP_CRUCE_ISR;

DROP TABLE TMP_CRUCE_ISR_HIST;

DROP TABLE TMP_CRUCE_ISR_CORRIDAS;

DROP TABLE TMP_COBROS_ACT_RES;

DROP TABLE TMP_ISR_INTELSIS;
