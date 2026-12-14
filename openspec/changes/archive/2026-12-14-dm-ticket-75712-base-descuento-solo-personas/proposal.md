**Tarea JKmate:** #7195 -- Descuentos porcentuales solo sobre personas en Servicios Sociales (Plenitud)
**Ticket JKmate:** #75712 -- Ajustes de formularios de actualización de cuotas

## Why

Plenitud pide que, en `abm/generacion_servicios_sociales` y `abm/actualizacionImporteSolicitudesPlanes`,
los descuentos de una solicitud se apliquen solo sobre las personas. Hoy un descuento porcentual de
`DESCUENTOS_FIJOS_CUOTAS_PERIOD` se calcula sobre el total de la solicitud (`TOTAL_IMPORTE_CONFIG`).
Ese total incluye los adicionales individuales (`CONFIG_CLIENTE_SERV_ADIC`), los grupales
(`CONFIG_CUOTA_PER_SERV_ADIC`, p. ej. "PDF CONEXO") y las mascotas (integrantes con plan "PLENIPET" o
"mascot..."). El criterio ya existía en `PROC_ANAL_CERT_PLENITUD` (`BASE_DESCUENTO`), pero nunca se
llevó al cálculo real.

En `plenitud-prod` (2026-12-11) hay 2.316 solicitudes activas con descuento porcentual vigente. A 732
de ellas les baja el descuento: 658 tienen adicionales grupales, 19 individuales y 183 mascotas. La
suma de esos descuentos pasa de 39.263.100 a 36.874.490 por período.

## What Changes

Solo con el precompilador `PRJ_PLENITUD` activo, y solo para los descuentos fijos porcentuales de
`DESCUENTOS_FIJOS_CUOTAS_PERIOD` distintos de 100 %:

- **Base del descuento:** la base pasa a ser la parte de personas del importe, en forma proporcional:
  `importe × BASE_PERSONAS / TOTAL_IMPORTE_CONFIG`.
  - `BASE_PERSONAS` es la suma de `CONFIG_CUOTA_PER_CLIENTES.IMPORTE` de los integrantes activos
    (`FECHA_SALIDA IS NULL`) cuyo plan no contiene `'mascot'` ni `'plenipet'` en
    `PLAN_SERVICIOS_SOCIALES.DESCRIPCION`.
  - Sin total (`TOTAL_IMPORTE_CONFIG` ≤ 0), la base queda igual que hoy.
- **Lo que se cobra:** `PROC_GENERAR_GASTO_DESCUENTO_CP`, que arma el descuento de cada cuota, usa
  esa base. Lo llaman, entre otros, `ACTUALIZAR_PRECIOS_SERV_SOC`, `GENERAR_CUOTAS_PERIODICAS` y
  `PROC_GENERAR_NUEVO_PAGO_CUOTA`.
- **Lo que se ve en Generación:** al presionar "Actualizar" en `abm/generacion_servicios_sociales`,
  `txtDescuentosAplicados` y `txtTotalConDescuentos` calculan el porcentaje sobre la misma base
  (función `ActualizarRegistroSolicitud`).
- **Lo que se ve en Actualización de Importes:** en el análisis de
  `abm/actualizacionImporteSolicitudesPlanes` (`btnAnalisis`), `PROC_GET_ANAL_ACT_IMP_VAR` calcula
  `IMPORTE_DESCUENTO` e `IMPORTE_DESCUENTO_NUEVO` sobre las personas sin mascota de la sesión. Lo
  mismo vale para `IMPORTE_CON_DESC`, `IMPORTE_NUEVO_DESC` y `PORC_VARIACION_GRAL`, que se derivan de
  ellos.
- **Un solo criterio para todos:** el SP privado nuevo `PRV_GET_BASE_DESC_PERSONAS` define qué cuenta
  como persona. El SP público nuevo `PROC_GET_BASE_DESC_PERSONAS` y su webservice homónimo lo exponen
  a la pantalla.

**Fuera de alcance:**
- **El descuento del 100 %:** sigue sobre el total, por ejemplo la "PROT. LAB." de la configuración
  445641.
- **Los otros tipos de descuento:** los de importe fijo, los de zona de cobranza
  (`ZONA_COBRANZA_DESCUENTOS`) y el descuento por contrato (`DESC. CONT_SS`).
- **Otros clientes:** sin `PRJ_PLENITUD` no cambia nada.
- **La auditoría de renovación:** `PROC_RENOVAR_CONFIG_USU` sigue calculando
  `CONFIG_CUOTA_PER_RENOVA.IMPORTE_DESCUENTO` sobre el total. Es un registro de auditoría y no
  afecta lo que se cobra.
- **Cuotas ya generadas:** no se recalculan en forma masiva. Toman la base nueva la próxima vez que
  se regenera su descuento (actualización de precios desde "Fecha actualización", actualización
  masiva o renovación). Las emitidas, facturadas o en débito no se tocan, igual que hoy.
- **La mascota por `CLIENTES.ES_MASCOTA`:** no se usa. En `plenitud-prod`, 3.033 integrantes con plan
  de mascota tienen `ES_MASCOTA = 0`.

## Capabilities

### New Capabilities
- `generacion_servicios_sociales/base-descuento-solo-personas`: sobre qué parte del importe de una
  solicitud se calcula un descuento fijo porcentual, tanto en las cuotas que se cobran como en los
  totales que muestra "Actualizar".
- `actualizacion_importe_solicitudes_planes/analisis-descuento-solo-personas`: cómo el análisis de
  actualización de importes calcula los importes de descuento con esa misma base.

### Modified Capabilities
(ninguna: `analisis-campos-descuento-renovacion` exige mostrar lo que devuelve
`PROC_GET_ANAL_ACT_IMP_VAR` sin recalcularlo, y eso no cambia)

## Impact

- **Código/formulario afectado:**
  - `JK3-ADA/Forms/111161007-generacion_servicios_sociales/`, que hoy no está montado: hay que
    tomarlo. Se edita el evento existente `FORM_SCRIPTS` (`eventos/111161007-FORM_SCRIPTS.js`),
    función `ActualizarRegistroSolicitud`, encima del filtro `descuentoVigenteEnFecha` del change
    `dm-ticket-75697-descuentos-vigentes-fecha-actualizacion`. Sin controles nuevos.
  - `abm/actualizacionImporteSolicitudesPlanes` (1115810223): sin cambios en el formulario. Solo
    cambia el SP que consume `btnAnalisis`.
- **Tools MCP para el cambio estructural:**
  - `crear_webservice_desde_procedure` (`PROC_GET_BASE_DESC_PERSONAS`, linkeado a 111161007).
  - Edición directa del `.js` del evento existente.
  - `compilar_y_previsualizar`.
- **Cambios de BD (sin cambios de esquema):**
  - **Nuevos:**
    - `db-scripts/generacion_servicios_sociales/pendientes/prv-get-base-desc-personas.sql`
    - `db-scripts/generacion_servicios_sociales/pendientes/proc-get-base-desc-personas.sql`
  - **`CREATE OR ALTER` de objetos existentes, misma firma, con rollback previo:**
    - `db-scripts/generacion_servicios_sociales/pendientes/proc-generar-gasto-descuento-cp-base-personas.sql`
    - `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/proc-get-anal-act-imp-var-base-personas.sql`
- **Dependencias nuevas a declarar en `dependencias.json`:** el webservice
  `PROC_GET_BASE_DESC_PERSONAS` en 111161007. Lo declara `crear_webservice_desde_procedure`.
- **Consumidores de objetos modificados** (`JKMT_DONDE_SE_USA` en DESARROLLO, y
  `RDB$DEPENDENCIES` para los SPs):
  - **`PROC_GENERAR_GASTO_DESCUENTO_CP`**, riesgo **MEDIO** (cambia solo lógica interna, con la misma
    firma). No tiene webservice ni formulario directo. Lo llaman los SPs `ACTUALIZAR_PRECIOS_SERV_SOC`,
    `GENERAR_CUOTAS_PERIODICAS`, `GENERAR_CUOTAS_PERIODICAS_SINRE`, `CUOTAS_PERIODICAS_HASTA`,
    `PROC_GENERAR_NUEVO_PAGO_CUOTA`, `ANULAR_CUPONES_EMISION`, `PROC_ANULAR_COMPROBANTE_VENTAS`,
    `PROC_ACT_DESCUENTO_CP_X_CSS`, `PROC_ACT_DESCU_FIJOS_CUOTA_PER`, `PROC_APLIC_DESCUENTO_POSTCONFIG`
    y `PROC_APLIC_DESC_RECAR_CUO_PER`. En Plenitud, todos pasan a grabar el descuento porcentual sobre
    la base de personas. Es el efecto buscado. La base toma la composición actual de la solicitud,
    aunque se regenere una cuota vieja.
  - **`PROC_GET_ANAL_ACT_IMP_VAR`**, riesgo **MEDIO** (misma firma y mismas columnas): webservice
    homónimo en `abm/actualizacionImporteSolicitudesPlanes`, control `btnAnalisis`
    (`BTNANALISIS_CLICK`).
- **Relación con otro change:** este change depende de
  `dm-ticket-75697-descuentos-vigentes-fecha-actualizacion`, que toca la misma función
  `ActualizarRegistroSolicitud` y ya está implementado. Se despliegan juntos en Plenitud.
- **Despliegue en Plenitud:**
  1. Scripts: `PRV_GET_BASE_DESC_PERSONAS` antes que `PROC_GENERAR_GASTO_DESCUENTO_CP`.
  2. El webservice `PROC_GET_BASE_DESC_PERSONAS` linkeado al formulario.
  3. Recién después, el formulario 111161007. Si el formulario sube antes que el webservice,
     "Actualizar" falla.
  4. `PROC_GET_ANAL_ACT_IMP_VAR` es independiente del resto.
