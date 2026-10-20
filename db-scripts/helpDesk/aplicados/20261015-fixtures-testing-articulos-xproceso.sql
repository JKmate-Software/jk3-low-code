-- Fixtures de testing para el change flc-helpdesk-abrir-articulo-por-codproceso.
-- Crea articulos de prueba en ARTICULOS_HELPDESK / ARTICULOS_HELPDESK_VERSIONES para que
-- playwright/specs/helpDesk.spec.js pueda cubrir resolverPorProceso() (HD_GET_ARTICULOS_XPROCESO)
-- con los 3 casos: un solo articulo, multiples articulos, y cero articulos.
--
-- Categoria reutilizada: COD_CAT_ARTICULO_HELPDESK = 2 ("Formularios"), igual que los fixtures
-- de 20260907-fixtures-testing-versionado.sql.
-- Usuario creador reutilizado: COD_USUARIO_CREADOR = 2231.
--
-- COD_PROCESO_SISTEMA tiene FK contra PROCESOS_SISTEMAS (FK_ARTICULOS_HELPDESK_PROCESO), asi que
-- no se puede inventar un codigo arbitrario: se reutilizan codigos de procesos reales ya montados
-- en esta instancia (JK3-ADA/Forms/<codProceso>-<nombre>/):
--   - 1002011566 (ingreso_reclamo): usado para el caso de UN SOLO articulo asociado.
--   - 170421171 (emisionreclamo): usado para el caso de MULTIPLES articulos asociados (2).
--   - 1125813947 (helpDesk, el propio formulario): usado para el caso de CERO articulos --
--     no se inserta ningun articulo con este codigo a proposito, HD_GET_ARTICULOS_XPROCESO debe
--     devolver 0 filas para el.
-- AUDIENCIA=2 (ambas) en los 3 articulos para que el test no dependa de forzar audiencia Dev.

EXECUTE BLOCK AS
DECLARE VARIABLE V_COD_ART_UNICO INTEGER;
DECLARE VARIABLE V_COD_ART_MULTI_A INTEGER;
DECLARE VARIABLE V_COD_ART_MULTI_B INTEGER;
BEGIN
  -- Caso "un solo articulo": COD_PROCESO_SISTEMA = 1002011566 (ingreso_reclamo).
  INSERT INTO ARTICULOS_HELPDESK
    (TITULO, SLUG, CONTENIDO, URL_VIDEO, COD_CAT_ARTICULO_HELPDESK, COD_PROCESO_SISTEMA,
     AUDIENCIA, ESTADO, COD_USUARIO_CREADOR)
  VALUES
    ('[TEST] Articulo unico de proceso', 'test-articulo-proceso-unico', NULL, NULL,
     2, 1002011566, 2, 'Publicado', 2231)
  RETURNING COD_ARTICULO_HELPDESK INTO :V_COD_ART_UNICO;

  INSERT INTO ARTICULOS_HELPDESK_VERSIONES
    (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
     COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
  VALUES
    (:V_COD_ART_UNICO, 1,
     '## Articulo unico de proceso' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Este articulo sirve para confirmar que abrir el portal con ?codProcesoSistema=1002011566 ' ||
     'redirige directo a la vista de articulo, sin listado intermedio.',
     'Publicado', 'Manual', NULL, 2231, CURRENT_DATE, CURRENT_DATE);

  -- Caso "multiples articulos": COD_PROCESO_SISTEMA = 170421171 (emisionreclamo), 2 articulos.
  INSERT INTO ARTICULOS_HELPDESK
    (TITULO, SLUG, CONTENIDO, URL_VIDEO, COD_CAT_ARTICULO_HELPDESK, COD_PROCESO_SISTEMA,
     AUDIENCIA, ESTADO, COD_USUARIO_CREADOR)
  VALUES
    ('[TEST] Articulo proceso multiple A', 'test-articulo-proceso-multiple-a', NULL, NULL,
     2, 170421171, 2, 'Publicado', 2231)
  RETURNING COD_ARTICULO_HELPDESK INTO :V_COD_ART_MULTI_A;

  INSERT INTO ARTICULOS_HELPDESK_VERSIONES
    (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
     COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
  VALUES
    (:V_COD_ART_MULTI_A, 1,
     '## Articulo proceso multiple A' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'Uno de dos articulos asociados a ?codProcesoSistema=170421171.',
     'Publicado', 'Manual', NULL, 2231, CURRENT_DATE, CURRENT_DATE);

  INSERT INTO ARTICULOS_HELPDESK
    (TITULO, SLUG, CONTENIDO, URL_VIDEO, COD_CAT_ARTICULO_HELPDESK, COD_PROCESO_SISTEMA,
     AUDIENCIA, ESTADO, COD_USUARIO_CREADOR)
  VALUES
    ('[TEST] Articulo proceso multiple B', 'test-articulo-proceso-multiple-b', NULL, NULL,
     2, 170421171, 2, 'Publicado', 2231)
  RETURNING COD_ARTICULO_HELPDESK INTO :V_COD_ART_MULTI_B;

  INSERT INTO ARTICULOS_HELPDESK_VERSIONES
    (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
     COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
  VALUES
    (:V_COD_ART_MULTI_B, 1,
     '## Articulo proceso multiple B' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
     ASCII_CHAR(13) || ASCII_CHAR(10) ||
     'El otro de dos articulos asociados a ?codProcesoSistema=170421171.',
     'Publicado', 'Manual', NULL, 2231, CURRENT_DATE, CURRENT_DATE);
END
