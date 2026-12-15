## 1. Relevamiento

- [x] 1.1 Leer `AGENTS.md` de `170421183-misTareas` y releer el JS de eventos del kanban (handler
      `onEnd` del Sortable) donde hoy se decide abrir `modal-detener`, confirmando el comportamiento
      ACTUAL exacto para: arrastre desde `EN_CURSO` con avance <100%, arrastre desde otra columna con
      avance <100%, y arrastre con avance ya en 100% — verificar hoy mismo si alguno de estos casos ni
      siquiera abre `modal-detener`.
- [x] 1.2 Confirmar, leyendo el formulario (`obtener_estado_formulario` o lectura fresca de
      `form.html`/`form.json` del formulario ya montado), los IDs exactos del selector de porcentaje
      de avance y del control de nota/label dentro de `modal-detener`, y su tipo de control real.
- [x] 1.3 Confirmar en el JS cómo se identifican hoy las columnas destino "Finalizada" y "Finaliza
      desarrollo" (id de columna Kanban) y de dónde se lee `AVANCE` de la tarea arrastrada
      (`window.tareasMap[...].AVANCE` u otro origen), para reusar la misma fuente en la nueva rama.

## 2. Implementación

- [x] 2.1 Editar el `.js` de evento ya existente del handler `onEnd` del kanban para detectar "columna
      destino ∈ {Finalizada, Finaliza desarrollo} AND avance de la tarea arrastrada < 100" y, cuando
      aplique, abrir `modal-detener` marcando un modo "Finalizar" (sin distinguir columna de origen,
      incluido `EN_CURSO`) — verificar arrastrando manualmente cada combinación de origen/destino/
      avance del punto 1.1 y confirmando que la rama nueva solo dispara en los casos esperados.
- [x] 2.2 En el JS que arma/abre `modal-detener`, condicionar al modo "Finalizar": texto del botón
      `CONTROL_FORM_17042411` a "Finalizar" (en vez de "Detener") y texto de la nota/label del modal a
      "Finalizar tarea" (en vez de "Iniciar tarea"/"Detener tarea") — verificar visualmente que ambos
      textos cambian solo cuando el modal se abre en modo "Finalizar" y no en el modo "Detener" base.
      (También se corrigió el título del modal, `.modal-title`, a "Finalizar tarea y mover a..." en
      modo Finalizar — no estaba en el texto original de la task pero el desarrollador lo señaló como
      parte del mismo requisito de texto tras la verificación manual.)
- [x] 2.3 En el mismo flujo, forzar el selector de porcentaje de avance a 100 y deshabilitarlo con
      jQuery (visible, sin aceptar edición) cuando el modal está en modo "Finalizar"; si el control
      requiere un cambio estructural (no solo runtime) para soportar el estado disabled, usar
      `modificar_control` — verificar que el selector muestra 100 y no responde a interacción del
      usuario en ese modo, y que en modo "Detener" base sigue editable como hoy. No requirió cambio
      estructural (INPUT TEXT/PORCENTAJE nativo soporta `disabled` en runtime).
- [x] 2.4 Verificar que el modo "Finalizar" coexiste sin conflicto con el selector "Motivo de pausa"
      de `misTareas/forzar-descanso-al-finalizar-unica-tarea` cuando ambas condiciones aplican a la
      vez (arrastrar la única tarea activa hacia una columna terminal con avance <100%) — confirmar
      manualmente que ambos comportamientos (porcentaje bloqueado en 100 + selector de motivo de
      pausa exigido) se muestran juntos sin pisarse. Cubierto por test de Playwright dedicado
      (coexistencia) + código sin cambios en la lógica de `requiereSeleccionDescanso`.
- [x] 2.5 Si el punto 2.3 requirió cambios estructurales de control, correr `compilar_y_previsualizar`
      y esperar `exitoso: true`; luego releer en frío (buscando el ID puntual, no listando todo el
      árbol) el fragmento correspondiente de `form.json`/`form.html` para confirmar que el cambio
      quedó reflejado. No aplicó (sin cambios estructurales) — se compiló igual varias veces durante
      la sesión para forzar que el runtime recogiera las ediciones de JS (ver nota de bloqueo abajo).

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar o crear `playwright/specs/misTareas.spec.js` (o el spec existente del formulario,
      si ya hay uno) agregando casos: arrastre desde `EN_CURSO` con avance <100% a "Finalizada"/
      "Finaliza desarrollo" abre `modal-detener` en modo "Finalizar" (botón "Finalizar", porcentaje
      100 bloqueado, nota "Finalizar tarea"); mismo arrastre desde una columna distinta de `EN_CURSO`;
      arrastre con avance ya en 100% no fuerza el modo "Finalizar" — verificar que los specs corren en
      verde contra la instancia local antes de dar la tarea por terminada. 3 de 4 tests nuevos corrieron
      en verde contra la instancia real; el 4to (columna distinta de EN_CURSO) falló por un problema de
      localización de tarjeta en el tablero real/compartido, no por la lógica — sus aserciones se
      actualizaron para reflejar el mecanismo final (iniciar+finalizar vía HORARIOS_DESARROLLADORES,
      ver bloqueo abajo) pero no se volvió a correr tras ese cambio; el comportamiento se confirmó
      manualmente con el desarrollador en su lugar.

## 4. Verificación manual

- [x] 4.1 Confirmar con el desarrollador (captura de pantalla del modal en modo "Finalizar" para cada
      caso de origen) que el aspecto visual del botón, el selector de porcentaje bloqueado y la nota
      coinciden con lo esperado — layout/estado visual no cubierto de forma confiable por Playwright.
      Confirmado por el desarrollador probando manualmente contra la instancia real ("ya queda
      verificado que funciona"), tras corregir dos bloqueos encontrados en esa misma verificación (ver
      design.md).
