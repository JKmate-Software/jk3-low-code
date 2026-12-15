## 1. Script SQL para el SP (pendiente de confirmación)

- [x] 1.1 Escribir el script en `db-scripts/dashboardDesarrollo/pendientes/agregar-color-perfil-reconocimiento.sql`
  que altere `PROC_GET_DASH_DES_RECONOC` agregando `MEJOR_DEV_COLOR_PERFIL_JK` y
  `TICKET_VIEJO_DEV_COLOR_PERFIL_JK` al `RETURNS`, poblándolas desde `DESARROLLADORES.COLOR_PERFIL_JK`
  en los mismos `SELECT INTO` que ya traen `ALIAS` para "mejor dev" y "dev del ticket más viejo". No
  ejecutar contra la base -- queda a la espera de confirmación explícita del desarrollador (ver
  `db-scripts/README.md`).
- [x] 1.2 Una vez que el desarrollador confirme que aplicó el script, mover el archivo a
  `db-scripts/dashboardDesarrollo/aplicados/<AAAAMMDD>-agregar-color-perfil-reconocimiento.sql` con el
  prefijo de fecha del día de aplicación.

## 2. Verificar que el webservice levante las columnas nuevas

- [x] 2.1 Con `consultar_webservice_por_nombre` (o `consultar_parametros_webservice`), confirmar que
  `PROC_GET_DASH_DES_RECONOC` expone `MEJOR_DEV_COLOR_PERFIL_JK` y `TICKET_VIEJO_DEV_COLOR_PERFIL_JK`
  como columnas de salida después de aplicado el SP. Si no aparecen automáticamente (dataset
  procedure `SELECT * FROM proc`), regenerar el webservice con `modificar_webservice`/
  `crear_webservice_desde_procedure` según corresponda.

## 3. Ajustar el JS del evento (edición directa, evento ya existente)

- [x] 3.1 En `eventos/170421184-FORM_SCRIPTS.js`, ajustar `obtenerIniciales()` para que, cuando el
  alias sea una sola palabra, devuelva los primeros 2 caracteres en mayúsculas (mismo criterio que
  `getIniciales` de `170421183-FORM_SCRIPTS.js`), y verificar con un alias de prueba de una sola
  palabra (ej. "BAUTISTAR" → "BA").
- [x] 3.2 En `pintarReconocimientoSemana()`, setear el `background-color` de
  `#reconocimiento-mejor-dev-iniciales` con `MEJOR_DEV_COLOR_PERFIL_JK` (fallback `#3B82F6` si viene
  nulo/vacío) y el de `#reconocimiento-ticket-viejo-iniciales` con `TICKET_VIEJO_DEV_COLOR_PERFIL_JK`
  (mismo fallback), reemplazando el `#F1F5F9` hardcodeado en `form.html`. Verificar que el caso "sin
  datos en el período" (iniciales "-"/"?") siga renderizando sin romperse.

## 4. Compilar y verificar en frío

- [x] 4.1 Correr `compilar_y_previsualizar` sobre `170421184-dashboardDesarrollo` y esperar
  `exitoso: true`.
- [x] 4.2 Releer `form.html` (o `eventos/170421184-FORM_SCRIPTS.js` ya persistido) con una lectura
  fresca, buscando puntualmente `obtenerIniciales` y `pintarReconocimientoSemana`, para confirmar que
  el cambio quedó reflejado (no confiar en el estado previo a la compilación).

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/dashboardDesarrollo.spec.js` (crear si no existe), agregar/actualizar un
  caso que loguee contra la instancia local, abra `abm/dashboardDesarrollo` y verifique que el avatar
  de "Mejor Desarrollador" y el de "Destrabó el más viejo" muestran 2 caracteres en el círculo de
  iniciales (no 1) cuando hay datos de reconocimiento en la semana actual.
- [x] 5.2 Agregar un caso que verifique que el `background-color` de ambos círculos de avatar no es el
  gris fijo `#F1F5F9` cuando el desarrollador reconocido tiene `COLOR_PERFIL_JK` configurado
  (comparar contra el color esperado, obtenido vía `query_database` sobre `DESARROLLADORES`).

## 6. Verificación manual

- [x] 6.1 Con un desarrollador reconocido en la semana actual, comparar visualmente (captura) el color
  del avatar en `abm/dashboardDesarrollo` contra el de la misma persona en una card de
  `abm/misTareas`, para confirmar que coinciden. El desarrollador confirma explícitamente lo visto
  (con captura si es posible).
