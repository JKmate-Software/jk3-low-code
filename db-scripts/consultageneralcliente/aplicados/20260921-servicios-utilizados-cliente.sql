-- Change: amo-consultageneralcliente-tab-servicios-utilizados (Tarea JKmate #6044)
-- Agrega el tab "Servicios Utilizados" en abm/consultageneralcliente (replica TabSheet4 del
-- Delphi UFormConsultaGralCliente). Dos SP nuevos y dedicados, aislados de los SP hermanos
-- existentes PROC_SERV_ADQUIRIDOS / PROC_SERV_ADQUIRIDOS_UTIL (3 consumidores verificados con
-- JKMT_DONDE_SE_USA: abm/consultageneralxcliente, abm/frame_buscadorclientes,
-- abm/emisionlistadocargos) -- no se tocan.
--
-- NOTA (2026-09-21): el ALTER TABLE HIST_ARTICULOS_ADQUIRIDOS ADD COD_PROPUESTA_USO INTEGER +
-- FK_HIST_ARTICULOS_ADQUI_USO ya se ejecutó y está confirmado en la base (verificado con
-- RDB$RELATION_FIELDS/RDB$RELATION_CONSTRAINTS) -- no se repite acá porque ADD COLUMN no es
-- idempotente. Lo que falta son los dos procedures: la primera corrida del script completo se
-- cortó a mitad de camino porque faltaba el SET TERM alrededor de los CREATE OR ALTER PROCEDURE
-- (el cliente SQL corta por ';' y el cuerpo de un procedure tiene ';' internos) -- agregado abajo.
-- CREATE OR ALTER sí es idempotente, así que este script se puede re-ejecutar sin problema.

SET TERM ^ ;

-- Saldo de servicios disponibles por cliente (solo rama cliente: COD_PROPUESTA está 100% NULL en
-- la base real medida en design.md, así que la rama de propuesta del Delphi nunca aportaría filas
-- acá -- ver design.md Decisions).
CREATE OR ALTER PROCEDURE PROC_GET_SERV_ADQ_DISP_X_CLI (
    COD_CLIENTE INTEGER
)
RETURNS (
    RESERVADO_A VARCHAR(150),
    DESCRIPCION VARCHAR(100),
    CANTIDAD NUMERIC(12, 3)
)
AS
BEGIN
  FOR
    SELECT CAST('CLI: ' || P.NOMBRE AS VARCHAR(150)), A.DESCRIPCION,
      SUM(HA.CANTIDAD * CASE WHEN HA.ALTA_BAJA = 'A' THEN 1 ELSE -1 END) AS CANTIDAD
    FROM HIST_ARTICULOS_ADQUIRIDOS HA
    INNER JOIN ARTICULOS A ON HA.COD_ARTICULO = A.COD_ARTICULO
    INNER JOIN CLIENTES P ON P.COD_CLIENTE = HA.COD_CLIENTE
    WHERE HA.COD_CLIENTE = :COD_CLIENTE
    GROUP BY P.NOMBRE, A.DESCRIPCION
    INTO :RESERVADO_A, :DESCRIPCION, :CANTIDAD
  DO
  BEGIN
    SUSPEND;
  END
END^

-- Detalle de servicios utilizados (bajas) por cliente y, opcionalmente, por propuesta. UNION de
-- la rama cliente (HA.COD_CLIENTE) y la rama propuesta (HA.COD_PROPUESTA_USO), ambas ALTA_BAJA='B',
-- sin deduplicar cuando el mismo consumo cae en las dos ramas (fidelidad al Delphi -- ver
-- design.md Decisions). RESERVADO_A usa COALESCE(HA.OBSERVACION, '') para no perder el dato
-- disponible (CLI:/PROP:) cuando falta la observación (29% de los casos medido en design.md).
CREATE OR ALTER PROCEDURE PROC_GET_SERV_UTIL_X_CLI_PROP (
    COD_CLIENTE INTEGER,
    COD_PROPUESTA INTEGER
)
RETURNS (
    FECHA DATE,
    NRO_COMPROBANTE VARCHAR(15),
    CANTIDAD NUMERIC(12, 3),
    DESCRIPCION VARCHAR(100),
    RESERVADO_A VARCHAR(1500)
)
AS
BEGIN
  FOR
    SELECT HA.FECHA, HA.NRO_COMPROBANTE, HA.CANTIDAD, A.DESCRIPCION,
      CAST('OBS: ' || COALESCE(HA.OBSERVACION, '') || ' CLI: ' || P.NOMBRE AS VARCHAR(1500)) AS RESERVADO_A
    FROM HIST_ARTICULOS_ADQUIRIDOS HA
    INNER JOIN ARTICULOS A ON HA.COD_ARTICULO = A.COD_ARTICULO
    INNER JOIN CLIENTES P ON P.COD_CLIENTE = HA.COD_CLIENTE
    WHERE HA.COD_CLIENTE = :COD_CLIENTE
    AND HA.ALTA_BAJA = 'B'

    UNION ALL

    SELECT HA.FECHA, HA.NRO_COMPROBANTE, HA.CANTIDAD, A.DESCRIPCION,
      CAST('OBS: ' || COALESCE(HA.OBSERVACION, '') || ' PROP: ' || CAST(PR.LEGAJO AS VARCHAR(20)) AS VARCHAR(1500)) AS RESERVADO_A
    FROM HIST_ARTICULOS_ADQUIRIDOS HA
    INNER JOIN ARTICULOS A ON HA.COD_ARTICULO = A.COD_ARTICULO
    INNER JOIN PROPUESTA PR ON PR.COD_PROPUESTA = HA.COD_PROPUESTA_USO
    WHERE HA.COD_PROPUESTA_USO = :COD_PROPUESTA
    AND HA.ALTA_BAJA = 'B'

    ORDER BY 1, 2, 4
    INTO :FECHA, :NRO_COMPROBANTE, :CANTIDAD, :DESCRIPCION, :RESERVADO_A
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
