-- DATOS DE PRUEBA -- NO EJECUTAR EN PRODUCCION
-- Base destino: entorno de desarrollo   |   Change: fix-helpdesk-warning-titulo-duplicado
-- Limpieza: NO es idempotente (no chequea existencia) -- reejecutarlo duplica la version.
--           Para volver atras: DELETE FROM ARTICULOS_HELPDESK_VERSIONES
--           WHERE COD_ARTICULO_HELPDESK = 16 AND NRO_VERSION = 4.
--
-- Fixture para el change fix-helpdesk-warning-titulo-duplicado.
-- Agrega una version nueva (v4, Publicada) al articulo de prueba existente
-- test-articulo-multiples-versiones (COD_ARTICULO_HELPDESK = 16) para poder validar en esta
-- instancia el caso confirmado por el desarrollador en su entorno productivo: el bloque
-- "> [!WARNING]" queda aplanado dentro de un unico <p> (sin <blockquote>) porque el marcador ">"
-- ya llega guardado en el CONTENIDO como entidad HTML ("&gt;") en vez de caracter literal, por lo
-- que marked.parse nunca arma el blockquote.
--
-- No se toca la version 3 existente (Borrador en progreso - no publicar todavia, usada por otro
-- test de audiencia Dev). Se agrega v4 como version nueva, no se pisa ninguna existente.
--
-- Usuario creador reutilizado: COD_USUARIO_CREADOR = 2231 (mismo usuario que las demas versiones
-- de este articulo de prueba, ver db-scripts/helpDesk/datos-prueba/fixtures-testing-versionado.sql).

INSERT INTO ARTICULOS_HELPDESK_VERSIONES
  (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO, ESTADO, ORIGEN_VERSION, NOTAS_VERSION,
   COD_USUARIO_CREADOR, FECHA_CREACION, FECHA_PUBLICACION)
VALUES
  (16, 4,
   '## Advertencia aplanada (caso real de producción)' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
   ASCII_CHAR(13) || ASCII_CHAR(10) ||
   'Este contenido reproduce el bloque de advertencia tal como llega en el entorno productivo ' ||
   'del desarrollador: el marcador ">" ya esta guardado como entidad HTML ("&gt;"), por lo que ' ||
   'marked.parse no llega a armar un blockquote y el bloque queda aplanado dentro de un unico ' ||
   'parrafo.' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
   ASCII_CHAR(13) || ASCII_CHAR(10) ||
   '&gt; [!WARNING]' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
   '&gt; **<b>Atención</b>**' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
   '&gt;' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
   '&gt; El usuario debe tener los permisos necesarios.&nbsp;' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
   ASCII_CHAR(13) || ASCII_CHAR(10) ||
   '### Después de la advertencia' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
   ASCII_CHAR(13) || ASCII_CHAR(10) ||
   'Este párrafo debería seguir renderizando con normalidad después del bloque de advertencia.',
   'Publicado', 'Manual',
   'Fixture: advertencia aplanada sin blockquote (caso real de produccion) - change fix-helpdesk-warning-titulo-duplicado',
   2231, CURRENT_DATE, CURRENT_DATE);
