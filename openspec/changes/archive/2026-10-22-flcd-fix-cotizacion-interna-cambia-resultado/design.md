## Context

Ver proposal.md - Why. `PROC_INS_MEN_TICKET_PORTAL` ya tiene, al final, un bloque que aplica
`P_NUEVO_COD_RESULTADO_RECLAMO` cuando viene no nulo y distinto del resultado actual (inserta en
`DET_RECLAMOS_CLIENTES`, arma el mensaje "Estado cambiado a X"). Ese bloque sirve a la edición manual
general del ticket (`BTN_GUARDAR_INFO_CLICK` u otro evento que sí pasa el parámetro). La rama de
cotización interna (`P_ES_COTIZACION_INTERNA = 1`, más abajo en el procedure) arma su propio hito
Markdown pero nunca setea `P_NUEVO_COD_RESULTADO_RECLAMO` — por eso el `COD_RESULTADO_RECLAMO` que sale
del `SELECT FIRST 1` inicial (el resultado vigente del ticket) queda sin tocar y se reusa tal cual en
el `INSERT` final.

## Goals / Non-Goals

**Goals:**
- Que enviar una cotización interna sin un cambio de resultado explícito mueva el ticket a PARA ENVIAR
  PRESUPUESTO (macro `COLENVPRES`), igual que `PROC_APR_PRES_TICKET_PORTAL` hace con `PRESAPROTI` al
  aprobar un presupuesto.
- No alterar ninguna otra rama del procedure (prioridad, tipo de sistema, reasignación, mensajes
  generales, ni la rama de `P_NUEVO_COD_RESULTADO_RECLAMO` explícito).

**Non-Goals:**
- No se resuelve la transición automática al *enviar* el presupuesto al cliente (macro
  `PRESPENTI`/`ESTPENDCLI`, resultado 8) ni ninguna otra transición de la cadena completa
  presupuesto→agenda — solo la de "cotización interna cargada" que reportó el desarrollador.
- No se migra ningún dato existente: tickets que ya tienen una cotización interna cargada con el
  resultado viejo (como el 74825) no se corrigen retroactivamente por este change.

## Decisions

**D1 — Resolver la macro dentro del procedure, no agregar un parámetro nuevo.**
Alternativa descartada: que `enviarCotizacionInterna()` (JS) resuelva la macro vía un webservice aparte
y mande `P_NUEVO_COD_RESULTADO_RECLAMO` explícito. Se descarta por el pedido explícito del desarrollador
("por consistencia") y porque `PROC_APR_PRES_TICKET_PORTAL` ya resuelve su macro (`PRESAPROTI`)
enteramente server-side — mantener el mismo criterio evita que cada formulario nuevo tenga que conocer
el nombre de la macro.

**D2 — Variable local nueva (`V_NUEVO_COD_RESULTADO_RECLAMO`), nunca reasignar el parámetro `IN`.**
Mismo criterio que ya usa el procedure para todos sus demás parámetros (`V_COD_USUARIO_DESTINO` se
copia de `P_COD_USUARIO_DESTINO` y se reasigna condicionalmente, el parámetro en sí nunca se toca). Se
declara `DECLARE VARIABLE V_NUEVO_COD_RESULTADO_RECLAMO INTEGER;`, inicializada con
`:P_NUEVO_COD_RESULTADO_RECLAMO`, y justo después del bloque que resuelve
`V_COD_USUARIO_DESTINO_ANTERIOR` se agrega:
```
V_NUEVO_COD_RESULTADO_RECLAMO = :P_NUEVO_COD_RESULTADO_RECLAMO;

IF (COALESCE(:P_ES_COTIZACION_INTERNA, 0) = 1 AND V_NUEVO_COD_RESULTADO_RECLAMO IS NULL) THEN
BEGIN
  SELECT VALOR_ENTERO
  FROM PROC_GET_CONFIG_GENERAL_X_MACRO('COLENVPRES')
  INTO :V_NUEVO_COD_RESULTADO_RECLAMO;

  IF (V_NUEVO_COD_RESULTADO_RECLAMO IS NULL) THEN
  BEGIN
    ERROR_MSG = 'No esta configurada la macro COLENVPRES.';
    SUSPEND;
    EXIT;
  END
END
```
El bloque existente más abajo que aplica el cambio de resultado
(`IF (:P_NUEVO_COD_RESULTADO_RECLAMO IS NOT NULL AND ... <> :COD_RESULTADO_RECLAMO)`) pasa a leer
`V_NUEVO_COD_RESULTADO_RECLAMO` en vez del parámetro — única otra línea que cambia, sin duplicar el
`INSERT INTO DET_RECLAMOS_CLIENTES`/`MENSAJES_CLIENTES` que ya arma ese bloque (sigue sirviendo tanto al
cambio de resultado explícito como a la resolución automática).
Alternativa descartada: resolver la macro al final, justo antes del `INSERT` de cotización interna,
duplicando el `INSERT INTO DET_RECLAMOS_CLIENTES`/`MENSAJES_CLIENTES` que ya arma el bloque de
`P_NUEVO_COD_RESULTADO_RECLAMO`. Se descarta por duplicar código y arriesgar que los dos mensajes
("Estado cambiado a X" + el hito Markdown de cotización) salgan inconsistentes.

**D3 — Si la macro no está configurada, el envío de la cotización falla con error explícito.**
Mismo criterio que `PROC_APR_PRES_TICKET_PORTAL` con `PRESAPROTI`/`CATMENTICK`: no hay fallback
silencioso. Una macro mal configurada es un problema de datos que debe notarse, no esconderse dejando
el ticket en su resultado anterior otra vez.

## Risks / Trade-offs

- **[Riesgo] `abm/pruebaAdjuntos` consume `PROC_INS_MEN_TICKET_PORTAL` y no está tomado en este
  checkout** (ver proposal.md - Impact) → Mitigación: antes de aplicar, confirmar con
  `JKMT_DONDE_SE_USA` + lectura puntual si el formulario llega a tomarse, o aceptar el riesgo si por el
  nombre es un formulario de prueba descartable — decisión del desarrollador en `jkmate-apply`.
- **[Riesgo] El bloque que aplica el cambio de resultado pasa a leer una variable local en vez del
  parámetro de entrada** → Mitigación: es el único punto que cambia su referencia
  (`:P_NUEVO_COD_RESULTADO_RECLAMO` → `:V_NUEVO_COD_RESULTADO_RECLAMO`) y sigue el mismo patrón ya
  usado por `V_COD_USUARIO_DESTINO` unas líneas antes — revisar en la verificación manual
  (tasks.md) que el `INSERT`/mensaje de cambio de resultado sigue funcionando igual para la edición
  manual general del ticket (resultado explícito, sin cotización interna).
