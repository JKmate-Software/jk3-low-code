-- Change: pg-recepcion-circuito-precio-final-parcial | Task: 6.5 | Base: futuro-prod | Modo: manual (desarrollador)
--
-- Borra las tablas de respaldo de la corrección. Después de esto ya NO hay rollback posible.
-- Ejecutar solo cuando la corrección esté validada (o tras un ROLLBACK de 01, para poder reintentar).

DROP TABLE BKP_RM_CIRC_DET;
DROP TABLE BKP_RM_CIRC_ALI;
DROP TABLE BKP_RM_CIRC_CAB;

COMMIT;
