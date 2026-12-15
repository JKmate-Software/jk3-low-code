## 1. Preparación

- [x] 1.1 El desarrollador toma el formulario 1002011615 en DESARROLLO (no con `tomar_formulario_inspeccion`,
      que lo deja de solo lectura); verificar que exista `JK3-ADA/Forms/1002011615-galerias_imagenes_mov/`
      con `AGENTS.md` y `eventos/`
- [x] 1.2 Leer `AGENTS.md` del formulario y los `.js` actuales de `FORM_ONBEFOREINSERTRECORD`,
      `FORM_ONBEFOREUPDATERECORD` y `FORM_SCRIPTS`; verificar que coinciden con lo descripto en `design.md`
      (Context)

## 2. Eventos

- [x] 2.1 En `eventos/1002011615-FORM_SCRIPTS.js` agregar `validarAntesDeGuardar()` (galería distinta de `0`/vacío
      y `#ruta_imagen` no vacío, `BSAlert` y `false` si falta algo), escribiendo el archivo completo y
      releyéndolo en frío contra el original (deben seguir `setearControles`, `inicializarControlSelectGrupo`,
      `llenarControlSelect`, `verificarControlCombo` y las variables globales)
- [x] 2.2 En el mismo archivo, reescribir `subirArchivo(ruta)`: validar `contenidoarchivo`, deshabilitar
      `#btnSubir` y `#boton-barra-guardar`, validar `resultado.URL` en `completado`, agregar `error` con
      `BSAlert` y rehabilitar los botones en ambos casos; verificar releyendo el archivo completo
- [x] 2.3 En `FORM_ONBEFOREINSERTRECORD.js` y `FORM_ONBEFOREUPDATERECORD.js`: `if (!validarAntesDeGuardar())
      return false;` seguido de `verificarControlCombo(); return true;`; verificar releyendo ambos archivos

## 3. Compilación y verificación

- [x] 3.1 Llamar `compilar_y_previsualizar` y esperar `exitoso: true`
- [x] 3.2 Verificar que el código nuevo quedó como última versión: `form.html` no incluye el JS de eventos (solo
      el HTML de controles), así que se verifica en `PROCESOS_SISTEMAS_EVENTOS` que `FORM_SCRIPTS`,
      `FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD` tengan una versión `COD_MODIFICACION 2` con
      `validarAntesDeGuardar` y `boton-barra-guardar`

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): el formulario ya está en `playwright/formularios.json`
      (`galerias_imagenes_mov`), lo cubre el smoke genérico; correr `npm test -- -g "galerias_imagenes_mov"`
      y verificar que pasa
- [x] 4.2 Testing con Claude in Chrome en DESARROLLO, con galerías reales de `GALERIA_MOV`: (a) Guardar con
      galería y sin subir → "Primero subí la imagen", sin error de `SIS_INSJK3_REGISTRO`; (b) Guardar con
      galería en `0` → aviso de galería; (c) Subir sin archivo → aviso; (d) elegir imagen, Subir → botones
      deshabilitados durante la llamada, `ruta_imagen` y `miniatura` completas, Guardar → registro en
      `GALERIA_IMAGENES_MOV`; (e) modificar esa foto borrando la ruta → aviso. Borrar el registro de prueba
      al terminar (con ok del desarrollador)
- [x] 4.3 Verificación manual: forzar la falla de la subida (p. ej. red desconectada en DevTools) y confirmar
      el aviso "No se pudo subir la imagen" y botones rehabilitados; el desarrollador lo confirma con captura
