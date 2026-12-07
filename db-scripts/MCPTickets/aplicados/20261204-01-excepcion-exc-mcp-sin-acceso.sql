-- Change: apc-mcp-tickets-acceso-por-perfil | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-04
-- Change: apc-mcp-tickets-acceso-por-perfil | Base: DESARROLLO | Origen: workspace/provisorio-acceso-clientes-mcp.sql (aplicado en crear-prod el 2026-11-21)
-- Objeto nuevo en DESARROLLO. Inverso: DROP EXCEPTION EXC_MCP_SIN_ACCESO; (despues de quitar sus usos)
-- Mensaje tomado de crear-prod.

CREATE OR ALTER EXCEPTION EXC_MCP_SIN_ACCESO 'Acceso denegado desde el MCP.';
