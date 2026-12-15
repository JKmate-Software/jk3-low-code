-- PARA ORGANIZACION MARTINEZ S.A. -- paquete fl-7122, archivo 1 de 2. Correr completo (lleva su SET TERM). Ver fl-7122-README.md
-- Change fl-tarea-7122-combo-gasto-moratorio (tarea #7122, ticket #75522)
-- PROC_GET_GASTOS_X_CAT_GASTO: procedure nuevo, lista los gastos de una categoria para el combo SelectGastoPun
-- de abm/imputyfacturacion. Aplicar ANTES que fl-7122-proc_procesar_pagos_yf.sql (no depende de el, solo orden de paquete).
-- Inverso: DROP PROCEDURE PROC_GET_GASTOS_X_CAT_GASTO; (antes, quitar el webservice del mismo nombre)
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_GASTOS_X_CAT_GASTO (
    P_COD_CAT_GASTO INTEGER
)
RETURNS (
    COD_GASTO INTEGER,
    DESCRIPCION VARCHAR(50)
)
AS
/* Nombre: PROC_GET_GASTOS_X_CAT_GASTO
     Descripcion: lista los gastos (GASTOS) de una categoria de gasto, ordenados por descripcion. Lo usa el combo
       SelectGastoPun (Gasto Moratorio) de abm/imputyfacturacion. Sin categoria o sin gastos no devuelve filas.
     Ultima modificacion: 2026-12-04 -- change fl-tarea-7122-combo-gasto-moratorio (tarea #7122, ticket #75522). */
BEGIN
  FOR
    SELECT G.COD_GASTO, G.DESCRIPCION
    FROM GASTOS G
    WHERE G.COD_CAT_GASTO = :P_COD_CAT_GASTO
    ORDER BY G.DESCRIPCION
    INTO :COD_GASTO, :DESCRIPCION
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
