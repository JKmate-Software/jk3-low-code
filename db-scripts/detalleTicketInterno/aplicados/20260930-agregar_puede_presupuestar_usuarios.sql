-- Change: ba-detalle-ticket-interno-cotizacion-interna
-- Fecha: 2026-09-30
-- Autor: soporte@jkmatesoftware.com.ar
-- Motivo: nuevo flag para marcar que usuarios internos estan habilitados para presupuestar. Se usa
-- para ocultar el boton "Asociar presupuesto" en abm/detalleTicketInterno a quien no lo tenga, y
-- para poblar el selector de "Usuario destino" del nuevo boton "Enviar Cotizacion Interna". DEFAULT
-- 0 y sin NOT NULL para no romper filas existentes al migrar (todos los usuarios actuales quedan
-- sin el permiso hasta que se marquen manualmente).

ALTER TABLE USUARIOS ADD PUEDE_PRESUPUESTAR SMALLINT DEFAULT 0;
