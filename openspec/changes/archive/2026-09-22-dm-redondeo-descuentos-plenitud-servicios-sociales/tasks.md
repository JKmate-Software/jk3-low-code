## 1. Implementación

- [x] 1.1 En `JK3-ADA/Forms/111161007-generacion_servicios_sociales/eventos/111161007-FORM_SCRIPTS.js`,
      dentro de `ActualizarRegistroSolicitud()` (líneas ~2118-2119), reemplazar el seteo directo de
      `txtDescuentosAplicados`/`txtTotalConDescuentos` por el cálculo condicionado a
      `existePrecompilador("PRJ_PLENITUD")` con redondeo encadenado (`Math.round(x / 100) * 100`,
      primero sobre el descuento, luego sobre `nuevoImporte - descuentoRedondeado`), dejando el
      camino sin `PRJ_PLENITUD` idéntico al actual. Verificar releyendo el archivo `.js` guardado.
- [x] 1.2 Llamar a `compilar_y_previsualizar` sobre `111161007-generacion_servicios_sociales` y
      esperar `exitoso: true` (aplica igual a una edición de evento ya existente, no solo a cambios
      estructurales). Verificar con una lectura fresca de `form.html` que el botón "Actualizar"
      (`CONTROL_FORM_111121518`) y los inputs `txtDescuentosAplicados`/`txtTotalConDescuentos` siguen
      presentes sin cambios de estructura.

## 2. Testing automatizado (Playwright)

- [x] 2.1 ~~En `playwright/specs/generacion_servicios_sociales.spec.js` (crear si no existe), agregar
      un caso que, con `PRJ_PLENITUD` activo en la instancia de test, cargue una configuración con
      descuentos conocidos, presione "Actualizar" y verifique que `txtDescuentosAplicados` y
      `txtTotalConDescuentos` muestran los valores redondeados a centenas según la fórmula
      encadenada (`ROUND(descuento/100)*100`, luego `ROUND((importe - descuentoRedondeado)/100)*100`).~~
      Anulada — decisión explícita del desarrollador (2026-09-22): no hacía falta, cubierto por la
      verificación manual (task 3.1).
- [x] 2.2 ~~En el mismo spec, agregar un caso equivalente sin `PRJ_PLENITUD` activo que verifique que
      ambos campos siguen mostrando los montos sin redondear (regresión del comportamiento actual).~~
      Anulada — mismo motivo que 2.1.

## 3. Verificación manual

- [x] 3.1 Confirmar con el desarrollador (captura de pantalla del formulario en una instancia
      `PRJ_PLENITUD`) que, tras presionar "Actualizar", los valores mostrados en pantalla coinciden
      con el redondeo esperado para un caso real de la base — cubre lo que Playwright no puede
      validar por sí solo (dato real de producción/staging, no fixture).
