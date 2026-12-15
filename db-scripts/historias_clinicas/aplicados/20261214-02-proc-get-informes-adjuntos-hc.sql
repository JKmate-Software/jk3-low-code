-- Change: rg-caps-hc-eliminar-adjuntos | Task: 2.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-14
-- Base destino: DESARROLLO (alta: el SP no existe en DESARROLLO, solo en CAPS). El mismo cuerpo se
--   aplica a mano en CAPS con otras-bases/caps-informes-adjuntos.sql.
-- Cambios respecto de la version de CAPS: agrega COD_ARCHIVO_INFORME_H_C como ultima salida (clave del
--   archivo, para la baja) y limpia COD_TIPO_INFORME/TIPO_INFORME en cada fila, para que un archivo sin
--   informe asociado no arrastre los valores de la fila anterior. Resto de la firma sin cambios.
-- Inverso en DESARROLLO: DROP PROCEDURE PROC_GET_INFORMES_ADJUNTOS_HC;
-- Requiere: pendientes/00-archivos-informes-hc-columnas-baja.sql aplicado (usa ELIMINADO).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_INFORMES_ADJUNTOS_HC (
    COD_CLIENTE_ENTRA INTEGER
)
RETURNS (
    RUTA                    VARCHAR(200),
    DESCRIPCION             BLOB SUB_TYPE 1,
    RUTA_REAL               VARCHAR(200),
    COD_TIPO_INFORME        INTEGER,
    TIPO_INFORME            VARCHAR(50),
    COD_INFORME_H_C         INTEGER,
    COD_USUARIO             INTEGER,
    COD_PROVEEDOR           INTEGER,
    TITULO                  VARCHAR(100),
    FECHA_INFORME           DATE,
    COD_ARCHIVO_INFORME_H_C INTEGER
)
AS
/*
  Nombre: PROC_GET_INFORMES_ADJUNTOS_HC
  Descripcion: Lista los archivos adjuntos (estudios) activos del cliente, con el tipo y la fecha del
               informe de historia clinica asociado si lo tiene. Excluye los dados de baja
               (ELIMINADO = 1). Lo usa el webservice getInformesAdjuntosXClientes.
  Ultima modificacion: 2026-12-14 - change rg-caps-hc-eliminar-adjuntos: agrega
               COD_ARCHIVO_INFORME_H_C y limpia tipo de informe por fila.
*/
BEGIN
  FOR
      SELECT A.RUTA,
             A.DESCRIPCION,
             A.RUTA_REAL, A.TITULO,
             A.COD_INFORME_H_C, A.COD_USUARIO, A.COD_PROVEEDOR, A.FECHA_CARGA,
             A.COD_ARCHIVO_INFORME_H_C
      FROM ARCHIVOS_INFORMES_H_C A
      WHERE A.COD_CLIENTE = :COD_CLIENTE_ENTRA
        AND COALESCE(A.ELIMINADO, 0) = 0
      INTO :RUTA, :DESCRIPCION, :RUTA_REAL, :TITULO, :COD_INFORME_H_C, :COD_USUARIO,
           :COD_PROVEEDOR, :FECHA_INFORME, :COD_ARCHIVO_INFORME_H_C
  DO
  BEGIN
    COD_TIPO_INFORME = NULL;
    TIPO_INFORME = NULL;

    SELECT I.COD_TIPO_INFORME, T.DESCRIPCION, I.FECHA
    FROM INFORMES_HIST_CLINICAS I
    INNER JOIN TIPOS_INFORMES_H_C T ON T.COD_TIPO_INFORME = I.COD_TIPO_INFORME
    WHERE I.COD_INFORME_H_C = :COD_INFORME_H_C
    INTO :COD_TIPO_INFORME, :TIPO_INFORME, :FECHA_INFORME;

    SUSPEND;
  END
END^

SET TERM ; ^
