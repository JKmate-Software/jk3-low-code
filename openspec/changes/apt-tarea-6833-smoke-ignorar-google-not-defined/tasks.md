# Tasks

## 1. Filtro de ruido en el helper smoke

- [ ] 1.1 En `playwright/helpers/smoke.js`, agregar `RUIDO_GOOGLE_NO_DEFINIDO = /^google is not defined$/` junto a `RUIDO_CARGA_DE_RECURSO` y `RUIDO_AVISO_VERSION_CKEDITOR`, con comentario del mismo estilo (origen en `api/cMapJKMT.js` sin el script de Google Maps, visto en `1111111704-imputyfacturacion`, por qué no dice nada del formulario), y sumarla a `esErrorDeJavaScript`. Verificar con `node -e` que `esErrorDeJavaScript('google is not defined')` da `false` y que `'ReferenceError: miVariable is not defined'`, `'google.maps is undefined'` y `'googleX is not defined'` dan `true`.
- [ ] 1.2 En `observarErrores`, agregar el `pageerror` solo si `esErrorDeJavaScript(error.message || error)` es `true`, manteniendo el formato `pageerror: <mensaje>`. Actualizar el comentario de bloque de "error de consola" para decir que el filtro de ruido aplica a ambos. Verificar leyendo el handler que todo `pageerror` que no sea ruido se sigue agregando igual que antes.
- [ ] 1.3 Revisar `playwright/specs/saldos_favor_clientes.spec.js` y confirmar que queda sin cambios (su lista `erroresPagina` es solo diagnóstico, design.md decisión 3). Verificar que el diff del change no lo toca.

## 2. Testing automatizado (Playwright)

- [ ] 2.1 Correr el smoke de `1111111704-imputyfacturacion` con `npm test -- -g "1111111704-imputyfacturacion"` y verificar que pasa (antes fallaba solo por `pageerror: google is not defined`).
- [ ] 2.2 Correr la suite completa con `npm test` y verificar que no aparecen fallas nuevas respecto de la corrida previa (comparar el resumen del reporter; las fallas que ya existían por otras causas se listan aparte, no se corrigen en este change).

## Workflow follow-up

- Archivar el change con `jkmate-archive` cuando la suite haya pasado: sincroniza el requirement modificado de `testing/smoke-multientorno`.
