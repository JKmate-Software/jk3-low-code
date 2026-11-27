-- Change: apt-tarea-7008-isr-fecha-baja-por-contrato | Task: 3.1 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-27
/*
  Change: apt-tarea-7008-isr-fecha-baja-por-contrato | Tarea JKmate #7008 | Ticket JKmate #72215
  Base destino: tepic-prod (firebird-clientes, base "tepic-prod"). NO es DESARROLLO.
  Cambio de datos en CONTRATOS, FUERA de la excepcion trabajo-en-tepic-prod (cubre SPs y tablas ISR_*):
  requiere el ok explicito del desarrollador sobre este script. No se sube al repositorio de migraciones.

  Que hace: los contratos CANCELADOS con FECHA_BAJA = 1900-01-01 (valor por defecto de la migracion)
  pasan a:
    - la ultima cancelacion CONCLUIDO de MIG_VENTA del articulo del contrato (exacto; si no, mismo
      prefijo de 5 sin otro contrato de la propuesta con ese articulo exacto): 205 contratos,
      fechas entre 24/08/2016 y 24/11/2025;
    - 31/07/2016 si Intelisis no tiene ningun dato de baja (decision del desarrollador, 2026-11-27):
      252 contratos, todos con alta entre 31/12/1988 y 16/05/2016.
  Ademas, COD_MOTIVO_BAJA = 4 ("Cancelación automática", MOTIVOS_BAJAS_CONTRATOS) en los 457: hoy todos
  lo tienen NULL (2026-11-27). Pedido del desarrollador.
  Los 2 contratos VIGENTES con 1900-01-01 quedan como estan (se reportan a IT).

  Filas esperadas: 457 (conteo del 2026-11-27). Si difiere, parar y revisar antes de confirmar.
  Idempotente: el ON repite FECHA_BAJA < 01/01/1901.
  Sin triggers de update en CONTRATOS (solo before insert: CRE_CONTRATOS, TR_CONTRATOS_INS, TR_CONTRATOS_2).
  Rollback: rollback/apt-tarea-7008-isr-fecha-baja-por-contrato-02-contratos-fecha-baja-rollback.sql
  (vuelve a FECHA_BAJA 1900-01-01 y COD_MOTIVO_BAJA NULL los COD_CONTRATO leidos antes de aplicar).
  1 sentencia.
*/

MERGE INTO CONTRATOS C
USING (
  SELECT B.COD_CONTRATO,
         COALESCE(
           (SELECT MAX(CAST(MV.FECHAEMISION AS DATE))
            FROM MIG_CONTRATO MC
            INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
            WHERE MC.COD_PROPUESTA = B.COD_PROPUESTA
              AND MV.ESTATUS = 'CONCLUIDO'
              AND MV.VVICSFCONTRATODARTICULO = B.ARTICULO),
           (SELECT MAX(CAST(MV.FECHAEMISION AS DATE))
            FROM MIG_CONTRATO MC
            INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
            WHERE MC.COD_PROPUESTA = B.COD_PROPUESTA
              AND MV.ESTATUS = 'CONCLUIDO'
              AND LEFT(MV.VVICSFCONTRATODARTICULO, 5) = LEFT(B.ARTICULO, 5)
              AND NOT EXISTS (SELECT 1 FROM CONTRATOS C2
                              INNER JOIN DET_COMPROBANTES D2 ON D2.COD_TALONARIO = C2.COD_TALONARIO AND D2.NRO_COMPROBANTE = C2.NRO_COMPROBANTE
                              WHERE C2.COD_PROPUESTA = B.COD_PROPUESTA AND C2.COD_CONTRATO <> B.COD_CONTRATO
                                AND D2.COD_ARTICULO = MV.VVICSFCONTRATODARTICULO)),
           DATE '2016-07-31') AS FECHA_BAJA_NUEVA
  FROM (
    SELECT C1.COD_CONTRATO, C1.COD_PROPUESTA,
           (SELECT FIRST 1 D.COD_ARTICULO FROM DET_COMPROBANTES D
            WHERE D.COD_TALONARIO = C1.COD_TALONARIO AND D.NRO_COMPROBANTE = C1.NRO_COMPROBANTE) AS ARTICULO
    FROM CONTRATOS C1
    INNER JOIN ESTADOS_CONTRATOS E ON E.COD_ESTADO_CONTRATO = C1.COD_ESTADO_CONTRATO AND E.ESTADO = 'CANCELADO'
    WHERE C1.FECHA_BAJA < '01/01/1901'
  ) B
) S
ON (C.COD_CONTRATO = S.COD_CONTRATO AND C.FECHA_BAJA < '01/01/1901')
WHEN MATCHED THEN
  UPDATE SET C.FECHA_BAJA = S.FECHA_BAJA_NUEVA,
             C.COD_MOTIVO_BAJA = 4;
