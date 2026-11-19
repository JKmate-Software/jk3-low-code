# Tasks

## 1. Filtro de ruido en el helper smoke

- [x] 1.1 En `playwright/helpers/smoke.js`, agregar `RUIDO_GOOGLE_NO_DEFINIDO = /^google is not defined$/` junto a `RUIDO_CARGA_DE_RECURSO` y `RUIDO_AVISO_VERSION_CKEDITOR`, con comentario del mismo estilo (origen en `api/cMapJKMT.js` sin el script de Google Maps, visto en `1111111704-imputyfacturacion`, por qué no dice nada del formulario), y sumarla a `esErrorDeJavaScript`. Verificar con `node -e` que `esErrorDeJavaScript('google is not defined')` da `false` y que `'ReferenceError: miVariable is not defined'`, `'google.maps is undefined'` y `'googleX is not defined'` dan `true`.
- [x] 1.2 En `observarErrores`, agregar el `pageerror` solo si `esErrorDeJavaScript(error.message || error)` es `true`, manteniendo el formato `pageerror: <mensaje>`. Actualizar el comentario de bloque de "error de consola" para decir que el filtro de ruido aplica a ambos. Verificar leyendo el handler que todo `pageerror` que no sea ruido se sigue agregando igual que antes.
- [x] 1.3 Revisar `playwright/specs/saldos_favor_clientes.spec.js` y confirmar que queda sin cambios (su lista `erroresPagina` es solo diagnóstico, design.md decisión 3). Verificar que el diff del change no lo toca.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Correr el smoke de `1111111704-imputyfacturacion` con `npm test -- -g "1111111704-imputyfacturacion"` y verificar que pasa (antes fallaba solo por `pageerror: google is not defined`).
- [x] 2.2 Correr el smoke de los formularios que usan `api/cMapJKMT.js` (`1111111704-imputyfacturacion`, `1002011707-ver_comprobantes_proveedores`, `100841006-tipos_de_comprobantes`, `111741444-generar_facturas_hijas`) con `npm test -- -g "<f1>|<f2>|<f3>|<f4>"` y verificar que pasan. (Reemplaza la corrida de la suite completa, 2192 formularios: decisión del desarrollador, según el criterio del proyecto de no correr la suite entera en cada change.)

## Workflow follow-up

- Archivar el change con `jkmate-archive` cuando la suite haya pasado: sincroniza el requirement modificado de `testing/smoke-multientorno`.
