-- Change: rg-mapa-manzanas-modos-mantenimiento-tipos-contrato
-- PROC_DATOS_MAPA_PARC_X_MAN2 ya emite COD_ESTADO_MANT = -1 para parcelas sin
-- propuesta activa; hoy ese codigo no tiene fila en ESTADOS_DEUDAS. Se crea para
-- poder resolver nombre y color por join simple en vez de hardcodearlo en el JS.
-- Columnas NOT NULL sin DEFAULT explicito en este INSERT (MOSTRAR_CATEGORIA,
-- PERMITIR_IMPUTAR, MUESTRA_MENSAJE_ALERTA, UTILIZADO, DADO_DE_BAJA) toman su
-- DEFAULT 0 de tabla.

INSERT INTO ESTADOS_DEUDAS (COD_ESTADO_DEUDA, ESTADO, COLOR_WEB, ACTIVA)
VALUES (-1, 'SIN MANT', '#c7c2c2', 1);
