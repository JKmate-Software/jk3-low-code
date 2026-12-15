/*
  Change: apt-isr-intelsis-cruce-importes
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok propio del desarrollador. Limpieza final de TODOS los objetos TMP_ del cruce ISR: los de
  este change y los heredados de apt-isr-intelsis-cruce-cobros-act (design D1 y D8), en orden
  inverso de dependencias. 21 sentencias del cruce ISR (28 en total, ver abajo).
  Se ejecuta desde apt-limpieza-fin-excepcion-tepic-prod (task 3.3), con change: "apt-limpieza-fin-excepcion-tepic-prod".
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
  Agregadas 2026-11-24 (a pedido del desarrollador, para tener una sola lista de limpieza de tepic-prod):
    - DIOT: los 4 SP TMP_CORREGIR_* de db-scripts/exportar_diot/otras-bases/ (tasa 0 proveedor,
      IVA construccion, IVA facturas por articulo, IVA lote por articulo). Sin dependientes.
    - Tarea 6933 (apt-tarea-6933-traslados-anticipos-duplicados, tasks 7.1/7.2): PROC_FIX_TRASLADOS_ANT_CLI,
      FIX_TRASL_ANT_CLI_RESP y FIX_TRASL_ANT_CLI_CASOS, en ese orden (el SP depende de las dos tablas).
      Solo despues de la task 6.2 (re-simulacion con los SP en tepic-prod) y de que contabilidad
      registre los asientos (7.1). El listado ya esta exportado en
      docs/explorations/tarea-6933-traslados-anticipos-listado-contable.md (y .pdf). Reversion de datos
      (fix-traslados-ant-cli-revertir.sql) deja de ser posible al borrar FIX_TRASL_ANT_CLI_RESP.
    No incluidos (existen en tepic-prod, origen no documentado en el repo): TMP_CORREGIR_MONTOS_CUOTAS,
    TMP_CORREGIR_USADO_COMP.
  Total: 28 sentencias.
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

-- DIOT
DROP PROCEDURE TMP_CORREGIR_TASA0_PROVEEDOR;

DROP PROCEDURE TMP_CORREGIR_IVA_CONSTRUCCION;

DROP PROCEDURE TMP_CORREGIR_IVA_FACTURAS_ART;

DROP PROCEDURE TMP_CORREGIR_IVA_LOTE_ART;

-- Tarea 6933 (despues de las tasks 6.2 y 7.1 del change)
DROP PROCEDURE PROC_FIX_TRASLADOS_ANT_CLI;

DROP TABLE FIX_TRASL_ANT_CLI_RESP;

DROP TABLE FIX_TRASL_ANT_CLI_CASOS;
