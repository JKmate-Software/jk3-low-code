-- Change: flcd-asociar-factura-ticket-interno | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-23
-- Rollback: INSERT de catálogo nuevo, no lleva archivo aparte (ver db-scripts/README.md) -- para
-- revertir:
--   DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'TICKFACTDO';
--
-- Motivo: PROC_ASOCIAR_FACTURA_TICKET necesita resolver el código de RESULTADOS_RECLAMOS
-- "FACTURADO" (16) sin hardcodearlo, siguiendo el mismo patrón ya establecido en este sistema para
-- todo código de RESULTADOS_RECLAMOS usado por lógica de negocio (TICKINICI=11, PRESPENTI=8,
-- PRESRECHTI=7, PRESAPROTI=12, TICKAGEND=14, TICKCIERRE=5, TICKFACT=15 -- confirmado por query a
-- CONFIGURACION_GENERAL, no hay ninguno para el 16 todavía). COD_CONFIGURACION se omite: lo asigna
-- el trigger CRE_CONFIGURACION_GENERAL via GEN_ID(GEN_CONFIGURACION_GENERAL, 1).

INSERT INTO CONFIGURACION_GENERAL (
    MODULO,
    ETIQUETA,
    TIPO_DATO,
    VALOR_BOOLEANO,
    TABLA_REFERENCIA,
    CAMPO_REFERENCIA,
    CAMPO_MUESTRA,
    MACRO,
    VALOR_ENTERO
)
VALUES (
    'MOD_CENTRA',
    'Resultado ticket portal facturado',
    'Entero',
    0,
    'RESULTADOS_RECLAMOS',
    'COD_RESULTADO_RECLAMO',
    'DESCRIPCION',
    'TICKFACTDO',
    16
);
