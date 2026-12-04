-- Change: dm-ticket-72610-plan-categoria-integrante-agregado | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-03
-- Change: dm-ticket-72610-plan-categoria-integrante-agregado (Ticket JKmate #72610)
-- Objeto: PROC_SYNC_PRE_CONFIG_CUOTAS (existente, CREATE OR ALTER, misma firma)
-- Rollback: db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-proc-sync-plan-pre-config-cliente-rollback.sql
-- Parte de la versión aplicada en la task 2.1 (aplicados/20261203-dm-ticket-72610-proc-sync-plan-categoria.sql).
-- Cambio: después de dar de alta el integrante nuevo en CONFIG_CUOTA_PER_CLI_TEMP, graba el mismo
--   plan en PRE_CONFIG_CLIENTE.COD_PLAN_SERVICIO de ese ORDEN si está vacío, para que se vea en
--   GRILLABENEFICIARIOS de modificarcontratos (PROC_GET_PRE_CONFIG_CLIENTE), como en la venta inicial.
--   No pisa un plan ya cargado ni completa integrantes que ya tenían fila.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SYNC_PRE_CONFIG_CUOTAS (
    COD_CONFIGURACION INTEGER,
    COD_VENDEDOR INTEGER
)
RETURNS (
    RESULTADO INTEGER
)
AS
DECLARE VARIABLE COD_CLIENTE INTEGER;
  DECLARE VARIABLE ORDEN INTEGER;
  DECLARE VARIABLE EDAD INTEGER;
  DECLARE VARIABLE COD_CATEGORIA_AFILIADO INTEGER;
  DECLARE VARIABLE EXISTE INTEGER;
  DECLARE VARIABLE COD_PLAN_MAESTRO INTEGER;
  DECLARE VARIABLE COD_GRUPO_PLAN_SERV INTEGER;
  DECLARE VARIABLE FECHA_INICIO T_FECHA;
  DECLARE VARIABLE FECHA_FIN T_FECHA;
  DECLARE VARIABLE COD_CONTRATO_SS INTEGER;
  DECLARE VARIABLE BAJA T_BOOLEAN_NULL;
  DECLARE VARIABLE COD_CLIENTE_EXISTENTE INTEGER;
  DECLARE VARIABLE FECHA_INICIO_CONFIG DATE;
  DECLARE VARIABLE FECHA_ULTRENOV DATE;
  DECLARE VARIABLE FECHA_INGRESO DATE;
  DECLARE VARIABLE OBSERVACIONES VARCHAR(100);
  DECLARE VARIABLE ES_AGREGADO INTEGER;
  DECLARE VARIABLE COD_PLAN_INTEGRANTE INTEGER;
BEGIN
  /*
    Nombre: PROC_SYNC_PRE_CONFIG_CUOTAS
    Descripción: Sincroniza los integrantes de PRE_CONFIG_CLIENTE con CONFIG_CUOTA_PER_CLI_TEMP
                 de una solicitud: da de alta los integrantes nuevos y procesa las bajas.
                 El plan de un integrante nuevo es uno de los asignados a su categoría en
                 PLAN_SERV_SOC_CAT_AFILIADO, prefiriendo los vigentes (PLAN_SERVICIOS_SOCIALES);
                 si la categoría no tiene plan asignado, el del primer integrante por ORDEN.
    Última modificación: 2026-12-03 - Ticket JKmate #72610 (change
                 dm-ticket-72610-plan-categoria-integrante-agregado): plan por categoría del
                 integrante nuevo y plan por defecto ordenado por ORDEN.
                 2026-12-03 - Ticket JKmate #72610: el plan del integrante nuevo también se
                 graba en PRE_CONFIG_CLIENTE.COD_PLAN_SERVICIO si está vacío.
  */

 	OBSERVACIONES = '';
  ES_AGREGADO = NULL;

  SELECT  FIRST  1 1
  FROM PRE_CONFIG_PENDIENTES P
  WHERE P.COD_CONFIGURACION = :COD_CONFIGURACION
  INTO :ES_AGREGADO;

  IF (COALESCE(:ES_AGREGADO, 0) = 1) THEN
  BEGIN
     OBSERVACIONES =  'AGG EXPRESS';
  END

  SELECT C.FECHA_INICIO, C.COD_CONTRATO_SS
  FROM CONFIG_CUOTAS_PER_TEMP C
  WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
  INTO :FECHA_INICIO, :COD_CONTRATO_SS ;

  /* Plan por defecto: el del primer integrante por ORDEN (normalmente el titular). */
  SELECT FIRST 1 CCP.COD_PLAN_SERVICIO
  FROM CONFIG_CUOTA_PER_CLI_TEMP CCP
  WHERE CCP.COD_CONFIGURACION = :COD_CONFIGURACION
  ORDER BY CCP.ORDEN
  INTO :COD_PLAN_MAESTRO;

  COD_GRUPO_PLAN_SERV = NULL;

  if (:COD_CONTRATO_SS is not null) then
  begin
         select C.FECHA_ULT_RENOVACION
         from contratos_ss c
         where c.COD_CONTRATO_SS = :COD_CONTRATO_SS
         INTO :FECHA_ULTRENOV;
  end

        select first 1 p.COD_GRUPO_PLAN from PLAN_SERV_SOC_GRUPOS_PLAN p
        into :COD_GRUPO_PLAN_SERV;


        FOR
                SELECT PC.COD_CLIENTE, PC.ORDEN, PC.EDAD,PC.COD_CATEGORIA_AFILIADO,
                COALESCE(BAJA,0) , COALESCE(pc.COD_CLIENTE_EXISTENTE,0)
                FROM PRE_CONFIG_CLIENTE PC
                WHERE PC.COD_CONFIGURACION = :COD_CONFIGURACION
                INTO :COD_CLIENTE, :ORDEN, :EDAD,:COD_CATEGORIA_AFILIADO,
                :BAJA ,:COD_CLIENTE_EXISTENTE
        DO
        BEGIN
                SELECT count(*)
                FROM CONFIG_CUOTA_PER_CLI_TEMP CCP
                WHERE CCP.ORDEN = :ORDEN AND CCP.COD_CONFIGURACION = :COD_CONFIGURACION
                INTO :EXISTE;

                COD_CONTRATO_SS = NULL;
                SELECT C.COD_CONTRATO_SS
                FROM CONFIG_CUOTAS_PER_TEMP C WHERE C.COD_CONFIGURACION =  :COD_CONFIGURACION
                INTO :COD_CONTRATO_SS;

                FECHA_INICIO = CURRENT_DATE;
                FECHA_FIN = CURRENT_DATE;

                IF (COALESCE(:ES_AGREGADO, 0) = 1) THEN
                BEGIN
                  FECHA_INGRESO = CURRENT_DATE;
                END

                IF (COALESCE(:EXISTE,0) = 0) THEN
                BEGIN

                        IF (:baja = 0) THEN
                        BEGIN

                                IF(:COD_CONTRATO_SS is not null ) THEN
                                BEGIN

                                        IF( (CURRENT_DATE - :FECHA_ULTRENOV) < 90) THEN
                                        BEGIN

                                                SELECT FIRST 1 C.FECHA_INGRESO
                                                FROM CONFIG_CUOTA_PER_CLIENTES C
                                                INNER JOIN CAT_AFILIADO CA ON CA.COD_CATEGORIA = C.COD_CATEGORIA_AFILIADO
                                                WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION AND CA.DESCRIPCION CONTAINING 'TITULAR'
                                                AND C.FECHA_SALIDA IS NULL
                                                INTO :FECHA_INGRESO;

                                                IF (:FECHA_INGRESO < :FECHA_ULTRENOV) THEN
                                                BEGIN
                                                FECHA_INGRESO=:FECHA_ULTRENOV;
                                                END

                                        END
                                        ELSE
                                        BEGIN

                                                SELECT FIRST 1 C.FECHA_INGRESO
                                                FROM CONFIG_CUOTA_PER_CLIENTES C
                                                INNER JOIN CAT_AFILIADO CA ON CA.COD_CATEGORIA = C.COD_CATEGORIA_AFILIADO
                                                WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION AND CA.DESCRIPCION CONTAINING 'TITULAR'
                                                AND C.FECHA_SALIDA IS NULL
                                                INTO :FECHA_INGRESO;


                                                IF( (CURRENT_DATE - :FECHA_INGRESO) < 90) THEN
                                                BEGIN
                                                END
                                                ELSE
                                                BEGIN
                                                        FECHA_INGRESO = :FECHA_ULTRENOV;
                                                END

                                        END

                                END
                                ELSE
                                BEGIN
                                        select FECHA_RESULTADO
                                        from FIRSTDAY(:FECHA_INICIO)
                                        INTO :FECHA_INGRESO;
                                END

                                IF (COALESCE(:ES_AGREGADO, 0) = 1) THEN
                                BEGIN
                                   FECHA_INGRESO = CURRENT_DATE;
                                END

                                IF(:FECHA_INGRESO IS NULL) THEN
                                BEGIN
                                        select FECHA_RESULTADO
                                        from FIRSTDAY(:FECHA_INICIO)
                                        INTO :FECHA_INGRESO;
                                END

                                IF (COALESCE(:ES_AGREGADO, 0) = 1) THEN
                                BEGIN
                                   FECHA_INGRESO = CURRENT_DATE;
                                END

                                /* Plan del integrante nuevo: uno de los asignados a su categoría, primero
                                   los vigentes (mismo criterio que PROC_GET_PLANES_SERV_COMPAT_CAT); si
                                   ninguno está vigente, uno asignado igual, como en el alta
                                   (PROC_INSERT_PRE_CONFIG). Si la categoría no tiene, el plan por defecto. */
                                COD_PLAN_INTEGRANTE = NULL;

                                SELECT FIRST 1 PCA.COD_PLAN_SERVICIO_SOCIAL
                                FROM PLAN_SERV_SOC_CAT_AFILIADO PCA
                                INNER JOIN PLAN_SERVICIOS_SOCIALES PS
                                        ON PS.COD_PLAN_SERVICIO_SOCIAL = PCA.COD_PLAN_SERVICIO_SOCIAL
                                WHERE PCA.COD_CATEGORIA_AFILIADO = :COD_CATEGORIA_AFILIADO
                                ORDER BY IIF(CURRENT_DATE BETWEEN COALESCE(PS.FECHA_VIGENCIA_DESDE, DATE '2001-01-01')
                                                 AND COALESCE(PS.FECHA_VIGENCIA_HASTA, DATE '2070-01-01'), 0, 1),
                                         PCA.COD_PLAN_SERVICIO_SOCIAL
                                INTO :COD_PLAN_INTEGRANTE;

                                COD_PLAN_INTEGRANTE = COALESCE(:COD_PLAN_INTEGRANTE, :COD_PLAN_MAESTRO);

                                INSERT INTO CONFIG_CUOTA_PER_CLI_TEMP (
                                        COD_CLIENTE            ,  COD_CONFIGURACION      ,
                                        ORDEN                  ,  IMPORTE                ,
                                        FECHA_INGRESO          ,  COD_CATEGORIA_AFILIADO ,
                                        COD_PLAN_SERVICIO      ,  FECHA_HABILITACION     ,
                                        COD_PRODUCTO           ,  COD_VENDEDOR           ,
                                        COD_GRUPO_PLAN         ,  OBSERVACIONES
                                ) values (
                                        :COD_CLIENTE  ,:COD_CONFIGURACION,
                                        :ORDEN, 0,
                                        :FECHA_INGRESO,
                                        --            (select FECHA_RESULTADO  from FIRSTDAY(:FECHA_INICIO)),
                                        -- (select (FECHA_RESULTADO + 1) from lastday(:FECHA_INICIO)), cambiado por pedido de cata y jenny
                                        :COD_CATEGORIA_AFILIADO,
                                        :COD_PLAN_INTEGRANTE,

                                        (select (FECHA_RESULTADO + 1) from lastday(:FECHA_INGRESO))

                                        , NULL, :COD_VENDEDOR, null, :OBSERVACIONES
                                );

                                /* Plan visible en la grilla de integrantes (PROC_GET_PRE_CONFIG_CLIENTE):
                                   se completa solo si está vacío, como queda en la venta inicial. */
                                UPDATE PRE_CONFIG_CLIENTE PC
                                SET PC.COD_PLAN_SERVICIO = :COD_PLAN_INTEGRANTE
                                WHERE PC.COD_CONFIGURACION = :COD_CONFIGURACION
                                  AND PC.ORDEN = :ORDEN
                                  AND PC.COD_PLAN_SERVICIO IS NULL;
                        END
                END
                else
                begin

                        FECHA_INICIO = CURRENT_DATE;
                        FECHA_FIN = CURRENT_DATE;

                        /*IF (:BAJA = 1) THEN
                        BEGIN
                        UPDATE CONFIG_CUOTA_PER_CLI_TEMP C
                        SET C.FECHA_SALIDA = (select (FECHA_RESULTADO + 1) from lastday(:FECHA_FIN)),
                        C.COD_MOTIVO_SALIDA = (SELECT FIRST 1 M.COD_MOTIVO_SALIDA FROM MOTIVO_SALIDA_CLI_CUOPER M WHERE M.motivo CONTAINING 'RETIRADO FICHA VIRTUAL EXEPAZ')
                        WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION AND
                        C.COD_CLIENTE = :COD_CLIENTE AND C.ORDEN = :ORDEN;
                        END       */

                        IF (COALESCE(:BAJA,0) = 1) THEN
                        BEGIN
                                /**/
                                IF (:COD_CLIENTE_EXISTENTE = 0) THEN
                                BEGIN
                                        delete from   CONFIG_CUOTA_PER_CLI_TEMP c
                                        where c.COD_CONFIGURACION = :COD_CONFIGURACION
                                        AND C.ORDEN = :ORDEN;
                                END
                                ELSE
                                BEGIN
                                        UPDATE CONFIG_CUOTA_PER_CLI_TEMP C
                                        SET C.FECHA_SALIDA = (select (FECHA_RESULTADO + 1) from lastday(:FECHA_FIN)),
                                        C.COD_MOTIVO_SALIDA = (SELECT FIRST 1 M.COD_MOTIVO_SALIDA FROM MOTIVO_SALIDA_CLI_CUOPER M WHERE M.motivo CONTAINING 'RETIRADO FICHA VIRTUAL EXEPAZ')
                                        WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION AND
                                        C.COD_CLIENTE = :COD_CLIENTE AND C.ORDEN = :ORDEN;
                                END
                        END
                end
        END

        suspend;
END^

SET TERM ; ^
