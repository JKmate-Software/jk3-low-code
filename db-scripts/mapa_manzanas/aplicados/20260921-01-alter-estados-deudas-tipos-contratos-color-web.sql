-- Change: rg-mapa-manzanas-modos-mantenimiento-tipos-contrato
-- Agrega COLOR_WEB (hex, analogo a ESTADOS_PARCELA.COLOR_WEB) a las dos tablas
-- que alimentan los nuevos modos de coloreado del mapa de manzanas.

ALTER TABLE ESTADOS_DEUDAS ADD COLOR_WEB VARCHAR(20);

ALTER TABLE TIPOS_CONTRATOS ADD COLOR_WEB VARCHAR(20);
