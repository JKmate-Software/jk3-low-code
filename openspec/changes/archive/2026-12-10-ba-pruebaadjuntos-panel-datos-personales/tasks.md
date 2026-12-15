## 1. Panel "Datos personales" y sus 4 controles

- [x] 1.1 Crear el panel "Datos personales" en `abm/pruebaAdjuntos` con `crear_control`
  (propiedad `RESPONSIVE = col-12`) y verificar, tras compilar, que aparece en `form.json` con ese
  `RESPONSIVE`.
- [x] 1.2 Crear los controles Nombre y Alias (tipo `INPUT` texto) dentro del panel con
  `crear_control`, precargados con un valor ficticio (`propiedades.VALOR`) y marcados de solo
  lectura, y verificar en `form.json` que ambos quedan con el `ID` esperado, el valor precargado y
  la propiedad de solo lectura activa.
  > Nota de implementación: `POR_DEFECTO`/`VALOR` no persisten en `form.html` para este tipo de
  > control en este formulario (probado y compilado). Precarga resuelta con `.val()` en
  > `eventos/170421180-FORM_onLoad.js`, igual que el bloqueo de edición (`.prop("disabled", true)`
  > — no existe propiedad nativa de solo lectura documentada). Decisión confirmada con el
  > desarrollador.
- [x] 1.3 Crear el control Email (tipo `INPUT` texto) con `crear_control`, mismo criterio de
  precarga y solo lectura que 1.2, y verificar en `form.json`.
- [x] 1.4 Crear el control Teléfono (tipo `INPUT` numérico) con `crear_control`, precargado y
  solo lectura, y verificar en `form.json` que su tipo de control es numérico.

## 2. Ajustes sobre el panel de foto de perfil (`#PERFIL_FOTO`)

- [x] 2.1 Cambiar el `RESPONSIVE` del panel contenedor de `#PERFIL_FOTO` a `col-12` con
  `modificar_control` y verificar en `form.json`.
- [x] 2.2 Editar `eventos/170421180-FORM_onLoad.js` para ocultar (`.hide()`) el panel contenedor de
  `#PERFIL_FOTO` cuando `_usuario.ES_ADMIN != 1`, siguiendo el patrón ya usado en
  `api/apiJKMT.js:1547`, y verificar que el archivo guarda sin romper la sintaxis existente del
  evento.

## 3. Compilación y verificación en frío

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `abm/pruebaAdjuntos` tras completar 1.x y 2.x, y
  confirmar `exitoso: true` antes de dar los cambios por aplicados.
- [x] 3.2 Releer `form.json`/`form.html` en frío (buscar los IDs puntuales de los 4 controles
  nuevos y del panel de `#PERFIL_FOTO`, no listar el árbol completo) y confirmar que el HTML
  renderizado de los 4 campos nuevos es el esperado (inputs de solo lectura, el de Teléfono
  numérico) y que ambos paneles quedan con `col-12`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Agregar/actualizar `playwright/specs/pruebaAdjuntos.spec.js` cubriendo: el panel "Datos
  personales" se ve con los 4 campos precargados y no editables; el campo Teléfono es numérico;
  ambos paneles ("Datos personales" y el de `#PERFIL_FOTO`) ocupan ancho completo; el panel de
  `#PERFIL_FOTO` se ve cuando el usuario logueado es administrador y permanece oculto cuando no lo
  es.

## 5. Verificación manual

- [x] 5.1 Confirmación del desarrollador (captura o descripción explícita) de que el layout visual
  de ambos paneles a `col-12` se ve correctamente en el formulario compilado, y de que la
  ocultación/visibilidad del panel de `#PERFIL_FOTO` según `_usuario.ES_ADMIN` se comporta como se
  espera con un usuario real de cada tipo (admin / no admin).
  > Confirmado por el desarrollador tras el ajuste de orden (panel de foto de perfil por encima
  > del panel "Datos personales", ORDEN 2 vs 3).
