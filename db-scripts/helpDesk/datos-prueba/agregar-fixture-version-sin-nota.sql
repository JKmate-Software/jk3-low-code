-- DATOS DE PRUEBA -- NO EJECUTAR EN PRODUCCION
-- Base destino: entorno de desarrollo   |   Change: fl-mejorar-notas-version-selector-helpdesk
-- Limpieza: NO es idempotente (no chequea existencia) -- reejecutarlo duplica la version.
--           Para volver atras: DELETE FROM ARTICULOS_HELPDESK_VERSIONES
--           WHERE COD_ARTICULO_HELPDESK = 16 AND NRO_VERSION = 5.
--
-- Fixture para el change fl-mejorar-notas-version-selector-helpdesk.
-- Agrega una version nueva (v5, Publicada, NOTAS_VERSION nula) al articulo de prueba existente
-- test-articulo-multiples-versiones (COD_ARTICULO_HELPDESK = 16) para poder testear en Playwright
-- el caso "version seleccionada sin NOTAS_VERSION -> #versionNotaWrapper oculto" (ver
-- playwright/specs/helpDesk.spec.js), que no tiene cobertura con las versiones existentes (v1-v4
-- ya tienen NOTAS_VERSION no nula, ver db-scripts/helpDesk/datos-prueba/fixtures-testing-versionado.sql
-- y actualizar-fixture-warning-caso-real.sql).
--
-- v5 queda como Publicada (no Borrador) para que el caso quede probado para ambas audiencias via
-- el dropdown #versionSelector, igual que el resto de las versiones publicadas del articulo.
-- Efecto colateral esperado y aceptado: al ser NRO_VERSION mas alto y Publicada, pasa a ser la
-- version "por defecto" quen se muestra sin parametro ?version= en la URL (HD_GET_ARTICULO_xSLUG
-- resuelve MAX(NRO_VERSION) WHERE ESTADO='Publicado' cuando no se pasa I_NRO_VERSION) -- los tests
-- existentes que asumian v4 como "ultima Publicado" y los conteos de <option> se actualizan en el
-- mismo cambio para reflejar v5.
--
-- No se toca ninguna version existente. Se agrega v5 como version nueva.
--
-- Usuario creador reutilizado: COD_USUARIO_CREADOR = 2231 (mismo usuario que las demas versiones
-- de este articulo de prueba, ver db-scripts/helpDesk/datos-prueba/fixtures-testing-versionado.sql).

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (16, 5,
   '## Version sin nota' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
   ASCII_CHAR(13) || ASCII_CHAR(10) ||
   'Esta version se usa para validar que el area de nota de version (#versionNotaWrapper) queda ' ||
   'oculta cuando la version actualmente seleccionada no tiene NOTAS_VERSION.',
   'Publicado', 'Manual', NULL, 2231, CURRENT_DATE, CURRENT_DATE);
