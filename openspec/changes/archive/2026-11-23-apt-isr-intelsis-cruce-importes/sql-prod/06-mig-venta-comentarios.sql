/*
  Change: apt-isr-intelsis-cruce-importes (design D6, decision del desarrollador 2026-11-20)
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok explicito del desarrollador. 11 sentencias COMMENT ON (solo metadatos: no cambia datos).
  Contenido: documenta en MIG_VENTA que los importes se migraron de Intelisis inflados x10.000. Se
  decidio NO corregir los datos porque MIG_CUOTAS_PERIODICAS (y variantes), MIG_CUOTAS_3,
  MIG_COMISIONES_TEPIC/2 y JKMT_DAR_DESCU_X_CUOTA_PER ya dividen por 10000 al leerlos.
  Columnas comentadas: las NUMERIC(18,4) con datos (verificadas con muestras: IMPORTE + IMPUESTOS =
  PRECIOTOTAL en la misma escala; IMPORTE/IMPUESTOS contra el Excel de Intelisis). Las NUMERIC(18,4)
  sin datos quedan cubiertas por el comentario de la tabla. DESCUENTOGLOBAL no se comenta: es un
  porcentaje (maximo 10), no esta inflado.
  Estado previo: la tabla y sus columnas no tienen comentario (RDB$DESCRIPTION NULL).
  Inverso: 06-mig-venta-comentarios-rollback.sql (COMMENT ... IS NULL).
  Ejecucion por MCP: una sentencia por llamada a execute-query, en este orden.
*/

COMMENT ON TABLE MIG_VENTA IS 'Copia de la tabla Venta de Intelisis (migracion). ATENCION: las columnas de importe NUMERIC(18,4) (IMPORTE, IMPUESTOS, SALDO, PRECIOTOTAL, etc.) estan infladas x10.000 (diezmilesimos: 350749000.0000 = $35.074,90). Dividir por 10000 al leerlas. Se dejan asi a proposito (2026-11-20): varios SPs ya dividen.';

COMMENT ON COLUMN MIG_VENTA.IMPORTE IS 'Importe sin impuestos, inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';

COMMENT ON COLUMN MIG_VENTA.IMPUESTOS IS 'Impuestos (IVA), inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';

COMMENT ON COLUMN MIG_VENTA.SALDO IS 'Saldo, inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';

COMMENT ON COLUMN MIG_VENTA.PRECIOTOTAL IS 'Precio total (IMPORTE + IMPUESTOS), inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';

COMMENT ON COLUMN MIG_VENTA.DESCUENTOLINEAL IS 'Descuento lineal, inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';

COMMENT ON COLUMN MIG_VENTA.COMISIONTOTAL IS 'Comision total, inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';

COMMENT ON COLUMN MIG_VENTA.COSTOTOTAL IS 'Costo total, inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';

COMMENT ON COLUMN MIG_VENTA.DIFCREDITO IS 'Diferencia de credito, inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';

COMMENT ON COLUMN MIG_VENTA.VICSFCOMISIONART IS 'Comision del articulo, inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';

COMMENT ON COLUMN MIG_VENTA.VICSFSALDOCOMISION IS 'Saldo de comision, inflado x10.000 desde la migracion de Intelisis: dividir por 10000.';
