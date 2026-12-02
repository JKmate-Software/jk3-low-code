-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 1.10 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 1.10 | Destino: DESARROLLO
   Script 11: PROC_LIST_PEND_ACT_MONTO_TPAGO (NUEVO, publico, lo invoca la funcion externa
   LINKS_TPAGOS con ACCION = "PROCESAR_PENDIENTES"). Items de la cola a procesar (design.md D9).
   Requiere el script 08.

   Inverso:
     DROP PROCEDURE PROC_LIST_PEND_ACT_MONTO_TPAGO;
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_PEND_ACT_MONTO_TPAGO (
    P_COD_LOTE INTEGER
)
RETURNS (
    COD_ACT_MONTO_TPAGO INTEGER,
    COD_LOTE INTEGER,
    COD_LINK_TPAGO INTEGER,
    COD_CONFIGURACION INTEGER,
    LINK_ALIAS VARCHAR(20),
    ESTADO VARCHAR(30)
)
AS
BEGIN
  /* Nombre: PROC_LIST_PEND_ACT_MONTO_TPAGO
     Descripcion: items de ACT_MONTOS_TPAGOS que hay que procesar contra Bancard, del lote
       P_COD_LOTE o de todos los lotes si viene NULL (boton "Reprocesar pendientes"):
       - los PENDIENTE;
       - los EN_PROCESO tomados hace mas de 10 minutos (el proceso se corto: reenviar el mismo
         monto a Bancard es inocuo).
       Listado: sin contrato RESULTADO/MENSAJE_ERROR. No modifica datos: cada item se toma con
       PROC_SET_ACT_MONTO_TPAGO_INI, que es el que evita procesarlo dos veces.
     Ultima modificacion: 2026-11-25 - change dencinaodo-tpagos-validar-montos-contrato */
  FOR
    SELECT A.COD_ACT_MONTO_TPAGO, A.COD_LOTE, A.COD_LINK_TPAGO, A.COD_CONFIGURACION, A.LINK_ALIAS, A.ESTADO
    FROM ACT_MONTOS_TPAGOS A
    WHERE (A.ESTADO = 'PENDIENTE'
           OR (A.ESTADO = 'EN_PROCESO'
               AND COALESCE(A.FECHA_HORA_PROCESO, A.FECHA_HORA) < DATEADD(-10 MINUTE TO CURRENT_TIMESTAMP)))
      AND (:P_COD_LOTE IS NULL OR A.COD_LOTE = :P_COD_LOTE)
    ORDER BY A.COD_ACT_MONTO_TPAGO
    INTO :COD_ACT_MONTO_TPAGO, :COD_LOTE, :COD_LINK_TPAGO, :COD_CONFIGURACION, :LINK_ALIAS, :ESTADO
  DO
    SUSPEND;
END^

SET TERM ; ^
