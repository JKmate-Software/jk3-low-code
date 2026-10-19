-- DATOS DE PRUEBA -- NO EJECUTAR EN PRODUCCION
-- Base destino: entorno de desarrollo   |   Change: openspec/changes/archive/2026-09-07-helpdesk-portal-markdown-versionado
-- Limpieza: NO es idempotente (no chequea existencia) -- reejecutarlo duplica los articulos.
--           Para volver atras: DELETE de ARTICULOS_HELPDESK_VERSIONES y ARTICULOS_HELPDESK
--           WHERE SLUG IN (test-articulo-multiples-versiones, test-articulo-version-unica).
--
-- Fixtures de testing para el change helpdesk-portal-markdown-versionado.
-- Crea 2 articulos de prueba en ARTICULOS_HELPDESK / ARTICULOS_HELPDESK_VERSIONES para que
-- los specs de Playwright (playwright/specs/helpDesk.spec.js) tengan datos reales contra los
-- que correr: selector de versiones, version en Borrador solo visible para audiencia Dev, y
-- admonition ">[!WARNING]" mapeada a la clase .edjs-warning.
--
-- Categoria reutilizada: COD_CAT_ARTICULO_HELPDESK = 2 ("Formularios").
-- Usuario creador reutilizado: COD_USUARIO_CREADOR = 2231 (mismo usuario que ya crea los
-- articulos migrados existentes).

EXECUTE BLOCK AS
DECLARE VARIABLE V_COD_ART_MULTI INTEGER;
DECLARE VARIABLE V_COD_ART_UNICO INTEGER;
BEGIN
  -- Articulo 1: 3 versiones (2 Publicado + 1 Borrador), usado por los tests de selector de
  -- version, visibilidad por audiencia y admonition.
  -- AUDIENCIA=2 (ambas) a proposito: HD_GET_ARTICULO_xSLUG filtra tambien por
  -- A.AUDIENCIA IN (:I_AUDIENCIA, 2) ademas de por el estado de la version -- con
  -- AUDIENCIA=0 (solo Cliente) un viewer Dev (I_AUDIENCIA=1) recibe "no encontrado" sin
  -- llegar a evaluar la version Borrador. Confirmado en vivo con Claude in Chrome.
  INSERT INTO ARTICULOS_HELPDESK
    (TITULO, SLUG, CONTENIDO, URL_VIDEO, COD_CAT_ARTICULO_HELPDESK, COD_PROCESO_SISTEMA,
     AUDIENCIA, ESTADO, COD_USUARIO_CREADOR)
  VALUES
    ('[TEST] Articulo con multiples versiones', 'test-articulo-multiples-versiones', NULL, NULL,
     2, NULL, 2, 'Publicado', 2231)
  RETURNING COD_ARTICULO_HELPDESK INTO :V_COD_ART_MULTI;

  INSERT INTO ARTICULOS_HELPDESK_VERSIONES
    (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
     COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
  VALUES
    (:V_COD_ART_MULTI, 1,
     '## Que es este articulo' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este es un articulo de prueba para validar el selector de versiones del portal de ayuda.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Paso 1: Login' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Ingresa con tu usuario y clave.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Paso 2: Navegacion' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Elemento uno' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Elemento dos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Elemento tres' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '| Columna A | Columna B |' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '| --- | --- |' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '| Valor 1 | Valor 2 |',
     'Publicado', 'Manual', 'Version inicial de prueba', 2231, CURRENT_DATE, CURRENT_DATE);

  INSERT INTO ARTICULOS_HELPDESK_VERSIONES
    (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
     COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
  VALUES
    (:V_COD_ART_MULTI, 2,
     '## Que es este articulo (v2)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Esta es la segunda version publicada, con una advertencia de ejemplo.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> [!WARNING]' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '> Esta es una advertencia de prueba para validar el mapeo a la clase edjs-warning.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Paso 1: Login' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Ingresa con tu usuario y clave.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '### Paso 2: Navegacion' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Elemento uno' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Elemento dos' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     '- Elemento tres',
     'Publicado', 'Manual', 'Agrega ejemplos y advertencia', 2231, CURRENT_DATE, CURRENT_DATE);

  INSERT INTO ARTICULOS_HELPDESK_VERSIONES
    (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
     COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
  VALUES
    (:V_COD_ART_MULTI, 3,
     '## Borrador en progreso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este contenido todavia no fue publicado. Solo deberia verse con audiencia Dev.',
     'Borrador', 'Manual', 'Borrador en progreso - no publicar todavia', 2231, CURRENT_DATE, NULL);

  -- Articulo 2: 1 sola version Publicado, usado para confirmar que el selector de version NO
  -- aparece cuando hay una unica version.
  INSERT INTO ARTICULOS_HELPDESK
    (TITULO, SLUG, CONTENIDO, URL_VIDEO, COD_CAT_ARTICULO_HELPDESK, COD_PROCESO_SISTEMA,
     AUDIENCIA, ESTADO, COD_USUARIO_CREADOR)
  VALUES
    ('[TEST] Articulo con version unica', 'test-articulo-version-unica', NULL, NULL,
     2, NULL, 0, 'Publicado', 2231)
  RETURNING COD_ARTICULO_HELPDESK INTO :V_COD_ART_UNICO;

  INSERT INTO ARTICULOS_HELPDESK_VERSIONES
    (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
     COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
  VALUES
    (:V_COD_ART_UNICO, 1,
     '## Articulo con una sola version' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este articulo sirve para confirmar que el selector de versiones no aparece cuando hay una unica version.',
     'Publicado', 'Manual', NULL, 2231, CURRENT_DATE, CURRENT_DATE);
END
