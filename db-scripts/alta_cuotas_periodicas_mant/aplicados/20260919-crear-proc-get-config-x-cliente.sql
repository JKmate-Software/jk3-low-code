-- Change OpenSpec: ap-alta-cuotas-periodicas-mant-flujo-completo
-- Formulario: abm/alta_cuotas_periodicas_mant (proceso 111741591)
-- Task: 2.1
--
-- Crea PROC_GET_CONFIG_X_CLIENTE: control anti-duplicado por cliente para el camino de alta
-- SIN propuesta. Alimenta la misma GRILLA_CUOTAS que hoy llena PROC_GET_CONFIG_X_PROPUESTA.
--
-- Decisiones que lo diferencian de PROC_GET_CONFIG_X_PROPUESTA:
--
-- 1. Mismo contrato de salida (11 campos, mismos nombres, mismos tipos y mismo orden) para que
--    la grilla sirva a los dos caminos sin agregar, quitar ni renombrar columnas.
--
-- 2. LEFT JOIN en vez de INNER JOIN sobre TIPOS_COMPROBANTES, MONEDAS y ESTADOS_DEUDAS. El SP
--    por propuesta usa INNER, que descartaria en silencio cualquier configuracion sin
--    comprobante de factura, sin moneda o sin estado de deuda. En un control anti-duplicado una
--    fila omitida produce exactamente la duplicacion que el control debia evitar, asi que el
--    criterio se invierte: se muestra todo. (design.md, Decision 5; el spec
--    control-duplicados-cuota-cliente lo pide como "Ninguna configuracion se oculta por datos
--    incompletos". La Decision 5 nombra TIPOS_COMPROBANTES y MONEDAS; ESTADOS_DEUDAS se suma
--    por el mismo motivo y con el mismo efecto.)
--    Hoy en HONDURAS las 17.488 filas de CONFIG_CUOTAS_PERIODICAS tienen las tres referencias
--    completas, asi que el cambio de JOIN no altera el resultado actual: es defensivo.
--
-- 3. NO lleva el filtro "AND CP.COD_PROPUESTA IS NOT NULL" que tiene el SP por propuesta.
--    Justamente las configuraciones sin propuesta (338 historicas) son las que este camino
--    necesita mostrar.

CREATE OR ALTER PROCEDURE PROC_GET_CONFIG_X_CLIENTE (
    COD_CLIENTE_ING INTEGER
)
RETURNS (
    COD_CONFIGURACION INTEGER,
    COD_CLIENTE INTEGER,
    DESCRIPCION VARCHAR(50),
    FECHA_INICIO DATE,
    COD_PROPUESTA INTEGER,
    NOMBRE VARCHAR(100),
    LEGAJO INTEGER,
    ESTADO VARCHAR(50),
    IMPORTE NUMERIC(13,3),
    MONEDA VARCHAR(20),
    COD_EMPRESA INTEGER
)
AS
BEGIN
  FOR
    SELECT CP.COD_CONFIGURACION, CP.COD_CLIENTE, CP.DESCRIPCION,
           CP.FECHA_INICIO, CP.COD_PROPUESTA,
           (SELECT C.NOMBRE FROM CLIENTES C WHERE C.COD_CLIENTE = CP.COD_CLIENTE) AS NOMBRE,
           (SELECT P.LEGAJO FROM PROPUESTA P WHERE P.COD_PROPUESTA = CP.COD_PROPUESTA) AS LEGAJO,
           E.ESTADO, CP.IMPORTE, MM.MONEDA, TC.COD_EMPRESA
    FROM CONFIG_CUOTAS_PERIODICAS CP
    LEFT JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = CP.COD_ESTADO_DEUDA
    LEFT JOIN MONEDAS MM ON MM.COD_MONEDA = CP.COD_MONEDA
    LEFT JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = CP.COD_TIPO_COMPROBANTE_FACTURA
    WHERE CP.COD_CLIENTE = :COD_CLIENTE_ING
    ORDER BY CP.FECHA_INICIO DESC, CP.COD_CONFIGURACION DESC
    INTO
        :COD_CONFIGURACION, :COD_CLIENTE, :DESCRIPCION, :FECHA_INICIO, :COD_PROPUESTA,
        :NOMBRE, :LEGAJO, :ESTADO, :IMPORTE, :MONEDA, :COD_EMPRESA
  DO
  BEGIN
    SUSPEND;
  END
END
