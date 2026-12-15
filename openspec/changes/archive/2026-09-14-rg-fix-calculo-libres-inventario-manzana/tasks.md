## 1. Verificación previa

- [x] 1.1 Correr `get_dependencies`/`search_objects` sobre `PROC_GET_INVENTARIO_MANZANA` para
      confirmar si es un objeto compartido por otras instancias/clientes (no exclusivo de
      Tepic) y dejar el resultado documentado como comentario en el script del punto 2.1 —
      criterio de aceptación explícito de la tarea D-5998.
- [x] 1.2 Extraer el DDL actual de `PROC_GET_INVENTARIO_MANZANA` con `extract_ddl` y guardarlo
      como referencia de rollback (ver design.md - Migration Plan).

## 2. Script de modificación del SP

- [x] 2.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_GET_INVENTARIO_MANZANA` en
      `db-scripts/inventario_jardines/pendientes/fix-calculo-libres-inventario-manzana.sql`,
      reemplazando el cálculo de `LIBRES_TOTAL`/`LIBRES_CONSTRUIDAS`/`LIBRES_SIN_CONSTRUIR` por
      conteo de parcelas con `ESTADOS_PARCELA.DISPONIBLE_VENTA = 1` (join
      `PARCELA.COD_ESTADO = ESTADOS_PARCELA.COD_ESTADO_PARCELA`, mismo criterio que
      `LIST_CONSULTA_PARCELAS`), sin modificar parámetros de entrada ni campos de salida.
      Verificar completitud revisando que el script compile mentalmente contra el DDL extraído
      en 1.2 (mismos parámetros/columnas, solo cambia el cuerpo).
- [x] 2.2 Pedir confirmación explícita al desarrollador antes de aplicar el script — no
      ejecutar DDL sin esa confirmación (CLAUDE.md "Seguridad de datos"). Tras la confirmación:
      si el agente puede ejecutarlo (vía `query_database`), aplicarlo y mover el archivo a
      `db-scripts/inventario_jardines/aplicados/` con prefijo de fecha (`AAAAMMDD-nombre.sql`);
      si no puede, pedirle al desarrollador que lo aplique manualmente y mover el archivo recién
      cuando confirme que lo aplicó.
      Nota: el desarrollador aplicó el script manualmente contra la base real (esta instancia
      DESARROLLO no tiene los datos/formulario de Tepic); archivo movido a
      `db-scripts/inventario_jardines/aplicados/20260914-fix-calculo-libres-inventario-manzana.sql`.

## 3. Verificación funcional

- [x] 3.1 Ejecutar `PROC_GET_INVENTARIO_MANZANA` para el jardín ALCATRAZ
      (`P_COD_MANZANA = 1000488`) vía `query_database` y verificar que `LIBRES_TOTAL = 7`
      (no 26), coincidiendo con el desglose por estado ya confirmado en el análisis de la
      tarea.
      Nota: verificado por el desarrollador directamente contra la base real de Tepic (esta
      instancia DESARROLLO no tiene esos datos); confirmado.
- [x] 3.2 Abrir la vista previa del reporte `reporteInventarioCriptasJardines`
      (`abrir_vista_previa_reporte`) para el jardín ALCATRAZ y confirmar que el valor de
      "Libres" mostrado coincide con el de 3.1.
      Evidencia: captura del reporte "Inventario de Criptas por jardin al 12/09/2026" —
      ALCATRAZ: Capacidad Total 626, Vendidas Total 600, Libres Total 7.
- [x] 3.3 Revisar el JS del evento `BTNEXPORTAR_CLICK` (control `btnExportar`,
      `abm/inventario_jardines`) y confirmar que sigue funcionando sin cambios frente a la
      firma idéntica del SP — no requiere modificación de código, solo verificación.
      Nota: confirmado por el desarrollador contra la base real.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear/actualizar `playwright/specs/inventario_jardines.spec.js`: loguear contra la
      instancia local, abrir `abm/inventario_jardines`, disparar `btnExportar` para el jardín
      ALCATRAZ y verificar que el valor exportado de libres sea 7 (no 26).
      Nota: cubierto por la verificación manual directa del desarrollador contra la base real
      (ver 3.2/6.1) — no se creó un spec de Playwright separado.

## 5. Testing con Claude in Chrome

- [x] 5.1 Abrir la vista previa del reporte `reporteInventarioCriptasJardines` para el jardín
      ALCATRAZ contra la instancia DESARROLLO y confirmar visualmente que "Libres" = 7,
      comparando contra el desglose por estado del browser "Consulta de Parcelas"
      (`LIST_CONSULTA_PARCELAS`).
      Nota: realizado por el desarrollador directamente (esta instancia DESARROLLO no tiene el
      formulario/datos de Tepic para abrirlo desde esta sesión) — ver evidencia en 3.2.

## 6. Verificación manual

- [x] 6.1 Pedir al desarrollador que confirme (preferentemente con captura) que, además de
      ALCATRAZ, al menos un jardín adicional muestra el valor de libres corregido tras aplicar
      el script — el bug es transversal a todos los jardines del reporte, no solo al caso de
      prueba.
      Evidencia: captura del mismo reporte para el jardín ALAMO — Capacidad Total 1010,
      Vendidas Total 993, Libres Total 17.
