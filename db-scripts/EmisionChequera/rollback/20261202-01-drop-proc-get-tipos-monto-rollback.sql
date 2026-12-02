-- Change: fl-emision-chequera-tipo-monto-dominio | Task: 1.1 | Rollback de 01-drop-proc-get-tipos-monto.sql
-- Estado previo: PROC_GET_TIPOS_MONTO tal como lo creo el change fl-emision-chequera-vencimientos-datagrid (aplicados/20261202-07).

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
