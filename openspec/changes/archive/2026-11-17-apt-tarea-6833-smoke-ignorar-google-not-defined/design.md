# Design

## Context

`playwright/helpers/smoke.js` junta en `observarErrores` los `console.error` y los `pageerror` en
`erroresConsola`, y el ritual falla si esa lista no está vacía. Los `console.error` pasan por
`esErrorDeJavaScript` (descarta `RUIDO_CARGA_DE_RECURSO` y `RUIDO_AVISO_VERSION_CKEDITOR`); los
`pageerror` se agregan siempre como `pageerror: <error.message>`.

Evidencia: la última corrida contra DESARROLLO dejó en rojo el smoke de
`1111111704-imputyfacturacion` con un único error, `pageerror: google is not defined`
(`test-results/_smoke-smoke-1111111704-im-...-DESARROLLO/error-context.md`). La excepción sale de
`api/cMapJKMT.js`, helper de mapas de la plataforma presente en varios formularios
(`1111111704-imputyfacturacion`, `1002011707-ver_comprobantes_proveedores`,
`100841006-tipos_de_comprobantes`, `111741444-generar_facturas_hijas`), que usa `google.maps.*` sin
que el script de Google Maps esté cargado en el entorno de prueba.

## Goals / Non-Goals

**Goals:**
- Un único punto de decisión de qué es ruido de plataforma, aplicado igual a `console.error` y a
  `pageerror`.
- Filtro lo más angosto posible: solo el mensaje exacto `google is not defined`.

**Non-Goals:**
- Ignorar `ReferenceError` en general o cualquier mensaje que solo mencione `google`.
- Cambiar el formato con que se reporta un `pageerror` que sí cuenta (`pageerror: <mensaje>`).

## Decisions

1. **Constante `RUIDO_GOOGLE_NO_DEFINIDO = /^google is not defined$/`**, junto a las otras dos, con
   comentario: qué la produce (`api/cMapJKMT.js` sin el script de Google Maps), en qué formularios se
   vio (`1111111704-imputyfacturacion`) y por qué no dice nada del formulario bajo prueba.
   Anclada al inicio y al final: `google.maps is undefined` o `googleX is not defined` siguen
   contando. Alternativa descartada: `/google/i`, demasiado amplia (taparía errores reales del
   código de mapas de un formulario).

2. **Se suma a `esErrorDeJavaScript` y `observarErrores` la usa también para `pageerror`**, evaluando
   `error.message` (sin el prefijo `pageerror: `, que se agrega recién al guardar). Así hay una sola
   función que decide qué es ruido y la spec describe un único criterio. Alternativa descartada: un
   filtro aparte solo para `pageerror` — duplicaría la lista y se desincronizaría. Que el ruido de
   recurso o de CKEditor se evalúe también contra `pageerror` es inocuo: esos textos no son mensajes
   de excepción.

3. **`playwright/specs/saldos_favor_clientes.spec.js` no cambia.** Su `exportar()` junta
   `pageerror` y diálogos en `erroresPagina` solo para armar el mensaje de error cuando no llega la
   descarga; no assertea sobre esa lista. Si apareciera `google is not defined` ahí, solo agregaría
   contexto al mensaje de un test que ya falló por otra causa. Usar el helper no cambiaría ningún
   resultado y quitaría información de diagnóstico.

4. **Export**: `esErrorDeJavaScript` ya se exporta; no hace falta exportar la constante nueva.

## Risks / Trade-offs

- [Un formulario que necesite Google Maps y falle por no tenerlo deja de detectarse en el smoke] →
  En el entorno de prueba ese script nunca carga, así que hoy la señal es permanente y no
  distingue nada. Otro error derivado (p. ej. un `TypeError` posterior) sigue fallando el test.
- [La excepción, al cortar la ejecución de `cMapJKMT.js`, podría dejar sin inicializar algo que el
  ritual luego ejercita] → Si eso pasa, falla por el control afectado, con su propio mensaje; no se
  enmascara.
