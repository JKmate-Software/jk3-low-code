## 1. Preparación

- [ ] 1.1 Montar el formulario 1002011615 con `tomar_formulario_inspeccion` y verificar que exista
      `JK3-ADA/Forms/1002011615-galerias_imagenes_mov/` con `AGENTS.md` y `eventos/`
- [ ] 1.2 Leer `AGENTS.md` del formulario y los `.js` actuales de `FORM_ONBEFOREINSERTRECORD`,
      `FORM_ONBEFOREUPDATERECORD` y `FORM_SCRIPTS`; verificar que coinciden con lo descripto en `design.md`
      (Context)

## 2. Eventos

- [ ] 2.1 En `eventos/1002011615-FORM_SCRIPTS.js` agregar `validarAntesDeGuardar()` (galería distinta de `0`/vacío
      y `#ruta_imagen` no vacío, `BSAlert` y `false` si falta algo), escribiendo el archivo completo y
      releyéndolo en frío contra el original (deben seguir `setearControles`, `inicializarControlSelectGrupo`,
      `llenarControlSelect`, `verificarControlCombo` y las variables globales)
- [ ] 2.2 En el mismo archivo, reescribir `subirArchivo(ruta)`: validar `contenidoarchivo`, deshabilitar
      `#btnSubir` y `#boton-barra-guardar`, validar `resultado.URL` en `completado`, agregar `error` con
      `BSAlert` y rehabilitar los botones en ambos casos; verificar releyendo el archivo completo
- [ ] 2.3 En `FORM_ONBEFOREINSERTRECORD.js` y `FORM_ONBEFOREUPDATERECORD.js`: `if (!validarAntesDeGuardar())
      return false;` seguido de `verificarControlCombo(); return true;`; verificar releyendo ambos archivos

## 3. Compilación y verificación

- [ ] 3.1 Llamar `compilar_y_previsualizar` y esperar `exitoso: true`
- [ ] 3.2 Releer en frío `form.html` y buscar `validarAntesDeGuardar` y `boton-barra-guardar` para confirmar que
      el código nuevo quedó en el formulario compilado (y no una de las versiones duplicadas anteriores)

## 4. Testing

- [ ] 4.1 Testing automatizado (Playwright): el formulario ya está en `playwright/formularios.json`
      (`galerias_imagenes_mov`), lo cubre el smoke genérico; correr `npm test -- -g "galerias_imagenes_mov"`
      y verificar que pasa
- [ ] 4.2 Testing con Claude in Chrome en DESARROLLO, con galerías reales de `GALERIA_MOV`: (a) Guardar con
      galería y sin subir → "Primero subí la imagen", sin error de `SIS_INSJK3_REGISTRO`; (b) Guardar con
      galería en `0` → aviso de galería; (c) Subir sin archivo → aviso; (d) elegir imagen, Subir → botones
      deshabilitados durante la llamada, `ruta_imagen` y `miniatura` completas, Guardar → registro en
      `GALERIA_IMAGENES_MOV`; (e) modificar esa foto borrando la ruta → aviso. Borrar el registro de prueba
      al terminar (con ok del desarrollador)
- [ ] 4.3 Verificación manual: forzar la falla de la subida (p. ej. red desconectada en DevTools) y confirmar
      el aviso "No se pudo subir la imagen" y botones rehabilitados; el desarrollador lo confirma con captura
