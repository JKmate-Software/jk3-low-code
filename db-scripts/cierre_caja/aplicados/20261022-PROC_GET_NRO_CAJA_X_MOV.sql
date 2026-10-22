-- Change: rg-ticket-75101-cierre-caja-titulo-reporte | Task: 1.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-10-22
/*
  Nombre: PROC_GET_NRO_CAJA_X_MOV
  Descripción: Dado el COD_MOVIMIENTO de una cuenta de caja (MOVIMIENTOS_CAJAS), devuelve el
    NUMERO_CAJA de esa apertura y el alias del usuario de caja (USUARIOS.ALIAS), para armar el título
    del reporte CR_ConsultaCaja_JK3 que emite Cierre Caja Jk3 (1111210249) al cerrar. Solo lectura.
    Contrato RESULTADO/MENSAJE_ERROR: RESULTADO = 0 si el movimiento no existe o no se informó.
  Última modificación: 2026-10-22 - change OpenSpec rg-ticket-75101-cierre-caja-titulo-reporte (ticket JKmate #75101)
  Rollback: DROP PROCEDURE PROC_GET_NRO_CAJA_X_MOV;
    (antes, quitar el link del webservice PROC_GET_NRO_CAJA_X_MOV de 1111210249)
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_NRO_CAJA_X_MOV (
    P_COD_MOVIMIENTO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    NUMERO_CAJA INTEGER,
    USUARIO_CAJA VARCHAR(50)
)
AS
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';
  NUMERO_CAJA = NULL;
  USUARIO_CAJA = NULL;

  IF (:P_COD_MOVIMIENTO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No se informó el movimiento de caja.';
    SUSPEND;
    EXIT;
  END

  SELECT MC.NUMERO_CAJA, U.ALIAS
  FROM MOVIMIENTOS_CAJAS MC
  LEFT JOIN USUARIOS U ON U.COD_USUARIO = MC.COD_USUARIO
  WHERE MC.COD_MOVIMIENTO = :P_COD_MOVIMIENTO
  INTO :NUMERO_CAJA, :USUARIO_CAJA;

  IF (ROW_COUNT = 0) THEN
    MENSAJE_ERROR = 'No existe el movimiento de caja ' || :P_COD_MOVIMIENTO || '.';
  ELSE
    RESULTADO = 1;

  SUSPEND;
END^

SET TERM ; ^
