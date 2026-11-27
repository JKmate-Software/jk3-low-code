-- Change: fl-encuestas-futuro-abrir-encuesta-directo | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-27
-- Change: fl-encuestas-futuro-abrir-encuesta-directo | Tarea JKmate #7002
-- INSERT de catálogo (no destructivo). Idempotente: no hace nada si la macro ENCCONFSEP ya existe.
-- Revertir: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'ENCCONFSEP';
--
-- Configura qué plantilla de FORMULARIO_TEMA_ITEMS_CONFIG abre como encuesta de conformidad el botón
-- de abm/encuestasConfSerFut (vía PROC_GET_ENCUESTA_CONF_SERV_SEP). Valor inicial: la plantilla de
-- macro CONFSERV si existe en la base; si no, queda NULL y se configura desde Configuración general.
-- COD_CONFIGURACION = MAX + 1 y no GEN_CONFIGURACION_GENERAL: el generador está atrasado respecto de
-- filas cargadas a mano (en DESARROLLO, generador 9200 y MAX 11003).

INSERT INTO CONFIGURACION_GENERAL (
    COD_CONFIGURACION, MODULO, ETIQUETA, DESCRIPCION, TIPO_DATO, VALOR_BOOLEANO,
    TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO, VALOR_ENTERO
)
SELECT
    (SELECT COALESCE(MAX(C.COD_CONFIGURACION), 0) + 1 FROM CONFIGURACION_GENERAL C),
    'MOD_FUNERA',
    'Formulario encuesta conformidad servicio',
    'Plantilla de formulario (FORMULARIO_TEMA_ITEMS_CONFIG.COD_FORMULARIO) que abre el botón de '
      || 'Encuestas Conformidad Servicio (abm/encuestasConfSerFut) como encuesta de conformidad del '
      || 'servicio de sepelio. Se reutiliza la encuesta existente del servicio; si no tiene, se crea.',
    'Entero',
    0,
    'FORMULARIO_TEMA_ITEMS_CONFIG',
    'COD_FORMULARIO',
    'DESCRIPCION',
    'ENCCONFSEP',
    (SELECT FIRST 1 F.COD_FORMULARIO FROM FORMULARIO_TEMA_ITEMS_CONFIG F
     WHERE F.MACRO = 'CONFSERV' ORDER BY F.COD_FORMULARIO)
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C2 WHERE C2.MACRO = 'ENCCONFSEP');
