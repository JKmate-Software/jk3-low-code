**Tarea JKmate:** #6080 -- Corregir padding de espacios en TIPO_SALIDA de PROC_GET_SALIDAS_FUN_DIA_INST (salidasFunerariaInstalacion)

## Why

El formulario `salidasFunerariaInstalacion` (`1125813954-salidasFunerariaInstalacion`) sufre el mismo
bug de tipado que ya se corrigió en `PROC_GET_SALIDAS_FUN_DIA` para `salidasFuneraria` (change
archivado `2026-09-21-fl-fix-parpadeo-tipo-salida-cierre-espacios`), pero en su propio stored
procedure `PROC_GET_SALIDAS_FUN_DIA_INST`. Al unificar en un `UNION ALL` los literales `'Instalación'`
(11 caracteres) y `'Sin coordinación'` (16 caracteres) sin castear, Firebird infiere `CHAR` fijo del
largo del literal más largo para toda la columna `TIPO_SALIDA` -- `'Instalación'` llega al cliente con
5 espacios de relleno (confirmado con `CHAR_LENGTH = 16` en vez de 11 en la instancia PLENITEST). Esto
rompe dos comparaciones estrictas de string en `eventos/1125813954-FORM_SCRIPTS.js`: el badge de la
fila (`sfBadgeClase`, línea 16) nunca aplica la clase `sf-badge--instalacion` y cae siempre al caso por
defecto, y el resaltado/parpadeo de fila próxima a salir (línea 50) nunca se dispara para filas tipo
Instalación porque la condición negada (`!== "Instalación"`) siempre da `true`.

## What Changes

- Corregir `PROC_GET_SALIDAS_FUN_DIA_INST` para que castee explícitamente ambos literales de
  `TIPO_SALIDA` (`'Instalación'` y `'Sin coordinación'`) a `VARCHAR(20)` en las dos ramas del
  `UNION ALL`, evitando que Firebird infiera un `CHAR` fijo por el largo del literal más largo.
- No se toca la lógica JS del front-end (`eventos/1125813954-FORM_SCRIPTS.js`) -- ya está correcta y
  coincide con el spec vigente; el bug es exclusivamente de tipado en el SP.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `salidas_funeraria_instalacion/listado-salidas-por-instalacion`: agrega el requisito de que
  `TIPO_SALIDA` no debe llevar espacios de relleno (padding) -- el valor debe llegar al cliente
  exactamente como `'Instalación'` o `'Sin coordinación'`, sin caracteres extra, para que las
  comparaciones estrictas de string en el front-end (`=== "Instalación"`) funcionen.

## Impact

- **Código/formulario afectado**: ninguno en `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/`
  -- el fix es exclusivamente sobre la stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST`.
- **Tools MCP**: ninguna (no hay cambio estructural de controles/eventos del formulario).
- **Cambios de BD**: sí -- `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA_INST`, cambio de
  tipado (cast explícito de dos literales), sin cambiar parámetros de entrada ni agregar/quitar
  columnas de salida. Script en `db-scripts/salidasFunerariaInstalacion/pendientes/`, pendiente de
  confirmación del desarrollador antes de aplicarse.
- **Dependencias nuevas**: ninguna.
- **Consumidores de `PROC_GET_SALIDAS_FUN_DIA_INST`** (`JKMT_DONDE_SE_USA`, búsqueda de texto sobre
  el código guardado -- evidencia fuerte, no verdad absoluta):
  - `abm/salidasFunerariaInstalacion` (`FORM_SCRIPTS`, este mismo change lo corrige) -- **riesgo
    BAJO**: es el único consumidor real del SP. El cambio "quita" el padding de espacios de
    `TIPO_SALIDA` (cambio de dominio de un campo de salida existente, categoría normalmente ALTO),
    pero acá el riesgo es BAJO porque el único código que lee ese campo hoy está roto precisamente
    por ese padding -- el fix hace que el valor coincida con lo que el propio JS ya espera
    (`tipoSalida === "Instalación"` / `!== "Instalación"`), no introduce una discrepancia nueva.
