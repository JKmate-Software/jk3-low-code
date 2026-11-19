**Tarea JKmate:** #6774 -- Corregir PROC_FAC_SEMI_FAC_SER_SEP_X_ENT: VARCHAR(9999) en vez de BLOB en observaciones

## Why

`PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` quedó con el parámetro `OBSERVACION_USUARIO` y las variables
locales `OBS`/`TALONARIO_OBS` tipadas `VARCHAR(9999)`, pese a que la columna destino
`COMPROBANTES.OBSERVACIONES` es `BLOB SUB_TYPE 1 SEGMENT SIZE 80`. Este tipo ya se había descartado
al acordar el diseño original del change `fl-facturacion-masiva-ux-observaciones` y no debió quedar
así.

Además, al revisar el webservice que expone el procedure (`generarFacturaSemiXEnt`,
`COD_METODO_WEBSERVICE` 10020615) se encontró que **nunca se le agregó el parámetro
`OBSERVACION_USUARIO`**: ni está registrado (`consultar_parametros_webservice` devuelve solo 7
parámetros) ni aparece en el SSQL del webservice, pese a que el evento
`BTNGENERAR_CLICK.js` del formulario ya lo manda. La tarea 2.1 del change anterior que decía haberlo
agregado quedó marcada `[x]` sin que el cambio se haya aplicado. Como consecuencia, la observación que
el usuario carga en el formulario se descarta en silencio antes de llegar al procedure: el requirement
ya especificado en `openspec/specs/facturacion_masiva/observaciones-comprobante-desde-talonario/spec.md`
no se cumple en producción. Este change corrige la implementación para que sí se cumpla; no cambia el
comportamiento ya especificado.

## What Changes

- `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`: cambiar el parámetro de entrada `OBSERVACION_USUARIO` y las
  variables locales `OBS`/`TALONARIO_OBS` de `VARCHAR(9999)` a `BLOB SUB_TYPE 1`, acorde al tipo real
  de `COMPROBANTES.OBSERVACIONES`.
- Revisar y ajustar la lectura de `TALONARIOS.OBSERVACIONES` (hoy forzada con
  `CAST(T.OBSERVACIONES AS VARCHAR(9999))` hacia `TALONARIO_OBS`) para que siga funcionando con
  `TALONARIO_OBS` ya en `BLOB SUB_TYPE 1`.
- Webservice `generarFacturaSemiXEnt`: agregar el parámetro `OBSERVACION_USUARIO` (tipo `Text`) que
  falta, y actualizar el SSQL de la cabecera para que invoque al procedure con `@OBSERVACION_USUARIO`
  incluido. Esto es una corrección de un defecto, no una funcionalidad nueva: el frontend ya lo manda.
- No se toca el formulario ni el evento `BTNGENERAR_CLICK.js` (ya cargan y envían
  `OBSERVACION_USUARIO` correctamente; el defecto está del lado del webservice/procedure).

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

Ninguna. El requirement de
`openspec/specs/facturacion_masiva/observaciones-comprobante-desde-talonario/spec.md` no cambia de
texto: este change corrige la implementación (tipos de dato y wiring del webservice) para que el
comportamiento ya especificado efectivamente ocurra. Por eso este change declara `skip_specs: true`
en `.openspec.yaml`.

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1002011664-facturacion_masiva/` (sin cambios de
  archivo; solo las dependencias de BD/webservice que ya tiene linkeadas).
- **Tools MCP para el cambio estructural:** `modificar_parametro_webservice` (o
  `agregar_parametro_webservice` si no existe), `modificar_webservice` (cabecera: SSQL).
- **Cambios de BD:** `CREATE OR ALTER PROCEDURE PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` (cambio de tipos de
  parámetro/variables locales). Sin cambios de esquema de tablas.
- **Dependencias nuevas a declarar en `dependencias.json`:** ninguna (el webservice ya está linkeado
  al formulario).
