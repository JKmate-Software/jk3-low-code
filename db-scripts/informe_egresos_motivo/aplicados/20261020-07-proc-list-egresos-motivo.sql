-- Change: amo-informe-egresos-motivo | Task: 2.7 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.7
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_LIST_EGRESOS_MOTIVO (publico, expuesto por el webservice del mismo nombre - GRILLA_EGRESOS)
  Requiere: TABLA_TEMPORAL_FILTRO / PROC_LLENAR_TABLA_TEMP_FILTRO (existentes, sin cambios).
  Inverso:
    DROP PROCEDURE PROC_LIST_EGRESOS_MOTIVO;

  Ajustado con el prechequeo en Plenitud (task 1.1, 2026-10-20): las retenciones son movimientos propios
  vinculados solo a la factura, asi que se informan por factura en la fila de su primer pago; no hay cuotas
  anuladas en pagos vigentes (se mantiene el filtro de ANULADO).

  Archivo solo ASCII a proposito (base ISO8859_1): los mensajes y motivos se redactaron sin acentos, y la
  categoria "Reversion de fondos" se excluye con STARTING WITH 'Reversi'.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_EGRESOS_MOTIVO (
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE,
    P_COD_EMPRESA INTEGER,
    P_FILTRO_TIPOS_COMP INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    NRO_FILA INTEGER,
    COD_MOVIMIENTO_FONDO INTEGER,
    FECHA DATE,
    NRO_COMPROBANTE VARCHAR(15),
    TIPO_COMPROBANTE VARCHAR(50),
    MOTIVO VARCHAR(30),
    TERCERO VARCHAR(100),
    NRO_DOCUMENTO VARCHAR(30),
    CONCEPTO VARCHAR(50),
    TOTAL_EGRESO DECIMAL(18,3),
    NRO_FACTURA VARCHAR(15),
    FECHA_FACTURA DATE,
    MONTO_APLICADO DECIMAL(18,3),
    RETENCION_FUENTE DECIMAL(18,3),
    RETENCION_ICA DECIMAL(18,3),
    RETENCION_IVA DECIMAL(18,3),
    EMPRESA VARCHAR(50)
)
AS
DECLARE VARIABLE COD_PROVEEDOR_MOV INTEGER;
DECLARE VARIABLE COD_CLIENTE_MOV INTEGER;
DECLARE VARIABLE COD_COMPROBANTE_FACTURA INTEGER;
DECLARE VARIABLE COD_PRIMER_PAGO INTEGER;
DECLARE VARIABLE FILAS_MOVIMIENTO INTEGER;
BEGIN
  /*
    Nombre: PROC_LIST_EGRESOS_MOTIVO
    Descripcion: Egresos (MOVIMIENTOS_FONDOS) de un periodo cuyos tipos de comprobante estan en
      P_FILTRO_TIPOS_COMP (TABLA_TEMPORAL_FILTRO), con el motivo de cada uno. Por movimiento gana la primera
      regla que devuelve filas:
        1. Cuotas aplicadas en CUOTAS_PROVEEDORES: una fila por factura cancelada ('Pago de factura'), con
           MONTO_APLICADO = suma de MONTO_PAGADO.
        2. Proveedor del movimiento ('Anticipo a proveedor') o cliente ('Pago a cliente').
        3. Terceros de las lineas al DEBE de DET_MOVIMIENTOS_FONDOS ('Tercero del detalle'), una fila por tercero.
        4. Ninguno de los anteriores ('Sin tercero'), con el CONCEPTO.
      Retenciones: en la regla 1, las de la factura (PROVEEDORES_RET_IVA_FUENTE de movimientos vigentes), solo
      si este movimiento es el primer pago de la factura (el vigente mas antiguo con cuotas de la factura que no
      es de retencion, sin importar periodo ni tipos marcados); si no, y en 2 a 4, van en 0. Excluye anulados,
      la categoria "Reversion de fondos" y los movimientos revertidos (COD_MOVIMIENTO_REVERTIDO de otro
      movimiento).
      P_COD_EMPRESA NULL o -1 = todas (TIPOS_COMPROBANTES.COD_EMPRESA). Si un filtro es invalido devuelve una
      sola fila con RESULTADO = 0 y MENSAJE_ERROR. Alimenta GRILLA_EGRESOS de abm/informe_egresos_motivo.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  RESULTADO = 0;

  IF (:P_FECHA_DESDE IS NULL OR :P_FECHA_HASTA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Ingrese la fecha desde y la fecha hasta';
    SUSPEND;
    EXIT;
  END

  IF (:P_FECHA_DESDE > :P_FECHA_HASTA) THEN
  BEGIN
    MENSAJE_ERROR = 'La fecha desde no puede ser posterior a la fecha hasta';
    SUSPEND;
    EXIT;
  END

  IF (:P_FILTRO_TIPOS_COMP IS NULL OR NOT EXISTS (
    SELECT 1 FROM TABLA_TEMPORAL_FILTRO F WHERE F.FILTRO = :P_FILTRO_TIPOS_COMP)) THEN
  BEGIN
    MENSAJE_ERROR = 'Marque al menos un tipo de comprobante en la grilla';
    SUSPEND;
    EXIT;
  END

  P_COD_EMPRESA = NULLIF(:P_COD_EMPRESA, -1);
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  NRO_FILA = 0;

  FOR
    SELECT MF.COD_MOVIMIENTO_FONDO, CAST(MF.FECHA AS DATE),
      COALESCE(MF.NRO_COMPROBANTE, MF.NRO_COMPROBANTE_FONDO),
      TC.DESCRIPCION, MF.CONCEPTO, MF.TOTAL, E.RAZON_SOCIAL, MF.COD_PROVEEDOR, MF.COD_CLIENTE
    FROM MOVIMIENTOS_FONDOS MF
    INNER JOIN TABLA_TEMPORAL_FILTRO FT ON FT.FILTRO = :P_FILTRO_TIPOS_COMP
      AND FT.CLAVE_UNICA = MF.COD_TIPO_COMPROBANTE
    INNER JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = MF.COD_TIPO_COMPROBANTE
    LEFT JOIN EMPRESAS E ON E.COD_EMPRESA = TC.COD_EMPRESA
    WHERE MF.FECHA >= :P_FECHA_DESDE
      AND MF.FECHA < DATEADD(1 DAY TO :P_FECHA_HASTA)
      AND MF.ANULADO = 0
      AND COALESCE(TC.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
      AND COALESCE(TC.COD_EMPRESA, -1) = COALESCE(:P_COD_EMPRESA, TC.COD_EMPRESA, -1)
      AND NOT EXISTS (
        SELECT 1
        FROM MOVIMIENTOS_FONDOS R
        WHERE R.COD_MOVIMIENTO_REVERTIDO = MF.COD_MOVIMIENTO_FONDO)
    ORDER BY MF.FECHA, 3, MF.COD_MOVIMIENTO_FONDO
    INTO :COD_MOVIMIENTO_FONDO, :FECHA, :NRO_COMPROBANTE, :TIPO_COMPROBANTE, :CONCEPTO, :TOTAL_EGRESO,
      :EMPRESA, :COD_PROVEEDOR_MOV, :COD_CLIENTE_MOV
  DO
  BEGIN
    FILAS_MOVIMIENTO = 0;

    /* 1. Facturas canceladas por el movimiento */
    MOTIVO = 'Pago de factura';
    FOR
      SELECT CR.COD_COMPROBANTE_PROVEEDOR, F.NRO_COMPROBANTE, F.FECHA, P.RAZON_SOCIAL, P.CUIT,
        SUM(CP.MONTO_PAGADO)
      FROM CUOTAS_PROVEEDORES CP
      INNER JOIN CREDITOS_PROVEEDORES CR ON CR.COD_CREDITO_PROVEEDOR = CP.COD_CREDITO_PROVEEDOR
      LEFT JOIN COMPROBANTES_PROVEEDORES F ON F.COD_COMPROBANTE_PROVEEDOR = CR.COD_COMPROBANTE_PROVEEDOR
      LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = COALESCE(F.COD_PROVEEDOR, CR.COD_PROVEEDOR)
      WHERE CP.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
        AND COALESCE(CP.ANULADO, 0) = 0
      GROUP BY 1, 2, 3, 4, 5
      ORDER BY 3, 2
      INTO :COD_COMPROBANTE_FACTURA, :NRO_FACTURA, :FECHA_FACTURA, :TERCERO, :NRO_DOCUMENTO, :MONTO_APLICADO
    DO
    BEGIN
      RETENCION_FUENTE = 0;
      RETENCION_ICA = 0;
      RETENCION_IVA = 0;
      COD_PRIMER_PAGO = NULL;

      /* Primer pago de la factura: movimiento vigente mas antiguo con cuotas de la factura que no es de
         retencion (las retenciones son movimientos propios, vinculados al pago solo por la factura) */
      IF (:COD_COMPROBANTE_FACTURA IS NOT NULL) THEN
        SELECT FIRST 1 PM.COD_MOVIMIENTO_FONDO
        FROM CREDITOS_PROVEEDORES PCR
        INNER JOIN CUOTAS_PROVEEDORES PC ON PC.COD_CREDITO_PROVEEDOR = PCR.COD_CREDITO_PROVEEDOR
        INNER JOIN MOVIMIENTOS_FONDOS PM ON PM.COD_MOVIMIENTO_FONDO = PC.COD_MOVIMIENTO_FONDO
        INNER JOIN TIPOS_COMPROBANTES PT ON PT.COD_TIPO_COMPROBANTE = PM.COD_TIPO_COMPROBANTE
        WHERE PCR.COD_COMPROBANTE_PROVEEDOR = :COD_COMPROBANTE_FACTURA
          AND COALESCE(PC.ANULADO, 0) = 0
          AND PM.ANULADO = 0
          AND COALESCE(PT.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
          AND NOT EXISTS (
            SELECT 1 FROM MOVIMIENTOS_FONDOS PR2 WHERE PR2.COD_MOVIMIENTO_REVERTIDO = PM.COD_MOVIMIENTO_FONDO)
          AND NOT EXISTS (
            SELECT 1 FROM PROVEEDORES_RET_IVA_FUENTE PRT WHERE PRT.COD_MOVIMIENTO_FONDO = PM.COD_MOVIMIENTO_FONDO)
        ORDER BY PM.FECHA, PM.COD_MOVIMIENTO_FONDO
        INTO :COD_PRIMER_PAGO;

      IF (:COD_PRIMER_PAGO = :COD_MOVIMIENTO_FONDO) THEN
        SELECT COALESCE(SUM(PR.RETENCION_FUENTE), 0), COALESCE(SUM(PR.RETENCION_ICA), 0),
          COALESCE(SUM(PR.RETENCION_IVA), 0)
        FROM PROVEEDORES_RET_IVA_FUENTE PR
        INNER JOIN MOVIMIENTOS_FONDOS RM ON RM.COD_MOVIMIENTO_FONDO = PR.COD_MOVIMIENTO_FONDO
        INNER JOIN TIPOS_COMPROBANTES RT ON RT.COD_TIPO_COMPROBANTE = RM.COD_TIPO_COMPROBANTE
        WHERE PR.COD_COMPROBANTE_PROVEEDOR = :COD_COMPROBANTE_FACTURA
          AND RM.ANULADO = 0
          AND COALESCE(RT.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
          AND NOT EXISTS (
            SELECT 1 FROM MOVIMIENTOS_FONDOS RR WHERE RR.COD_MOVIMIENTO_REVERTIDO = RM.COD_MOVIMIENTO_FONDO)
        INTO :RETENCION_FUENTE, :RETENCION_ICA, :RETENCION_IVA;

      NRO_FILA = :NRO_FILA + 1;
      FILAS_MOVIMIENTO = :FILAS_MOVIMIENTO + 1;
      SUSPEND;
    END

    IF (:FILAS_MOVIMIENTO = 0) THEN
    BEGIN
      NRO_FACTURA = NULL;
      FECHA_FACTURA = NULL;
      TERCERO = NULL;
      NRO_DOCUMENTO = NULL;

      /* Sin factura no hay retenciones que atribuir */
      RETENCION_FUENTE = 0;
      RETENCION_ICA = 0;
      RETENCION_IVA = 0;

      IF (:COD_PROVEEDOR_MOV IS NOT NULL) THEN
      BEGIN
        /* 2a. Proveedor del movimiento, sin facturas aplicadas */
        MOTIVO = 'Anticipo a proveedor';
        SELECT P.RAZON_SOCIAL, P.CUIT
        FROM PROVEEDORES P
        WHERE P.COD_PROVEEDOR = :COD_PROVEEDOR_MOV
        INTO :TERCERO, :NRO_DOCUMENTO;

        MONTO_APLICADO = :TOTAL_EGRESO;
        NRO_FILA = :NRO_FILA + 1;
        SUSPEND;
      END
      ELSE IF (:COD_CLIENTE_MOV IS NOT NULL) THEN
      BEGIN
        /* 2b. Cliente del movimiento */
        MOTIVO = 'Pago a cliente';
        SELECT CL.NOMBRE, COALESCE(CL.CUIT, CL.NRO_DOCUMENTO)
        FROM CLIENTES CL
        WHERE CL.COD_CLIENTE = :COD_CLIENTE_MOV
        INTO :TERCERO, :NRO_DOCUMENTO;

        MONTO_APLICADO = :TOTAL_EGRESO;
        NRO_FILA = :NRO_FILA + 1;
        SUSPEND;
      END
      ELSE
      BEGIN
        /* 3. Terceros de las lineas al DEBE */
        MOTIVO = 'Tercero del detalle';
        FOR
          SELECT COALESCE(NULLIF(TRIM(D.TERCERO), ''), P.RAZON_SOCIAL),
            COALESCE(NULLIF(TRIM(D.NRO_DOCUMENTO), ''), P.CUIT),
            SUM(D.DEBE)
          FROM DET_MOVIMIENTOS_FONDOS D
          LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = D.COD_PROVEEDOR
          WHERE D.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
            AND D.DEBE > 0
            AND (NULLIF(TRIM(D.TERCERO), '') IS NOT NULL
              OR NULLIF(TRIM(D.NRO_DOCUMENTO), '') IS NOT NULL
              OR D.COD_PROVEEDOR IS NOT NULL)
          GROUP BY 1, 2
          ORDER BY 1, 2
          INTO :TERCERO, :NRO_DOCUMENTO, :MONTO_APLICADO
        DO
        BEGIN
          NRO_FILA = :NRO_FILA + 1;
          FILAS_MOVIMIENTO = :FILAS_MOVIMIENTO + 1;
          SUSPEND;
        END

        IF (:FILAS_MOVIMIENTO = 0) THEN
        BEGIN
          /* 4. Sin tercero: solo el concepto */
          MOTIVO = 'Sin tercero';
          TERCERO = NULL;
          NRO_DOCUMENTO = NULL;
          MONTO_APLICADO = :TOTAL_EGRESO;
          NRO_FILA = :NRO_FILA + 1;
          SUSPEND;
        END
      END
    END
  END
END^

SET TERM ; ^
