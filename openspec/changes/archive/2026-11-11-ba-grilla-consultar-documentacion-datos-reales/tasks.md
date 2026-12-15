## 1. Script de base de datos (pendiente de confirmación)

- [x] 1.1 Redactar el script del procedure nuevo `PROC_GET_DOC_PROCESOS_DASHD` (ver design.md -
  Decisions) y escribirlo en
  `db-scripts/dashboardDocumentacionProcesos/pendientes/PROC_GET_DOC_PROCESOS_DASHD.sql` -- **no
  ejecutarlo contra la base real**. Verificar completitud: el script recorre `PROCESOS_SISTEMAS` con
  `LEFT JOIN RECLAMOS` (no `INNER JOIN`, para no perder procesos sin tickets recientes), replica el
  `CASE` de `MODULO` y la lógica de `GUIA_USUARIO`/`GUIA_TECNICA`/`VIDEO` de
  `PROC_GET_PROCESOS_DASHD`, agrega `ULTIMA_ACTUALIZACION` (`MAX(FECHA_PUBLICACION)` con
  `ESTADO = 'Publicado'`, sin filtro de audiencia) y devuelve el contrato `RESULTADO`/
  `MENSAJE_ERROR`.
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
  ejecutarlo. Si el agente puede ejecutarlo (`query_database` no aplica para DDL -- requiere la vía
  que el desarrollador indique), hacerlo recién tras la confirmación y mover el archivo a
  `db-scripts/dashboardDocumentacionProcesos/aplicados/<AAAAMMDD>-PROC_GET_DOC_PROCESOS_DASHD.sql`.
  Si no puede ejecutarlo, pedirle al desarrollador que lo corra manualmente y mover el archivo a
  `aplicados/` recién cuando confirme que lo aplicó.

## 2. Webservice y dependencia del formulario

- [x] 2.1 Dar de alta el webservice `PROC_GET_DOC_PROCESOS_DASHD` con
  `crear_webservice_desde_procedure` (idempotente, linkea al formulario en la misma llamada) y
  verificar la respuesta (`reutilizado: true/false`).
- [x] 2.2 Confirmar que `PROC_GET_DOC_PROCESOS_DASHD` quedó declarado en
  `dependencias/dependencias.json` del formulario tras el alta (mostrando la tabla de lo detectado y
  pidiendo confirmación si hiciera falta linkear manualmente).

## 3. Columna "Módulos" y reorden de GRID_CONSULTAR_DOC_PROC

- [x] 3.1 Agregar la columna `MODULO` ("Módulos") a `GRID_CONSULTAR_DOC_PROC` con
  `agregar_columna_grilla` (mismo `RESPONSIVE col-md-1` que `CONTROL_GRID_PRIORIDAD_4` en
  `GRID_PRIORIDAD_DOC_PROC`).
- [x] 3.2 Reordenar las columnas existentes (`CONTROL_GRID_CONSULTAR_1` a `7`) con
  `modificar_columna_grilla` para fijar el orden final: NRO, Proceso, Módulos, Tickets 30 d, Guía
  usuario, Guía técnica, Video, Última actualización (mismo orden de `GRID_PRIORIDAD_DOC_PROC` salvo
  la última columna).
- [x] 3.3 Correr `compilar_y_previsualizar` y verificar con lectura fresca de `form.json` que las 8
  columnas de `GRID_CONSULTAR_DOC_PROC` tienen el `CAMPO`/`TITULO`/`POSICION` esperados, y de
  `form.html` que la cabecera de la grilla muestra las 8 columnas en ese orden.

## 4. Conectar la grilla a datos reales

- [x] 4.1 En `eventos/170771186-FORM_onLoad.js`, reemplazar el array `mockGridConsultarDocProc` de
  `cargarGrillaConsultarDocSiHaceFalta` por `WebserviceJKMT.Ejecutar('PROC_GET_DOC_PROCESOS_DASHD',
  { P_DUMMY: 1 }, ...)`, siguiendo el mismo patrón de spinner/error que
  `PROC_GET_PROCESOS_DASHD` en el mismo archivo (`mostrarSpinnerCarga`/`ocultarSpinnerCarga` sobre
  `#GRID_CONSULTAR_DOC_PROC`, `BSAlert` en el callback de error). Verificar editando directamente el
  `.js` (evento ya existente).
- [x] 4.2 En `eventos/170771186-170772658-GRID_CONSULTAR_DOC_PROC_ONPINTARCELDA.js`, agregar el
  pintado de la columna `MODULO` (texto plano, sin color especial) y actualizar el comentario de
  cabecera que dice "grilla 100% mock" para reflejar el origen de datos real.
- [x] 4.3 Correr `compilar_y_previsualizar` y verificar con lectura fresca de `form.html` que
  `GRID_CONSULTAR_DOC_PROC` sigue renderizando como tabla, sin referencias a
  `mockGridConsultarDocProc` en el `.js` compilado.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/dashboardDocumentacionProcesos.spec.js`: caso que entra
  a la vista "Consultar documentación" y verifica que la grilla muestra 8 columnas en el orden NRO,
  Proceso, Módulos, Tickets 30 d, Guía usuario, Guía técnica, Video, Última actualización, y que al
  menos una fila corresponde a un proceso sin tickets recientes (prueba de que ya no filtra por
  `RECLAMOS` de 30 días como `GRID_PRIORIDAD_DOC_PROC`).
- [x] 5.2 Caso que verifica que un proceso sin versión publicada muestra "-" en "Última
  actualización", y que uno con versión publicada muestra una fecha con formato válido.

## 6. Verificación manual

- [x] 6.1 Confirmación del desarrollador (captura o descripción) de que la grilla "Consultar
  documentación" en la instancia real muestra datos reales y coincidentes con "Prioridad por
  tickets" para el mismo proceso (mismo Módulo, mismos Tickets 30 d) -- caso no cubierto por
  Playwright por requerir comparar contra el estado real de `ARTICULOS_HELPDESK` de la instancia.
