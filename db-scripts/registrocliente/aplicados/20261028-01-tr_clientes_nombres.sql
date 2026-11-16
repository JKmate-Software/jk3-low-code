-- Change: dm-registrocliente-nombre-desagregado | Task: 2.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-10-28
-- Change: dm-registrocliente-nombre-desagregado
-- Modifica (destructivo sobre objeto existente) TR_CLIENTES_NOMBRES (BEFORE INSERT OR UPDATE de CLIENTES):
--   * Cada parte se normaliza con NULLIF(TRIM(x), ''): una parte vacia ya no deja espacios dobles
--     ni un espacio final (antes NOMBRE_SOLO_DOS quedaba fuera del TRIM).
--   * El total se recorta a 100 caracteres (CLIENTES.NOMBRE VARCHAR(100)); antes fallaba por
--     truncamiento si las cuatro partes superaban ese largo.
--   * Mismo orden que hoy: APELLIDO_SOLO, APELLIDO_MATERNO_SOLO, NOMBRE_SOLO, NOMBRE_SOLO_DOS.
--     Para partes sin '' y total <= 100 el resultado es identico al actual.
-- Encabezado tomado de RDB$TRIGGERS (tipo 17 = BEFORE INSERT OR UPDATE, secuencia 1), no de
-- extract_ddl, que lo devuelve mal.
-- Rollback: rollback/01-tr_clientes_nombres-rollback.sql

SET TERM ^ ;

CREATE OR ALTER TRIGGER TR_CLIENTES_NOMBRES FOR CLIENTES
ACTIVE BEFORE INSERT OR UPDATE POSITION 1
AS
/*
  Nombre: TR_CLIENTES_NOMBRES
  Descripcion: Arma CLIENTES.NOMBRE como apellido paterno, apellido materno, primer nombre y
               segundo nombre, omitiendo partes nulas o vacias, recortado a 100 caracteres.
  Ultima modificacion: 2026-10-28 - dm-registrocliente-nombre-desagregado (partes vacias y tope 100)
*/
BEGIN
  NEW.NOMBRE = SUBSTRING(TRIM(
                  COALESCE(NULLIF(TRIM(NEW.APELLIDO_SOLO), ''), '')
               || COALESCE(' ' || NULLIF(TRIM(NEW.APELLIDO_MATERNO_SOLO), ''), '')
               || COALESCE(' ' || NULLIF(TRIM(NEW.NOMBRE_SOLO), ''), '')
               || COALESCE(' ' || NULLIF(TRIM(NEW.NOMBRE_SOLO_DOS), ''), '')
               ) FROM 1 FOR 100);
END^

SET TERM ; ^
