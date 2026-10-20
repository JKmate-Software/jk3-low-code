## Context

El problema y el alcance están en proposal.md; los requirements, en
`specs/imputyfacturacion/impresion-comprobantes-generados/spec.md`. Estas son las restricciones del
código actual (`eventos/1111111704-FORM_SCRIPTS.js`) que definen el enfoque:

```
continuarMovimientoFondoGuardado(codMovimientoFondo)          :2604
  │  let COD_TALONARIO_FC / _NC / _ND   ← locales de la función (:2619-2621)
  ├─ PROC_PROCESAR_PAGOS_YF → ds[0].NRO_COMPROBANTE_FAC / _NC / _ND
  ├─ ...
  └─ ContinuarConReport(codMovimientoFondo)                   :2877
        ├─ PRJ_SANTA_ROSA → return
        ├─ PRJ_PARAGUAY   → 1 MostrarReporte (factura) → return
        ├─ PRJ_AREVALO    → 1 ReporteJKMT.stimulsoft
        └─ !PRJ_AREVALO (Honduras)                              :506
              PROC_GET_FORMATO_COMPROBANTE({COD_MOVIMIENTO_FONDO, USA_FORMATO_TICKET})
              └─ MostrarReporte(REPORTE_JK3, JSON_PARAMETROS)
                    window.open(rutapdf, "Saldos Valorizados", ...)   :391
```

- `ContinuarConReport` no ve los talonarios de la corrida: son `let` locales de
  `continuarMovimientoFondoGuardado`.
- Las llamadas a `PROC_GET_FORMATO_COMPROBANTE` (`WebserviceJKMT.Ejecutar(..., false)`) y a
  `getreportpdf` dentro de `MostrarReporte` (`asincrono: false`) son **síncronas**, así que el orden
  en que se invocan es el orden en que se abren los PDFs.
- `PROC_GET_FORMATO_COMPROBANTE` con `COD_TALONARIO` + `NRO_COMPROBANTE` resuelve el formato de
  factura/NC/ND sin cambios de BD. Su parámetro `USA_FORMATO_TICKET` solo tiene efecto en la rama
  `PRJ_PARAGUAY` del SP.

## Goals / Non-Goals

**Goals:**
- Un único punto que arma la lista ordenada de comprobantes a imprimir y la recorre.
- No alterar las ramas `PRJ_SANTA_ROSA` / `PRJ_PARAGUAY` / `PRJ_AREVALO`.

**Non-Goals:**
- Unificar o limpiar el código comentado de `ContinuarConReport` (bloques `/* ... */` de :525-840
  aprox.). Queda como está.
- Cambiar `obtenerReporte()` (`:404`), que hoy no se usa en este flujo.

## Decisions

### D1. Pasar los comprobantes creados como segundo parámetro de `ContinuarConReport`

`ContinuarConReport(cod_movimiento_fondo, comprobantes)`, donde `comprobantes` es un objeto
`{ FC, NC, ND }` y cada entrada es `{ COD_TALONARIO, NRO_COMPROBANTE }` o `null`. La llamada de
`:2877` lo arma con `COD_TALONARIO_FC/NC/ND` y `ds[0].NRO_COMPROBANTE_FAC/NC/ND`, y solo carga una
entrada cuando hay número (así se cumple la regla de "solo lo creado": `NRO_COMPROBANTE_FACTURACION`
nunca entra).

- *Alternativa descartada*: leer `Session("_ses_COD_TALONARIO_FC")` etc. dentro de
  `ContinuarConReport`. Son llamadas síncronas extra al servidor de sesión, y `_ses_COD_TALONARIO_FC`
  cae en `COD_TALONARIO_FACTURACION` cuando la factura es preexistente (`:2791`), justo el caso que
  no hay que imprimir.
- *Alternativa descartada*: subir los talonarios a variables globales. Amplía el estado compartido de
  un script que ya tiene mucho.
- El parámetro es opcional: si no viene, el comportamiento es el de hoy (solo el MF). Las ramas de
  precompilador no lo leen.

### D2. Lista ordenada y un helper de impresión por comprobante

En la rama genérica se arma una lista en el orden fijo **FC → MF → NC → ND**, con los parámetros de
`PROC_GET_FORMATO_COMPROBANTE` de cada uno:

| Orden | Comprobante | Parámetros |
|---|---|---|
| 1 | Factura | `COD_TALONARIO`, `NRO_COMPROBANTE`, `USA_FORMATO_TICKET` |
| 2 | Movimiento de fondos (si `cod_movimiento_fondo != -1`) | `COD_MOVIMIENTO_FONDO`, `USA_FORMATO_TICKET` |
| 3 | NC | `COD_TALONARIO`, `NRO_COMPROBANTE`, `USA_FORMATO_TICKET` |
| 4 | ND | `COD_TALONARIO`, `NRO_COMPROBANTE`, `USA_FORMATO_TICKET` |

Por cada elemento: `WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE", params, ok, err, false)`.
Si `RESULTADO == "0"`, se guarda el `MENSAJE_ERROR` y se sigue con el próximo (hoy hace `return`).
Si no, `MostrarReporte(REPORTE_JK3, JSON.parse(JSON_PARAMETROS))`. Se pasa `USA_FORMATO_TICKET` a
todos por consistencia, aunque en Honduras no cambia nada.

### D3. Mostrar los errores de formato juntos, no con un `BSAlert` por comprobante

`BSAlert` usa un único modal, y `continuarMovimientoFondoGuardado` muestra inmediatamente después el
alert "El proceso fue realizado con éxito", que taparía un error mostrado antes. Por eso
`ContinuarConReport` devuelve la lista de mensajes de error (`[]` si no hubo), y el llamador los
antepone al texto del alert de éxito. El callback del alert (recarga o `CerrarModalImputacion`) no
cambia.

- *Alternativa descartada*: un `BSAlert` por error, como hoy. Con más de un comprobante, los alerts se
  pisan entre sí y con el de éxito.

### D4. Nombre de ventana único en `MostrarReporte`

Se reemplaza el nombre fijo `"Saldos Valorizados"` por uno único por llamada (p.ej.
`"comprobante_" + Date.now() + "_" + contador`), manteniendo el string de features (tamaño y
posición). Para las ramas Paraguay/Arévalo, que abren un solo PDF, el efecto visible es el mismo.

- *Alternativa descartada*: `"_blank"`. Funciona igual, pero algunos navegadores ignoran las features
  y abren una pestaña. Un nombre único conserva el popup centrado de hoy.

## Risks / Trade-offs

- [Bloqueo de popups a partir del segundo `window.open`: se abren fuera de un gesto directo del
  usuario] → Verificarlo en la prueba manual. Si el navegador lo bloquea, la mitigación es operativa
  (permitir popups para el sitio), no de código. Anotar el resultado en la task de verificación.
- [Las ventanas se abren superpuestas en la misma posición] → Aceptado: el operador ve la última (ND
  o MF) arriba. Si molesta, se desplazan unos píxeles por índice, sin cambiar la spec.
- [Más tiempo de espera: hasta 4 generaciones de PDF síncronas antes del alert de éxito] → Aceptado:
  el spinner `.spinner2` ya cubre cada generación.

## Migration Plan

Sin migración de datos ni de BD. El deploy consiste en editar el evento existente y compilar. El
rollback es revertir el `.js` a la versión anterior desde git y volver a compilar.
