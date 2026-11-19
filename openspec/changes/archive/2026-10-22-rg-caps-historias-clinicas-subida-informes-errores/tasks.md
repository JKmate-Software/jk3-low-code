## 1. Preparación

- [x] 1.1 Comparar `1000010192-FORM_SCRIPTS.js`, `1000010192-11160715-ARCHIVOINFORME_CHANGE.js` y `1000010192-11160718-CONTROL_FORM_11160718_CLICK.js` de DESARROLLO contra la versión publicada en CAPS; verificar que coinciden o documentar las diferencias antes de editar.
  - Resultado (2026-10-21, contra `firebird-testing-caps`): los dos eventos de control son idénticos; en `FORM_SCRIPTS` el tramo `guardararchivo`/`enviararchivoa` es idéntico, pero el total difiere en 35 caracteres en otra parte (CAPS 43049, versión del 2026-10-05; DESARROLLO 43084, modificada el 2026-10-21 10:58). Revisar esa diferencia antes de publicar el `FORM_SCRIPTS` completo en CAPS.
- [x] 1.2 Guardar copia del contenido actual de los tres eventos (en el scratchpad) para la relectura en frío; verificar que la copia de `FORM_SCRIPTS` tiene la misma cantidad de líneas que el original.

## 2. Manejo de errores en la subida (FORM_SCRIPTS)

- [x] 2.1 Declarar `var extensionarchivo = "";` junto a `contenidoarchivo` al inicio de `1000010192-FORM_SCRIPTS.js`; verificar que no queda otra declaración duplicada.
- [x] 2.2 En `enviararchivoa()`: agregar callback `error` a `WebapiJKMT.llamada` que oculte `#spinnerArchivos` y muestre `BSAlert` de falla de subida; en `completado`, si `resultado` no trae `URL`, ocultar `#spinnerArchivos`, mostrar `BSAlert` con `resultado.error` (o mensaje genérico) y salir sin llamar a `guardararchivo()`. Verificar por relectura que el camino exitoso sigue asignando `ruta`/`rutareal` y llamando a `guardararchivo()`.
- [x] 2.3 En `guardararchivo()`: ocultar `#spinnerArchivos` también en la rama `SALIDA === 1`. Verificar por relectura que las tres salidas (SALIDA 1, éxito, error) ocultan el spinner.

## 3. Espera de la lectura del archivo

- [x] 3.1 En `1000010192-11160715-ARCHIVOINFORME_CHANGE.js`: resetear `contenidoarchivo = ""` antes de `readAsDataURL` y también cuando se rechaza por tamaño; verificar que `onload` sigue asignando el data URL.
- [x] 3.2 En `1000010192-11160718-CONTROL_FORM_11160718_CLICK.js`: después de `validarInforme()`, si `contenidoarchivo === ""` mostrar `BSAlert` pidiendo esperar a que termine de cargarse el archivo, ocultar `#spinnerArchivos` y no llamar a `enviararchivoa()`. Verificar por relectura.

## 4. Compilación y verificación

- [x] 4.1 Releer en frío `1000010192-FORM_SCRIPTS.js` completo contra la copia de 1.2: confirmar que solo cambiaron `extensionarchivo`, `enviararchivoa()` y `guardararchivo()` y que no se perdió ninguna otra función.
- [x] 4.2 Ejecutar `compilar_y_previsualizar` sobre `1000010192-historias_clinicas`, esperar `exitoso: true` y buscar en `form.html` (lectura fresca) `enviararchivoa` y `CONTROL_FORM_11160718` para confirmar que el código nuevo quedó compilado.
  - Nota: `form.html` no embebe el JS de eventos; se verificó en BD (`PROCESOS_SISTEMAS_EVENTOS` 1030 versión 2026-10-21 12:41 contiene los cambios; `PROCESOS_SIS_CONTROL_EVENTOS` 11160715/11160718 con versión nueva).

## 5. Testing

> Nota (2026-10-22): 5.1–5.3 se dan por cumplidas por validación manual en producción (CAPS) hecha por Sebastián y Roberto; todo quedó en orden. El agente no corrió el smoke de Playwright ni las pruebas con Claude in Chrome.

- [x] 5.1 Testing automatizado (Playwright): `historias_clinicas` ya está en `playwright/formularios.json`; correr el smoke genérico con `npm test -- -g "historias_clinicas"` y verificar que pasa. No requiere spec nuevo.
- [x] 5.2 Testing con Claude in Chrome (contra DESARROLLO, con un paciente real de la base): (a) subir un PDF chico y confirmar alta en `ARCHIVOS_INFORMES_H_C`; (b) subir un archivo de extensión no soportada (p. ej. `.txt` renombrado o `.exe`) y confirmar `BSAlert` con el mensaje del server y spinner oculto; (c) presionar "Agregar Informe Médico" inmediatamente después de elegir un archivo grande y confirmar el aviso de espera.
- [x] 5.3 Verificación manual en CAPS (requiere confirmación del desarrollador con captura): reproducir con el PDF `SIRO-Developers-Archivo-de-rendicion-UNIFICADO-Version-5.7-08.26.pdf` y confirmar que el modal ya no queda colgado y se muestra el motivo del rechazo.
