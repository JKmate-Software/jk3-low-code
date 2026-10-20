-- Manual de prueba dedicado para cubrir el escenario ALCANCE='E' en el spec Playwright
-- mis_manuales.spec.js (task 9.3 de openspec/changes/fl-manuales-onboarding). No reemplaza ni
-- toca al manual piloto real "Funeraria" (COD_MANUAL=1, ALCANCE='U') -- queda aparte para no
-- interferir con ese contenido. Reusa una ayuda ya activa/existente (CB Sucursal, 112346) solo
-- como vinculo de prueba, no se crea contenido de ayuda nuevo.

INSERT INTO MANUALES (NOMBRE, DESCRIPCION, FECHA_CREACION, ALCANCE)
VALUES (
  'E2E Alcance Empresa (Playwright)',
  'Manual de prueba automatizada -- cubre el escenario ALCANCE=E de mis_manuales/recorrido-manual-con-progreso. No es contenido real de onboarding.',
  CURRENT_DATE,
  'E'
);

INSERT INTO MODULOS_DE_MANUALES (NOMBRE, DESCRIPCION, FECHA_CREACION, ORDEN)
VALUES (
  'Modulo E2E Alcance Empresa',
  'Modulo de prueba automatizada, ver MANUALES.NOMBRE = ''E2E Alcance Empresa (Playwright)''.',
  CURRENT_DATE,
  1
);

INSERT INTO MANUALES_MODULOS (COD_MANUAL, COD_MODULO, ORDEN)
SELECT
  (SELECT COD_MANUAL FROM MANUALES WHERE NOMBRE = 'E2E Alcance Empresa (Playwright)'),
  (SELECT COD_MODULO FROM MODULOS_DE_MANUALES WHERE NOMBRE = 'Modulo E2E Alcance Empresa'),
  1
FROM RDB$DATABASE;

INSERT INTO MODULOS_AYUDAS (COD_MODULO, COD_AYUDA_ASISTIDA_JK3, ORDEN)
SELECT
  (SELECT COD_MODULO FROM MODULOS_DE_MANUALES WHERE NOMBRE = 'Modulo E2E Alcance Empresa'),
  112346, -- CB Sucursal
  1
FROM RDB$DATABASE;
