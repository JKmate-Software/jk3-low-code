## 1. Orden agrupado por categoría (SP)

- [x] 1.1 Escribir el script con el nuevo `ORDER BY` de `PROC_GET_SALIDAS_FUN_DIA` (agrega el `CASE`
      sobre `TIPO_SALIDA` antes de `HORA_SALIDA`, ver `design.md` - Decisions) en
      `db-scripts/salidas_funeraria/pendientes/actualizar-order-by-salidas-fun-dia.sql` — no
      ejecutar contra la base sin confirmación explícita del desarrollador.
- [x] 1.2 Una vez confirmado y aplicado por el desarrollador (o ejecutado por el agente tras esa
      confirmación, según lo definido en `db-scripts/README.md`), mover el script a
      `db-scripts/salidas_funeraria/aplicados/AAAAMMDD-actualizar-order-by-salidas-fun-dia.sql`.
- [x] 1.3 Verificar contra la base (ej. `query_database` con `SELECT * FROM
      PROC_GET_SALIDAS_FUN_DIA(<fecha con ambos tipos>)`) que el resultado sale agrupado: todas las
      filas `TIPO_SALIDA = 'Traslado'` (por `HORA_SALIDA` ascendente) antes que todas las filas
      `TIPO_SALIDA = 'Instalacion'` (por `HORA_SALIDA` ascendente).

## 2. Layout responsive vertical (control HTML/CSS)

- [x] 2.1 Con `modificar_control` sobre `CONTROL_FORM_11258207` del formulario
      `1125813951-salidasFuneraria`, agregar dentro del mismo bloque `<style>#salidasFunTV</style>`
      un `@media (orientation: portrait)` que redefina `--sf-grid-cols`, paddings (`.sf-fila`,
      `.sf-encabezados`, `.sf-footer`) y tipografía (`.sf-hora`, `.sf-extinto`) según lo definido en
      `design.md` - Decisions, sin tocar las reglas fuera del media query.
- [x] 2.2 Ejecutar `compilar_y_previsualizar` para el formulario y esperar `exitoso: true`.
- [x] 2.3 Releer en frío `form.html` (buscar el `ID` `CONTROL_FORM_11258207`) y confirmar que el
      media query quedó persistido tal cual se escribió, y que el resto del bloque
      `#salidasFunTV` no cambió.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar/crear `playwright/specs/salidasFuneraria.spec.js` con un caso que, contra datos
      de prueba con salidas de ambos tipos el mismo día, verifique que las filas de `#sfFilas` quedan
      agrupadas: primero todas las de tipo Traslado (badge `.sf-badge--traslado`, ordenadas por hora)
      y luego todas las de tipo Instalación (badge `.sf-badge--instalacion`, ordenadas por hora).
- [x] 3.2 Sumar al mismo spec (o a uno separado) un caso que setee el viewport a ~1080x1920 y
      verifique, para cada fila renderizada en `#sfFilas`, que ninguno de los elementos
      `.sf-hora`/`.sf-extinto`/`.sf-vehiculos`/`.sf-trayecto`/`.sf-badge` (ni `.sf-encabezados`) se
      recorta ni se superpone con el siguiente (ej. comparando `boundingBox()` de columnas
      consecutivas).
- [x] 3.3 Correr solo `playwright/specs/salidasFuneraria.spec.js` (no la suite completa) con el
      toolchain externo de `playwright/README.md` y confirmar que pasa.

## 4. Verificación manual

- [x] 4.1 Verificar visualmente `#salidasFunTV` en el monitor vertical real (o una simulación
      equivalente si el monitor no está disponible al momento de implementar), confirmando que el
      layout horizontal/TV original no se rompió — pedir confirmación del desarrollador,
      preferentemente con captura.
