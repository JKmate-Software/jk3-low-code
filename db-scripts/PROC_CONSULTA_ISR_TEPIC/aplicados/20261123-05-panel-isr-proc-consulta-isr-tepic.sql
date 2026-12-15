-- Change: apt-proc-consulta-isr-tepic | Task: 5.1 | Tarea 6893 / Ticket 72215 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-23
/*
  Base destino: tepic-prod (excepcion trabajo-en-tepic-prod). Pedido explicito del desarrollador.
  2 sentencias: el panel 913 "ISR" (PANELES) y su webservice 111741876 (METODOS_WEBSERVICES) pasan
  de PROC_COBROS_ACT a PROC_CONSULTA_ISR_TEPIC (misma firma y mismas columnas de salida). Los
  parametros del ws (FECHA_HASTA, FECHA_CORTE) no cambian.
  El ws se actualiza por UPDATE directo porque la tool modificar_webservice de jk3-TEPIC escribe en
  JARDINESTEPICDEV, no en tepic-prod. En tepic-prod el ws tiene una sola fila (COD_MODIFICACION 1).
  En dev el ws sigue con PROC_COBROS_ACT (version 3, revertida a mano el 2026-11-23): el SP nuevo
  todavia no existe ahi y el cambio llega con la migracion al terminar la excepcion.

  Rollback:
    UPDATE PANELES SET CONSULTA_SQL = 'Select *' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
      'From PROC_COBROS_ACT(:FECHA_HASTA, :FECHA_CORTE)' WHERE COD_PANEL = 913;
    UPDATE METODOS_WEBSERVICES SET NOMBRE = 'PROC_COBROS_ACT',
      SSQL = 'Select * From PROC_COBROS_ACT(@FECHA_HASTA, @FECHA_CORTE) P' || ASCII_CHAR(13) ||
      ASCII_CHAR(10) || 'ORDER BY P.FECHA_DE_VENTA, P.CONTRATO'
    WHERE COD_METODO_WEBSERVICE = 111741876;

  Verificacion (OK 2026-11-23): PANELES 913 y METODOS_WEBSERVICES 111741876 nombran
  PROC_CONSULTA_ISR_TEPIC; SELECT FIRST 1 ... FROM PROC_CONSULTA_ISR_TEPIC('2025-12-31','2024-12-31')
  devuelve filas.
*/

UPDATE PANELES
SET CONSULTA_SQL = 'Select *' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
  'From PROC_CONSULTA_ISR_TEPIC(:FECHA_HASTA, :FECHA_CORTE)'
WHERE COD_PANEL = 913;

UPDATE METODOS_WEBSERVICES
SET NOMBRE = 'PROC_CONSULTA_ISR_TEPIC',
    SSQL = 'Select * From PROC_CONSULTA_ISR_TEPIC(@FECHA_HASTA, @FECHA_CORTE) P' ||
      ASCII_CHAR(13) || ASCII_CHAR(10) || 'ORDER BY P.FECHA_DE_VENTA, P.CONTRATO'
WHERE COD_METODO_WEBSERVICE = 111741876;
