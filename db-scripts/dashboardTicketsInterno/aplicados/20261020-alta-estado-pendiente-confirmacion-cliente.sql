-- Change: flc-estados-accionables-tickets | Task: 2.1 | Server: manual | Aplicado: 2026-10-20
-- Alta de catálogo: nuevo estado cliente-visible PENDIENTE DE CONFIRMACIÓN DEL CLIENTE.
-- COD_ESTADO_RECLAMO se deja NULL: CRE_ESTADOS_RECLAMOS (BEFORE INSERT) lo asigna via
-- GEN_ID(GEN_ESTADOS_RECLAMOS, 1) -- hoy en 7, el próximo libre real es 8 (no 9: el explore
-- inicial no vio que 8 ya estaba libre entre el 7 y el bloque 100/101).
-- No es destructivo (INSERT de catálogo nuevo) -> no lleva rollback aparte (ver db-scripts/README.md);
-- el DELETE inverso, por si hace falta deshacerlo antes de aplicar en otro ambiente:
--   DELETE FROM ESTADOS_RECLAMOS WHERE ESTADO = 'PENDIENTE DE CONFIRMACIÓN DEL CLIENTE';

INSERT INTO ESTADOS_RECLAMOS (COD_ESTADO_RECLAMO, ESTADO, FINALIZADO, EN_TRAMITE, INICIADO)
VALUES (NULL, 'PENDIENTE DE CONFIRMACIÓN DEL CLIENTE', 0, 0, 0);
