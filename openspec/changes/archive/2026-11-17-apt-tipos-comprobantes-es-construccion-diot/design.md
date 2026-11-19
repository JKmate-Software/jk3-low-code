# Design

## Context

El ABM `tipos_de_comprobantes` (proceso 100841006) graba directo sobre `TIPOS_COMPROBANTES`. Cada checkbox
(`COD_TIPO_CONTROL` 2) con `CAMPO` se renderiza con un hidden `HIDDEN_CHECK_<ID>` en 0, por eso destildado graba
0 y no NULL. Los checkboxes de opciones están en el panel `CONTROL_FORM_10084112`; el último es
`IVA_NO_COMPUTABLE` (`CONTROL_FORM_1708632`, `ORDEN` 14). `FORM_SCRIPTS` ya oculta `CONTROL_FORM_111747530` con
`if(!existePrecompilador("PRJ_TEPIC"))`. El dominio `T_BOOLEAN_NULL` existe en DESARROLLO (lo usa
`LIBRO_HONORARIOS`); la columna nueva todavía no existe.

## Goals / Non-Goals

**Goals:**
- Marca dedicada para la DIOT, editable desde el ABM, sin afectar a otras instalaciones.

**Non-Goals:**
- Lógica DIOT y alta del tipo FCON (los cubre el change `apt-tarea-6831-diot-comprobante-construccion`).
- Aplicar la columna en tepic-prod.

## Decisions

### D1. Columna propia en lugar de reusar `IVA_NO_COMPUTABLE`
`IVA_NO_COMPUTABLE` ya condiciona el traslado de IVA de compras. Si también marcara la DIOT, dos reglas que
pueden divergir quedarían atadas a un mismo campo. Alternativa descartada: reusar la marca, como hacía el change
6831.

### D2. Dominio `T_BOOLEAN_NULL`, sin default ni backfill
Lo pidió el desarrollador. Es el mismo patrón de `LIBRO_HONORARIOS` y `ARTICULOS.OMITIR_EN_DIOT`. Los registros
existentes quedan en NULL, que equivale a "sin marca". Los consumidores la leen como `COALESCE(...,0) = 1`.

### D3. Visibilidad por JS en `FORM_SCRIPTS`
Se suma `$("#CHK_ES_CONSTRUCCION_DIOT").parent().hide();` al bloque `PRJ_TEPIC` existente, igual que con
`CONTROL_FORM_111747530`. Se usa el ID fijo `CHK_ES_CONSTRUCCION_DIOT` (propiedad `ID` en `crear_control`) para
no depender del código autogenerado. Aunque el control esté oculto, el hidden graba 0 en otras instalaciones,
como pasa con los demás checkboxes. No tiene efecto.

### D4. Script solo en DESARROLLO
Lo decidió el desarrollador. Se aplica con el flujo normal de `db-scripts/` por `firebird-desarrollo`.

## Risks / Trade-offs

- [El change 6831 corre en tepic-prod, donde la columna no existe todavía] -> Al actualizar 6831 hay que
  prever cómo llega la columna a tepic-prod antes de aplicar sus scripts: por migraciones o con un `ALTER` propio
  en ese change. No bloquea este change.
- [`ALTER TABLE ... ADD` no es idempotente: si se reejecuta, falla por columna existente] -> La task verifica
  antes que la columna no exista.
