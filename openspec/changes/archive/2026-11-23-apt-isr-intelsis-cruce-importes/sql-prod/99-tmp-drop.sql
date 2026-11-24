/*
  Change: apt-isr-intelsis-cruce-importes
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok propio del desarrollador. Limpieza final de TODOS los objetos TMP_ del cruce ISR: los de
  este change y los heredados de apt-isr-intelsis-cruce-cobros-act (design D1 y D8), en orden
  inverso de dependencias. 21 sentencias.
  Agregadas 2026-11-23 (tarea 6904, apt-tarea-6904-isr-cfdi-por-articulo, a pedido del desarrollador):
  TMP_ISR_V2_EXCEL y TMP_ISR_V2_JK (cruce del Excel "Depurado"; equivalen a workspace/ISR/carga-v2/99-drop.sql).
  Incluye PROC_COBROS_ACT (decision del desarrollador, 2026-11-22): lo reemplaza
  PROC_CONSULTA_ISR_TEPIC (apt-proc-consulta-isr-tepic), que tiene la misma firma. No tiene
  dependientes (RDB$DEPENDENCIES) ni consumidores (JKMT_DONDE_SE_USA). Respaldo:
  99-rollback-proc-cobros-act.sql.
  Antes de correrlo:
    - copiar al documento de diferencias el contenido de TMP_CRUCE_ISR_CORRIDAS;
    - exportar TMP_CUOTAS_INFLADAS (respaldo del rollback de correcciones/01-cuotas-infladas-migracion);
    - TMP_ISR_AJUSTES ya esta copiada en ISR_AJUSTES (apt-proc-consulta-isr-tepic, 3.444 filas
      verificadas por concepto); exportarla es opcional.
  TMP_PROC_COBROS_ACT (v10) depende de TMP_ABONOS_MIG_MOV y TMP_ISR_AJUSTES: se dropea antes.
  Ejecucion por MCP: una sentencia por llamada a execute-query, en este orden.
*/

DROP PROCEDURE PROC_COBROS_ACT;

DROP PROCEDURE TMP_REGENERAR_COBROS_ACT;

DROP PROCEDURE TMP_CRUCE_IMPORTES;

DROP PROCEDURE TMP_EMPAREJAR_ISR;

DROP PROCEDURE TMP_PROC_COBROS_ACT;

DROP PROCEDURE TMP_CRUCE_ISR;

DROP TABLE TMP_ISR_AJUSTES;

DROP TABLE TMP_ABONOS_MIG_MOV;

DROP TABLE TMP_ABONOS_MIG_DELTA;

DROP TABLE TMP_ABONOS_MIG_CUOTA;

DROP TABLE TMP_ABONOS_MIG_CONTRATO;

DROP TABLE TMP_ABONOS_MIG_ANIO;

DROP TABLE TMP_CUOTAS_INFLADAS;

DROP TABLE TMP_CRUCE_IMP_HIST;

DROP TABLE TMP_ISR_PAR;

DROP TABLE TMP_CRUCE_ISR_HIST;

DROP TABLE TMP_CRUCE_ISR_CORRIDAS;

DROP TABLE TMP_COBROS_ACT_RES;

DROP TABLE TMP_ISR_INTELSIS;

DROP TABLE TMP_ISR_V2_EXCEL;

DROP TABLE TMP_ISR_V2_JK;
