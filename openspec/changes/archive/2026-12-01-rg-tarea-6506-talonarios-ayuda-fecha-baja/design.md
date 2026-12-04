## Context

Ver proposal.md - Why. Estado actual relevante:

- `CONTROL_FORM_10021` es tipo 27 (INPUT DATE2, datepicker con valor `DD/MM/YYYY`). La plantilla del tipo 27 en
  `TIPOS_CONTROLES.PLANTILLA` no incluye `:AYUDA`; las de los tipos 1 (INPUT TEXT) y 18 (INPUT DATE) sí, con
  `<div><small>:AYUDA</small></div>` debajo del input. Por eso cargar `AYUDA` no se ve.
- `FORM_SCRIPTS.js` ya hace ajustes de DOM al cargar (`maxlength`, ocultar grilla, `on('input')`) y define
  `validarPrenumeradoControlImpresion()` (tarea #6211). `FORM_ONBEFOREINSERTRECORD.js` y
  `FORM_ONBEFOREUPDATERECORD.js` hacen `return validarPrenumeradoControlImpresion();`. `FORM_ONLOAD.js` está vacío.
- El ABM graba directo sobre `TALONARIOS` (sin SP propio de guardado).

## Goals / Non-Goals

**Goals:** aviso visible y rechazo de fechas futuras, todo dentro de este formulario.

**Non-Goals:** cambiar la plantilla del tipo 27, cambiar el tipo del control, agregar CHECK o trigger en
`TALONARIOS`.

## Decisions

1. **Aviso inyectado por JS en `FORM_SCRIPTS`**, con el mismo marcado que la plantilla de INPUT TEXT
   (`<div><small>…</small></div>`) agregado al final del `.form-group` de `CONTROL_FORM_10021`. Se elige
   `FORM_SCRIPTS` y no `FORM_ONLOAD` porque es donde el formulario ya hace sus ajustes de DOM y se ejecuta una sola
   vez al cargar (sin riesgo de duplicar el aviso al cambiar de registro).
   Alternativas: cambiar a tipo 18 (otro selector de fecha y formato de valor, distinto del resto de la ficha);
   modificar la plantilla 27 (cambio de plataforma, 2064 controles); `PLACEHOLDER` (máx. 50 caracteres y desaparece
   con valor cargado); un control HTMLBOX/PARRAFO nuevo (rompe la grilla de `col-md-3` de la fila).
2. **Además se carga `AYUDA`** con `modificar_control` y el mismo texto: deja documentado el aviso en la
   definición del control y, si la plataforma algún día renderiza `:AYUDA` en el tipo 27, habrá que quitar la
   inyección JS para no duplicarlo (se deja comentado en el código).
3. **Validación en JS, función `validarFechaBaja()` en `FORM_SCRIPTS`**, llamada desde ambos `onBefore*`
   encadenada con la existente: `return validarPrenumeradoControlImpresion() && validarFechaBaja();` (muestra un
   solo mensaje por intento). Compara por día con `moment(valor, 'DD/MM/YYYY', true).isAfter(moment(), 'day')`;
   vacío o fecha no parseable no se rechaza acá (el control y la base ya validan el formato).
   Excepción a BD-01 (lógica en SPs): el ABM graba directo sobre la tabla y no hay SP donde ponerla; mismo criterio
   que la tarea #6211. Un CHECK con `CURRENT_DATE` no sirve (no es determinista y afectaría a los procesos que
   graban `FECHA_BAJA`).
4. **Fecha de referencia: la del equipo del usuario** (`moment()`). Aceptable para un aviso de carga; un desfase de
   reloj solo corre el límite por un día.

## Risks / Trade-offs

- [Un cliente con talonarios ya cargados con baja futura no podrá modificarlos sin corregir la fecha] → es el
  comportamiento buscado; el mensaje explica qué hacer.
- [Si la plataforma empieza a renderizar `:AYUDA` en el tipo 27, el aviso aparece dos veces] → comentario en el
  código junto a la inyección.
- [La validación es solo del formulario; otros procesos que escriban `FECHA_BAJA` no quedan cubiertos] → fuera de
  alcance; hoy la carga manual es por este ABM.

## Migration Plan

Sin BD. Se publica con el formulario (envío por VCS). Rollback: volver los tres `.js` a su versión anterior (el
historial queda en `PROCESOS_SISTEMAS_EVENTOS`) y vaciar `AYUDA`.
