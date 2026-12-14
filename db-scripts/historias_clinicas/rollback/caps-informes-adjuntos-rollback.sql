-- Rollback de otras-bases/caps-informes-adjuntos.sql (change rg-caps-hc-eliminar-adjuntos)
-- Base: CAPS (testing-caps y, si se aplico, produccion de CAPS). Lo corre el desarrollador A MANO.
-- Estado previo leido de testing-caps el 2026-12-14 (RDB$PROCEDURE_SOURCE y
--   RDB$PROCEDURE_PARAMETERS): cuerpos textuales; la cabecera de parametros se reconstruyo del
--   catalogo (DESCRIPCION es BLOB SUB_TYPE TEXT; charset y segment size no figuran en el catalogo).
-- Antes de correrlo en produccion, confirmar contra la produccion que el cuerpo previo era el mismo.
-- Nota: si el webservice PROC_DAR_BAJA_ARCHIVOS_INF_HC ya esta publicado en CAPS, volver a la version
--   vieja del SP lo deja leyendo MENSAJE_ERROR inexistente: quitar antes el boton del formulario.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_INFORMES_ADJUNTOS_HC (
    COD_CLIENTE_ENTRA INTEGER
)
RETURNS (
    RUTA              VARCHAR(200),
    DESCRIPCION       BLOB SUB_TYPE 1,
    RUTA_REAL         VARCHAR(200),
    COD_TIPO_INFORME  INTEGER,
    TIPO_INFORME      VARCHAR(50),
    COD_INFORME_H_C   INTEGER,
    COD_USUARIO       INTEGER,
    COD_PROVEEDOR     INTEGER,
    TITULO            VARCHAR(100),
    FECHA_INFORME     DATE
)
AS
BEGIN
  FOR
      SELECT A.RUTA,
             A.DESCRIPCION,
             A.RUTA_REAL      , A.TITULO,
             A.COD_INFORME_H_C, A.COD_USUARIO, A.COD_PROVEEDOR, A.FECHA_CARGA
      FROM ARCHIVOS_INFORMES_H_C A
      WHERE A.COD_CLIENTE = :COD_CLIENTE_ENTRA
        AND cOALESCE(A.ELIMINADO,0) = 0
      INTO :RUTA, :DESCRIPCION, :RUTA_REAL, :TITULO, :COD_INFORME_H_C  , :COD_USUARIO,
      :COD_PROVEEDOR, :FECHA_INFORME
  DO
  BEGIN

    SELECT I.COD_TIPO_INFORME, T.DESCRIPCION, I.FECHA
    FROM INFORMES_HIST_CLINICAS I
    INNER JOIN TIPOS_INFORMES_H_C T ON T.COD_TIPO_INFORME = I.COD_TIPO_INFORME
    WHERE I.COD_INFORME_H_C = :COD_INFORME_H_C
    INTO :COD_TIPO_INFORME , :TIPO_INFORME, :FECHA_INFORME ;

    SUSPEND;
  END
END^

CREATE OR ALTER PROCEDURE PROC_DAR_BAJA_ARCHIVOS_INF_HC (
    PCOD_ARCHIVO_INFORME_H_C INTEGER,
    PCOD_USUARIO             INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE   VARCHAR(50)
)
AS
BEGIN
  UPDATE ARCHIVOS_INFORMES_H_C HC SET HC.ELIMINADO=1, HC.COD_USUARIO_ELIMINA=:PCOD_USUARIO
  WHERE COD_ARCHIVO_INFORME_H_C = :PCOD_ARCHIVO_INFORME_H_C;

  RESULTADO=1;
  SUSPEND;
END^

SET TERM ; ^
