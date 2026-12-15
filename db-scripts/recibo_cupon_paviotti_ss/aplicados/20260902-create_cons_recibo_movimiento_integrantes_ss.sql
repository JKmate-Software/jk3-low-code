-- Change OpenSpec: recibo-paviotti-ss-procedures (Tarea JKmate #5887)
-- Nombre: CONS_RECIBO_MOV_INTEGRANTES
-- Descripcion: Integrantes activos de un contrato de Servicios Sociales (CONFIG_CUOTA_PER_CLIENTES
--   con FECHA_SALIDA IS NULL), ordenados por ORDEN, para la seccion "Integrantes" del cupon de
--   cobranza Paviotti (y otros circuitos de Servicios Sociales que usen el mismo esquema).
-- Ultima modificacion: 2026-09-02 (renombrado de CONS_RECIBO_MOVIMIENTO_INTEGRANTES_SS -- excedia
--   el limite de 31 caracteres de identificador de Firebird 3, Tarea JKmate #5887)
-- Nota: sigue el prefijo CONS_RECIBO_MOV_* de la familia de procedures ya existente para
--   este mismo cupon (CONS_RECIBO_MOVIMIENTO_ENCAB/COBROS/CONTR/DOC/GRAL/MOV), en vez del prefijo
--   PROC_GET_/PROC_LIST_ de convenciones-jkmate:firebird-conventions -- consistencia con la
--   familia inmediata sobre la convencion general para esta familia de reportes.

CREATE OR ALTER PROCEDURE CONS_RECIBO_MOV_INTEGRANTES (
    COD_CONFIGURACION INTEGER
)
RETURNS (
    COD_CLIENTE INTEGER,
    NOMBRE VARCHAR(100),
    FECHA_HABILITACION DATE,
    FECHA_HABILITACION_FMT VARCHAR(20),
    ORDEN INTEGER
)
AS
BEGIN
  FOR
    SELECT C.COD_CLIENTE, CL.NOMBRE, C.FECHA_HABILITACION, C.ORDEN
    FROM CONFIG_CUOTA_PER_CLIENTES C
    INNER JOIN CLIENTES CL ON CL.COD_CLIENTE = C.COD_CLIENTE
    WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
      AND C.FECHA_SALIDA IS NULL
    ORDER BY C.ORDEN
    INTO :COD_CLIENTE, :NOMBRE, :FECHA_HABILITACION, :ORDEN
  DO
  BEGIN
    SELECT F.FECHA_SALIDA
    FROM FORMATO_FECHA_COMP(:FECHA_HABILITACION, 'DDMMAAAA', '/') F
    INTO :FECHA_HABILITACION_FMT;

    SUSPEND;
  END
END
