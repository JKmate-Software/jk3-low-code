-- Tarea JKmate #6759 -- Reemplazar mock por datos reales en grilla "Consultar documentacion" del
-- dashboard + agregar columna Modulos y reordenar
-- Change OpenSpec: ba-grilla-consultar-documentacion-datos-reales
--
-- Alimenta GRID_CONSULTAR_DOC_PROC (vista "Consultar documentacion"), hoy 100% mock en
-- eventos/170771186-FORM_onLoad.js. A diferencia de PROC_GET_PROCESOS_DASHD (que usa INNER JOIN
-- RECLAMOS filtrado a los ultimos 30 dias y por eso solo devuelve procesos con tickets recientes),
-- esta vista es un catalogo: debe listar TODOS los procesos de PROCESOS_SISTEMAS, tengan o no
-- tickets recientes. Por eso se crea un procedure nuevo en vez de extender/reusar
-- PROC_GET_PROCESOS_DASHD (ver design.md - Decisions del change).
--
-- Nombre dentro del limite de 31 caracteres de Firebird 3 (27 caracteres), prefijo PROC_GET_ por
-- ser consulta simple sin side effects (ver firebird-conventions).
--
-- MODULO: mismo CASE sobre las columnas booleanas MODULO_* de PROCESOS_SISTEMAS que ya usa
-- PROC_GET_PROCESOS_DASHD -- ver tambien PROC_GET_PROCESOS_DASHD si se corrige un bug aca.
-- GUIA_USUARIO / GUIA_TECNICA / VIDEO: misma logica de EXISTS/ESTADO = 'Publicado' sobre
-- ARTICULOS_HELPDESK/ARTICULOS_HELPDESK_VERSIONES que ya usa PROC_GET_PROCESOS_DASHD -- ver tambien
-- PROC_GET_PROCESOS_DASHD si se corrige un bug aca.
-- TICKETS_30D: LEFT JOIN RECLAMOS (no INNER JOIN) para no perder procesos sin tickets recientes.
-- ULTIMA_ACTUALIZACION: MAX(ARTICULOS_HELPDESK_VERSIONES.FECHA_PUBLICACION) con ESTADO = 'Publicado'
-- entre todos los articulos del proceso, sin filtrar por AUDIENCIA (a diferencia de GUIA_USUARIO/
-- GUIA_TECNICA que si filtran) -- NULL si no hay ninguna version publicada, lo que el evento
-- ONPINTARCELDA traduce a "-" en pantalla.
--
-- Este procedure es invocado directamente por el webservice (sin otro SP intermedio), asi que
-- aplica el contrato RESULTADO/MENSAJE_ERROR de firebird-conventions.

CREATE OR ALTER PROCEDURE PROC_GET_DOC_PROCESOS_DASHD (
    P_DUMMY INTEGER
)
RETURNS (
    COD_PROCESO_SISTEMA INTEGER,
    NOMBRE_PROCESO VARCHAR(100),
    RUTA_PROCESO VARCHAR(100),
    MODULO VARCHAR(40),
    TICKETS_30D INTEGER,
    GUIA_USUARIO VARCHAR(10),
    GUIA_TECNICA VARCHAR(10),
    VIDEO VARCHAR(10),
    ULTIMA_ACTUALIZACION DATE,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_FECHA_DESDE_ACTUAL DATE;
DECLARE VARIABLE V_COD_PROCESO INTEGER;
DECLARE VARIABLE V_ES_PROCESO_WEB SMALLINT;
BEGIN
  V_FECHA_DESDE_ACTUAL = DATEADD(-30 DAY TO CURRENT_DATE);

  FOR
    SELECT P.COD_PROCESO_SISTEMA, P.NOMBRE, P.PROCESO, P.ES_PROCESO_WEB,
           COUNT(R.COD_RECLAMO)
    FROM PROCESOS_SISTEMAS P
    LEFT JOIN RECLAMOS R ON R.COD_PROCESO_SISTEMA = P.COD_PROCESO_SISTEMA
      AND R.FECHA_HORA >= :V_FECHA_DESDE_ACTUAL
    GROUP BY P.COD_PROCESO_SISTEMA, P.NOMBRE, P.PROCESO, P.ES_PROCESO_WEB
    ORDER BY P.NOMBRE
    INTO :COD_PROCESO_SISTEMA, :NOMBRE_PROCESO, :RUTA_PROCESO, :V_ES_PROCESO_WEB, :TICKETS_30D
  DO
  BEGIN
    V_COD_PROCESO = COD_PROCESO_SISTEMA;

    IF (COALESCE(V_ES_PROCESO_WEB, 0) <> 1) THEN
      RUTA_PROCESO = 'Escritorio: ' || RUTA_PROCESO;

    SELECT TRIM(CASE
        WHEN P.MODULO_CENTRAL = 1 THEN 'Central'
        WHEN P.MODULO_COMPRAS = 1 THEN 'Compras'
        WHEN P.MODULO_CONTABILIDAD = 1 THEN 'Contabilidad'
        WHEN P.MODULO_FONDOS = 1 THEN 'Fondos'
        WHEN P.MODULO_LEGAJOS = 1 THEN 'Legajos'
        WHEN P.MODULO_PARQUE = 1 THEN 'Parque'
        WHEN P.MODULO_PERSONAL = 1 THEN 'Personal'
        WHEN P.MODULO_STOCK = 1 THEN 'Stock'
        WHEN P.MODULO_VENTAS = 1 THEN 'Ventas'
        WHEN P.MODULO_VISITAS = 1 THEN 'Visitas'
        WHEN P.MODULO_FUNERARIA = 1 THEN 'Funeraria'
        WHEN P.MODULO_SERVICIOS_SOCIALES = 1 THEN 'Servicios Sociales'
        WHEN P.MODULO_ESTADISTICA = 1 THEN 'Estadistica'
        WHEN P.MODULO_EVALUACIONES = 1 THEN 'Evaluaciones'
        WHEN P.MODULO_SANATORIO = 1 THEN 'Sanatorio'
        ELSE NULL
      END)
    FROM PROCESOS_SISTEMAS P
    WHERE P.COD_PROCESO_SISTEMA = :V_COD_PROCESO
    INTO :MODULO;

    SELECT TRIM(CASE
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.AUDIENCIA IN (0, 2)
            AND V.ESTADO = 'Publicado'
        ) THEN 'Publicada'
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.AUDIENCIA IN (0, 2)
        ) THEN 'Borrador'
        ELSE 'Falta'
      END)
    FROM RDB$DATABASE
    INTO :GUIA_USUARIO;

    SELECT TRIM(CASE
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.AUDIENCIA IN (1, 2)
            AND V.ESTADO = 'Publicado'
        ) THEN 'Publicada'
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.AUDIENCIA IN (1, 2)
        ) THEN 'Borrador'
        ELSE 'Falta'
      END)
    FROM RDB$DATABASE
    INTO :GUIA_TECNICA;

    SELECT TRIM(CASE
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.URL_VIDEO IS NOT NULL
            AND V.ESTADO = 'Publicado'
        ) THEN 'Publicada'
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.URL_VIDEO IS NOT NULL
        ) THEN 'Borrador'
        ELSE 'Falta'
      END)
    FROM RDB$DATABASE
    INTO :VIDEO;

    SELECT MAX(V.FECHA_PUBLICACION)
    FROM ARTICULOS_HELPDESK A
    JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
    WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO
      AND V.ESTADO = 'Publicado'
    INTO :ULTIMA_ACTUALIZACION;

    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    SUSPEND;
  END
END
