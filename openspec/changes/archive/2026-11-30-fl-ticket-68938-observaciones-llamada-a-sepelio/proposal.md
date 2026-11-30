**Tarea JKmate:** #7025 -- Pasar observaciones de la llamada al servicio de sepelio al convertirla
**Ticket JKmate:** #68938 -- Ajuste Form Nueva Llamada (observaciones que se pierden al convertir en sepelio)

# Proposal

## Why

Al registrar una nueva llamada de funeraria, el operador carga Observaciones (`txtObsCli` en
`abm/llamada_dat_per`, guardado en `CALL_CENTER_LLAMADAS.OBERSVACIONES`). Cuando la llamada se convierte
en servicio de sepelio, ese texto no aparece en el servicio: `PROC_LLAMADA_A_SERVICIO_SEP` nunca lee el
campo, así que `SERVICIO_SEPELIO.OBSERVACIONES` queda en NULL (verificado en PLENITUD_TEST: llamada 1624
con observación "obs" -> servicio 60606 / código 01973 sin observaciones). El cliente lo percibe como que
"se borran".

## What Changes

- `PROC_LLAMADA_A_SERVICIO_SEP` lee `CALL_CENTER_LLAMADAS.OBERSVACIONES` y, si tiene texto:
  - lo copia a `SERVICIO_SEPELIO.OBSERVACIONES` del servicio creado;
  - lo registra como mensaje del servicio (`PROC_AGREGAR_MENSAJE` con fuente `SERVICIO_SEPELIO`), después
    del mensaje "ALTA DE LA SOLICITUD WEB" que ya se genera.
- Si la observación está vacía (NULL o solo espacios), la conversión se comporta exactamente como hoy.
- El SQL parte de la versión vigente del SP en PLENITUD_TEST, no del script del change
  `dm-ticket-73413-baja-solicitud-sin-integrantes` (migración central #9), que está desactualizado
  respecto de la base (no tiene pesificación, mensajes `ALTSERVSEP`, `COD_CLIENTE_FALLECIDO`, recálculo
  de cuota ni la firma actual de `PROC_INGRESO_ARTS_SERVICIO_SEP`).

Fuera de alcance: `OBERSVACIONES_DEST` y `OBSERVACIONES_FIN` de la llamada, cambios en formularios, y
completar las observaciones de servicios ya convertidos.

## Capabilities

### New Capabilities
- `llamada_cob_paq/conversion-llamada-observaciones`: traslado de las observaciones de la llamada al
  servicio de sepelio cuando se convierte (campo del servicio y mensaje del servicio).

### Modified Capabilities
(ninguna)

## Impact

- **Código / formularios afectados**: ninguno se modifica. La conversión se dispara desde
  `JK3-ADA/Forms/100384995-llamada_cob_paq` (webservice `Insertar_Llamada_a_Ser_Sep`); las observaciones
  se cargan en `JK3-ADA/Forms/100384994-llamada_dat_per`.
- **Tools MCP para cambio estructural**: ninguna (sin cambios de controles ni eventos).
- **Cambios de BD**: sin cambios de esquema. `CREATE OR ALTER` de `PROC_LLAMADA_A_SERVICIO_SEP` con la
  misma firma: `db-scripts/llamada_cob_paq/pendientes/proc-llamada-a-servicio-sep-observaciones.sql`,
  con respaldo previo en `db-scripts/llamada_cob_paq/rollback/`.
- **Dependencias nuevas en dependencias.json**: ninguna.
- **Consumidores (`JKMT_DONDE_SE_USA` de `PROC_LLAMADA_A_SERVICIO_SEP`)**, cambio de lógica interna con
  misma firma:
  - `abm/llamada_cob_paq` (riesgo MEDIO): `FORM_SCRIPTS` llama a `Insertar_Llamada_a_Ser_Sep`.
  - `abm/consulta_llamadas_cc` (riesgo MEDIO): `FORM_SCRIPTS` llama a `Insertar_Llamada_a_Ser_Sep`.
  - `abm/llamada_art` (riesgo MEDIO): `FORM_SCRIPTS` llama a `Insertar_Llamada_a_Ser_Sep`.
- **Conflicto conocido**: la migración central #9 (`dm-ticket-73413-baja-solicitud-sin-integrantes`)
  sigue pendiente en esta base y redefine el mismo SP sobre una versión anterior. Aplicarla después de
  este change borraría tanto este cambio como lo que ya vive en la base; hay que coordinarlo con su autor
  antes de aplicarla.
