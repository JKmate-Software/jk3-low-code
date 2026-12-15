## 1. Ajuste de z-index

- [x] 1.1 Localizar en el formulario `abm/misTareas` el origen del bloque `<style>` inline que ya
  fija el z-index de `#modal-tareas-columna` (1055) y `#modal-detalle-tarea` (1065) en `form.html`
  (líneas ~1307-1317) — ese mismo control/propiedad es donde debe agregarse la regla análoga para
  `#modal-agregar-tarea` (`data-COD_PROCESO_SISTEMA_CONTROL="17042459"`). Modificar esa propiedad
  con `modificar_control` (nunca editando `form.html` a mano) agregando `#modal-agregar-tarea { z-index:
  1075 !important; }` (o el valor que corresponda para que quede por encima de 1065, ajustando
  también el backdrop si Bootstrap no lo resuelve solo al tener ambos modales abiertos
  simultáneamente) y verificar con `obtener_estado_formulario`/lectura puntual de `form.json` que la
  propiedad quedó persistida.
- [x] 1.2 Ejecutar `compilar_y_previsualizar` y, con una lectura fresca de `form.html`, confirmar
  que la regla `#modal-agregar-tarea { z-index: ... !important; }` aparece en el bloque `<style>`
  generado y que el valor es mayor al de `#modal-detalle-tarea` (1065).

## 2. Testing automatizado (Playwright)

- [x] 2.1 Agregar/actualizar `playwright/specs/misTareas.spec.js` con un caso que abra
  `#modal-detalle-tarea`, luego abra `#modal-agregar-tarea` desde ese contexto y verifique
  (`boundingBox`/z-index computado, o click en un control de `#modal-agregar-tarea` que solo sea
  alcanzable si está al frente) que `#modal-agregar-tarea` queda visible y por encima de
  `#modal-detalle-tarea`.
- [x] 2.2 Agregar un caso de regresión que abra solo `#modal-detalle-tarea` (sin
  `#modal-agregar-tarea`) y confirme que su comportamiento/apariencia no cambia respecto al actual.

## 3. Verificación manual

- [x] 3.1 Con el desarrollador: reproducir manualmente el escenario original (abrir
  `#modal-detalle-tarea` y desde ahí `#modal-agregar-tarea`) en la instancia real y confirmar
  visualmente (captura) que el modal de agregar tarea ya no queda tapado — necesario porque es un
  defecto puramente visual/de layout que el test automatizado puede no cubrir con certeza total en
  el primer intento.
