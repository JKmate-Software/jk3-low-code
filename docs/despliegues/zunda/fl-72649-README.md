# Zunda: estados de deuda por días de atraso (ticket 72649)

Change: `fl-ticket-72649-estados-deuda-por-dias`. Lo hace el desarrollador en la base y el server de
Zunda; el agente no ejecuta nada en la base del cliente.

## Orden

1. **Migración**: aplicar desde ClienteFlutterMigraciones los scripts del change (columnas
   `DIAS_VENCIDOS_DESDE`/`HASTA` en `ESTADOS_DEUDAS`, `EX_ESTADO_DEUDA_RANGO_INVALIDO`,
   `ESTADOS_DEUDAS_BIU_RANGO`, `PRV_ACT_EST_DEU_CONFIG_DIAS`, `PROC_ACT_EST_DEU_X_DIAS`;
   `codScript` 144) y después la del change `fl-ticket-72649-tarea-programada-estados-deuda`
   (`PROC_ACT_EST_DEU_DIAS_X_CODCF`, que usa la tarea programada). Depende de
   `CANT_DIAS_VENCIDOS_CUO_PER`, que Zunda ya tiene.
2. **Formulario**: `abm/estados_deudas` con los dos campos nuevos, por VCS. Ojo: el ABM también
   usa `ESTADOS_DEUDAS.COLOR_WEB` (change archivado `mapa-manzanas-modos-mantenimiento-tipos-contrato`)
   y la copia local de Zunda no tiene esa columna (verificado 2026-12-16): sin esa migración el ABM
   puede fallar al guardar. Confirmar en la base real de Zunda antes de enviar el formulario.
3. **Previa** (cuántas solicitudes van a cambiar; no modifica nada):
   ```sql
   SELECT SUM(IIF(D.CANT_DIAS_VENCIDOS = 0, 1, 0)) AS AL_DIA, SUM(IIF(D.CANT_DIAS_VENCIDOS BETWEEN 1 AND 30, 1, 0)) AS UN_MES, SUM(IIF(D.CANT_DIAS_VENCIDOS BETWEEN 31 AND 90, 1, 0)) AS DOS_A_TRES, SUM(IIF(D.CANT_DIAS_VENCIDOS > 90, 1, 0)) AS MOROSO FROM CONFIG_CUOTAS_PERIODICAS CO CROSS JOIN CANT_DIAS_VENCIDOS_CUO_PER(CO.COD_CONFIGURACION, CURRENT_DATE) D WHERE CO.FECHA_BAJA IS NULL AND CO.COD_ESTADO_DEUDA = 1
   ```
4. **Configuración**: `fl-72649-01-estados-deuda-zunda.sql` (AL DIA 0-0, DEUDA 1 MES 1-30,
   DEUDA 2 A 3 MESES 31-90, MOROSO + 3 MESES 91 en adelante).
5. **Primera corrida** a mano: `EXECUTE PROCEDURE PROC_ACT_EST_DEU_X_DIAS;` y `COMMIT`.
   `CANT_ACTUALIZADAS` debería coincidir con la suma de `UN_MES + DOS_A_TRES + MOROSO` del paso 3.
6. **Tarea programada** en el server de Zunda, todas las noches: instalar
   `docs/despliegues/tareas-programadas/` según su README, con el generador
   `generar-estados-deuda-x-dias.sql`. Recalcula con un COMMIT por solicitud y deja un log en
   `logs\`. La primera corrida (paso 5) usa `PROC_ACT_EST_DEU_X_DIAS` en una sola transacción; la
   tarea programada no.

## Rollback

- Quitar la tarea programada (`schtasks /Delete /TN "JK\Estados de deuda" /F`): sin ella no se
  recalcula nada más.
- Volver todas las solicitudes a AL DIA y quitar la configuración:
  ```sql
  UPDATE CONFIG_CUOTAS_PERIODICAS SET COD_ESTADO_DEUDA = 1 WHERE COD_ESTADO_DEUDA IN (SELECT COD_ESTADO_DEUDA FROM ESTADOS_DEUDAS WHERE ESTADO IN ('DEUDA 1 MES', 'DEUDA 2 A 3 MESES', 'MOROSO + 3 MESES'));
  DELETE FROM ESTADOS_DEUDAS WHERE ESTADO IN ('DEUDA 1 MES', 'DEUDA 2 A 3 MESES', 'MOROSO + 3 MESES');
  UPDATE ESTADOS_DEUDAS SET DIAS_VENCIDOS_DESDE = NULL, DIAS_VENCIDOS_HASTA = NULL WHERE COD_ESTADO_DEUDA = 1;
  ```
- El SP de la tarea programada, si ningún generador lo usa: `DROP PROCEDURE PROC_ACT_EST_DEU_DIAS_X_CODCF;`

## Para otros clientes

Mismo esquema: cargar los rangos en `abm/estados_deudas` (o por script como este) y crear la tarea
programada (`docs/despliegues/tareas-programadas/`). Los estados de mora tienen que copiar los flags del estado "al día" del cliente
(`ACTIVA`, `PERMITIR_IMPUTAR`, `DADO_DE_BAJA`); si no, cambian cobranza e imputación.
