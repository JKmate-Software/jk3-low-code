-- Change: amo-habilitar-edicion-beneficiario-cheques-propios
-- Agrega el parametro de entrada BENEFICIARIO_ENTRA al procedure UPDATE_FECHA_CHEQUES_PROPIOS
-- para persistir el Beneficiario editado desde el formulario 111161040-modificar_fecha_cobro_cheques
-- (ver proposal.md / design.md - Decisions).
--
-- BENEFICIARIO_ENTRA se declara con DEFAULT NULL y el UPDATE usa
-- COALESCE(:BENEFICIARIO_ENTRA, C.BENEFICIARIO) intencionalmente: JKMT_DONDE_SE_USA confirmo que
-- otros 5 puntos (webservice actualizarCheque, usado por abm/chequesPropiosImpresion y
-- abm/movimientosfondos/movimientosfondosV2) invocan este procedure sin ese parametro. Con
-- DEFAULT NULL + COALESCE, esos llamadores siguen sin modificar BENEFICIARIO (se conserva el valor
-- actual); solo cuando se envia explicitamente (incluso como cadena vacia) se persiste el nuevo
-- valor. No se toca el contrato de retorno (RETURNS MODIFICADO INTEGER) ni ninguna otra parte del
-- procedure.

CREATE OR ALTER PROCEDURE UPDATE_FECHA_CHEQUES_PROPIOS (
    COD_CHEQUE_ENTRA INTEGER,
    FECHA_EMISION_ENTRA DATE,
    FECHA_COBRO_ENTRA DATE,
    FECHA_VENCIMIENTO_ENTRA DATE,
    NRO_CHEQUE_ENTRA VARCHAR(18),
    BENEFICIARIO_ENTRA VARCHAR(150) DEFAULT NULL
)
RETURNS (
    MODIFICADO INTEGER
)
AS
BEGIN
  MODIFICADO = -1;
    IF (COALESCE(:NRO_CHEQUE_ENTRA,'') ='') THEN
    BEGIN
        UPDATE CHEQUES C
        SET C.FECHA_EMISION              = :FECHA_EMISION_ENTRA              ,
          C.FECHA_COBRO                = :FECHA_COBRO_ENTRA                ,
          C.FECHA_VENCIMIENTO           = :FECHA_VENCIMIENTO_ENTRA          ,
          C.BENEFICIARIO                = COALESCE(:BENEFICIARIO_ENTRA, C.BENEFICIARIO)
        WHERE C.COD_CHEQUE = :COD_CHEQUE_ENTRA;
        --WHERE C.COD_CHEQUERA = :COD_CHEQUERA_ENTRA;
    END
    ELSE
    BEGIN
         UPDATE CHEQUES C
        SET C.FECHA_EMISION              = :FECHA_EMISION_ENTRA              ,
          C.FECHA_COBRO                = :FECHA_COBRO_ENTRA                ,
          C.FECHA_VENCIMIENTO           = :FECHA_VENCIMIENTO_ENTRA ,
          C.NRO_CHEQUE=:NRO_CHEQUE_ENTRA,
          C.BENEFICIARIO                = COALESCE(:BENEFICIARIO_ENTRA, C.BENEFICIARIO)
        WHERE C.COD_CHEQUE = :COD_CHEQUE_ENTRA;
    END
  MODIFICADO = 1;
  SUSPEND;
END
