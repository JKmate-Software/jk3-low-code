## 1. Base de datos — extender GET_ASIGNACION_DESARROLLADORES

- [x] 1.1 Escribir el script `ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` agregando el parámetro
      `IN_COD_PROCESO_SISTEMA INTEGER` (nullable, al final de la firma) y la condición
      `(:IN_COD_PROCESO_SISTEMA IS NULL OR A.COD_PROCESO_SISTEMA = :IN_COD_PROCESO_SISTEMA)` en el
      `WHERE`, en `db-scripts/misTareas/pendientes/alter-get-asignacion-desarrolladores-proceso-sistema.sql`.
      Verificar que el script no reordena ningún parámetro existente.
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de aplicar el script. Si el agente puede
      ejecutarlo (`query_database`), aplicarlo recién tras la confirmación y mover el archivo a
      `db-scripts/misTareas/aplicados/<AAAAMMDD>-alter-get-asignacion-desarrolladores-proceso-sistema.sql`.
      Si no puede, esperar a que el desarrollador confirme que lo aplicó manualmente antes de mover el
      archivo. Verificar con `extract_ddl` (`type: procedure`) que el procedure en BD ya incluye el
      parámetro nuevo.

## 2. Webservice — exponer el parámetro nuevo

- [x] 2.1 Una vez aplicado el script de BD, modificar el webservice `GET_ASIGNACION_DESARROLLADORES`
      (`modificar_webservice`/`agregar_parametro_webservice`) para sumar `@IN_COD_PROCESO_SISTEMA` al
      final del `SSQL`, replicando el patrón de los parámetros opcionales existentes. Verificar con
      `consultar_parametros_webservice` que el parámetro nuevo aparece.

## 3. Formulario — combo de Proceso Sistema en el panel de filtros

- [x] 3.1 Crear el control combo nuevo "Proceso Sistema" dentro de `COLLAPSE_FILTROS` con
      `crear_control` (tipo 17, `RESPONSIVE: col-md-4`, mismo `DATASET` que `selProcesoSistemaTarea`:
      `SELECT COD_PROCESO_SISTEMA, PROCESO FROM PROC_GET_PROCESO_SISTEMA_TODOS`,
      `CAMPO_CLAVE_DATASET: COD_PROCESO_SISTEMA`, `CAMPO_DESC_DATASET: PROCESO`), ubicado junto al
      resto de los combos del panel (antes de "contenedor badges").
- [x] 3.2 En `170421183-FORM_SCRIPTS.js`: declarar la variable de filtro `codProcesoSistemaFiltro`,
      leerla/escribirla en `actualizarURLDesdeFiltrosTareas`/`leerFiltrosDesdeURL` (mismo patrón que
      `codEmpresaFiltro`), sumarla al contador de `actualizarContadorFiltrosTareas()`, y pasarla como
      `IN_COD_PROCESO_SISTEMA` en la llamada a `GET_ASIGNACION_DESARROLLADORES` dentro de
      `recargarTareas()`.
- [x] 3.3 Editar el evento ya existente `BTN_BUSCAR_FILTROS_CLICK` (si lee los combos del panel para
      setear las variables de filtro) para incluir el combo nuevo, siguiendo el mismo patrón que los
      combos existentes (`CONTROL_FORM_17042368`, etc.).
- [x] 3.4 Compilar con `compilar_y_previsualizar`, esperar `exitoso: true`, y releer `form.json`/
      `form.html` en frío (buscar el `ID` del control nuevo) para confirmar que el combo quedó dentro
      de `COLLAPSE_FILTROS` y no desplazó ni ocultó ningún campo existente.

## 4. Formulario — corregir BTN_LIMPIAR_FILTROS

- [x] 4.1 Editar directamente `170421183-170422532-BTN_LIMPIAR_FILTROS_CLICK.js` (evento ya existente)
      para: (a) limpiar el combo nuevo de Proceso Sistema igual que al resto de los combos, y (b)
      vaciar `$('#barraBusquedaMisTareas')` y llamar `filtrarTareasKanban('')` para restaurar el
      tablero completo, antes de `recargarTareas()`.
- [x] 4.2 Compilar con `compilar_y_previsualizar` tras el cambio (aunque sea edición de un evento ya
      existente, igual requiere recompilar) y verificar en frío que `form.html` sigue sirviendo el
      mismo control `BTN_LIMPIAR_FILTROS` sin cambios estructurales no deseados.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): actualizar `playwright/specs/misTareas.spec.js` sumando
      casos para (a) el combo "Proceso Sistema" aparece en `COLLAPSE_FILTROS` y al seleccionarlo +
      `BTN_BUSCAR_FILTROS` el tablero se filtra por ese proceso, y (b) tipear texto en
      `barraBusquedaMisTareas` y presionar `BTN_LIMPIAR_FILTROS` deja el input vacío y restaura el
      listado completo del tablero. Verificar que ambos tests pasan (`npx playwright test -g
      "proceso sistema|limpiar"` o el filtro que corresponda, ejecutando solo los tests nuevos/
      modificados).
- [x] 5.2 Verificación manual: confirmar con el desarrollador (captura o descripción explícita) que
      el combo nuevo no rompe el ancho/scroll del panel flotante en una resolución angosta
      (mobile/tablet), caso cubierto por `misTareas/filtros-panel-flotante` que no es práctico de
      automatizar con Playwright.
