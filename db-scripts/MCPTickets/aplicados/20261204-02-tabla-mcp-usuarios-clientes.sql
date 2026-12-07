-- Change: apc-mcp-tickets-acceso-por-perfil | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-04
-- Change: apc-mcp-tickets-acceso-por-perfil | Base: DESARROLLO | Origen: workspace/provisorio-acceso-clientes-mcp.sql (aplicado en crear-prod el 2026-11-21)
-- Seccion 1. Objeto nuevo. Inverso: DROP TABLE MCP_USUARIOS_CLIENTES; (despues de 03 y 04)

/* ============================================================================
   1. Tabla de relacion usuario desarrollador -> cliente
   No se reusa CLIENTES_USUARIOS: esa tabla es de los usuarios que piden tickets
   en nombre del cliente (perfil 2); esta es de los desarrolladores que los
   resuelven (perfil 1). Una misma persona puede tener un usuario en cada una.
   ========================================================================== */

CREATE TABLE MCP_USUARIOS_CLIENTES (
  COD_USUARIO INTEGER NOT NULL,
  COD_CLIENTE INTEGER NOT NULL,
  CONSTRAINT PK_MCP_USUARIOS_CLIENTES PRIMARY KEY (COD_USUARIO, COD_CLIENTE),
  CONSTRAINT FK_MCP_USU_CLI_USUARIOS FOREIGN KEY (COD_USUARIO) REFERENCES USUARIOS (COD_USUARIO),
  CONSTRAINT FK_MCP_USU_CLI_CLIENTES FOREIGN KEY (COD_CLIENTE) REFERENCES CLIENTES (COD_CLIENTE)
);

COMMENT ON TABLE MCP_USUARIOS_CLIENTES IS
  'PROVISORIO MCP: clientes cuyos tickets gestiona un usuario desarrollador externo (DE_CREAR=1, PROPIO=0).';

COMMIT;
