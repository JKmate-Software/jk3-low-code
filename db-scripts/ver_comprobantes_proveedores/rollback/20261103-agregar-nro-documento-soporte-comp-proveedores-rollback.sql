/*
  ROLLBACK de: db-scripts/ver_comprobantes_proveedores/pendientes/agregar-nro-documento-soporte-comp-proveedores.sql
  Change: amo-ver-comp-prov-nro-documento-soporte | Task: 1.1
  Estado previo de PROC_GET_COMP_PROVEEDORES_FIL, extraido de DESARROLLO el 2026-11-03 con
  extract_ddl de jk3-DESARROLLO (no con isql -x: requeria la password de la base en la linea de
  comandos). Cuerpo solo ASCII: no depende del charset de ejecucion.
  OJO: es la version desfasada de DESARROLLO (sin TIPO_COMPROBANTE/TIENE_PDF/TIENE_XML, ver design.md
  del change). Aplicarlo devuelve DESARROLLO a ese estado: los botones Ver PDF/Ver XML de
  GRILLA_COMP_PROV vuelven a no aparecer. No sirve como rollback para una base de cliente que tenga
  la version de aplicados/20260915-agregar-tiene-pdf-xml-comp-proveedores.sql.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_COMP_PROVEEDORES_FIL (
    COD_USUARIO_ENTRA INTEGER,
    NRO_COMPROBANTE_DESDE CHAR(15),
    NRO_COMPROBANTE_HASTA CHAR(15),
    FECHA_DESDE DATE,
    FECHA_HASTA DATE,
    IMPORTE_DESDE NUMERIC(13, 3),
    IMPORTE_HASTA NUMERIC(13, 3),
    MODALIDAD_PAGO_ENTRA VARCHAR(17),
    COD_PROVEEDOR_ENTRA INTEGER,
    COD_TALONARIOS VARCHAR(1000),
    COD_TIPO_COMPROBANTES VARCHAR(1000)
)
RETURNS (
    COD_TALONARIO INTEGER,
    NRO_COMPROBANTE CHAR(15),
    RAZON_SOCIAL VARCHAR(50),
    COD_TIPO_COMPROBANTE INTEGER,
    MODALIDAD_PAGO VARCHAR(17),
    FECHA DATE,
    TOTAL NUMERIC(13, 3),
    DESCP_TIPO_COMPROBANTE VARCHAR(50),
    DESCP_TALONARIO VARCHAR(50),
    COD_COMPROBANTE_PROVEEDOR INTEGER,
    CONCEPTO VARCHAR(50),
    COD_PROVEEDOR INTEGER
)
AS
DECLARE VARIABLE ssql VARCHAR(1000);
BEGIN

  ssql =  ' SELECT CP.COD_TALONARIO, CP.NRO_COMPROBANTE, P.RAZON_SOCIAL, CP.COD_TIPO_COMPROBANTE, CP.MODALIDAD_PAGO, ' ||
          ' CP.FECHA, CP.TOTAL, TC.DESCRIPCION AS DESCP_TIPO_COMPROBANTE, ' ||
          ' TA.DESCRIPCION AS DESCP_TALONARIO, CP.COD_COMPROBANTE_PROVEEDOR, CP.CONCEPTO, CP.COD_PROVEEDOR ' ||
          ' FROM COMPROBANTES_PROVEEDORES CP ' ||
          ' INNER JOIN TIPOS_COMP_USUARIOS_ASIG(' || :COD_USUARIO_ENTRA || ') TC ' ||
          ' ON CP.COD_TIPO_COMPROBANTE = TC.COD_TIPO_COMPROBANTE ' ||
          ' LEFT OUTER JOIN TALONARIOS TA ON CP.COD_TALONARIO = TA.COD_TALONARIO ' ||
          ' LEFT OUTER JOIN PROVEEDORES P ON CP.COD_PROVEEDOR = P.COD_PROVEEDOR ' ||
          ' WHERE CP.COD_COMPROBANTE_PROVEEDOR IS NOT NULL ' ;

            IF (:NRO_COMPROBANTE_DESDE IS NOT NULL) THEN
            BEGIN
                ssql = ssql || ' AND CP.NRO_COMPROBANTE >= ''' || :NRO_COMPROBANTE_DESDE ||''' ';
            END

            IF (:NRO_COMPROBANTE_HASTA IS NOT NULL) THEN
            BEGIN
                ssql =  ssql || ' AND CP.NRO_COMPROBANTE  <= ''' || :NRO_COMPROBANTE_HASTA ||''' ';
            END

            IF (:FECHA_DESDE IS NOT NULL) THEN
            BEGIN
                ssql = ssql || ' AND CP.FECHA >= ''' || :FECHA_DESDE ||''' ';
            END

            IF (:FECHA_HASTA IS NOT NULL) THEN
            BEGIN
                ssql = ssql || ' AND CP.FECHA <= ''' || :FECHA_HASTA ||''' ';
            END

            IF (:IMPORTE_DESDE IS NOT NULL) THEN
            BEGIN
                ssql = ssql || ' AND CP.TOTAL >= ''' || :IMPORTE_DESDE ||''' ';
            END

            IF (:IMPORTE_HASTA IS NOT NULL) THEN
            BEGIN
                ssql = ssql || ' AND CP.TOTAL <= ''' || :IMPORTE_HASTA ||''' ';
            END

            IF (:MODALIDAD_PAGO_ENTRA IS NOT NULL) THEN
            BEGIN
                ssql = ssql || ' AND CP.MODALIDAD_PAGO = ''' || :MODALIDAD_PAGO_ENTRA ||''' ';
            END

            IF (:COD_PROVEEDOR_ENTRA IS NOT NULL) THEN
            BEGIN
                ssql = ssql || ' AND CP.COD_PROVEEDOR = ''' || :COD_PROVEEDOR_ENTRA ||''' ';
            END

            IF (:COD_TALONARIOS IS NOT NULL) THEN
            BEGIN
              ssql = ssql || ' AND CP.COD_TALONARIO IN (' || :COD_TALONARIOS || ') ' ;
            END

            IF (:COD_TIPO_COMPROBANTES IS NOT NULL) THEN
            BEGIN
              ssql = ssql || ' AND CP.COD_TIPO_COMPROBANTE IN (' || :COD_TIPO_COMPROBANTES || ') ' ;
            END

  FOR
   EXECUTE STATEMENT ssql
    INTO  :COD_TALONARIO,
          :NRO_COMPROBANTE,
          :RAZON_SOCIAL,
          :COD_TIPO_COMPROBANTE,
          :MODALIDAD_PAGO,
          :FECHA,
          :TOTAL,
          :DESCP_TIPO_COMPROBANTE,
          :DESCP_TALONARIO,
          :COD_COMPROBANTE_PROVEEDOR,
          :CONCEPTO,
          :COD_PROVEEDOR
  DO
    BEGIN
      SUSPEND;
    END
END^

SET TERM ; ^
