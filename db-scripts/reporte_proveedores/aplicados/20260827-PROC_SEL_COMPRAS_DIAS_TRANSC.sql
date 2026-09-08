-- Ticket #72211 — Reporte de compras con indicadores de días transcurridos
-- Change OpenSpec: ticket-72211-reporte-compras-indicadores
-- Objeto: nuevo stored procedure de SOLO LECTURA (no crea/modifica tablas, no hace INSERT/UPDATE).
--
-- Arma una fila por Orden de Compra (o por Nota de Pedido, en sucursales sin OC propia)
-- combinando, vía DET_COMPROBANTES_PROV_ASOC, sus comprobantes de Entrada y Factura asociados.
-- Ver openspec/changes/ticket-72211-reporte-compras-indicadores/design.md (decisiones 1 y 2,
-- incluida la extensión de fan-out a Entrada/Factura) y spec.md para las reglas de negocio.
--
-- Tipos de comprobante hardcodeados (confirmados en la instancia, ver tasks.md 1.1):
--   1073742148 = NPCC   (Nota de Pedido Casa Central / CC)
--   1073742221 = NPCDE  (Nota de Pedido Ciudad del Este / CDE)
--   1073742077 = ORDC   (Orden de Compra CC)
--   1073742250 = OCCDE  (Orden de Compra CDE)
-- Son los únicos tipos con TIPO_COMPROBANTE = 'Orden de compra' en la instancia; el resto de las
-- Notas de Pedido (NPCS, NPSL, NPCOMP, NPCOM, NPPAR, NPKYG, ...) no tienen tipo de OC propio.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SEL_COMPRAS_DIAS_TRANSC (
    FEC_DESDE     DATE,
    FEC_HASTA     DATE,
    COD_SUCURSAL  INTEGER DEFAULT NULL,
    COD_PROVEEDOR INTEGER DEFAULT NULL
)
RETURNS (
    NUM_REQUISIC       VARCHAR(15),
    FECHA_REQUISICION  DATE,
    REQUISITADOR       VARCHAR(50),
    DEPTO              VARCHAR(50),
    SUCURSAL           VARCHAR(50),
    ESTATUS_REQUISIC   VARCHAR(10),
    NUM_ORDEN          VARCHAR(15),
    FECHA_ORDEN        DATE,
    USUARIO_COMPRAS    VARCHAR(50),
    PROVEEDOR          VARCHAR(50),
    IMPORTE_OC         NUMERIC(18,2),
    ESTATUS_OC         VARCHAR(10),
    DIAS_TRANSC_OC     INTEGER,
    NUM_ENTRADA        VARCHAR(15),
    FECHA_ENTRADA      DATE,
    IMPORTE_ENTRADA    NUMERIC(18,2),
    USUARIO_RECEPCION  VARCHAR(50),
    STATUS_ENTRADA     VARCHAR(10),
    DIAS_TRANSC_EC     INTEGER,
    FECHA_FACTURA      DATE,
    NUM_FACTURA        VARCHAR(15),
    IMPORTE            NUMERIC(18,2)
)
AS
DECLARE VARIABLE V_COD_ANCHOR                INTEGER;
DECLARE VARIABLE V_COD_ENTRADA               INTEGER;
DECLARE VARIABLE V_HAY_ENTRADA               SMALLINT;
DECLARE VARIABLE V_FECHA_ORIGEN_MIN_ENTRADA  DATE;
DECLARE VARIABLE V_COD_USUARIO_RECEP         INTEGER;
DECLARE VARIABLE V_COD_FACTURA               INTEGER;
DECLARE VARIABLE V_HAY_FACTURA               SMALLINT;
BEGIN
  FOR SELECT a.COD_ANCHOR, a.NUM_REQUISIC, a.FECHA_REQUISICION, a.REQUISITADOR, a.DEPTO,
             a.SUCURSAL, a.ESTATUS_REQUISIC, a.NUM_ORDEN, a.FECHA_ORDEN, a.USUARIO_COMPRAS,
             a.PROVEEDOR, a.IMPORTE_OC, a.ESTATUS_OC, a.DIAS_TRANSC_OC
      FROM (
        -- ============ Rama 1: ancla = Orden de Compra (ORDC / OCCDE), si ya existe ============
        SELECT
            oc.COD_COMPROBANTE_PROVEEDOR                          AS COD_ANCHOR,
            TRIM(np.NRO_COMPROBANTE)                              AS NUM_REQUISIC,
            np.FECHA                                              AS FECHA_REQUISICION,
            COALESCE(unp.NOMBRE, unp.ALIAS)                       AS REQUISITADOR,
            sec.DESCRIPCION                                       AS DEPTO,
            suc.NOMBRE                                            AS SUCURSAL,
            np.ESTADO_COMPROBANTE                                 AS ESTATUS_REQUISIC,
            TRIM(oc.NRO_COMPROBANTE)                              AS NUM_ORDEN,
            oc.FECHA                                              AS FECHA_ORDEN,
            COALESCE(uoc.NOMBRE, uoc.ALIAS)                       AS USUARIO_COMPRAS,
            COALESCE(prov.NOMBRE_COMERCIAL, prov.RAZON_SOCIAL)    AS PROVEEDOR,
            oc.TOTAL                                              AS IMPORTE_OC,
            oc.ESTADO_COMPROBANTE                                 AS ESTATUS_OC,
            CASE WHEN np.FECHA IS NOT NULL
                 THEN CAST(oc.FECHA - np.FECHA AS INTEGER)
                 ELSE NULL
            END                                                    AS DIAS_TRANSC_OC
        FROM COMPROBANTES_PROVEEDORES oc
        LEFT JOIN COMPROBANTES_PROVEEDORES np ON np.COD_COMPROBANTE_PROVEEDOR = (
            SELECT FIRST 1 o2.COD_COMPROBANTE_PROVEEDOR
            FROM DET_COMPROBANTES_PROV_ASOC d2
            JOIN COMPROBANTES_PROVEEDORES o2 ON o2.COD_COMPROBANTE_PROVEEDOR = d2.COD_COMPROBANTE_PROV_ORIGEN
            JOIN TIPOS_COMPROBANTES tno2 ON tno2.COD_TIPO_COMPROBANTE = o2.COD_TIPO_COMPROBANTE
            WHERE d2.COD_COMPROBANTE_PROV_DESTINO = oc.COD_COMPROBANTE_PROVEEDOR
              AND tno2.TIPO_COMPROBANTE = 'Nota de pedido'
            ORDER BY o2.FECHA ASC, o2.COD_COMPROBANTE_PROVEEDOR ASC
        )
        LEFT JOIN USUARIOS unp   ON unp.COD_USUARIO = np.COD_USUARIO
        LEFT JOIN SECTORES sec   ON sec.COD_SECTOR = np.COD_SECTOR
        LEFT JOIN SUCURSALES suc ON suc.COD_SUCURSAL = COALESCE(np.COD_SUCURSAL, oc.COD_SUCURSAL)
        LEFT JOIN USUARIOS uoc   ON uoc.COD_USUARIO = oc.COD_USUARIO
        LEFT JOIN PROVEEDORES prov ON prov.COD_PROVEEDOR = oc.COD_PROVEEDOR
        WHERE oc.COD_TIPO_COMPROBANTE IN (1073742077, 1073742250)
          AND oc.FECHA BETWEEN :FEC_DESDE AND :FEC_HASTA
          AND (:COD_SUCURSAL IS NULL OR COALESCE(np.COD_SUCURSAL, oc.COD_SUCURSAL) = :COD_SUCURSAL)
          AND (:COD_PROVEEDOR IS NULL OR oc.COD_PROVEEDOR = :COD_PROVEEDOR)

        UNION ALL

        -- ==== Rama 2: ancla = Nota de Pedido de sucursal con OC propia, todavía sin OC ====
        SELECT
            np.COD_COMPROBANTE_PROVEEDOR                          AS COD_ANCHOR,
            TRIM(np.NRO_COMPROBANTE)                              AS NUM_REQUISIC,
            np.FECHA                                              AS FECHA_REQUISICION,
            COALESCE(unp.NOMBRE, unp.ALIAS)                       AS REQUISITADOR,
            sec.DESCRIPCION                                       AS DEPTO,
            suc.NOMBRE                                            AS SUCURSAL,
            np.ESTADO_COMPROBANTE                                 AS ESTATUS_REQUISIC,
            CAST(NULL AS VARCHAR(15))                             AS NUM_ORDEN,
            CAST(NULL AS DATE)                                    AS FECHA_ORDEN,
            CAST(NULL AS VARCHAR(50))                             AS USUARIO_COMPRAS,
            CAST(NULL AS VARCHAR(50))                             AS PROVEEDOR,
            CAST(NULL AS NUMERIC(18,2))                           AS IMPORTE_OC,
            CAST(NULL AS VARCHAR(10))                             AS ESTATUS_OC,
            CAST(NULL AS INTEGER)                                 AS DIAS_TRANSC_OC
        FROM COMPROBANTES_PROVEEDORES np
        LEFT JOIN USUARIOS unp   ON unp.COD_USUARIO = np.COD_USUARIO
        LEFT JOIN SECTORES sec   ON sec.COD_SECTOR = np.COD_SECTOR
        LEFT JOIN SUCURSALES suc ON suc.COD_SUCURSAL = np.COD_SUCURSAL
        WHERE np.COD_TIPO_COMPROBANTE IN (1073742148, 1073742221)
          AND np.FECHA BETWEEN :FEC_DESDE AND :FEC_HASTA
          AND (:COD_SUCURSAL IS NULL OR np.COD_SUCURSAL = :COD_SUCURSAL)
          AND (:COD_PROVEEDOR IS NULL)
          AND NOT EXISTS (
              SELECT 1 FROM DET_COMPROBANTES_PROV_ASOC d3
              JOIN COMPROBANTES_PROVEEDORES dst3 ON dst3.COD_COMPROBANTE_PROVEEDOR = d3.COD_COMPROBANTE_PROV_DESTINO
              JOIN TIPOS_COMPROBANTES tdst3 ON tdst3.COD_TIPO_COMPROBANTE = dst3.COD_TIPO_COMPROBANTE
              WHERE d3.COD_COMPROBANTE_PROV_ORIGEN = np.COD_COMPROBANTE_PROVEEDOR
                AND tdst3.TIPO_COMPROBANTE = 'Orden de compra'
          )

        UNION ALL

        -- ============ Rama 3: ancla = Nota de Pedido de sucursal SIN OC propia (pisada) ============
        SELECT
            np.COD_COMPROBANTE_PROVEEDOR                          AS COD_ANCHOR,
            TRIM(np.NRO_COMPROBANTE)                              AS NUM_REQUISIC,
            np.FECHA                                              AS FECHA_REQUISICION,
            COALESCE(unp.NOMBRE, unp.ALIAS)                       AS REQUISITADOR,
            sec.DESCRIPCION                                       AS DEPTO,
            suc.NOMBRE                                            AS SUCURSAL,
            np.ESTADO_COMPROBANTE                                 AS ESTATUS_REQUISIC,
            TRIM(np.NRO_COMPROBANTE)                              AS NUM_ORDEN,
            np.FECHA                                              AS FECHA_ORDEN,
            COALESCE(unp.NOMBRE, unp.ALIAS)                       AS USUARIO_COMPRAS,
            COALESCE(prov.NOMBRE_COMERCIAL, prov.RAZON_SOCIAL)    AS PROVEEDOR,
            np.TOTAL                                              AS IMPORTE_OC,
            np.ESTADO_COMPROBANTE                                 AS ESTATUS_OC,
            0                                                      AS DIAS_TRANSC_OC
        FROM COMPROBANTES_PROVEEDORES np
        JOIN TIPOS_COMPROBANTES tnp ON tnp.COD_TIPO_COMPROBANTE = np.COD_TIPO_COMPROBANTE
        LEFT JOIN USUARIOS unp   ON unp.COD_USUARIO = np.COD_USUARIO
        LEFT JOIN SECTORES sec   ON sec.COD_SECTOR = np.COD_SECTOR
        LEFT JOIN SUCURSALES suc ON suc.COD_SUCURSAL = np.COD_SUCURSAL
        LEFT JOIN PROVEEDORES prov ON prov.COD_PROVEEDOR = np.COD_PROVEEDOR
        WHERE tnp.TIPO_COMPROBANTE = 'Nota de pedido'
          AND np.COD_TIPO_COMPROBANTE NOT IN (1073742148, 1073742221)
          AND np.FECHA BETWEEN :FEC_DESDE AND :FEC_HASTA
          AND (:COD_SUCURSAL IS NULL OR np.COD_SUCURSAL = :COD_SUCURSAL)
          AND (:COD_PROVEEDOR IS NULL OR np.COD_PROVEEDOR = :COD_PROVEEDOR)
      ) a
      ORDER BY a.FECHA_REQUISICION, a.NUM_REQUISIC
      INTO :V_COD_ANCHOR, :NUM_REQUISIC, :FECHA_REQUISICION, :REQUISITADOR, :DEPTO, :SUCURSAL,
           :ESTATUS_REQUISIC, :NUM_ORDEN, :FECHA_ORDEN, :USUARIO_COMPRAS, :PROVEEDOR, :IMPORTE_OC,
           :ESTATUS_OC, :DIAS_TRANSC_OC
  DO BEGIN
    V_HAY_ENTRADA = 0;

    -- Fan-out: todas las Entradas (Ingreso de stock) asociadas a este ancla (entrega parcial => N filas)
    FOR SELECT DISTINCT d.COD_COMPROBANTE_PROV_DESTINO
        FROM DET_COMPROBANTES_PROV_ASOC d
        JOIN COMPROBANTES_PROVEEDORES dst ON dst.COD_COMPROBANTE_PROVEEDOR = d.COD_COMPROBANTE_PROV_DESTINO
        JOIN TIPOS_COMPROBANTES tdst ON tdst.COD_TIPO_COMPROBANTE = dst.COD_TIPO_COMPROBANTE
        WHERE d.COD_COMPROBANTE_PROV_ORIGEN = :V_COD_ANCHOR
          AND tdst.TIPO_COMPROBANTE = 'Ingreso de stock'
        INTO :V_COD_ENTRADA
    DO BEGIN
      V_HAY_ENTRADA = 1;

      -- Dias Transc EC: fecha de la Entrada menos la fecha más antigua entre TODOS los orígenes
      -- de esa Entrada (puede haber más de uno, independiente del ancla actual)
      SELECT MIN(o.FECHA)
        FROM DET_COMPROBANTES_PROV_ASOC d2
        JOIN COMPROBANTES_PROVEEDORES o ON o.COD_COMPROBANTE_PROVEEDOR = d2.COD_COMPROBANTE_PROV_ORIGEN
        WHERE d2.COD_COMPROBANTE_PROV_DESTINO = :V_COD_ENTRADA
        INTO :V_FECHA_ORIGEN_MIN_ENTRADA;

      SELECT TRIM(e.NRO_COMPROBANTE), e.FECHA, e.TOTAL, e.COD_USUARIO, e.ESTADO_COMPROBANTE
        FROM COMPROBANTES_PROVEEDORES e
        WHERE e.COD_COMPROBANTE_PROVEEDOR = :V_COD_ENTRADA
        INTO :NUM_ENTRADA, :FECHA_ENTRADA, :IMPORTE_ENTRADA, :V_COD_USUARIO_RECEP, :STATUS_ENTRADA;

      SELECT COALESCE(u.NOMBRE, u.ALIAS) FROM USUARIOS u WHERE u.COD_USUARIO = :V_COD_USUARIO_RECEP
        INTO :USUARIO_RECEPCION;

      DIAS_TRANSC_EC = CAST(:FECHA_ENTRADA - :V_FECHA_ORIGEN_MIN_ENTRADA AS INTEGER);

      V_HAY_FACTURA = 0;

      -- Fan-out: todas las Facturas asociadas a esta Entrada (facturación parcial => N filas)
      FOR SELECT DISTINCT d3.COD_COMPROBANTE_PROV_DESTINO
          FROM DET_COMPROBANTES_PROV_ASOC d3
          JOIN COMPROBANTES_PROVEEDORES dst3 ON dst3.COD_COMPROBANTE_PROVEEDOR = d3.COD_COMPROBANTE_PROV_DESTINO
          JOIN TIPOS_COMPROBANTES tdst3 ON tdst3.COD_TIPO_COMPROBANTE = dst3.COD_TIPO_COMPROBANTE
          WHERE d3.COD_COMPROBANTE_PROV_ORIGEN = :V_COD_ENTRADA
            AND tdst3.TIPO_COMPROBANTE = 'Factura'
          INTO :V_COD_FACTURA
      DO BEGIN
        V_HAY_FACTURA = 1;
        SELECT f.FECHA, TRIM(f.NRO_COMPROBANTE), f.TOTAL
          FROM COMPROBANTES_PROVEEDORES f
          WHERE f.COD_COMPROBANTE_PROVEEDOR = :V_COD_FACTURA
          INTO :FECHA_FACTURA, :NUM_FACTURA, :IMPORTE;
        SUSPEND;
      END

      IF (V_HAY_FACTURA = 0) THEN
      BEGIN
        FECHA_FACTURA = NULL;
        NUM_FACTURA = NULL;
        IMPORTE = NULL;
        SUSPEND;
      END
    END

    IF (V_HAY_ENTRADA = 0) THEN
    BEGIN
      NUM_ENTRADA = NULL;
      FECHA_ENTRADA = NULL;
      IMPORTE_ENTRADA = NULL;
      USUARIO_RECEPCION = NULL;
      STATUS_ENTRADA = NULL;
      DIAS_TRANSC_EC = NULL;
      FECHA_FACTURA = NULL;
      NUM_FACTURA = NULL;
      IMPORTE = NULL;
      SUSPEND;
    END
  END
END
^

SET TERM ; ^
