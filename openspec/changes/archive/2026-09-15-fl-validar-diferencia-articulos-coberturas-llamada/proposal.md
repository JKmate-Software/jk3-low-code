**Tarea JKmate:** #6007 -- Corregir validación de diferencia Artículos/Coberturas en llamada_art y llamada_cob_paq

## Why

En `abm/llamada_art` (100384996) y `abm/llamada_cob_paq` (100384995) la validación de "existe
diferencia entre Artículos y Coberturas" está resuelta de dos formas distintas e inconsistentes: una
compara el texto formateado de un label (`$(#lblDiferencia").text()` contra literales `"$ 0,00"`), la
otra lee un input hidden numérico (`#hidDiferencia`) que puede estar desactualizado. La primera se
rompe en silencio ante cualquier cambio de formato de moneda; la segunda depende de que otro flujo ya
haya refrescado el hidden antes del click. El resultado es que una conversión de PreServicio a
Servicio puede bloquearse o permitirse incorrectamente.

## What Changes

- En `llamada_art`, función `iniciarValidacion()` (`eventos/100384996-FORM_SCRIPTS.js`): reemplazar la
  comparación de texto contra `"$ 0,00"`/`"$ -0,00"` por una comparación numérica del campo
  `DIFERENCIA_NUM` devuelto por `PROC_GET_TOTALES_ART_COB_LLAM`, con tolerancia, ejecutando (o
  garantizando la vigencia de) la consulta inmediatamente antes de decidir.
- En `llamada_cob_paq` (`eventos/100384995-10038942-CONTROL_FORM_10038942_CLICK.js`, funciones
  `obtenerDiferenciaTotal()`/`tieneDiferenciaEnCero()`): reemplazar la lectura de `#hidDiferencia` por
  el mismo patrón — re-ejecutar `PROC_GET_TOTALES_ART_COB_LLAM` en el momento de la validación en vez
  de confiar en el valor cacheado en el DOM.
- Unificar el criterio de "existe diferencia" entre ambos formularios: mismo campo numérico
  (`DIFERENCIA_NUM`) y misma tolerancia (`0.01`) en los dos.

## Capabilities

### New Capabilities
- `llamada_art/validacion-diferencia-articulos-coberturas`: regla de negocio de `llamada_art` que
  determina si existe diferencia entre el total de Artículos y el total de Coberturas antes de
  permitir la conversión de PreServicio a Servicio, basada en la comparación numérica de
  `DIFERENCIA_NUM`.
- `llamada_cob_paq/validacion-diferencia-articulos-coberturas`: misma regla de negocio aplicada en
  `llamada_cob_paq`, con idéntico criterio numérico y tolerancia que `llamada_art`.

### Modified Capabilities
(ninguna — ambas capabilities son nuevas; no existía spec previo para esta validación en ninguno de
los dos formularios)

## Impact

- **Código/formulario afectado**:
  - `abm/llamada_art` (100384996-llamada_art): `eventos/100384996-FORM_SCRIPTS.js` (función
    `iniciarValidacion()`, línea ~1122-1176; función `cargarTotalesResumenLlamada()`, línea ~65-85),
    `eventos/100384996-100383627-DDLARTASI_ONSELECTITEM.js`.
  - `abm/llamada_cob_paq` (100384995-llamada_cob_paq): `eventos/100384995-FORM_SCRIPTS.js` (función
    `cargarTotalesResumenLlamada()`, línea ~9-29), `eventos/100384995-10038942-CONTROL_FORM_10038942_CLICK.js`.
- **Tools MCP para el cambio estructural**: ninguna — no se agregan/modifican controles ni columnas de
  grilla; el cambio es edición directa de eventos JS ya existentes (permitido por `CLAUDE.md` cuando el
  evento ya existe).
- **Cambios de BD**: sin cambios de esquema. `PROC_GET_TOTALES_ART_COB_LLAM` ya existe y ya se usa en
  ambos formularios; no se crea ni modifica ningún procedure.
- **Dependencias nuevas**: ninguna — `PROC_GET_TOTALES_ART_COB_LLAM` ya está declarado como dependencia
  en ambos formularios.
