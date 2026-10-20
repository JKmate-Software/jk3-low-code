**Tarea JKmate:** #6019 -- Corregir tipo y operacion de vehiculos en PROC_GET_SALIDAS_FUN_DIA_INST (salidasFunerariaInstalacion)

## Why

`PROC_GET_SALIDAS_FUN_DIA_INST` (formulario `abm/salidasFunerariaInstalacion`) se creó copiando
`PROC_GET_SALIDAS_FUN_DIA` (destino final) sin adaptar varios detalles que son propios de destino
final y no de instalación: el `TIPO_SALIDA`/operación de vehículos que identifican la rama coordinada,
y el campo de fecha/hora que se usa como criterio de esa rama. Además, el texto visible de la pantalla
(título, contador, placeholder de vacío) quedó redactado como "salidas" en vez de "instalaciones",
lo cual confunde al usuario porque esta pantalla es específicamente de instalaciones.

## What Changes

- En `PROC_GET_SALIDAS_FUN_DIA_INST`, la rama de filas coordinadas (branch del `UNION ALL` con alias
  `TIPO_SALIDA = 'Cierre'`) pasa a devolver `TIPO_SALIDA = 'Instalación'`, y el `ORDER BY` que hoy
  prioriza `'Cierre'` pasa a priorizar `'Instalación'`.
- En la subconsulta de `VEHICULO_EMPLEADO` de esa misma rama, el filtro
  `SSO.OPERACION = 'Traslado Destino Final'` pasa a `SSO.OPERACION = 'Traslado Instalacion'` (valor ya
  existente en el dominio de `SERVICIOS_SEPELIOS_OPERADORES.OPERACION`, no se crea ninguno nuevo).
- En esa misma rama, `S.FECHA_HORA_SALIDA_SALA` deja de usarse tanto para `HORA_SALIDA` como para el
  filtro de fecha (`CAST(... AS DATE) = PFECHA`); ambos usos pasan a `S.FECHA_HORA_RETIRO_INSTAL`
  (columna ya existente en `SERVICIO_SEPELIO`), que es el campo que efectivamente representa el
  retiro/instalación programada, no la salida de sala de destino final.
- En `eventos/1125813954-FORM_SCRIPTS.js` del mismo formulario, todo el texto visible que dice
  "salida(s)" pasa a decir "instalación/instalaciones": título (`#sfTitulo`: "Salidas de hoy/del día"
  → "Instalaciones de hoy/del día"), placeholder de listado vacío ("Sin salidas programadas para
  hoy/este día" → "Sin instalaciones programadas para hoy/este día") y contador `#sfConteo` ("0/1/N
  salidas programadas" → "0/1/N instalaciones programadas").
- No se toca `PROC_GET_SALIDAS_FUN_DIA` (destino final) ni el formulario `abm/salidasFuneraria`; no se
  crean valores nuevos en el dominio de `OPERACION`.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `salidas_funeraria_instalacion/listado-salidas-por-instalacion`: el `TIPO_SALIDA` de la rama
  coordinada pasa de `'Cierre'` a `'Instalación'`, el criterio de fecha/hora de esa rama pasa de
  `FECHA_HORA_SALIDA_SALA` a `FECHA_HORA_RETIRO_INSTAL`, la operación de vehículo pasa a
  `'Traslado Instalacion'`, y el wording de pantalla pasa de "salidas" a "instalaciones".

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/eventos/1125813954-FORM_SCRIPTS.js` (edición
    directa del evento ya existente — título, placeholder de vacío y contador).
  - Procedure `PROC_GET_SALIDAS_FUN_DIA_INST` (BD, ver abajo).
- **Tools MCP para el cambio estructural**: ninguna — el `.js` se edita directo (evento ya existente)
  y luego requiere `compilar_y_previsualizar` para que el formulario sirva el JS actualizado; no hay
  cambio de controles/columnas de grilla.
- **Cambios de BD**: modificación de `PROC_GET_SALIDAS_FUN_DIA_INST` (`CREATE OR ALTER PROCEDURE`).
  Firma (parámetro `PFECHA`, columnas de retorno) sin cambios — solo cambia lógica interna
  (valores de `TIPO_SALIDA`/`OPERACION` y el campo de fecha/hora usado). Script a redactar en
  `db-scripts/salidasFunerariaInstalacion/pendientes/` (ver tasks.md), no se ejecuta directo.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna.
- **Consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_GET_SALIDAS_FUN_DIA_INST', NULL, NULL, NULL)`):
  solo `abm/salidasFunerariaInstalacion` → evento `FORM_SCRIPTS` (el mismo formulario que ya está en
  alcance de este change). Riesgo **MEDIO** (misma firma de parámetros y columnas de salida, solo
  cambia lógica interna) — no aparecieron otros formularios/webservices/reportes consumidores.
