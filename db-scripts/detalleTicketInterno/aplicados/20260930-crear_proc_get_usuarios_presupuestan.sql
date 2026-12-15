-- Change: ba-detalle-ticket-interno-cotizacion-interna
-- Fecha: 2026-09-30
-- Autor: soporte@jkmatesoftware.com.ar
-- Motivo: SP de solo lectura para listar los usuarios habilitados para presupuestar
-- (PUEDE_PRESUPUESTAR = 1), usado por el select "Usuario destino" de la modal "Enviar Cotizacion
-- Interna" en abm/detalleTicketInterno. Nombre: PROC_GET_USUARIOS_PRESUPUESTAN (30 caracteres,
-- dentro del limite de 31 de Firebird). SP nuevo y acotado en vez de agregar la columna a
-- PROC_GET_USUARIOS_ACTIVOS (~12 formularios ya lo consumen) -- ver design.md del change.
-- Depende del script agregar_puede_presupuestar_usuarios.sql (debe aplicarse antes que este).

CREATE OR ALTER PROCEDURE PROC_GET_USUARIOS_PRESUPUESTAN
RETURNS (
    COD_USUARIO INTEGER,
    ALIAS VARCHAR(50)
)
AS
BEGIN
  FOR
    SELECT COD_USUARIO, ALIAS
    FROM USUARIOS
    WHERE PUEDE_PRESUPUESTAR = 1
      AND (FECHA_BAJA IS NULL OR FECHA_BAJA >= 'TODAY')
    ORDER BY ALIAS
    INTO :COD_USUARIO, :ALIAS
  DO
    SUSPEND;
END
