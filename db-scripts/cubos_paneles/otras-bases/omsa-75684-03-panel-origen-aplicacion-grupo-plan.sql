-- Ticket JKmate #75684 | CUBO DE ORIGEN Y APLICACION DE FONDOS DETALLADO (OMSA)
-- Change: rg-ticket-75684-cubo-origen-aplicacion-grupo-plan | Script 03 de 03
-- Base destino: omsa-test y despues produccion de OMSA, A MANO por el desarrollador (IBExpert/isql),
--   fuera del flujo pendientes/ -> aplicados/ (no aplica en DESARROLLO). Requiere el script 02.
-- Que hace: crea el panel "Origen y Aplicacion de Fondos Detallado" sobre
--   PROC_LIST_ORIGEN_APLI_DET_PLAN: 1 fila en PANELES, 2 en PARAMETROS_PANELES, 2 en
--   INDICADORES_PANELES y 25 en DIMENSIONES_PANELES. Es el panel del #75682 (Oasis) con el ajuste
--   del visor, mas la dimension "Grupo de plan", y Tipo Resultado como primer nivel.
-- COD_PANEL = GEN_ID(GEN_PANELES, 1): en OMSA el generador esta al dia (control previo 1.b).
--   Las tablas hijas ubican el panel por NOMBRE.
-- Idempotente: si se corre dos veces no duplica nada (NOT EXISTS por NOMBRE / codigo de hija).
-- Literales sin tildes a proposito: no depende del charset de la conexion.
-- Reversion (en este orden, despues COMMIT):
--   DELETE FROM DIMENSIONES_PANELES WHERE COD_PANEL = (SELECT COD_PANEL FROM PANELES WHERE NOMBRE = 'Origen y Aplicacion de Fondos Detallado');
--   DELETE FROM INDICADORES_PANELES WHERE COD_PANEL = (SELECT COD_PANEL FROM PANELES WHERE NOMBRE = 'Origen y Aplicacion de Fondos Detallado');
--   DELETE FROM PARAMETROS_PANELES WHERE COD_PANEL = (SELECT COD_PANEL FROM PANELES WHERE NOMBRE = 'Origen y Aplicacion de Fondos Detallado');
--   DELETE FROM PANELES WHERE NOMBRE = 'Origen y Aplicacion de Fondos Detallado';

-- 1. Controles previos. Si alguno no da lo esperado: NO seguir.
-- 1.a CANT = 0 (ningun panel con ese nombre; si da 1, ya esta aplicado o el nombre esta en uso).
SELECT COUNT(*) AS CANT, MAX(P.COD_PANEL) AS COD_PANEL_EXISTENTE
FROM PANELES P
WHERE P.NOMBRE = 'Origen y Aplicacion de Fondos Detallado';

-- 1.b GEN_PANELES >= MAX_COD_PANEL (si es menor, el panel chocaria con uno existente: avisar).
SELECT MAX(P.COD_PANEL) AS MAX_COD_PANEL, GEN_ID(GEN_PANELES, 0) AS GEN_PANELES
FROM PANELES P;

-- 1.c La fuente existe y corre (script 02 aplicado): devuelve filas.
SELECT FIRST 5 C.TIPO_RESULTADO, C.GRUPO_PLAN, C.CUENTA, C.DEBE_DET, C.HABER_DET
FROM PROC_LIST_ORIGEN_APLI_DET_PLAN('2026-10-01', '2026-10-31') C;

-- 2. Panel.
INSERT INTO PANELES (COD_PANEL, NOMBRE, OBSERVACIONES, CONSULTA_SQL, FILTRA_USUARIOS,
                     PERMITE_EXPORTAR_DATOS, TIPO_PANEL)
SELECT GEN_ID(GEN_PANELES, 1),
       'Origen y Aplicacion de Fondos Detallado',
       'Equivalente al cubo Desktop Origen y Aplicacion Detallado, con los ingresos por grupo de plan (ticket #75684). Indicadores sobre DEBE_DET/HABER_DET.',
       'SELECT C.*, EXTRACT(YEAR FROM C.FECHA) || ''-'' || LPAD(EXTRACT(MONTH FROM C.FECHA), 2, ''0'') AS MES' || ASCII_CHAR(13) || ASCII_CHAR(10) ||
       'FROM PROC_LIST_ORIGEN_APLI_DET_PLAN(:FECHA_DESDE, :FECHA_HASTA) C',
       0,
       1,
       'Tabla Dinamica'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM PANELES P WHERE P.NOMBRE = 'Origen y Aplicacion de Fondos Detallado');

-- 3. Parametros de fecha.
INSERT INTO PARAMETROS_PANELES (COD_PANEL, COD_PARAMETRO, NOMBRE, DATO, TIPO_DATO, NOMBRE_TABLA_REF,
                                CAMPO_TABLA_REF, ORDEN, ETIQUETA)
SELECT P.COD_PANEL, V.COD, V.NOMBRE, NULL, 'Fecha', NULL, NULL, V.COD, V.ETIQUETA
FROM PANELES P
CROSS JOIN (
    SELECT 1 AS COD, CAST('FECHA_DESDE' AS VARCHAR(100)) AS NOMBRE, CAST('Fecha desde' AS VARCHAR(100)) AS ETIQUETA FROM RDB$DATABASE
    UNION ALL
    SELECT 2, 'FECHA_HASTA', 'Fecha hasta' FROM RDB$DATABASE
) V
WHERE P.NOMBRE = 'Origen y Aplicacion de Fondos Detallado'
  AND NOT EXISTS (SELECT 1 FROM PARAMETROS_PANELES X WHERE X.COD_PANEL = P.COD_PANEL AND X.COD_PARAMETRO = V.COD);

-- 4. Indicadores (igual que Desktop: DEBE_DET / HABER_DET, suma).
INSERT INTO INDICADORES_PANELES (COD_PANEL, COD_INDICADOR_PANEL, NOMBRE, CAMPO, OPERACION)
SELECT P.COD_PANEL, V.COD, V.NOMBRE, V.CAMPO, 'Sumar'
FROM PANELES P
CROSS JOIN (
    SELECT 1 AS COD, CAST('DEBE' AS VARCHAR(50)) AS NOMBRE, CAST('DEBE_DET' AS VARCHAR(50)) AS CAMPO FROM RDB$DATABASE
    UNION ALL
    SELECT 2, 'HABER', 'HABER_DET' FROM RDB$DATABASE
) V
WHERE P.NOMBRE = 'Origen y Aplicacion de Fondos Detallado'
  AND NOT EXISTS (SELECT 1 FROM INDICADORES_PANELES X WHERE X.COD_PANEL = P.COD_PANEL AND X.COD_INDICADOR_PANEL = V.COD);

-- 5. Dimensiones. 0-7 Fila (niveles de agrupacion, en este orden), 8-22 Barra (orden Desktop),
--    23-24 Fila: columnas de importes (CAMPO = indicador, el visor las suma por grupo).
INSERT INTO DIMENSIONES_PANELES (COD_PANEL, COD_DIMENSION_CUBO, NOMBRE, CAMPO, POSICION)
SELECT P.COD_PANEL, V.COD, V.NOMBRE, V.CAMPO, V.POSICION
FROM PANELES P
CROSS JOIN (
    SELECT 0 AS COD, CAST('Tipo Resultado' AS VARCHAR(50)) AS NOMBRE, CAST('TIPO_RESULTADO' AS VARCHAR(50)) AS CAMPO, CAST('Fila' AS VARCHAR(10)) AS POSICION FROM RDB$DATABASE
    UNION ALL SELECT 1,  'Grupo de plan',            'GRUPO_PLAN',            'Fila'    FROM RDB$DATABASE
    UNION ALL SELECT 2,  'Cuenta',                   'CUENTA',                'Fila'    FROM RDB$DATABASE
    UNION ALL SELECT 3,  'Detalle',                  'DETALLE',               'Fila'    FROM RDB$DATABASE
    UNION ALL SELECT 4,  'Comprobante',              'NRO_COMPROBANTE',       'Fila'    FROM RDB$DATABASE
    UNION ALL SELECT 5,  'Fecha Mov',                'FECHA',                 'Fila'    FROM RDB$DATABASE
    UNION ALL SELECT 6,  'Tipo Comprobante Usuario', 'TIPO_COMPROBANTE',      'Fila'    FROM RDB$DATABASE
    UNION ALL SELECT 7,  'Proveedor',                'PROVEEDOR',             'Fila'    FROM RDB$DATABASE
    UNION ALL SELECT 8,  'Empresa',                  'EMPRESA',               'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 9,  'Cliente',                  'CLIENTE',               'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 10, 'Tipo Comprobante',         'DESC_TIPO_COMPROBANTE', 'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 11, 'Concepto Movimiento',      'CONCEPTO',              'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 12, 'Agrupacion',               'AGRUPACION',            'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 13, 'Usuario',                  'USUARIO',               'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 14, 'Sector',                   'SECTOR',                'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 15, 'Nro Cheque',               'NRO_CHEQUE',            'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 16, 'Serie',                    'SERIE',                 'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 17, 'Mes orden',                'MES_ORDEN',             'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 18, 'Mes',                      'MES',                   'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 19, 'Tipo Concepto',            'TIPO_CONCEPTO',         'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 20, 'Subcategoria',             'SUB_CATEGORIA_PROV',    'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 21, 'Cat. Clientes',            'CAT_CLIENTE',           'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 22, 'Grupos',                   'GRUPOS',                'Barra'   FROM RDB$DATABASE
    UNION ALL SELECT 23, 'DEBE',                     'DEBE_DET',              'Fila'    FROM RDB$DATABASE
    UNION ALL SELECT 24, 'HABER',                    'HABER_DET',             'Fila'    FROM RDB$DATABASE
) V
WHERE P.NOMBRE = 'Origen y Aplicacion de Fondos Detallado'
  AND NOT EXISTS (SELECT 1 FROM DIMENSIONES_PANELES X WHERE X.COD_PANEL = P.COD_PANEL AND X.COD_DIMENSION_CUBO = V.COD);

-- 6. Control posterior. Tiene que devolver UNA fila con PARAMS = 2, INDICADORES = 2, DIMS = 25,
--    FILAS = 10, COLUMNAS = 0, BARRA = 15, y COD_PANEL = GEN_PANELES. Si esta bien: COMMIT;
--    si no: ROLLBACK.
SELECT P.COD_PANEL, GEN_ID(GEN_PANELES, 0) AS GEN_PANELES, P.NOMBRE, P.TIPO_PANEL,
       P.FILTRA_USUARIOS, P.PERMITE_EXPORTAR_DATOS,
       (SELECT COUNT(*) FROM PARAMETROS_PANELES X WHERE X.COD_PANEL = P.COD_PANEL) AS PARAMS,
       (SELECT COUNT(*) FROM INDICADORES_PANELES X WHERE X.COD_PANEL = P.COD_PANEL) AS INDICADORES,
       (SELECT COUNT(*) FROM DIMENSIONES_PANELES X WHERE X.COD_PANEL = P.COD_PANEL) AS DIMS,
       (SELECT COUNT(*) FROM DIMENSIONES_PANELES X WHERE X.COD_PANEL = P.COD_PANEL AND X.POSICION = 'Fila') AS FILAS,
       (SELECT COUNT(*) FROM DIMENSIONES_PANELES X WHERE X.COD_PANEL = P.COD_PANEL AND X.POSICION = 'Columna') AS COLUMNAS,
       (SELECT COUNT(*) FROM DIMENSIONES_PANELES X WHERE X.COD_PANEL = P.COD_PANEL AND X.POSICION = 'Barra') AS BARRA,
       P.CONSULTA_SQL
FROM PANELES P
WHERE P.NOMBRE = 'Origen y Aplicacion de Fondos Detallado';
