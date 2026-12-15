-- Change: ap-tarea-7220-alicuota-sin-neto-gravado | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-14
/*
  Change: ap-tarea-7220-alicuota-sin-neto-gravado (Tarea JKmate #7220)
  Objeto: PROC_GET_SEMI_COMP_PROV_NUEVA_A (CREATE OR ALTER de un SP existente)
  Cambio: si la linea no tiene neto gravado (NETO 0 o null) la base propuesta es el TOTAL de la linea;
          nuevo campo de salida SIN_NETO_GRAVADO al final.
  Rollback: db-scripts/ordenescompra/rollback/PROC_GET_SEMI_COMP_PROV_NUEVA_A-rollback.sql
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_SEMI_COMP_PROV_NUEVA_A (
    PCOD_COMPROBANTE_PROVEEDOR INTEGER,
    PORDEN_DETALLE INTEGER,
    PCOD_TIPO_ALICUOTA INTEGER
)
RETURNS (
    ERROR VARCHAR(100),
    RESULTADO SMALLINT,
    NETO NUMERIC(18, 3),
    MONTO_IVA NUMERIC(18, 3),
    TIPO_MONTO VARCHAR(10),
    PORCENTAJE NUMERIC(18, 3),
    TIPO_ALICUOTA VARCHAR(8),
    ES_PERCEPCION SMALLINT,
    SIN_NETO_GRAVADO SMALLINT
)
AS
/*
  Nombre: PROC_GET_SEMI_COMP_PROV_NUEVA_A
  Descripcion: Valores propuestos para una alicuota nueva de una linea del comprobante de proveedor
               en staging (modal Alicuotas de ordenescompra). Si la linea no tiene neto gravado
               (NETO 0 o null) propone como base el TOTAL de la linea y devuelve SIN_NETO_GRAVADO = 1.
  Ultima modificacion: 2026-12-14 (Tarea JKmate #7220)
*/
DECLARE VARIABLE FECHA DATE;
DECLARE VARIABLE ES_IVA SMALLINT;
DECLARE VARIABLE COD_ALICUOTA INTEGER;
DECLARE VARIABLE SIN_DECIMALES SMALLINT;
DECLARE VARIABLE NETO_LINEA NUMERIC(18, 3);
DECLARE VARIABLE TOTAL_LINEA NUMERIC(18, 3);
BEGIN
--  IMPORTE valor o porcentaje de la alicuota aplicada
--  MONTO_IVA valor calculado, lo que deberia ser
--  IVA_BASE valor modificable; el valor real en el papel

    ERROR='NO SE PUEDEN INGRESAR LAS ALICUOTAS PROVEEDORES';
    RESULTADO=0;
    SIN_NETO_GRAVADO=0;

    SELECT FIRST 1 1 FROM SEMI_DET_COMP_PROV_ALICUOTAS S
    WHERE S.COD_COMPROBANTE_PROVEEDOR=:PCOD_COMPROBANTE_PROVEEDOR AND S.ORDEN_DETALLE=:PORDEN_DETALLE
        AND S.COD_TIPO_ALICUOTA=:PCOD_TIPO_ALICUOTA
    INTO :RESULTADO;
    IF ( :RESULTADO =1 ) THEN
    BEGIN
        ERROR='NO SE DEBE INGRESAR LA NUEVA ALICUOTA, YA EXISTE.';
        SUSPEND;
        EXIT;
    END

    SELECT EXISTE
    FROM PROC_EXISTE_PRECOMPILADOR('FACT_SIN_DECIMAL')
    INTO :SIN_DECIMALES;

    SELECT TA.COD_ALICUOTA_VENTA
    FROM TIPOS_ALICUOTAS TA
    WHERE TA.COD_TIPO_ALICUOTA=:PCOD_TIPO_ALICUOTA
    INTO :COD_ALICUOTA;

    SELECT S.FECHA FROM SEMI_COMPROBANTES_PROVEEDORES S
    WHERE S.COD_COMPROBANTE_PROVEEDOR=:PCOD_COMPROBANTE_PROVEEDOR
    INTO :FECHA;

    FOR
        SELECT D.NETO, D.TOTAL
        FROM SEMI_DET_COMPROBANTES_PROV D
        WHERE D.COD_COMPROBANTE_PROVEEDOR = :PCOD_COMPROBANTE_PROVEEDOR
            AND D.ORDEN = :PORDEN_DETALLE
        INTO :NETO_LINEA, :TOTAL_LINEA
    DO
    BEGIN
        /* Tarea #7220: sin neto gravado, la base propuesta es el total de la linea */
        IF (COALESCE(:NETO_LINEA, 0) <> 0) THEN
            NETO = :NETO_LINEA;
        ELSE
        BEGIN
            NETO = COALESCE(:TOTAL_LINEA, 0);
            SIN_NETO_GRAVADO = 1;
        END

        SELECT A.TIPO_MONTO , A.PORCENTAJE, A.TIPO_ALICUOTA, A.PERCEPCION
        FROM ALICUOTAS_VALIDAS(:FECHA) A
        WHERE A.COD_ALICUOTA = :COD_ALICUOTA
        INTO  :TIPO_MONTO, :PORCENTAJE, :TIPO_ALICUOTA, :ES_PERCEPCION;

        IF(:TIPO_MONTO = 'Porcentaje') THEN
        BEGIN
          MONTO_IVA =  ROUND(:NETO * :PORCENTAJE / 100.00, 2);
        END
        ELSE
        BEGIN
          MONTO_IVA = :PORCENTAJE ;
        END

        IF (:TIPO_ALICUOTA = 'IVA') THEN
          ES_IVA = 1;
        ELSE
          ES_IVA = 0;

    END
    ERROR=NULL;
    RESULTADO=1;

    IF (:SIN_DECIMALES=1) THEN
      MONTO_IVA=TRUNC(:MONTO_IVA);

    SUSPEND;
END^

SET TERM ; ^
