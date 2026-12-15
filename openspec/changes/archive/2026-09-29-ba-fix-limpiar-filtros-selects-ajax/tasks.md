## 1. Corrección del evento BTN_LIMPIAR_CLICK

- [x] 1.1 En `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-17042224-BTN_LIMPIAR_CLICK.js`,
      reemplazar `JKSelectInstances['select-X'].selectItem("")` por
      `JKSelectInstances['select-X'].clean()` para los cinco selects AJAX (`select-prioridad`,
      `select-responsable`, `select-cliente`, `select-tipo`, `select_agendado_a`) y verificar con una
      lectura del archivo que las cinco llamadas quedaron actualizadas.
- [x] 1.2 Revisar el código de `onSelectItem` de cada uno de los cinco selects y las variables de
      supresión (`suprimirEventoResponsable`, `suprimirEventoCliente`, `suprimirEventoPrioridad`,
      `suprimirEventoTipo`, `suprimirEventoAgendadoA`): confirmar si `clean()` dispara `onSelectItem`
      igual que `selectItem("")` lo hacía; si el disparo difiere, ajustar la lógica de supresión para
      que "Limpiar filtros" no dispare búsquedas duplicadas ni relance `cargarTickets` de más.
      Verificado empíricamente (spec Playwright exploratorio temporal, borrado tras la prueba) contra
      la instancia CREAR: `clean()` dispara `onSelectItem` exactamente una vez con los mismos
      argumentos `["", "", ""]` que producía `selectItem("")` — el disparo no difiere, así que la
      lógica de supresión existente sigue siendo correcta sin ningún ajuste. Además se confirmó que
      `clean()` deja el input de búsqueda habilitado (sin `readonly`/`disabled`, fondo blanco) mientras
      que `selectItem("")` lo dejaba `readonly`+`disabled` (fondo gris) — el bug reportado.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Actualizar/agregar un caso en `playwright/specs/misTicketsInterno.spec.js` que aplique un
      filtro por cada select AJAX (o al menos uno representativo, ej. `select-responsable`), presione
      "Limpiar filtros" y verifique que el select queda vacío y que se puede escribir/buscar de
      inmediato en él (sin click adicional en la "x"), y correrlo hasta que pase en verde.
      Agregado el caso `"Limpiar filtros" deja el select AJAX "Responsable" vacío y editable de
      inmediato...` (representativo, `select-responsable`): selecciona un valor vía
      `JKSelectInstances['select-responsable'].selectItem(...)`, clickea `BTN_LIMPIAR` y verifica que
      el input `#select-responsable_JKSEARCH` queda habilitado (sin `readonly`/`disabled`) y acepta
      texto. Corrido con
      `node node_modules/@playwright/test/cli.js test --config=playwright/playwright.config.js
      specs/misTicketsInterno.spec.js` (toolchain externo) — pasó en verde recién después de compilar
      el formulario con `compilar_y_previsualizar("170421179")` (el cambio de evento en 1.1 no se
      reflejaba en el runtime hasta compilar).
- [x] 2.2 Verificar que los casos ya existentes en `playwright/specs/misTicketsInterno.spec.js` sobre
      "Limpiar filtros" (fechas, número de ticket, badges, querystring, recarga de grilla) siguen
      pasando en verde tras el cambio.
      Confirmado: las 10 pruebas del spec (incluidas las de "Limpiar filtros"/`select_agendado_a` ya
      existentes) pasaron en la misma corrida de arriba.

## 3. Verificación manual

- [x] 3.1 Pedir confirmación del desarrollador probando manualmente en la instancia real: aplicar un
      filtro por cada uno de los cinco selects AJAX, presionar "Limpiar filtros" y confirmar que cada
      select queda vacío y editable de inmediato, equivalente al click en su "x" — con captura o
      descripción explícita de lo observado.
      Confirmado por el desarrollador (2026-09-29): "confirmo funciona correctamente".
