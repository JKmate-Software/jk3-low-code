## 1. Procedure Firebird

- [x] 1.1 Revisar con `extract_ddl` el cuerpo de `PROC_GET_PROCESOS_DASHD` (mismo formulario) para
  copiar el JOIN exacto del criterio "guía publicada" (`AUDIENCIA IN (0,2)` + `ESTADO = 'Publicado'`
  sobre `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES`) y verificar completitud y ortografía.
- [x] 1.2 Escribir el script del procedure nuevo en
  `db-scripts/dashboardDocumentacionProcesos/pendientes/PROC_GET_STATS_PRIORIDAD_DASHD.sql`, con
  parámetro de entrada `P_DIAS_PERIODO SMALLINT` (default 30) y las 4 métricas de `design.md` -
  Decisions (tickets del período + procesos con al menos un ticket; procesos con tickets sin guía +
  %; consultas de uso evitables (`COD_TIPO_TICKET = 2`) + %; guías publicadas este mes por audiencia
  + borradores pendientes), sin el contrato `RESULTADO`/`MENSAJE_ERROR` (ver `design.md` - Decisions)
  y verificar que el archivo quede en `pendientes/` según `db-scripts/README.md`.
- [x] 1.3 Pedir confirmación explícita al desarrollador antes de ejecutar el script. Si el agente
  puede ejecutarlo (`query_database`), hacerlo tras la confirmación y mover el archivo a
  `db-scripts/dashboardDocumentacionProcesos/aplicados/` con prefijo `AAAAMMDD-`; si no, esperar a
  que el desarrollador confirme que lo aplicó manualmente antes de mover el archivo.
- [x] 1.4 Verificar el alta ejecutando manualmente, contra la base, las queries equivalentes a cada
  una de las 4 métricas para el período de 30 días y comparar los resultados con una llamada de
  prueba a `PROC_GET_STATS_PRIORIDAD_DASHD` vía `query_database` (`SELECT * FROM
  PROC_GET_STATS_PRIORIDAD_DASHD(30)`).

## 2. Webservice

- [x] 2.1 Crear el webservice con la tool MCP `crear_webservice_desde_procedure` pasando
  `nombreProcedure = PROC_GET_STATS_PRIORIDAD_DASHD` (idempotente, linkea al formulario en la misma
  llamada) y verificar en la respuesta que quedó linkeado a `abm/dashboardDocumentacionProcesos`.
- [x] 2.2 Confirmar con `consultar_webservice_por_nombre` que el parámetro de entrada quedó
  registrado como `P_DIAS_PERIODO` (o el nombre real que haya tomado la tool) y verificar contra
  `PARAMS_METODOS_WEBSERV` antes de invocarlo desde el JS, por si no coincide con el nombre del
  parámetro en la firma del SP.
- [x] 2.3 Si el webservice nuevo no queda declarado automáticamente, mostrarle al desarrollador la
  tabla de dependencia faltante y pedir confirmación explícita antes de linkearlo en
  `dependencias/dependencias.json` del formulario.

## 3. Control y evento (frontend JK3)

- [x] 3.1 Modificar el texto de `HTMLBOX_STATS_PRIORIDAD_TICKETS` con la tool MCP
  `modificar_control`, reemplazando los 4 valores y subtítulos hardcodeados por placeholders (id o
  `data-attribute` único por valor), preservando el layout/estilo actual de las stat cards.
- [x] 3.2 Editar `eventos/170771186-FORM_onLoad.js` agregando una función dedicada (ej.
  `cargarStatsPrioridadTickets`) que invoque `WebserviceJKMT.Ejecutar('PROC_GET_STATS_PRIORIDAD_DASHD',
  { P_DIAS_PERIODO: 30 }, ...)`, valide que la respuesta no venga vacía (`res[0]`) y pinte con
  jQuery los 4 valores + subtítulos sobre los placeholders de 3.1; llamar a esa función desde
  `FORM_onLoad`.
- [x] 3.3 Ejecutar `compilar_y_previsualizar` y, tras una respuesta `exitoso: true`, releer en frío
  (buscando el ID puntual, no el árbol completo) `form.json`/`form.html` para confirmar que
  `HTMLBOX_STATS_PRIORIDAD_TICKETS` quedó con los placeholders nuevos.

## 4. Verificación funcional

- [x] 4.1 Verificación manual: abrir `abm/dashboardDocumentacionProcesos` en la instancia local,
  confirmar que las 4 stat cards muestran valores reales (no 128/11/156/7 hardcodeados) y que
  coinciden con lo verificado en 1.4 — requiere confirmación explícita del desarrollador
  (preferentemente con captura).

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/dashboardDocumentacionProcesos.spec.js` agregando un
  caso que entra a la vista "Prioridad por tickets" y verifica que las 4 stat cards ya no muestran
  los valores mock `128`/`11`/`156`/`7`, sino un valor numérico presente en el DOM para cada una.
