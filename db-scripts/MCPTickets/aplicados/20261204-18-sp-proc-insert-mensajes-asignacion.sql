-- Change: apc-mcp-tickets-acceso-por-perfil | Task: 3.13 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-04
-- Change: apc-mcp-tickets-acceso-por-perfil | Seccion 4.12 del script | Base: DESARROLLO | Rollback: rollback/18-sp-proc-insert-mensajes-asignacion-rollback.sql
-- Codigo actual de DESARROLLO + bloque MCP (workspace/provisorio-acceso-clientes-mcp.sql).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INSERT_MENSAJES_ASIGNACION (
    COD_ASIGNACION_JK3 INTEGER,
    COD_DESARROLLADOR INTEGER,
    COD_USUARIO INTEGER,
    COD_CATEGORIA_MENSAJE INTEGER,
    MENSAJE_ASIGNACION BLOB SUB_TYPE TEXT,
    FECHA_HORA_CREO TIMESTAMP
)
RETURNS (
    RESULTADO INTEGER,
    MENSAJE VARCHAR(100)
)
AS
BEGIN
  EXECUTE PROCEDURE PROC_VALIDA_ACCESO_MCP('TAREA_COMPANERO', NULL, :COD_ASIGNACION_JK3); -- PROVISORIO MCP

    INSERT INTO MENSAJES_ASIGNACION
    (
		COD_ASIGNACION_JK3           ,
		COD_DESARROLLADOR            ,
		COD_USUARIO					 ,
		COD_CATEGORIA_MENSAJE 		 ,
		MENSAJE                    	 ,
		FECHA_HORA_CREO
     )
     VALUES
     (
        :COD_ASIGNACION_JK3         ,
		:COD_DESARROLLADOR          ,
		:COD_USUARIO				,
		:COD_CATEGORIA_MENSAJE 		,
		:MENSAJE_ASIGNACION                    ,
		:FECHA_HORA_CREO
) ;

RESULTADO=1;
MENSAJE = '';
SUSPEND;
END^

SET TERM ; ^
