-- Ticket #75183 - Diagnóstico de la galería del CRM en Jardines del Recuerdo Honduras (producción).
-- Solo lectura: todas son SELECT. Ejecutar una por una y guardar el resultado de cada una.
-- Valores de referencia tomados de DESARROLLO (2026-10-28).

-- 1) Procedimientos de la cadena. En DESARROLLO salen las 6 filas; el que no aparezca, falta:
--      MM_PROC_GET_NODOSCATNUEVOCRM  menú alternativo del CRM
--      PROC_GET_ARBOL_GALERIA_MOV    árbol de los ABM de galerías
--      PROC_GET_MENU_CRM_JK3         menú de galerías del CRM
--      PROC_GET_VENDEDOR_X_USUARIO   dependencia del anterior
--      PROC_MM_GET_GALERIA_MOV       combo de Fotos Galerías (ya sabemos que falta)
--      PROC_MM_GET_IMAGESGALLERY     fotos de una galería en el CRM
SELECT TRIM(RDB$PROCEDURE_NAME) AS PROCEDIMIENTO
FROM RDB$PROCEDURES
WHERE RDB$PROCEDURE_NAME IN ('PROC_MM_GET_GALERIA_MOV', 'PROC_MM_GET_IMAGESGALLERY',
                             'PROC_GET_MENU_CRM_JK3', 'PROC_GET_VENDEDOR_X_USUARIO',
                             'MM_PROC_GET_NODOSCATNUEVOCRM', 'PROC_GET_ARBOL_GALERIA_MOV')
ORDER BY 1;

-- 2) Webservices de la cadena. En DESARROLLO salen las 4 filas con este SSQL:
--      PROC_GET_MENU_CRM_JK3 -> SELECT * FROM PROC_GET_MENU_CRM_JK3(@CATEGORIA_IN, @COD_USUARIO)
--      getArbolGalerias      -> SELECT * FROM PROC_GET_ARBOL_GALERIA_MOV(@ITEM_PADRE, @NIVEL, @EXCLUIR)
--      getGaleriasMov        -> SELECT * FROM PROC_MM_GET_GALERIA_MOV
--      ver_galeria_blas      -> SELECT * FROM PROC_MM_GET_IMAGESGALLERY(@ID_GALERY)
SELECT TRIM(NOMBRE) AS NOMBRE, COD_METODO_WEBSERVICE,
       CAST(SUBSTRING(SSQL FROM 1 FOR 200) AS VARCHAR(200)) AS SSQL
FROM METODOS_WEBSERVICES
WHERE NOMBRE IN ('getGaleriasMov', 'ver_galeria_blas', 'PROC_GET_MENU_CRM_JK3', 'getArbolGalerias')
ORDER BY 1;

-- 3) Estructura de las tablas, para comparar con DESARROLLO antes de publicar el SP.
--    En DESARROLLO GALERIA_MOV tiene (entre otras) COD_GALERIA_MOV, FICHA, NOMBRE, MOSTRAR, ORDEN,
--    COD_GRUPO_GALERIA_MOV, CREADO, IMAGEN; GALERIA_IMAGENES_MOV tiene COD_GALERIA_IMAGEN_MOV,
--    IMAGEN, ID_GALERIA (NOT NULL), MINIATURA.
SELECT TRIM(R.RDB$RELATION_NAME) AS TABLA, TRIM(R.RDB$FIELD_NAME) AS CAMPO,
       F.RDB$FIELD_TYPE AS TIPO, F.RDB$FIELD_LENGTH AS LARGO,
       CASE WHEN R.RDB$NULL_FLAG = 1 THEN 'NOT NULL' ELSE '' END AS NULO
FROM RDB$RELATION_FIELDS R
JOIN RDB$FIELDS F ON F.RDB$FIELD_NAME = R.RDB$FIELD_SOURCE
WHERE R.RDB$RELATION_NAME IN ('GALERIA_MOV', 'GALERIA_IMAGENES_MOV', 'GRUPOS_GALERIA_MOV')
ORDER BY R.RDB$RELATION_NAME, R.RDB$FIELD_POSITION;

-- 4) Punto 2: galerías 166 a 170. El CRM solo las lista si tienen grupo y MOSTRAR = 1
--    (filtro de PROC_GET_MENU_CRM_JK3). APARECE_EN_CRM debería decir 'SI' en las 5.
SELECT G.COD_GALERIA_MOV, G.NOMBRE, G.FICHA, G.MOSTRAR, G.COD_GRUPO_GALERIA_MOV,
       GR.NOMBRE AS GRUPO, GR.ID_PADRE AS GRUPO_PADRE, G.IMAGEN AS PORTADA,
       CASE WHEN G.COD_GRUPO_GALERIA_MOV IS NOT NULL AND G.MOSTRAR = 1 THEN 'SI' ELSE 'NO' END AS APARECE_EN_CRM,
       (SELECT COUNT(*) FROM GALERIA_IMAGENES_MOV I WHERE I.ID_GALERIA = G.COD_GALERIA_MOV) AS FOTOS
FROM GALERIA_MOV G
LEFT JOIN GRUPOS_GALERIA_MOV GR ON GR.COD_GRUPO_GALERIA_MOV = G.COD_GRUPO_GALERIA_MOV
WHERE G.COD_GALERIA_MOV BETWEEN 166 AND 170
ORDER BY G.COD_GALERIA_MOV;

-- 5) Grupos de galerías (Menu Galerías), para ver el árbol que arma el CRM.
SELECT COD_GRUPO_GALERIA_MOV, NOMBRE, FICHA, ID_PADRE, IZQ
FROM GRUPOS_GALERIA_MOV
ORDER BY IZQ;

-- 6) Punto 4: últimas fotos guardadas y su ruta. Fotos sin galería o con galería inexistente
--    aparecen con GALERIA_OK = 'NO'.
SELECT FIRST 20 I.COD_GALERIA_IMAGEN_MOV, I.ID_GALERIA, I.IMAGEN, I.MINIATURA,
       CASE WHEN G.COD_GALERIA_MOV IS NULL THEN 'NO' ELSE 'SI' END AS GALERIA_OK
FROM GALERIA_IMAGENES_MOV I
LEFT JOIN GALERIA_MOV G ON G.COD_GALERIA_MOV = I.ID_GALERIA
ORDER BY I.COD_GALERIA_IMAGEN_MOV DESC;

-- 7) Lo que devuelve el CRM para el menú de galerías. Ejecutar solo si la consulta 1 dio 'SI'
--    para PROC_GET_MENU_CRM_JK3. Reemplazar 0 por el COD_USUARIO con el que prueban el CRM.
SELECT * FROM PROC_GET_MENU_CRM_JK3('GALERIA', 0);

-- Punto 4, en el navegador (no es SQL): abrir el CRM con el usuario de prueba, en la consola correr
--   ABMForm.webservice
-- y abrir en otra pestaña  <ese valor> + "/" + <IMAGEN de la consulta 6>.
-- Si no abre la imagen, el problema es la ruta o la publicación de la carpeta Files/attachments.
