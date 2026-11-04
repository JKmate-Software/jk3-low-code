-- Change: dm-modificarcuota-contacto-mod-cambio-cuota | Task: 1.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-04
-- Macro CATM_MODCU: categoría de mensaje (CAT_MENSAJE) con la que Modificar Cuotas Periódicas registra
-- cada modificación como contacto del cliente. VALOR_ENTERO NULL = no registra (en Plenitud: 2057).
-- Mismo patrón que CATM_BAJAC (PROC_BAJA_CONTRATOS_JK3). Idempotente: no inserta si la macro ya existe.
-- Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO = 'CATM_MODCU';

INSERT INTO CONFIGURACION_GENERAL (
  MODULO, ETIQUETA, TIPO_DATO, VALOR_BOOLEANO, VALOR_ENTERO,
  TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO
)
SELECT
  'MOD_VENTAS', 'Categoria de mensaje para modificacion de cuotas', 'Entero', 0, NULL,
  'CAT_MENSAJE', 'COD_CATEGORIA_MENSAJE', 'CATEGORIA', 'CATM_MODCU'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'CATM_MODCU');
