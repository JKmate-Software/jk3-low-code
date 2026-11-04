-- Change: amo-ver-comp-prov-nro-documento-soporte | Task: 1.2 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-03
/* Change OpenSpec: amo-ver-comp-prov-nro-documento-soporte (Tarea JKmate #6589)
   Agrega NRO_DOCUMENTO_SOPORTE a la salida de PROC_GET_COMP_PROVEEDORES_FIL para mostrarlo en
   GRILLA_COMP_PROV de abm/ver_comprobantes_proveedores (1002011707).
   Parte de la version registrada en
   aplicados/20260915-agregar-tiene-pdf-xml-comp-proveedores.sql (con TIPO_COMPROBANTE, TIENE_PDF,
   TIENE_XML), no de la que esta hoy en DESARROLLO (desfasada, sin esos campos): ver design.md.
   Cambio aditivo: no quita ni renombra parametros ni campos.
   JKMT_DONDE_SE_USA('PROC_GET_COMP_PROVEEDORES_FIL', NULL, NULL, NULL): unico consumidor
   getComprobanteProveedorXFiltrado -> FILTRAR_CLICK de este formulario.
   Inverso: rollback/agregar-nro-documento-soporte-comp-proveedores-rollback.sql
   (DDL vivo extraido antes de aplicar). */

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
    RAZON_SOCIAL VARCHAR(100),
    COD_TIPO_COMPROBANTE INTEGER,
    MODALIDAD_PAGO VARCHAR(17),
    FECHA DATE,
    TOTAL NUMERIC(13, 3),
    DESCP_TIPO_COMPROBANTE VARCHAR(50),
    DESCP_TALONARIO VARCHAR(50),
    COD_COMPROBANTE_PROVEEDOR INTEGER,
    CONCEPTO VARCHAR(50),
    COD_PROVEEDOR INTEGER,
    TIPO_COMPROBANTE VARCHAR(25),
    TIENE_PDF SMALLINT,
    TIENE_XML SMALLINT,
    NRO_DOCUMENTO_SOPORTE INTEGER
)
AS
/* Nombre: PROC_GET_COMP_PROVEEDORES_FIL
   Descripcion: lista comprobantes de proveedores filtrados (numero, fecha, importe, modalidad,
     proveedor, talonarios, tipos de comprobante) entre los tipos autorizados al usuario. Usado por
     el webservice getComprobanteProveedorXFiltrado (abm/ver_comprobantes_proveedores).
   Ultima modificacion: 2026-11-03 - agrega NRO_DOCUMENTO_SOPORTE (Tarea #6589). */
DECLARE VARIABLE ssql VARCHAR(10000);
BEGIN

  ssql =  ' SELECT CP.COD_TALONARIO, CP.NRO_COMPROBANTE, P.RAZON_SOCIAL, CP.COD_TIPO_COMPROBANTE, CP.MODALIDAD_PAGO, ' ||
          ' CP.FECHA, CP.TOTAL, TC.TIPO_COMPROBANTE, TC.DESCRIPCION AS DESCP_TIPO_COMPROBANTE, ' ||
          ' TA.DESCRIPCION AS DESCP_TALONARIO, CP.COD_COMPROBANTE_PROVEEDOR, CP.CONCEPTO, CP.COD_PROVEEDOR, ' ||
          ' CASE WHEN CP.PDF IS NOT NULL THEN 1 ELSE 0 END AS TIENE_PDF, ' ||
          ' CASE WHEN CP.XML IS NOT NULL THEN 1 ELSE 0 END AS TIENE_XML, ' ||
          ' CP.NRO_DOCUMENTO_SOPORTE ' ||
          ' FROM COMPROBANTES_PROVEEDORES CP ' ||
          ' INNER JOIN TIPOS_COMPRO_USU_ASIG TC ON TC.COD_TIPO_COMPROBANTE = CP.COD_TIPO_COMPROBANTE ' ||
          ' AND TC.COD_USUARIO = ' || :COD_USUARIO_ENTRA ||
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
          :TIPO_COMPROBANTE,
          :DESCP_TIPO_COMPROBANTE,
          :DESCP_TALONARIO,
          :COD_COMPROBANTE_PROVEEDOR,
          :CONCEPTO,
          :COD_PROVEEDOR,
          :TIENE_PDF,
          :TIENE_XML,
          :NRO_DOCUMENTO_SOPORTE
  DO
    BEGIN
      SUSPEND;
    END
END^

SET TERM ; ^
