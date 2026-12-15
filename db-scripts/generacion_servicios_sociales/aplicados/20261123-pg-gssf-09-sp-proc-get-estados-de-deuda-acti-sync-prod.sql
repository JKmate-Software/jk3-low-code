-- Change: pg-gen-serv-soc-futuro-ajustes | Task: 1.8 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-23
-- Change OpenSpec: pg-gen-serv-soc-futuro-ajustes (tarea JKmate #6878) | Task: 1.8
-- Sincroniza DESARROLLO con futuro-prod: con ACTIVA_ENTRA = NULL devuelve todos los estados de deuda
-- (coalesce). En DESARROLLO el filtro E.ACTIVA = :ACTIVA_ENTRA no devuelve nada con NULL, y
-- CargarDtsContrato() de 111161007 llama con NULL (CargarEstadoDeuda(-1)): el combo Estado queda vacío y
-- "Modificar Solicitud" falla con "Debe seleccionar un estado deuda". Misma firma; solo cambia el WHERE.
-- Consumidores (JKMT_DONDE_SE_USA): baja_contratos, cambio_zona_masivo_xbarr, cambio_zona_masivo_xest_deu,
-- generacion_detalle_bases, generacion_servicios_sociales, listado_cotitulares_servicios_sociales,
-- notas_creditos_baja_afiliaciones, tiposdepropuestas. Con ACTIVA_ENTRA no nulo el resultado no cambia.
-- DESTRUCTIVO sobre objeto existente: rollback en
--   rollback/pg-gssf-09-sp-proc-get-estados-de-deuda-acti-sync-prod-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_ESTADOS_DE_DEUDA_ACTI (
    ACTIVA_ENTRA SMALLINT
)
RETURNS (
    COD_ESTADO_DEUDA INTEGER,
    ESTADO VARCHAR(50),
    MOSTRAR_CATEGORIA SMALLINT,
    PERMITIR_IMPUTAR SMALLINT,
    ACTIVA SMALLINT,
    MUESTRA_MENSAJE_ALERTA SMALLINT,
    MENSAJE_ALERTA VARCHAR(200),
    TIEMPO_MENSAJE INTEGER,
    UTILIZADO SMALLINT,
    DADO_DE_BAJA SMALLINT,
    COLOR INTEGER
)
AS
BEGIN
  FOR
    SELECT  E.COD_ESTADO_DEUDA,E.ESTADO,
            E.MOSTRAR_CATEGORIA,E.PERMITIR_IMPUTAR,
            E.ACTIVA,E.MUESTRA_MENSAJE_ALERTA ,
            CAST(E.MENSAJE_ALERTA  AS VARCHAR(200)),E.TIEMPO_MENSAJE,
            E.UTILIZADO,E.DADO_DE_BAJA,E.COLOR
    FROM ESTADOS_DEUDAS E
    WHERE E.ACTIVA = coalesce(:ACTIVA_ENTRA,E.ACTIVA)
    ORDER BY E.ESTADO
    INTO  :COD_ESTADO_DEUDA       ,
          :ESTADO                 ,
          :MOSTRAR_CATEGORIA      ,
          :PERMITIR_IMPUTAR       ,
          :ACTIVA                 ,
          :MUESTRA_MENSAJE_ALERTA ,
          :MENSAJE_ALERTA         ,
          :TIEMPO_MENSAJE         ,
          :UTILIZADO              ,
          :DADO_DE_BAJA           ,
          :COLOR
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
