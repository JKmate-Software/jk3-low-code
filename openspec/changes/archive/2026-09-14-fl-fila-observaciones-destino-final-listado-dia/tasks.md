## 1. Base de datos

- [x] 1.1 Escribir el script de modificación de `PROC_GET_SALIDAS_FUN_DIA` en
  `db-scripts/salidas_funeraria/pendientes/agregar-observaciones-dest-final-salidas-fun-dia.sql`:
  `CREATE OR ALTER PROCEDURE` agregando `OBSERVACIONES_DEST_FINAL` al `RETURNS` y seleccionando
  `S.OBSERVACIONES_DEST_FINAL` en ambos branches del `UNION ALL` (Cierre y Sin coordinación). No
  ejecutar contra la base sin confirmación explícita del desarrollador.

## 2. Webservice

- [x] 2.1 Una vez aplicado el script de 1.1, verificar (`query_database`/`extract_ddl`) que
  `PROC_GET_SALIDAS_FUN_DIA` devuelve la columna nueva y que el webservice `PROC_GET_SALIDAS_FUN_DIA`
  ya existente la expone sin cambios adicionales (mismo nombre de columna, sin alias).

## 3. JS del dashboard (`eventos/1125813951-FORM_SCRIPTS.js`)

- [x] 3.1 En `sfPintarFilas`, agregar una función auxiliar (mismo patrón que
  `sfArmarFilaVehiculos`) que devuelva el fragmento HTML de la fila de observaciones
  (`<div class="sf-fila-grid sf-observaciones">...</div>` con `grid-column: 1 / -1`) cuando
  `fila.OBSERVACIONES_DEST_FINAL` tiene contenido, o `""` cuando viene nulo/vacío.
- [x] 3.2 Concatenar ese fragmento después del `<div>` de cada fila principal dentro del template
  string de `sfPintarFilas`, sin alterar el orden ni las clases de los 5 `<div>` existentes
  (`.sf-hora`, `.sf-extinto`, `.sf-vehiculos`, `.sf-trayecto`, badge).
- [x] 3.3 Agregar en el `<style>` de `form.html` (o donde estén las reglas de `#salidasFunTV`) la
  clase `.sf-observaciones` con `grid-column: 1 / -1` y una tipografía de menor tamaño que
  `.sf-extinto`/`.sf-trayecto`, válida tanto en el bloque landscape por defecto como dentro de
  `@media (orientation: portrait)`.

## 4. Verificación en frío

- [x] 4.1 Ejecutar `compilar_y_previsualizar` y releer en frío `form.html` buscando el bloque de
  estilos `.sf-observaciones` y el fragmento nuevo dentro de `eventos/1125813951-FORM_SCRIPTS.js`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/salidasFuneraria.spec.js`, agregar un caso que verifique que un
  servicio con `OBSERVACIONES_DEST_FINAL` cargado muestra la fila adicional de observaciones debajo
  de su fila principal, con la clase `.sf-observaciones` visible.
- [x] 5.2 Agregar un caso que verifique que un servicio sin `OBSERVACIONES_DEST_FINAL` (nulo/vacío)
  no agrega ninguna fila `.sf-observaciones` para ese servicio.
- [x] 5.3 Agregar o extender un caso que verifique que el resaltado de "próxima a partir" (fila tipo
  Cierre a 30 minutos o menos) sigue aplicando solo a la fila principal cuando esa fila tiene además
  observaciones cargadas.

## 6. Verificación manual

- [x] 6.1 Con datos de prueba en la instancia local, confirmar visualmente (captura o descripción
  explícita) que la fila de observaciones se ve completa, sin recortes ni superposición, tanto en
  viewport horizontal como en uno angosto/vertical (~1080x1920) — requiere confirmación del
  desarrollador.
