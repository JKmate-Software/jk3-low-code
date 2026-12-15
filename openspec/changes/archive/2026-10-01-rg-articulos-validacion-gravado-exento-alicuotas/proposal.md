**Tarea JKmate:** #6209 -- Oasis Norte - ABM Artículos: validación Gravado/Exento vs alícuotas no considera ambos cambios al guardar

## Why

En el ABM Artículos (`abm/articulos`), si un artículo `Gravado` con filas en `GRILLA_ALICUOTAS` se edita
quitando todas las alícuotas y cambiando `condicion_impuesto_venta` a `Exento` en la misma edición, el
guardado se rechaza aunque el estado final es válido (y lo mismo en sentido inverso: `Exento` → `Gravado`
agregando alícuotas). El cliente (OASIS NORTE SA) hoy tiene que guardar dos veces como workaround.

## What Changes

- **Diagnóstico previo**: reproducir el caso en DESARROLLO y confirmar dónde se origina el rechazo. En
  DESARROLLO la única validación encontrada es JS (`verificarCampos()` en `FORM_SCRIPTS`), sin triggers,
  excepciones ni SPs sobre `ARTICULOS`/`ARTICULOS_TIPOS_ALICUOTAS` que la dupliquen. Queda por descartar un
  trigger propio en la base de Oasis Norte que valide por sentencia contra las alícuotas ya persistidas.
- **Fix JS**: la coherencia condición de impuesto / alícuotas se evalúa sobre el estado final a guardar
  (valor actual de `condicion_impuesto_venta` + filas vigentes de `GRILLA_ALICUOTAS`), contando solo filas
  reales. Así se evita que un array ralo de `FuncionesGrillas.data("GRILLA_ALICUOTAS").filas` cuente filas
  eliminadas.
- **Fix del flag de validación**: `camposValidos` se resetea al inicio de cada validación, para que un
  guardado anterior válido no deje pasar uno inválido. `FORM_ONBEFOREUPDATERECORD`/`FORM_ONBEFOREINSERTRECORD`
  cancelan el guardado según el resultado de la validación.
- Se comenta el `alert("asdasda")` de depuración que quedó en el evento de columna `GRILLA_ALICUOTAS_DESPUESAGREGARFILAFORM` (orden 11349), que
  está justo en el camino del caso Exento → Gravado (agregar alícuota).
- **Condicional**: si el diagnóstico encuentra un trigger en la base de Oasis Norte, se redacta el ajuste en
  un script pendiente (no se ejecuta sin confirmación).

## Capabilities

### New Capabilities
- `articulos/condicion-impuesto-alicuotas`: coherencia entre la condición de impuesto de venta del artículo y
  sus alícuotas asociadas, evaluada sobre el estado final al guardar.

### Modified Capabilities
<!-- Ninguna: no existe spec previa de esta validación en openspec/specs/articulos* -->

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1111111731-articulos/` (proceso `abm/articulos`)
  - `eventos/1111111731-FORM_SCRIPTS.js`: `verificarCampos()` (líneas ~315-338) y nueva función auxiliar.
  - `eventos/1111111731-FORM_ONBEFOREUPDATERECORD.js` y `eventos/1111111731-FORM_ONBEFOREINSERTRECORD.js`:
    uso del resultado de la validación.
  - `eventos/1111111731-13460-11349-GRILLA_ALICUOTAS_DESPUESAGREGARFILAFORM.js`: `alert` de depuración.
- **Tools MCP**: ninguna estructural. Son ediciones directas de eventos ya existentes (`.js` en `eventos/`),
  seguidas de `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema en el camino principal. Solo si el diagnóstico confirma un trigger en la base
  de Oasis Norte, se redacta un script en `db-scripts/articulos/pendientes/`.
- **Dependencias nuevas**: ninguna (no se usan webservices/browsers/reportes nuevos).
- **Consumidores**: no se modifica ningún SP/webservice/browser/reporte existente, así que no aplica el análisis
  con `JKMT_DONDE_SE_USA` (se reevalúa si el diagnóstico lleva a tocar un objeto de BD).
