## Context

Ver `proposal.md` - Why. Este es un follow-up del mismo día sobre la tarea JKmate #5953: el change
`openspec/changes/archive/2026-09-09-amo-habilitar-edicion-beneficiario-cheques-propios` ya
implementó y verificó (manualmente y con Playwright) el bloqueo de guardado por conciliación
bancaria aplicado también a `BENEFICIARIO`, en el formulario
`JK3-ADA/Forms/111161040-modificar_fecha_cobro_cheques/`.

Relectura en frío hecha antes de escribir esta propuesta (no asumida, confirmada contra archivo):
- `eventos/111161040-FORM_ONLOAD.js`: sin ninguna línea que deshabilite `#BENEFICIARIO`.
- `form.json` y `form.html` (compilados, este checkout): el control `BENEFICIARIO`
  (`COD_PROCESO_SISTEMA_CONTROL 11116951`) es `INPUT TEXT` (no `STATIC`/readonly).
- `eventos/111161040-11116952-CONTROL_FORM_11116952_CLICK.js`: llama a
  `WebserviceJKMT.Ejecutar('consultaConciliacion', {COD_CHEQUE_ENTRA: chequera}, ..., false)` (el
  último parámetro `false` = AJAX síncrono, confirmado en `api/cWebserviceJKMT.js`) -- es decir, la
  llamada a `consultaConciliacion` se resuelve antes de que la función siga ejecutando, no hay
  condición de carrera entre el chequeo y el guardado. Si `RESULTADO != 0` muestra
  `"Actualización no permitida, existe en conciliación bancaria"` y no llama a
  `CallWebService("UPDATE_FECHA_CHEQUES_PROPIOS", ...)`.

Es decir, a nivel de código fuente montado en este checkout, el comportamiento pedido por el usuario
ya está implementado correctamente. Hay precedente documentado en el change anterior (`tasks.md`,
tarea 4.3) de que `form.html`/`form.json` puede quedar con caché desactualizada para un control
puntual pese a recompilar, y hay una lección ya registrada de una sesión previa (no relacionada con
este formulario) de que el runtime de JK3 puede servir el JS de un evento ya empaquetado desde la
última compilación en vez del `.js` fuente recién editado. Ninguna de las dos queda descartada como
causa de este reporte.

## Goals / Non-Goals

**Goals:**
- Confirmar, contra evidencia real (no solo el archivo fuente montado), si el bloqueo por
  conciliación bancaria se dispara o no hoy para el escenario reportado.
- Corregir la causa raíz una vez confirmada -- ya sea con una recompilación/re-verificación, ya sea
  con un cambio de código puntual si aparece un defecto real no cubierto por la implementación
  anterior.

**Non-Goals:**
- No se re-implementa nada de lo que ya quedó resuelto y verificado en el change anterior (tipo de
  control de `BENEFICIARIO`, parámetro `BENEFICIARIO_ENTRA` del webservice/procedure, corrección de
  la key `COD_CHEQUE_ENTRA`) -- esta propuesta parte de que esos tres puntos ya están bien, salvo que
  la investigación demuestre lo contrario.
- No se re-analizan los otros consumidores de `UPDATE_FECHA_CHEQUES_PROPIOS`
  (`abm/chequesPropiosImpresion`, `abm/movimientosfondos`, `abm/movimientosfondosV2`) -- ya fueron
  descartados con `JKMT_DONDE_SE_USA` y verificación manual en el change anterior, y este change no
  toca la firma del procedure.

## Decisions

- **Investigar antes de tocar código**: dado que la lectura fría del código fuente ya muestra el
  comportamiento correcto, escribir un fix de código sin antes reproducir el problema arriesga
  "corregir" algo que no está roto, o pasar por alto la causa real (deploy/caché). Se prioriza
  reproducir contra la instancia real primero.
- **Recompilar como primer paso de diagnóstico, no solo como paso final**: dado el precedente de
  `form.html`/`form.json` con caché desactualizada para un control puntual en el mismo formulario
  (mismo día), correr `compilar_y_previsualizar` de nuevo y releer en frío el resultado es la forma
  más barata de descartar (o confirmar) esa hipótesis antes de investigar nada más específico.
- **Si la reproducción confirma el bug con el código actual**: revisar puntualmente si existe algún
  otro control o flujo en el mismo formulario que dispare `UPDATE_FECHA_CHEQUES_PROPIOS` sin pasar
  por `CONTROL_FORM_11116952_CLICK` (por ejemplo, un evento de blur/change sobre `BENEFICIARIO`, o
  una tecla Enter manejada aparte) -- no asumido de antemano, a verificar contra
  `eventos/eventos.json` y el `form.html` real.
- **Si la reproducción NO confirma el bug** (el bloqueo funciona bien en esta instancia): documentar
  esa conclusión en `tasks.md` con evidencia (capturas/log de la prueba) y no inventar un cambio de
  código -- la conclusión pasa a ser que el reporte corresponde a un entorno/momento distinto (a
  comunicar al desarrollador/usuario), sin tocar nada más en este change.

## Risks / Trade-offs

- [La reproducción no logra replicar el problema en esta instancia de desarrollo, pero el usuario sí
  lo ve en el entorno real que usa] → Mitigación: dejar documentado en `tasks.md` exactamente qué se
  probó y contra qué instancia, para que el desarrollador pueda comparar con el entorno del usuario
  (por ejemplo, verificar si ese entorno tiene el mismo checkout/compilación aplicada).
- [El fix termina siendo simplemente "recompilar de nuevo" sin cambio de código] → Aceptable: sigue
  siendo la resolución correcta de la tarea #5953 si esa es la causa real; no se fuerza un cambio de
  código donde no lo hay.

## Migration Plan

No aplica cambio de base de datos previsto. Si la investigación revela un defecto de código real, el
fix se aplica editando directamente el evento ya existente (`eventos/111161040-11116952-CONTROL_FORM_11116952_CLICK.js`)
seguido de `compilar_y_previsualizar`, sin cambios de esquema.
