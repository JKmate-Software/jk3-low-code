-- Change: fl-ticket-72649-estados-deuda-por-dias | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
-- Valida el rango de dias de atraso de ESTADOS_DEUDAS al insertar o modificar.
-- Inverso: DROP TRIGGER ESTADOS_DEUDAS_BIU_RANGO;

SET TERM ^ ;

CREATE OR ALTER TRIGGER ESTADOS_DEUDAS_BIU_RANGO FOR ESTADOS_DEUDAS
ACTIVE BEFORE INSERT OR UPDATE POSITION 10
AS
/*
  Nombre: ESTADOS_DEUDAS_BIU_RANGO
  Descripcion: Rechaza con EX_ESTADO_DEUDA_RANGO_INVALIDO un rango de dias vencidos
               invalido: HASTA sin DESDE, valores negativos, DESDE mayor que HASTA o
               solapado con el rango de otro estado. HASTA vacio = sin tope.
               Corre despues de CRE_ESTADOS_DEUDAS (POSITION 10), con el codigo ya asignado.
  Ultima modificacion: 2026-12-16
*/
DECLARE VARIABLE V_ESTADO_SOLAPADO VARCHAR(50);
BEGIN
  IF (NEW.DIAS_VENCIDOS_DESDE IS NULL) THEN
  BEGIN
    IF (NEW.DIAS_VENCIDOS_HASTA IS NOT NULL) THEN
      EXCEPTION EX_ESTADO_DEUDA_RANGO_INVALIDO
        'Para cargar "Días vencidos hasta" hay que cargar "Días vencidos desde".';
    EXIT;
  END

  IF (NEW.DIAS_VENCIDOS_DESDE < 0 OR COALESCE(NEW.DIAS_VENCIDOS_HASTA, 0) < 0) THEN
    EXCEPTION EX_ESTADO_DEUDA_RANGO_INVALIDO
      'Los días vencidos no pueden ser negativos.';

  IF (NEW.DIAS_VENCIDOS_HASTA IS NOT NULL
      AND NEW.DIAS_VENCIDOS_DESDE > NEW.DIAS_VENCIDOS_HASTA) THEN
    EXCEPTION EX_ESTADO_DEUDA_RANGO_INVALIDO
      '"Días vencidos desde" no puede ser mayor que "Días vencidos hasta".';

  V_ESTADO_SOLAPADO = NULL;

  /* 2147483647 = sin tope, solo para comparar rangos con HASTA vacio */
  SELECT FIRST 1 E.ESTADO
  FROM ESTADOS_DEUDAS E
  WHERE E.DIAS_VENCIDOS_DESDE IS NOT NULL
    AND E.COD_ESTADO_DEUDA <> COALESCE(NEW.COD_ESTADO_DEUDA, -1)
    AND E.DIAS_VENCIDOS_DESDE <= COALESCE(NEW.DIAS_VENCIDOS_HASTA, 2147483647)
    AND COALESCE(E.DIAS_VENCIDOS_HASTA, 2147483647) >= NEW.DIAS_VENCIDOS_DESDE
  INTO :V_ESTADO_SOLAPADO;

  IF (V_ESTADO_SOLAPADO IS NOT NULL) THEN
    EXCEPTION EX_ESTADO_DEUDA_RANGO_INVALIDO
      'El rango de días vencidos se solapa con el del estado ' || TRIM(V_ESTADO_SOLAPADO) || '.';
END^

SET TERM ; ^
