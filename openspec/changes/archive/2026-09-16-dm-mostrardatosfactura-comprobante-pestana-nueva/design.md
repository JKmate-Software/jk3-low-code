## Context

Ver `proposal.md` - Why. El flujo actual vive en
`JK3-ADA/Forms/1007311530-mostrardatosfactura/eventos/1007311530-FORM_SCRIPTS.js`:

- `obtenerReporte(i)`: handler síncrono del click en el botón de la columna `LINK` de
  `GRILLA_FACTURAS`. Llama a `WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE", ...)` y, en el
  callback de éxito, a `mostrarPDF(params)`.
- `mostrarPDF(params)`: hace `WebapiJKMT.llamada(stimulsoft/getreportpdf)`; en su callback
  `completado` (asíncrono) setea `$("#framePdf").prop("src", ...)` y `$("#modalPdf").modal("show")`.

La URL final del comprobante solo se conoce dentro de ese callback `completado`, que ocurre después
de dos idas y vueltas de red (`PROC_GET_FORMATO_COMPROBANTE` y luego `getreportpdf`) posteriores al
click original.

## Goals / Non-Goals

**Goals:**
- Abrir el comprobante en una pestaña nueva del navegador en vez del modal `#modalPdf`.
- Que la pestaña se abra de forma confiable, sin que el navegador la bloquee por pop-up.

**Non-Goals:**
- No se elimina el control `modalPdf`/`framePdf` del formulario (decisión explícita, fuera de
  alcance — ver proposal.md).
- No se cambia el mecanismo de obtención del PDF (`PROC_GET_FORMATO_COMPROBANTE` +
  `stimulsoft/getreportpdf`), solo qué se hace con la URL resultante.

## Decisions

**Pestaña en blanco síncrona + redirect asíncrono, en vez de `window.open` directo en el callback**

`window.open()` solo se considera "originado en un gesto de usuario" (y evita el bloqueo de
pop-ups en la mayoría de navegadores) si se ejecuta de forma síncrona dentro del handler del evento
de click. Como la URL del PDF llega recién en el callback `completado` de `WebapiJKMT.llamada`
(asíncrono, después de una llamada de red), un `window.open(url, "_blank")` directo ahí corre riesgo
real de ser bloqueado.

Alternativa descartada: abrir directo en el callback (más simple, pero con riesgo de bloqueo real en
este caso concreto, a diferencia del precedente `ver_certificados_autogestion` donde la URL se arma
de forma síncrona sin esperar ninguna respuesta de red).

Decisión: en `obtenerReporte(i)`, antes de cualquier llamada async, abrir
`window.open('', '_blank')` y guardar la referencia devuelta (`nuevaPestana`). Pasar esa referencia
a `mostrarPDF`. Dentro del callback `completado` de `mostrarPDF`, en vez de tocar
`#framePdf`/`#modalPdf`, asignar `nuevaPestana.location = ABMForm.webservice + "/" + resultado.URL`.

Si `PROC_GET_FORMATO_COMPROBANTE` devuelve error (`RESULTADO == "0"`) o falla algún webservice, la
pestaña en blanco ya abierta debe cerrarse (`nuevaPestana.close()`) en vez de quedar huérfana en
blanco — es el mismo camino de error que hoy corta con `BSAlert()` sin llegar a `mostrarPDF`.

## Risks / Trade-offs

- [Riesgo] Algunos navegadores/configuraciones extremas igual bloquean pestañas en blanco sin URL
  inmediata → Mitigación: es la técnica estándar más confiable disponible sin depender de un backend
  que devuelva la URL de forma síncrona; no hay alternativa mejor sin cambiar el webservice.
- [Riesgo] Si `obtenerReporte` se invoca más de una vez rápido (doble click) puede abrir múltiples
  pestañas en blanco → Mitigación: mismo comportamiento que el botón ya tiene hoy (no hay
  debounce/deshabilitado del botón durante la carga); fuera de alcance de este change.
