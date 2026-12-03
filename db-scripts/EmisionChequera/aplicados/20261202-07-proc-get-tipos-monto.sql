-- Change: fl-emision-chequera-vencimientos-datagrid | Task: 3.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-02
-- Change: fl-emision-chequera-vencimientos-datagrid | Task: 3.3 | Destino: DESARROLLO
-- Crea PROC_GET_TIPOS_MONTO: opciones del dominio T_TIPO_MONTO ('Importe', 'Porcentaje') para el
-- DATASET de las columnas TIPO_MONTO_PUNITORIO / TIPO_MONTO_DESCUENTO de grillaVencimientos.
-- Inverso: DROP PROCEDURE PROC_GET_TIPOS_MONTO;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_TIPOS_MONTO
RETURNS (
  TIPO_MONTO VARCHAR(10),
  DESCRIPCION VARCHAR(10)
)
AS
/*
  Nombre: PROC_GET_TIPOS_MONTO
  Descripcion: Devuelve los valores validos del dominio T_TIPO_MONTO, con 'Importe' primero (valor por
               defecto del dominio).
  Ultima modificacion: 2026-12-02
*/
BEGIN
  TIPO_MONTO = 'Importe';
  DESCRIPCION = 'Importe';
  SUSPEND;

  TIPO_MONTO = 'Porcentaje';
  DESCRIPCION = 'Porcentaje';
  SUSPEND;
END^

SET TERM ; ^
