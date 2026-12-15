## Context

Ver `proposal.md` - Why. `PROC_GET_SALIDAS_FUN_DIA_INST` (aplicado en `fl-salidas-funeraria-instalacion`) hoy calcula `ORIGEN` (vía `SALAS_SEPELIO`/`LOCALIDADES`) y `DESTINO` (vía `ENTIDADES.COD_ENTIDAD_RET_INSTAL`, sin excepción de domicilio particular) como columnas independientes. El HTMLBOX (`CONTROL_FORM_11258217`) y el evento `SCRIPTS` (`eventos/1125813954-FORM_SCRIPTS.js`) pintan ambas.

## Goals / Non-Goals

**Goals:**
- Eliminar el cálculo y la visualización de `ORIGEN` en `abm/salidasFunerariaInstalacion`.
- Extender `DESTINO` para resolver domicilio particular igual que `PROC_GET_SALIDAS_FUN_DIA` resuelve `ORIGEN`.

**Non-Goals:**
- No se toca `abm/salidasFuneraria` ni `PROC_GET_SALIDAS_FUN_DIA`.
- No se agrega ninguna columna nueva a la base (`COD_LOCALIDAD_RET_INSTAL` dedicada) — se reusa `COD_LOCALIDAD_SALA_SEP`.

## Decisions

**Condición WHEN: reusar la de la sala (`SALAS_SEPELIO.NOMBRE = 'DOMICILIO PARTICULAR'` vía `S.COD_SALA`), no una condición sobre `COD_ENTIDAD_RET_INSTAL`.**
Confirmado explícitamente por el desarrollador: la regla de instalación no depende de si la entidad de retiro es "domicilio", sino de si la sala del servicio lo es — exactamente el mismo WHEN que ya usa `PROC_GET_SALIDAS_FUN_DIA` para `ORIGEN`. Evita inventar una condición nueva sobre `ENTIDADES` que no tiene un valor "DOMICILIO PARTICULAR" exacto (se investigó: existe una entidad `DOMICILIO`, COD_ENTIDAD 5005287, pero no es el criterio a usar).

**Columna de localidad: `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` (no una columna nueva).**
No existe `COD_LOCALIDAD_RET_INSTAL` en `SERVICIO_SEPELIO` (se verificó contra `RDB$RELATION_FIELDS`). El desarrollador confirmó reusar `COD_LOCALIDAD_SALA_SEP` — la misma columna que ya usa la regla de origen — en vez de `DOMICILIO_RETIRA_INSTAL` (texto libre, no un código de localidad).

**`ORIGEN` se quita de `RETURNS`, no solo de la pantalla.**
Confirmado explícitamente por el desarrollador (alcance completo, no solo UI). Como `PROC_GET_SALIDAS_FUN_DIA_INST` es de uso exclusivo de este formulario (creado en el change anterior, sin otros consumidores — no aplica `JKMT_DONDE_SE_USA` porque no es una modificación de un SP con historial previo a este mismo change), no hay riesgo de romper otro llamador.

**Grid: se mantienen las 5 medidas de `--sf-grid-cols`, sin quitar ninguna (corrección durante `apply`).**
Origen y Destino ya compartían una sola columna combinada (`.sf-trayecto`, con `.sf-origen`+flecha+`.sf-destino` dentro de una misma celda del grid) — no eran dos columnas separadas. Por eso quitar Origen no reduce la cantidad de columnas: `--sf-grid-cols` queda igual, `140px 1fr 1.4fr 1fr 190px` (Hora, Extinto, Vehículo/Empleado, Instalación, Tipo), solo cambia el header ("Origen — Instalación" → "Instalación") y la celda pasa a pintar `.sf-destino` sola, sin envoltorio `.sf-trayecto` ni `.sf-origen`/`.sf-flecha` (confirmado con el desarrollador durante la implementación — la redacción original de esta sección tenía un desajuste: describía 4 valores pero enumeraba 5 columnas). El JS deja de pintar `.sf-origen`/`.sf-flecha`/`.sf-trayecto` y pinta `.sf-destino` directo.

## Risks / Trade-offs

- [Al modificar `eventos/1125813954-FORM_SCRIPTS.js` directo (evento ya existente), hay que recompilar para que se sirva — `CLAUDE.md` no lo exige explícitamente para JS de eventos, pero la experiencia con otros changes de este repo confirma que sí hace falta] → Mitigación: incluir `compilar_y_previsualizar` en la tanda de esta change igual que si fuera un evento nuevo.
- [Cambiar el `RETURNS` del procedure (quitar `ORIGEN`) es una firma distinta] → Mitigación: al no haber otros consumidores del SP (creado en el change inmediatamente anterior, exclusivo de este formulario), no hay riesgo de romper otro llamador.
