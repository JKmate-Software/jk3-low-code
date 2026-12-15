/* ============================================================================
   Nombre:              alter-proc-get-det-asiento-x-cod-rollback.sql
   Descripcion:         ROLLBACK de PROC_GET_DET_ASIENTO_X_COD. Restaura el
                        cuerpo previo al change
                        dm-ingreso-asientos-carga-grilla-detalle: 7 columnas de
                        salida (sin CUENTA/PROVEEDOR/EMPLEADO/CLIENTE), INNER
                        JOIN CUENTAS y filtro con COALESCE.
   Ultima modificacion: 2026-11-03
   Origen:              extract_ddl de jk3-DESARROLLO (procedure), envuelto en
                        SET TERM. Cuerpo ASCII puro, sin literales acentuados.
   ========================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_DET_ASIENTO_X_COD (
    COD_ASIENTO_ENTRA INTEGER,
    ITEM_ENTRA INTEGER
)
RETURNS (
    COD_ASIENTO INTEGER,
    COD_CUENTA INTEGER,
    ITEM INTEGER,
    DEBE NUMERIC(13, 3),
    HABER NUMERIC(13, 3),
    LEYENDA VARCHAR(50),
    CODIGO_DESCRIPCION VARCHAR(100)
)
AS
BEGIN
  FOR
     SELECT DA.COD_ASIENTO, DA.COD_CUENTA, DA.ITEM, DA.DEBE, DA.HABER, DA.LEYENDA ,
     C.CODIGO_DESCRIPCION
     FROM DET_ASIENTOS DA
     INNER JOIN CUENTAS C ON C.COD_CUENTA= DA.COD_CUENTA
     WHERE DA.COD_ASIENTO = COALESCE (:COD_ASIENTO_ENTRA,DA.COD_ASIENTO)
     AND DA.ITEM = COALESCE (:ITEM_ENTRA,DA.ITEM)
     INTO :COD_ASIENTO,:COD_CUENTA,:ITEM,:DEBE,:HABER, :LEYENDA,:CODIGO_DESCRIPCION
   DO
   BEGIN
        SUSPEND;
   END
END^

SET TERM ; ^
