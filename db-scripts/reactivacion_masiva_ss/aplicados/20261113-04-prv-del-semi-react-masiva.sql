-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes | Task: 2.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Limpieza de SEMI_REACTIVACION_MASIVA: borra el FILTRO indicado y los analisis de mas de 2 dias.
-- Requiere 03 aplicado.
-- Inverso: DROP PROCEDURE PRV_DEL_SEMI_REACT_MASIVA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_DEL_SEMI_REACT_MASIVA (
    P_FILTRO INTEGER
)
AS
/*
  Nombre: PRV_DEL_SEMI_REACT_MASIVA
  Descripcion: borra las filas de SEMI_REACTIVACION_MASIVA del filtro indicado y las cargadas hace mas de 2 dias.
  Ultima modificacion: 2026-11-13 - ticket 75335.
  Precondiciones: ninguna (P_FILTRO nulo solo limpia lo viejo).
  Postcondiciones: no quedan filas de P_FILTRO ni filas con FECHA_HORA_CARGA de mas de 2 dias.
*/
BEGIN
  DELETE FROM SEMI_REACTIVACION_MASIVA S
  WHERE S.FILTRO = :P_FILTRO
     OR S.FECHA_HORA_CARGA < DATEADD(-2 DAY TO CURRENT_TIMESTAMP);
END^

SET TERM ; ^
