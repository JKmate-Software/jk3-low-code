## Why

Al renovar manualmente un contrato desde `abm/generacion_servicios_sociales` (`btnRenovacion` →
`PROC_RENOVAR_CONFIG_USU`), el sistema registra el importe de la cuota en
`CONFIG_CUOTA_PER_RENOVA`, pero no persiste el descuento aplicado a esa solicitud. Ese dato hoy
solo existe efímero en pantalla (input `txtDescuentosAplicados`, calculado en JS a partir de
`DESCUENTOS_FIJOS_CUOTAS_PERIOD`) y se pierde apenas se recarga o cierra el formulario — no hay
forma de auditar después cuánto descuento tenía cada renovación.

## What Changes

- Agregar la columna `IMPORTE_DESCUENTO` (`NUMERIC(18,2) DEFAULT 0 NOT NULL`, consistente con el
  tipo de la columna `IMPORTE` ya existente en la misma tabla) a `CONFIG_CUOTA_PER_RENOVA`.
- Modificar `PROC_RENOVAR_CONFIG_USU` (procedure ya existente, no se crea uno nuevo) para calcular
  el total de descuento de la solicitud y guardarlo en esa columna nueva, replicando dentro del
  procedure la misma lógica que hoy hace el JS del formulario en `ActualizarRegistroSolicitud()`
  (`eventos/111161007-FORM_SCRIPTS.js`):
  - Por cada fila de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` para ese `COD_CONFIGURACION`: si
    `TIPO_DESCUENTO = 'Porcentaje'`, el descuento es `IMPORTE * (DESCUENTO / 100)`; en cualquier
    otro caso, el descuento es directamente `DESCUENTO`.
  - `IMPORTE_DESCUENTO` es la suma de esos descuentos.
  - La base del cálculo porcentual es `CONFIG_CUOTAS_PERIODICAS.IMPORTE` — el mismo valor que el
    procedure ya lee hoy en la variable `:IMPORTE` para el INSERT existente — **no** se recalcula
    `nuevoImporte` vía `JKMT_EVAL_CONFIG` dentro del procedure (decisión confirmada con el
    desarrollador: más simple, consistente con lo que el procedure ya usa; asume que
    `CONFIG_CUOTAS_PERIODICAS.IMPORTE` está actualizado al momento de renovar).
  - El dato se calcula enteramente en SQL a partir de las tablas — el procedure **no** recibe
    `IMPORTE_DESCUENTO`/`txtDescuentosAplicados` como parámetro ni lo lee de ningún lado del
    frontend.
- `BTNRENOVACION_CLICK.js` no cambia: sigue invocando `PROC_RENOVAR_CONFIG_USU` con los mismos 2
  parámetros (`COD_CONFIGURACION`, `COD_USUARIO`); el nuevo dato es responsabilidad exclusiva del
  procedure.

**Fuera de alcance (no-goals):** `PROC_RENOVAR_CONFIG_USU` no sigue hoy el contrato de retorno
`RESULTADO`/`MENSAJE_ERROR` (no tiene `RETURNS`, y el JS no lo espera). Este change no lo retrofittea
— sería un cambio de contrato más amplio, no pedido, que además obligaría a tocar el JS que lo
invoca. Se deja como no-goal explícito, no como omisión.

## Capabilities

### Modified Capabilities
- `generacion_servicios_sociales/renovacion-cuotas-periodicas-usuario`: la renovación manual desde
  `abm/generacion_servicios_sociales` ahora también calcula y persiste `IMPORTE_DESCUENTO` en
  `CONFIG_CUOTA_PER_RENOVA` para la solicitud renovada.

## Impact

- **Código/formulario afectado**: ninguno del lado JK3 low-code (no se toca ningún control ni
  evento de `abm/generacion_servicios_sociales`) — el cambio es enteramente de base de datos.
- **BD**:
  - DDL: `ALTER TABLE CONFIG_CUOTA_PER_RENOVA ADD IMPORTE_DESCUENTO NUMERIC(18,2) DEFAULT 0 NOT
    NULL`.
  - Modificación de `PROC_RENOVAR_CONFIG_USU` (`CREATE OR ALTER PROCEDURE`, objeto ya existente).
  - Ambos van como script en `db-scripts/generacion_servicios_sociales/pendientes/`, con
    confirmación explícita del desarrollador antes de ejecutarse (regla de este repo, no se
    ejecuta como parte de la planificación).
- **Tools MCP**: ninguna (no hay cambio estructural de formulario).
- **Dependencias**: ninguna nueva; `PROC_RENOVAR_CONFIG_USU` ya está declarado en
  `dependencias/dependencias.json` de este formulario.
- **Impacto en consumidores de `PROC_RENOVAR_CONFIG_USU`** (`JKMT_DONDE_SE_USA`): un único
  consumidor real — `abm/generacion_servicios_sociales`, control `btnRenovacion`
  (`BTNRENOVACION_CLICK`), el mismo formulario de este change. Riesgo **MEDIO**: se modifica solo
  lógica interna del procedure (agrega un cálculo y una columna nueva a persistir), la firma de
  parámetros (`COD_CONFIGURACION`, `COD_USUARIO`) no cambia, y el procedure no tiene `RETURNS`
  (nada que ningún llamador pueda estar leyendo como campo de salida).
