## Why

En el formulario `generar_traslado_anticipo_cl` (Z:\desarrollo\Forms\100385020-generar_traslado_anticipo_cl\), el checkbox "Seleccionar todos" del encabezado de la grilla (`CHKTOD`) solo marca visualmente los checkboxes de cada fila (jQuery `.prop("checked", ...)`), sin invocar el webservice `PROC_SEL_MOV_TRASL_CLI` que persiste `SELECCION=1` en la tabla `SEMI_PAGOS_ANTIC_TRASL_CLI`. Como el stored procedure que genera el traslado (`PROC_GEN_MOV_TRASL_ANT_CLI_JK3`) filtra estrictamente por `SELECCION = 1`, las filas marcadas mediante "Seleccionar todos" quedan excluidas silenciosamente del traslado generado. Esto reproduce el síntoma reportado: "no guarda bien el traslado" (se generan comprobantes de traslado incompletos, faltando los movimientos que el usuario creía haber seleccionado).

## What Changes

- Corregir el handler `100385020-100381473-CHKTOD_CHANGE.js` para que, además de marcar visualmente los checkboxes, invoque `WebserviceJKMT.Ejecutar("PROC_SEL_MOV_TRASL_CLI", { FILTRO: varForm.filtro, SELECCION: ... })` y sincronice `SELECCION` en `SEMI_PAGOS_ANTIC_TRASL_CLI` para todas las filas del filtro activo (siguiendo el mismo patrón ya usado en `GRIDDETALLE_SELECCIONMULTIPLE.js`).
- Documentar la dependencia faltante `PROC_SEL_MOV_TRASL_CLI` en `dependencias/dependencias.json` y crear su `dependencias/webservices/PROC_SEL_MOV_TRASL_CLI.md`, ya que hoy no figura entre las dependencias declaradas del formulario pese a ser invocado por tres de sus handlers.
- No se propone cambiar el stored procedure `PROC_GEN_MOV_TRASL_ANT_CLI_JK3`: su filtro por `SELECCION = 1` es correcto una vez que la selección se persiste bien.

## Capabilities

### New Capabilities
- `traslado-anticipo-cliente`: selección y generación de comprobantes de traslado de anticipos de clientes en el formulario `generar_traslado_anticipo_cl`, incluyendo la sincronización de la selección de filas (individual, múltiple y "todos") contra la base de datos antes de procesar el traslado.

### Modified Capabilities
(ninguna — no existe spec previa para este formulario)

## Impact

- Código afectado: `Z:\desarrollo\Forms\100385020-generar_traslado_anticipo_cl\eventos\100385020-100381473-CHKTOD_CHANGE.js` (fix principal).
- Documentación de dependencias: `Z:\desarrollo\Forms\100385020-generar_traslado_anticipo_cl\dependencias\dependencias.json` y nuevo archivo `dependencias\webservices\PROC_SEL_MOV_TRASL_CLI.md`.
- Sin cambios en base de datos (Firebird): la tabla `SEMI_PAGOS_ANTIC_TRASL_CLI` y los SP `PROC_SEL_MOV_TRASL_CLI` / `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` no requieren modificación de esquema, solo el nuevo llamado desde el cliente.
- Usuarios afectados: operadores que usan "Seleccionar todos" para generar traslados masivos de anticipos de clientes.
