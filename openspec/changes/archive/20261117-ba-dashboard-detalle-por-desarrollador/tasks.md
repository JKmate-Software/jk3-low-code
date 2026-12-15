## 1. Encabezado y combo de desarrollador

- [x] 1.1 Confirmar breadcrumb/título estándar del formulario `abm/dashboardDetallexDesarrollador`
      (comparar contra otro ABM ya montado) y, si falta, crearlo con `crear_control` — verificar
      con `compilar_y_previsualizar` que el título "Dashboard Detalle Por Desarrollador" aparece en
      `form.html`.
- [x] 1.2 Identificar el control/catálogo estándar de "combo de desarrollador" ya usado en otro
      formulario (1-2 búsquedas puntuales en `dependencias/dependencias.json` de formularios
      relacionados o `search_objects`); si no aparece ninguno reutilizable, armar un combo nuevo
      poblado por catálogo de desarrolladores con `crear_control`.
- [x] 1.3 Posicionar el combo "Desarrollador" pegado a la derecha, a la altura del título, vía
      `RESPONSIVE` (clases Bootstrap), sin estilos en línea ni anchos fijos.
- [x] 1.4 Crear (o editar si ya existe) el evento `FORM_ONLOAD` con `crear_evento_formulario` para
      ocultar/no renderizar el combo cuando `_usuario.ES_ADMIN != 1` — verificar en `form.html`
      (tras `compilar_y_previsualizar`) que el control no ocupa espacio para un usuario no admin.

## 2. Stat cards

- [x] 2.1 Crear las 5 stat cards con `crear_control`, reutilizando el estilo estándar de stat card
      del sistema, con los valores de ejemplo de la tarea 6670 (Tickets atendidos: 7; Tareas del
      backlog cerradas: 13; Tiempo de ciclo: 1,6 días; Reaperturas (30 días): 2%; Horas cargadas:
      40 / 40 h) — verificar en `form.json`/`form.html` (tras compilar) que las 5 cards existen con
      sus textos exactos.

## 3. Panel "Horas por semana" (col-md-7)

- [x] 3.1 Crear el panel con `crear_control` (título "Horas por semana", texto auxiliar "últimas 8
      semanas", `RESPONSIVE: col-md-7`) y el `<canvas>` del gráfico dentro.
- [x] 3.2 Crear/editar el evento de formulario (JS) que inicializa el gráfico Chart.js de barras
      apiladas, clonando el enfoque de `abm/dashboardDesarrollo`
      (`eventos/170421184-FORM_SCRIPTS.js`) con `scales.x.stacked`/`scales.y.stacked: true`, 8
      semanas de datos de ejemplo (verde = atención de tickets, azul = backlog, sumando ~39-40 h
      por semana) y el % de atención debajo de cada barra.
- [x] 3.3 Agregar la leyenda con dot verde "Atención de tickets" y dot azul "Tareas del backlog"
      debajo del gráfico — verificar visualmente en la vista previa (`abrir_vista_previa_formulario`
      o `capturar_vista_previa_formulario`) que el gráfico renderiza las 8 barras apiladas con la
      leyenda.

## 4. Panel "En que se fue el tiempo" (col-md-5)

- [x] 4.1 Crear el panel con `crear_control` (título "En que se fue el tiempo", texto auxiliar "por
      tipo de tarea, últimos 30 días" alineado a la derecha del título, `RESPONSIVE: col-md-5`).
- [x] 4.2 Armar la barra horizontal segmentada 0-100% y la lista de detalle por fila (categoría +
      horas + %) con los datos de ejemplo: Atención de ticket 26 h/17%, Desarrollo 72 h/46%,
      Corrección de errores 29 h/18%, Análisis 22 h/14%, Reuniones 8 h/5% — verificar en la vista
      previa que las proporciones de la barra segmentada coinciden visualmente con los porcentajes.

## 5. Panel "Tickets donde es responsable"

- [x] 5.1 Crear el panel con `crear_control` (título + texto auxiliar "4 abiertos hoy" de ejemplo) y
      los 4 indicadores hardcodeados ("Esperan su respuesta", "Con tarea en curso", "Esperan al
      cliente", "Tiempo promedio de primera respuesta" con comparativo) — verificar en `form.html`
      que los 4 indicadores están presentes con valores de ejemplo.

## 6. Panel "Sus tareas del backlog"

- [x] 6.1 Crear el panel con `crear_control` (título + texto auxiliar "10 tareas - límite de 4 en
      curso - las de atención no se cuentan" de ejemplo) y los valores de ejemplo para "Pendiente
      por iniciar", "Iniciado" y "Bloqueada" — verificar en `form.html` que los 3 estados están
      presentes con valores de ejemplo.

## 7. Panel "Cumplimiento"

- [x] 7.1 Crear el panel con `crear_control` (título "Cumplimiento") y un `SELECT` con las opciones
      "1 semana", "30 días", "1 año", "todo" — sin evento `onChange` que dispare recálculo alguno.
- [x] 7.2 Agregar las 3 estadísticas con valores de ejemplo: % de cumplimiento con detalle "X de Y
      tareas", cantidad de tareas pendientes con fecha de compromiso vencida, y cantidad de tickets
      responsable+esperando+más de 2 días sin respuesta — verificar en `form.html` que las 3
      estadísticas y el select están presentes.

## 8. Compilación final y verificación integral

- [x] 8.1 Correr `compilar_y_previsualizar` una vez completados todos los controles/eventos de las
      secciones 1 a 7, confirmar `exitoso: true`, y releer `form.json`/`form.html` en frío
      (buscando cada `ID` puntual) para confirmar que los 8 bloques del mockup de la tarea 6670
      están presentes con las propiedades esperadas.
- [x] 8.2 Confirmar, revisando el JS de los eventos creados/editados, que ningún panel invoca
      `WebserviceJKMT.Ejecutar()` ni `WebapiJKMT.llamada()` (requisito "sin conexión a datos reales"
      de la spec de este change).

## 9. Testing automatizado (Playwright)

- [x] 9.1 Crear `playwright/specs/dashboardDetallexDesarrollador.spec.js` cubriendo: el título
      "Dashboard Detalle Por Desarrollador" se muestra; el combo "Desarrollador" no queda oculto por
      `_usuario.ES_ADMIN` para un admin y sí queda oculto (no ocupa espacio) para un no admin; las 5
      stat cards muestran sus valores de ejemplo; los paneles "Horas por semana" y "En que se fue el
      tiempo" renderizan sus gráficos/listas; los paneles "Tickets donde es responsable" y "Sus
      tareas del backlog" muestran sus valores de ejemplo (incluido el estado "Bloqueada"); el panel
      "Cumplimiento" muestra el selector segmentado de rango y las 3 estadísticas de ejemplo.
      Nota: durante la implementación el desarrollador pidió varios ajustes de layout sobre lo
      escrito acá que no se retrocedieron a este archivo (ver resumen de la sesión): combo
      "Desarrollador" pasó de SELECT nativo a SELECT AJAX (sin datasource aún, limitación conocida
      — ver `ERROR_SELECT_AJAX_VACIO` en el spec); "Tickets donde es responsable" y "Sus tareas del
      backlog" pasaron a col-md-6 con estilo stat-card e igual altura entre sí; "Cumplimiento" pasó
      a col-md-12 al final, con un selector segmentado "Esta semana/Este mes/Todos" (mismo patrón
      que `abm/dashboardDocumentacionProcesos`) en vez del SELECT con 4 opciones originalmente
      descrito; "Horas por semana" muestra leyenda como badges toggle en el header (no estática) y
      el eje X usa rangos de fecha reales en vez de "S-1"/"S-2"; breadcrumb sin el paso intermedio
      "Dashboard de Desarrollo".
- [x] 9.2 Correr la spec contra la instancia local configurada en `playwright/local/` y confirmar
      que pasa en verde. 12/12 tests verdes (incluye `CREAR.json` — no versionado — con un usuario
      admin alternativo `adminDashboardDetalleDesarrollador` para este formulario puntual, ya que
      `credenciales.admin` no tiene permiso de acceso a él).

## 10. Verificación manual

- [x] 10.1 Validar con el desarrollador, con captura de pantalla del formulario compilado, que el
      layout visual (proporciones col-md-7/col-md-5, colores de la barra apilada y de la barra
      segmentada, posición del combo admin) coincide con las imágenes de referencia adjuntas a la
      tarea 6670 (pedirlas a soporte@jkmatesoftware.com.ar si no están disponibles) — este punto no
      es automatizable por Playwright y requiere confirmación explícita antes de dar la tarea por
      cerrada. Confirmado por el desarrollador en esta sesión (verificación manual directa, incluidas
      las correcciones de layout aplicadas sobre el mockup original).
