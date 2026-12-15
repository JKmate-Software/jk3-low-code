**Tarea JKmate:** #7223 -- Renovación masiva Plenitud: extender un año los descuentos porcentuales de 10, 15 y 18 %
**Ticket JKmate:** #75717 -- Ajuste en actualizacion masiva de contratos

## Why

Plenitud pide que, al renovar contratos en forma masiva desde `abm/actualizacionImporteSolicitudesPlanes`
("Grabar renovación"), los descuentos porcentuales de 10, 15 y 18 % de cada solicitud queden vigentes
durante todo el año siguiente. Hoy `PROC_GRABAR_ACTPREMAS_SS` (en Plenitud) solo extiende
(`HASTA_FECHA + 365`) los descuentos de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` que duran más de 350 días. En
plenitud-test, 1.268 de los 2.630 descuentos de 10, 15 y 18 % duran menos que eso. Si alguno de esos
está vigente al renovar, vence a mitad del período nuevo y la solicitud se queda sin descuento.

## What Changes

- En la renovación masiva por categoría, con `PRJ_PLENITUD` activo y tipo de vencimiento 1 o 4,
  `PROC_GRABAR_ACTPREMAS_SS` extiende 365 días (`HASTA_FECHA + 365`) **también** los descuentos con
  `TIPO_DESCUENTO = 'Porcentaje'` y `DESCUENTO` 10, 15 o 18 que estén vigentes a la fecha de
  actualización del formulario (`PFECHA_DESDE` entre `DESDE_FECHA` y `HASTA_FECHA`) **o que venzan
  el día anterior** (`HASTA_FECHA = PFECHA_DESDE - 1`), aunque duren menos de 350 días. El caso del
  día anterior es el típico de Plenitud: descuento hasta el 31/12 y renovación desde el 01/01
  (reclamo del 15/12/2026 sobre la solicitud 230033).
- La regla actual no cambia: se siguen extendiendo los descuentos que duran más de 350 días y son
  distintos de 100, de cualquier tipo, estén vigentes o no.
- Un descuento que cumple las dos reglas se extiende una sola vez (un solo `UPDATE`).
- **También con el campo Contrato cargado** (`PCOD_CONTRATO_SS` informado): la extensión, con las dos
  reglas, corre igual que en la renovación por categoría, pero solo para las solicitudes de ese
  contrato (el que se renueva). La renovación de cada solicitud por separado
  (`PROC_RENOVAR_CONFIG_USU`) sigue sin correr en ese camino, como hoy. Hoy, con el contrato cargado,
  no se extiende ningún descuento, ni siquiera con la regla anterior (lo mostró la prueba en
  plenitud-test del 14/12/2026).
- **Sincronización de DESARROLLO con Plenitud:** en DESARROLLO, `PROC_GRABAR_ACTPREMAS_SS` es una
  versión anterior. La versión de Plenitud llama a SPs que DESARROLLO no tiene
  (`PROC_RENOVAR_CONTRATO_SS_USU`, `ACT_CONFIG_DESDE_TEMP_JK3` y, por debajo,
  `ACT_IMP_VIE_A_NUEVO_TEMP_VAR_SE`) y a `PROC_RENOVAR_CONTRATO_SS_X_CAT` con 3 parámetros (en
  DESARROLLO tiene 1). El change los trae de plenitud-test sin cambios.

**Fuera de alcance:**
- Los descuentos de tipo "Importe" y los porcentajes distintos de 10, 15 y 18: siguen con la regla
  actual.
- La renovación de cada solicitud con `PROC_RENOVAR_CONFIG_USU` cuando el campo Contrato está
  cargado: sigue sin correr.
- La base de personas del descuento (change `dm-ticket-75712-base-descuento-solo-personas`) y los
  descuentos que muestra "Actualizar" en Generación de Servicios Sociales (change
  `dm-ticket-75697-descuentos-vigentes-fecha-actualizacion`).
- Recalcular descuentos o cuotas de renovaciones ya grabadas.
- Otros clientes: sin `PRJ_PLENITUD` no se extiende ningún descuento, igual que hoy.

## Capabilities

### New Capabilities
- `actualizacion_importe_solicitudes_planes/extension-descuentos-renovacion-masiva`: qué descuentos de
  una solicitud se extienden, y cuánto, al grabar una renovación masiva.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado:** `abm/actualizacionImporteSolicitudesPlanes` (1115810223). El
  formulario no cambia; solo cambia el SP que consume. No hace falta tomarlo.
- **Tools MCP para el cambio estructural:** ninguna. Sin cambios en controles, eventos ni
  webservices.
- **Cambios de BD (sin cambios de esquema),** en `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/`,
  en este orden:
  1. `act-imp-vie-a-nuevo-temp-var-se.sql`: `ACT_IMP_VIE_A_NUEVO_TEMP_VAR_SE`, nuevo en DESARROLLO
     (copia de plenitud-test).
  2. `act-config-desde-temp-jk3.sql`: `ACT_CONFIG_DESDE_TEMP_JK3`, nuevo en DESARROLLO (copia).
  3. `proc-renovar-contrato-ss-usu.sql`: `PROC_RENOVAR_CONTRATO_SS_USU`, nuevo en DESARROLLO (copia).
  4. `proc-renovar-contrato-ss-x-cat.sql`: `CREATE OR ALTER` de `PROC_RENOVAR_CONTRATO_SS_X_CAT`,
     existente; pasa de 1 a 3 parámetros (versión de plenitud-test). Con rollback previo.
  5. `proc-grabar-actpremas-ss-extension-descuentos.sql`: `CREATE OR ALTER` de
     `PROC_GRABAR_ACTPREMAS_SS`, existente, misma firma: versión de plenitud-test más la extensión
     nueva. Con rollback previo. **Ya aplicado** en DESARROLLO y en plenitud-test.
  6. `proc-grabar-actpremas-ss-extension-descuentos-con-contrato.sql`: `CREATE OR ALTER` de
     `PROC_GRABAR_ACTPREMAS_SS`, misma firma: el script 5 con la extensión movida fuera del
     `IF (:PCOD_CONTRATO_SS < 0)`, para que también corra con el campo Contrato cargado (solo para
     las solicitudes de ese contrato). Con rollback previo, que es la versión del script 5. **Ya
     aplicado** en DESARROLLO y en plenitud-test.
  7. `proc-grabar-actpremas-ss-descuento-dia-anterior.sql`: `CREATE OR ALTER` de
     `PROC_GRABAR_ACTPREMAS_SS`, misma firma: el script 6 con la regla de 10, 15 y 18 % ampliada a
     los descuentos que vencen el día anterior a `PFECHA_DESDE`. Con rollback previo, que es la
     versión del script 6.
- **Dependencias nuevas a declarar en dependencias.json:** ninguna.
- **Consumidores de objetos modificados** (`JKMT_DONDE_SE_USA` y `RDB$DEPENDENCIES` en DESARROLLO):
  - **`PROC_GRABAR_ACTPREMAS_SS`**, riesgo **MEDIO** (cambia la lógica interna, con la misma firma):
    webservice homónimo en `abm/actualizacionImporteSolicitudesPlanes`, controles
    `btnGrabarRenovacion` (`BTNGRABARRENOVACION_CLICK`) y `btnGrabarCambios`
    (`BTNGRABARCAMBIOS_CLICK`). En DESARROLLO, además de la extensión nueva, el SP pasa a
    comportarse como en Plenitud: renueva con `PROC_RENOVAR_CONFIG_USU` (tipos de vencimiento 1 y 4)
    y actualiza con `ACT_CONFIG_DESDE_TEMP_JK3`, que filtra por sesión.
  - **`PROC_RENOVAR_CONTRATO_SS_X_CAT`**, riesgo **ALTO** en DESARROLLO (agrega 2 parámetros de
    entrada): su único consumidor es `PROC_GRABAR_ACTPREMAS_SS`, que se recompila en el script 5 con
    la llamada de 3 parámetros. Sin webservice ni formulario directo. En Plenitud no cambia: ya
    tiene esa firma.
- **Despliegue en Plenitud:** solo el script 7, que reemplaza al 5 y al 6 (los incluye). Los scripts 1 a 4
  ya están en Plenitud con ese mismo fuente.
