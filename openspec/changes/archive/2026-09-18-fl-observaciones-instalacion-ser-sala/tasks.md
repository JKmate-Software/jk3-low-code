## 1. Base de datos

- [x] 1.1 Escribir el script en `db-scripts/ser_sala/pendientes/agregar-observa-inst-serv-get-detalle-serv-sepelio.sql`
  que altera `PROC_GET_DETALLE_SERV_SEPELIO` para agregar `OBSERVA_INST_SERV BLOB SUB_TYPE TEXT` al
  final del `SELECT` y del `RETURNS`, sin modificar ningún campo existente (ver design.md -
  Decisions). No ejecutar contra la base sin confirmación explícita del desarrollador.
- [x] 1.2 Una vez confirmada la ejecución por el desarrollador (o ejecutada por el agente si tiene
  acceso vía `query_database` y ya fue confirmada), mover el script a
  `db-scripts/ser_sala/aplicados/` con prefijo de fecha `AAAAMMDD-`.

## 2. Formulario Ser Sala (100385005-ser_sala)

- [x] 2.1 Crear el control de texto para `OBSERVA_INST_SERV` en la solapa Instalación con
  `crear_control`, ubicado antes de `CONTROL_FORM_11185538` dentro de `CONTROL_FORM_11185492` (ver
  mockup en proposal.md), con `DATASET`/nombre de campo `OBSERVA_INST_SERV` para que el binding por
  convención de nombre lo incluya en el guardado (`Insertar_Datos_Ser_Sala`) y en la carga
  (`Get_Detalle_Ser_Sep`) sin necesitar un evento nuevo.
- [x] 2.2 Si el binding automático no alcanza (el valor no viaja solo en el payload de guardado o no
  se pinta solo al cargar), agregar el mapeo puntual con `crear_evento_control`/edición del `.js` de
  evento correspondiente -- solo si 2.1 no cubre el caso.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`.
- [x] 3.2 Releer `form.json`/`form.html` en frío (no reutilizar estado previo) y confirmar que el
  nuevo control aparece con el `ID` y las propiedades esperadas, ubicado antes de
  `CONTROL_FORM_11185538`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar/crear el spec `playwright/specs/ser_sala.spec.js` (o el spec existente que
  cubra este formulario) con un caso que: carga un valor en el nuevo control de observaciones de
  instalación, guarda el servicio, recarga/reabre el mismo servicio y verifica que el valor
  persistido se muestra en el control.
- [x] 4.2 Agregar un caso que abra un servicio existente sin `OBSERVA_INST_SERV` cargado y verifique
  que el control se muestra vacío (sin error).

## 5. Verificación manual

- [x] 5.1 Con el desarrollador: confirmar visualmente (captura o descripción explícita) que el
  control queda ubicado antes del panel "Funciones de Operadores Instalación" como indica el mockup
  de la tarea 6054, y que el layout responsive no se rompe en la solapa Instalación.
