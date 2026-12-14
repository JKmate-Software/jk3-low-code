**Ticket JKmate:** #75697 -- Error al aplicar descuentos al renovar una solicitud

## Why

En `abm/generacion_servicios_sociales`, Plenitud renueva una solicitud que tiene dos descuentos con
vigencias que no se superponen (ANTIGUEDAD de importe 19.476 del 01/01/2026 al 31/12/2026 y 18 % del
01/01/2027 al 31/12/2027) y, con "Fecha actualización" en 01/01/2027, "Actualizar" muestra
`txtDescuentosAplicados` = 42.900 y `txtTotalConDescuentos` = 87.000 sobre un total de 129.900: suma
los dos descuentos, aunque el de 2026 ya no corresponde. Lo correcto es 23.400 y 106.500. Las cuotas
generadas sí salen bien (`ACTUALIZAR_PRECIOS_SERV_SOC` → `PROC_GENERAR_GASTO_DESCUENTO_CP` filtra por
fecha de cuota), así que el usuario ve un total distinto del que se cobra. El mismo error está en
`PROC_RENOVAR_CONFIG_USU`, que guarda en `CONFIG_CUOTA_PER_RENOVA.IMPORTE_DESCUENTO` la suma de todos
los descuentos de la solicitud.

## What Changes

- Al presionar "Actualizar" (`CONTROL_FORM_111121518`), los descuentos que se muestran
  (`txtDescuentosAplicados`, `txtTotalConDescuentos`) consideran solo las filas de `GRID_CUOTAS`
  vigentes a la fecha de `fecha_actualizacion` (`DESDE_FECHA` ≤ fecha ≤ `HASTA_FECHA`). Una fila sin
  alguna de las dos fechas no suma, igual que en la generación de cuotas. El redondeo de Plenitud
  (`PRJ_PLENITUD` + `contratoAplicaRedondeo()`) se aplica como hoy, sobre el total filtrado.
- `PROC_RENOVAR_CONFIG_USU` suma en `IMPORTE_DESCUENTO` solo los descuentos de
  `DESCUENTOS_FIJOS_CUOTAS_PERIOD` vigentes al inicio del período renovado (la nueva
  `FECHA_ULTIMA_RENOVACION`). Firma y resto de la lógica sin cambios.
- La spec vigente de `renovacion-cuotas-periodicas-usuario` dice que `IMPORTE_DESCUENTO` guarda el
  importe neto menos el descuento, pero el SP vivo (DESARROLLO y `plenitud-test`) guarda la suma de
  los descuentos. Este change conserva lo que hace el SP hoy y alinea la spec con eso.

**Fuera de alcance:**
- Recalcular `IMPORTE_DESCUENTO` de renovaciones ya grabadas.
- Las fechas de renovación inconsistentes de la captura del ticket (carnet 229999: última 29/01/2027,
  próxima 20/01/2027).
- `ACTUALIZAR_PRECIOS_SERV_SOC` resta `TOTAL_DESCUENTOS_ZONA` en vez de sumarlo (visto de paso, sin
  verificar).
- La generación de cuotas (`PROC_GENERAR_GASTO_DESCUENTO_CP`), que ya funciona bien.

## Capabilities

### New Capabilities
- `generacion_servicios_sociales/descuentos-vigentes-fecha-actualizacion`: qué descuentos de la
  solicitud cuentan para los totales que muestra "Actualizar", según la fecha de actualización.

### Modified Capabilities
- `generacion_servicios_sociales/renovacion-cuotas-periodicas-usuario`: `IMPORTE_DESCUENTO` pasa a
  sumar solo los descuentos vigentes al inicio del período renovado (y la spec se alinea con la
  semántica real de la columna: suma de descuentos).

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/111161007-generacion_servicios_sociales/` (hoy no
  está montado en esta instancia: hay que tomarlo antes de implementar).
  - Evento existente editado: `FORM_SCRIPTS` (`eventos/111161007-FORM_SCRIPTS.js`), función
    `ActualizarRegistroSolicitud`. Sin controles nuevos.
- **Tools MCP para el cambio estructural:** ninguna estructural; el `.js` del evento existente se
  edita directamente y después `compilar_y_previsualizar`.
- **Cambios de BD:** sin cambios de esquema. `CREATE OR ALTER` de `PROC_RENOVAR_CONFIG_USU` (objeto
  existente, misma firma):
  `db-scripts/generacion_servicios_sociales/pendientes/proc-renovar-config-usu-descuentos-vigentes.sql`,
  con rollback previo en `rollback/`.
- **Dependencias nuevas a declarar en dependencias.json:** ninguna.
- **Consumidores de `PROC_RENOVAR_CONFIG_USU`** (`JKMT_DONDE_SE_USA` en DESARROLLO + `RDB$DEPENDENCIES`
  en `plenitud-test`); cambia solo lógica interna con la misma firma:
  - `abm/generacion_servicios_sociales`, control `btnRenovacion` (`BTNRENOVACION_CLICK`), riesgo
    **MEDIO**: es el formulario de este change.
  - `PROC_GRABAR_ACTPREMAS_SS` (renovación masiva de `abm/actualizacionImporteSolicitudesPlanes`,
    `btnGrabarRenovacion`), riesgo **MEDIO**: solo en Plenitud (en DESARROLLO este SP no llama a
    `PROC_RENOVAR_CONFIG_USU`). Sus renovaciones también pasan a guardar `IMPORTE_DESCUENTO` con los
    descuentos vigentes; no lee el valor, así que su comportamiento no cambia.
  - `PROC_LIST_CONFIG_RENOV_INCOMP` lo nombra solo en un comentario/texto: no lo invoca.
- **Despliegue en Plenitud:** el SP y el formulario son independientes; pueden subir juntos o por
  separado.
