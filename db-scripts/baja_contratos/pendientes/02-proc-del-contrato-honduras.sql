/*
  Change: rg-ticket-74734-baja-contratos-honduras | Task: 1.2
  Crea PROC_DEL_CONTRATO_HONDURAS. Requiere 01-create-contratos-eliminados.sql aplicado.
  Objeto nuevo: sin rollback aparte.
  Inverso:
    DROP PROCEDURE PROC_DEL_CONTRATO_HONDURAS;
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_DEL_CONTRATO_HONDURAS (
    P_COD_CONTRATO        INTEGER,
    P_COD_ESTADO_LUGAR    INTEGER,
    P_COD_ESTADO_PARCELA  INTEGER,
    P_COD_MOTIVO_BAJA     INTEGER,
    P_OBSERVACIONES       VARCHAR(500),
    P_COD_USUARIO         INTEGER
)
RETURNS (
    RESULTADO     SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_DEL_CONTRATO_HONDURAS
  Descripcion: Eliminacion fisica de un contrato para Honduras (formulario abm/baja_contratos, rama
               PRJ_HONDURAS). Reproduce RealizarAnulacion del Delphi moduloparque\EliminacionContratos.pas
               con las validaciones corregidas: rechaza la baja si hay inhumaciones, titulos vigentes o
               cuotas pagadas. Registra la foto del contrato en CONTRATOS_ELIMINADOS, libera los lugares
               y la parcela (primera parcela vigente, como el Delphi), deja historial en
               HIST_ESTADOS_PARCELAS y borra el contrato. No borra planes de venta ni creditos.
               Las excepciones de la base no se capturan: se propagan y Firebird deshace todo.
  Ultima modificacion: 2026-12-17
*/
DECLARE VARIABLE V_COD_PROPUESTA      INTEGER;
DECLARE VARIABLE V_COD_PLAN_VENTA     INTEGER;
DECLARE VARIABLE V_COD_CONFIGURACION  INTEGER;
DECLARE VARIABLE V_COD_PARCELA        INTEGER;
DECLARE VARIABLE V_TITULARES          VARCHAR(1000);
DECLARE VARIABLE V_LUGARES            VARCHAR(2000);
DECLARE VARIABLE V_OBSERVACIONES      VARCHAR(500);
BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    V_OBSERVACIONES = TRIM(COALESCE(:P_OBSERVACIONES, ''));

    /* Parametros */
    IF (P_COD_CONTRATO IS NULL OR P_COD_ESTADO_LUGAR IS NULL OR P_COD_ESTADO_PARCELA IS NULL
        OR P_COD_USUARIO IS NULL) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'Faltan datos: contrato, estado de lugar, estado de parcela o usuario.';
        SUSPEND;
        EXIT;
    END

    IF (V_OBSERVACIONES = '') THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'Ingrese una observación para la eliminación del contrato.';
        SUSPEND;
        EXIT;
    END

    /* Contrato */
    SELECT C.COD_PROPUESTA, C.COD_PLAN_VENTA, C.COD_CONFIGURACION
    FROM CONTRATOS C
    WHERE C.COD_CONTRATO = :P_COD_CONTRATO
    INTO :V_COD_PROPUESTA, :V_COD_PLAN_VENTA, :V_COD_CONFIGURACION;

    IF (ROW_COUNT = 0) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El contrato ' || P_COD_CONTRATO || ' no existe.';
        SUSPEND;
        EXIT;
    END

    /* Motivo: obligatorio solo si el cliente tiene motivos cargados */
    IF (P_COD_MOTIVO_BAJA IS NULL AND EXISTS (SELECT 1 FROM MOTIVOS_BAJAS_CONTRATOS)) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'Seleccione el motivo de baja.';
        SUSPEND;
        EXIT;
    END

    IF (P_COD_MOTIVO_BAJA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MOTIVOS_BAJAS_CONTRATOS M
                                                     WHERE M.COD_MOTIVO_BAJA = :P_COD_MOTIVO_BAJA)) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El motivo de baja elegido no existe.';
        SUSPEND;
        EXIT;
    END

    /* Estados: mismos filtros que FichaSeleccion del Delphi */
    IF (NOT EXISTS (SELECT 1 FROM ESTADOS_LUGARES E
                    WHERE E.COD_ESTADO_LUGAR = :P_COD_ESTADO_LUGAR AND E.DISPONIBLE_VENTA = 1)) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El estado de lugar elegido no es válido para liberar los lugares.';
        SUSPEND;
        EXIT;
    END

    IF (NOT EXISTS (SELECT 1 FROM ESTADOS_PARCELA E
                    WHERE E.COD_ESTADO_PARCELA = :P_COD_ESTADO_PARCELA
                      AND E.DISPONIBLE_VENTA = 1 AND E.PERMANENTE = 1
                      AND E.ASOCIADO_A_PERSONA = 0 AND E.ASOCIADO_A_CONTACTO = 0
                      AND E.ASOCIADO_A_VENDEDOR = 0 AND E.ASOCIADO_A_ENTIDAD = 0)) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El estado de parcela elegido no es válido para liberar la parcela '
                     || '(debe estar disponible para la venta, ser permanente y sin asociados).';
        SUSPEND;
        EXIT;
    END

    /* Impedimentos (PermitirEliminacion y CuotasAbonadas del Delphi, sin sus bugs) */
    IF (EXISTS (SELECT 1
                FROM CONTRATOS_LUGAR CL
                INNER JOIN LUGAR_INHUMACION LI ON LI.COD_PARCELA = CL.COD_PARCELA
                                              AND LI.COD_NIVEL = CL.COD_NIVEL
                                              AND LI.COD_LUGAR = CL.COD_LUGAR
                WHERE CL.COD_CONTRATO = :P_COD_CONTRATO)) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El contrato tiene inhumaciones relacionadas: no se puede eliminar.';
        SUSPEND;
        EXIT;
    END

    IF (EXISTS (SELECT 1 FROM TITULO T
                WHERE T.COD_CONTRATO = :P_COD_CONTRATO AND T.COD_MOTIVO_REIMPRESION IS NULL)) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El contrato tiene títulos vigentes: no se puede eliminar.';
        SUSPEND;
        EXIT;
    END

    IF (V_COD_PLAN_VENTA IS NOT NULL AND EXISTS (
            SELECT 1
            FROM PLANES_VENTAS_CREDITOS PVC
            INNER JOIN CREDITOS CR ON CR.COD_CREDITO = PVC.COD_CREDITO
            INNER JOIN CUOTAS CU ON CU.COD_CREDITO = CR.COD_CREDITO
            WHERE PVC.COD_PLAN_VENTA = :V_COD_PLAN_VENTA
              AND CR.ANULADO = 0
              AND CU.ANULADO = 0
              AND CU.FECHA_PAGO IS NOT NULL)) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El contrato tiene cuotas pagadas: no se puede eliminar.';
        SUSPEND;
        EXIT;
    END

    IF (V_COD_CONFIGURACION IS NOT NULL AND EXISTS (
            SELECT 1 FROM CUOTAS_PERIODICAS CP
            WHERE CP.COD_CONFIGURACION = :V_COD_CONFIGURACION
              AND CP.ANULADO = 0
              AND CP.FECHA_PAGO IS NOT NULL)) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El contrato tiene cuotas periódicas pagadas: no se puede eliminar.';
        SUSPEND;
        EXIT;
    END

    /* Primera parcela vigente del contrato (como el Delphi) */
    V_COD_PARCELA = NULL;
    SELECT FIRST 1 CL.COD_PARCELA
    FROM CONTRATOS_LUGAR CL
    WHERE CL.COD_CONTRATO = :P_COD_CONTRATO AND CL.FECHA_BAJA IS NULL
    INTO :V_COD_PARCELA;

    /* Auditoria: foto del contrato antes de liberar y borrar */
    SELECT CAST(SUBSTRING(LIST(T.NOMBRE, ' / ') FROM 1 FOR 1000) AS VARCHAR(1000))
    FROM (SELECT CLI.NOMBRE
          FROM CONTRATOS_CLIENTES CC
          INNER JOIN CLIENTES CLI ON CLI.COD_CLIENTE = CC.COD_CLIENTE
          WHERE CC.COD_CONTRATO = :P_COD_CONTRATO
          ORDER BY CC.ORDEN) T
    INTO :V_TITULARES;

    V_LUGARES = NULL;
    IF (V_COD_PARCELA IS NOT NULL) THEN
        SELECT CAST(SUBSTRING(LIST('Nivel ' || L.COD_NIVEL || ' Lugar ' || L.COD_LUGAR
                                   || ' (estado ' || COALESCE(L.COD_ESTADO_LUGAR, '-') || ')', ', ')
                              FROM 1 FOR 2000) AS VARCHAR(2000))
        FROM LUGAR L
        WHERE L.COD_PARCELA = :V_COD_PARCELA
        INTO :V_LUGARES;

    INSERT INTO CONTRATOS_ELIMINADOS (
        COD_CONTRATO_ELIMINADO, COD_CONTRATO, COD_PROPUESTA, DESCRIPCION, FECHA_CONTRATO,
        COD_TIPO_CONTRATO, COD_ESTADO_CONTRATO, IMPORTE_CONTRATO, TITULARES,
        COD_PARCELA, LEGAJO_PARCELA, COD_ESTADO_PARCELA_ANT, COD_ESTADO_PARCELA_NUEVO,
        LUGARES, COD_ESTADO_LUGAR_NUEVO, COD_MOTIVO_BAJA, OBSERVACIONES, COD_USUARIO, FECHA_HORA)
    SELECT GEN_ID(GEN_CONTRATOS_ELIMINADOS, 1), C.COD_CONTRATO, C.COD_PROPUESTA, C.DESCRIPCION, C.FECHA,
           C.COD_TIPO_CONTRATO, C.COD_ESTADO_CONTRATO, C.IMPORTE_CONTRATO, :V_TITULARES,
           :V_COD_PARCELA, P.LEGAJO, P.COD_ESTADO,
           IIF(:V_COD_PARCELA IS NULL, NULL, :P_COD_ESTADO_PARCELA),
           :V_LUGARES, IIF(:V_COD_PARCELA IS NULL, NULL, :P_COD_ESTADO_LUGAR),
           :P_COD_MOTIVO_BAJA, :V_OBSERVACIONES, :P_COD_USUARIO, CURRENT_TIMESTAMP
    FROM CONTRATOS C
    LEFT JOIN PARCELA P ON P.COD_PARCELA = :V_COD_PARCELA
    WHERE C.COD_CONTRATO = :P_COD_CONTRATO;

    /* Liberacion de lugares y parcela */
    IF (V_COD_PARCELA IS NOT NULL) THEN
    BEGIN
        UPDATE LUGAR L
        SET L.COD_ESTADO_LUGAR = :P_COD_ESTADO_LUGAR
        WHERE L.COD_PARCELA = :V_COD_PARCELA;

        INSERT INTO HIST_ESTADOS_PARCELAS (
            COD_PARCELA, COD_ESTADO_ORIGINAL, PERSONA_ASOCIADA_ANTERIOR, COD_VENDEDOR_ANTERIOR,
            COD_CONTACTO_ANTERIOR, COD_ENTIDAD_ANTERIOR, FECHA_VIGENCIA_ANTERIOR, COD_ESTADO_NUEVO,
            COD_USUARIO, FECHA, OBSERVACIONES)
        SELECT P.COD_PARCELA, P.COD_ESTADO, P.PERSONA_ASOCIADA, P.COD_VENDEDOR_ASOCIADO,
               P.COD_CONTACTO_ASOCIADO, P.COD_ENTIDAD_ASOCIADA, P.FECHA_VIGENCIA_ESTADO,
               :P_COD_ESTADO_PARCELA, :P_COD_USUARIO, CURRENT_TIMESTAMP,
               'Baja de contrato Nro ' || :P_COD_CONTRATO || ' - Propuesta '
               || COALESCE(CAST(:V_COD_PROPUESTA AS VARCHAR(12)), '-')
        FROM PARCELA P
        WHERE P.COD_PARCELA = :V_COD_PARCELA;

        UPDATE PARCELA P
        SET P.COD_ESTADO = :P_COD_ESTADO_PARCELA,
            P.PERSONA_ASOCIADA = NULL,
            P.COD_VENDEDOR_ASOCIADO = NULL,
            P.COD_CONTACTO_ASOCIADO = NULL,
            P.COD_ENTIDAD_ASOCIADA = NULL,
            P.FECHA_VIGENCIA_ESTADO = NULL
        WHERE P.COD_PARCELA = :V_COD_PARCELA;
    END

    /* Borrado fisico: cascada a CONTRATOS_CLIENTES, CONTRATOS_PARCELAS/CONTRATOS_LUGAR, TITULO, etc.
       Una FK sin cascada hace fallar el DELETE y se deshace toda la invocacion. */
    DELETE FROM CONTRATOS C WHERE C.COD_CONTRATO = :P_COD_CONTRATO;

    SUSPEND;
END^

SET TERM ; ^
