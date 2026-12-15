## 1. Procedure `PROC_GET_PROCESOS_DASHD`

- [x] 1.1 Leer el cuerpo completo actual de `PROC_GET_PROCESOS_DASHD` (ver
      `dependencias/webservices/PROC_GET_PROCESOS_DASHD.md` o `extract_ddl`) y validarlo contra el
      modelo real de `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES` (ver `design.md` --
      filtros de `AUDIENCIA` por columna, filtro por `COD_PROCESO_SISTEMA`, cálculo de
      `TENDENCIA`/`PRIORIDAD`).
- [ ] 1.2 Si se encuentra algún desvío, escribir el `CREATE OR ALTER PROCEDURE PROC_GET_PROCESOS_DASHD`
      corregido como script en `db-scripts/dashboardDocumentacionProcesos/pendientes/<nombre>.sql`
      (no ejecutar el DDL directo contra la base) y esperar confirmación explícita del desarrollador
      antes de aplicarlo; una vez aplicado y confirmado, mover el archivo a
      `db-scripts/dashboardDocumentacionProcesos/aplicados/<AAAAMMDD>-<nombre>.sql`.
- [x] 1.3 Si tras la revisión el procedure ya está correcto tal cual, documentarlo en el resultado de
      la tarea y no escribir ningún script de BD. **Resultado**: revisado el cuerpo completo contra
      `design.md` -- `GUIA_USUARIO`/`GUIA_TECNICA` filtran correctamente por `AUDIENCIA IN (0,2)`/
      `(1,2)`, `VIDEO` no filtra por audiencia (coincide con lo esperado en `design.md`), todos los
      `EXISTS` filtran por `:V_COD_PROCESO`, y `TENDENCIA`/`DELTA_TICKETS_30D` quedan intactos. El
      único desvío real es la fórmula de `PRIORIDAD` (no considera `VIDEO`), cubierto por 1.4 -- no
      se escribe un script separado para 1.2.
- [x] 1.4 Corregir la fórmula de `PRIORIDAD` para que sume nivel también cuando `VIDEO <> 'Publicada'`
      (hoy solo considera `GUIA_USUARIO`/`GUIA_TECNICA`), reemplazando el bloque de incrementos por la
      versión simétrica de `design.md` (+1 por cada guía no publicada, tope `V_NIVEL = 5`). Mismo
      protocolo de `db-scripts/` que 1.2. **Resultado**: desarrollador confirmó haber aplicado el
      script -- movido a `db-scripts/dashboardDocumentacionProcesos/aplicados/20261110-004-proc-get-procesos-dashd-prioridad-video.sql`.

## 2. Evento `170771186-FORM_onLoad.js`

- [x] 2.1 Descomentar el bloque de llamada real a
      `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', { P_DUMMY: 1 }, ...)` que puebla
      `GRID_PRIORIDAD_DOC_PROC`.
- [x] 2.2 Eliminar el array `mockGridPrioridadDocProc` y la línea
      `FuncionesGrillas.llenarGrilla('GRID_PRIORIDAD_DOC_PROC', mockGridPrioridadDocProc)`, junto con
      las llamadas a `moverBusqueda()`/`bindearBusquedaGrilla(...)` duplicadas que quedaban fuera del
      callback de éxito del bloque mock.
- [x] 2.3 Confirmar que `GRID_CONSULTAR_DOC_PROC` (vista "Consultar documentación") y su mock no se
      tocan. **Resultado**: `cargarGrillaConsultarDocSiHaceFalta()` y `mockGridConsultarDocProc`
      quedaron intactos, sin ningún edit sobre ese bloque.

## 3. Columna de grilla `CONTROL_GRID_PRIORIDAD_4`

- [x] 3.1 Renombrar el título de la columna de `GRID_PRIORIDAD_DOC_PROC` con `ID`
      `CONTROL_GRID_PRIORIDAD_4` (campo `MODULO`) de "Consultas de uso" a "Módulo", vía
      `modificar_columna_grilla`.

## 3b. Hallazgos agregados durante la verificación (ver `design.md`)

- [x] 3b.1 Eliminar el bloque hardcodeado de `MODULO` (`'15 <span class="text-muted">(65%)</span>'`,
      remanente del change mock anterior) en
      `170771186-170772652-GRID_PRIORIDAD_DOC_PROC_ONPINTARCELDA.js` -- esto invalidaba lo verificado
      en 4.4 (el título ya decía "Módulo" pero la celda seguía mostrando el texto fijo viejo).
      **Resultado**: compilado y releído el `.js` fresco -- cae al `return valor;` genérico, que ya
      muestra el valor real de `MODULO` que trae el SP.
- [x] 3b.2 Ajustar `RUTA_PROCESO` en `PROC_GET_PROCESOS_DASHD` para anteponer `"Escritorio: "` cuando
      `PROCESOS_SISTEMAS.ES_PROCESO_WEB <> 1` (procesos legacy no migrados a web, donde el SP hoy
      devuelve el nombre de la clase Delphi sin aclaración). Mismo protocolo de `db-scripts/` que 1.2/1.4
      (incluido en el mismo script pendiente). **Resultado**: aplicado junto con 1.4 en el mismo
      script (ver `aplicados/20261110-004-...sql`).
- [x] 3b.3 Sacar el módulo de la celda de `NOMBRE_PROCESO` (ya no se repite al lado del nombre del
      proceso) y mover la columna `MODULO` (`CONTROL_GRID_PRIORIDAD_4`) a la posición 3, justo al lado
      de la columna "Proceso" (`TICKETS_30D` pasa a posición 4). A pedido explícito del desarrollador.

## 4. Verificación

- [x] 4.1 Correr `compilar_y_previsualizar` sobre `abm/dashboardDocumentacionProcesos` y confirmar
      `exitoso: true`.
- [x] 4.2 Releer `170771186-FORM_onLoad.js` (archivo fresco) y confirmar que no quedan rastros de
      `mockGridPrioridadDocProc`.
- [x] 4.3 Verificar en la vista previa que la grilla "Prioridad por tickets" carga filas reales (no
      las 5 filas fijas del mock) y que las columnas Guía usuario/Guía técnica/Video muestran
      Falta/Borrador/Publicada consistente con el estado real de `ARTICULOS_HELPDESK` para al menos
      un proceso de cada estado, si hay datos de prueba disponibles para contrastar. **Resultado**:
      confirmado con `query_database` sobre `PROC_GET_PROCESOS_DASHD(0)` -- devuelve filas reales
      (procesos 69/70/122, no los 5 procesos inventados del mock). No hay datos de prueba disponibles
      para contrastar los 3 estados: ningún proceso con tickets en los últimos 30 días tiene
      actualmente un artículo con versión `Publicado` (hay 122 versiones publicadas en
      `ARTICULOS_HELPDESK_VERSIONES`, pero ninguna sobre un proceso con reclamos recientes) -- todas
      las filas devueltas muestran `GUIA_USUARIO`/`GUIA_TECNICA`/`VIDEO` = `Falta`. No es un desvío
      del cambio, es el estado real de los datos hoy.
- [x] 4.4 Verificar en `form.json`/vista previa que la columna ahora dice "Módulo" y muestra el
      módulo real del proceso. **Reabierta**: el título ya decía "Módulo" pero la celda seguía
      hardcodeada (ver 3b.1) -- repetido con `query_database` sobre `PROC_GET_PROCESOS_DASHD(0)`:
      `MODULO` trae valores reales ("Central", "Parque"), consistentes con `PROCESOS_SISTEMAS`.
- [x] 4.5 Verificar que un proceso con `VIDEO = 'Falta'` (guías usuario/técnica publicadas) tiene un
      nivel de `PRIORIDAD` un escalón más alto que antes del ajuste de 1.4, usando datos de prueba
      disponibles. **Resultado**: con datos reales no se encontró un caso con `GUIA_USUARIO`/
      `GUIA_TECNICA` publicadas y `VIDEO` en falta (ningún proceso con tickets recientes tiene guías
      publicadas hoy, ver 4.3), pero sí se confirmó el efecto equivalente con las 3 guías en "Falta":
      `COD_PROCESO_SISTEMA 70` pasó de `URGENTE` (antes del fix, capturado por el desarrollador en
      producción) a `CRITICA` (después de aplicar 1.4) -- el escalón adicional por `VIDEO` se refleja
      correctamente.
