-- Change: dm-ticket-75480-ocultar-cat-mensajes-cliente | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-30
-- Change: dm-ticket-75480-ocultar-cat-mensajes-cliente | Tarea JKmate #6975 | Ticket JKmate #75480
-- Objeto: PROC_GET_MENSAJES_CLIENTES (misma firma y columnas de salida). Requiere 01-cat-mensaje-oculta-en-mensajes-cliente.sql.
-- Respaldo: rollback/02-proc-get-mensajes-clientes-ocultar-categorias-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_MENSAJES_CLIENTES (
    COD_CLIENTE_ENTRA INTEGER
)
RETURNS (
    COD_MENSAJE INTEGER,
    MENSAJE BLOB SUB_TYPE TEXT,
    FECHA_HORA TIMESTAMP,
    COD_CATEGORIA_MENSAJE INTEGER,
    CATEGORIA VARCHAR(50),
    COD_USUARIO INTEGER,
    USUARIO VARCHAR(50)
)
AS
/*
  Nombre: PROC_GET_MENSAJES_CLIENTES
  Descripcion: Mensajes del cliente (MENSAJES_CLIENTES), del mas nuevo al mas viejo. Omite los de
    categorias con CAT_MENSAJE.OCULTA_EN_MENSAJES_CLIENTE = 1; los mensajes sin categoria se muestran.
  Ultima modificacion: 2026-11-30 - change dm-ticket-75480-ocultar-cat-mensajes-cliente
*/
BEGIN
    FOR
      SELECT MC.COD_MENSAJE_CLIENTE, MC.MENSAJE, MC.FECHA_HORA, MC.COD_CATEGORIA_MENSAJE,
            (SELECT FIRST 1 C.CATEGORIA FROM CAT_MENSAJE C WHERE C.COD_CATEGORIA_MENSAJE = MC.COD_CATEGORIA_MENSAJE),
            MC.COD_USUARIO, U.ALIAS
      FROM MENSAJES_CLIENTES MC
      INNER JOIN CLIENTES E ON E.COD_CLIENTE = MC.COD_CLIENTE
      INNER JOIN USUARIOS U ON U.COD_USUARIO = MC.COD_USUARIO
      WHERE MC.COD_CLIENTE = :COD_CLIENTE_ENTRA
        AND NOT EXISTS (SELECT 1 FROM CAT_MENSAJE CO
                        WHERE CO.COD_CATEGORIA_MENSAJE = MC.COD_CATEGORIA_MENSAJE
                          AND CO.OCULTA_EN_MENSAJES_CLIENTE = 1)
      ORDER BY MC.FECHA_HORA DESC
      INTO :COD_MENSAJE, :MENSAJE, :FECHA_HORA, :COD_CATEGORIA_MENSAJE, :CATEGORIA, :COD_USUARIO, :USUARIO
    DO
    BEGIN
       CATEGORIA = COALESCE(:CATEGORIA, '');

       SUSPEND;
    END
END^

SET TERM ; ^
