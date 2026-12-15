## 1. Base de datos (procedure)

- [x] 1.1 Escribir el script de modificación de `PROC_GET_DASH_DES_TENDENCIA` (agrega el output
      `CANTIDAD_TAREAS_SIN_TICKET INTEGER`, calculado con
      `SELECT COUNT(*) FROM ASIGNACION_JK3 WHERE NRO_TICKET IS NULL AND ES_DESCANSO = 0 AND CAST(FECHA_HORA_CREA AS DATE) = :V_FECHA`
      dentro del mismo loop por `V_OFFSET` que ya usa el procedure) en
      `db-scripts/dashboardDesarrollo/pendientes/agregar-cantidad-tareas-sin-ticket-tendencia.sql`
      y verificar que el archivo quede creado con el `CREATE OR ALTER PROCEDURE` completo.
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de aplicar el script contra la base
      (ver `db-scripts/README.md`); una vez confirmado y aplicado, mover el archivo a
      `db-scripts/dashboardDesarrollo/aplicados/` con prefijo de fecha (`AAAAMMDD-nombre.sql`) y
      verificar que `PROC_GET_DASH_DES_TENDENCIA` devuelve la columna nueva con `query_database`
      (`SELECT * FROM PROC_GET_DASH_DES_TENDENCIA(1)`).

## 2. Control PANEL_TENDENCIA_7D (título y badge)

- [x] 2.1 Releer el estado actual del control `PANEL_TENDENCIA_7D` (`COD_PROCESO_SISTEMA_CONTROL`
      170422520) con `obtener_estado_formulario` para confirmar en qué propiedad vive el HTML del
      header con los badges "Cerrados"/"Creados" ya existentes (la propiedad `TITULO` hoy solo
      tiene el texto plano "Cerrados vs. creados - últimos 7 días", sin los badges -- confirmar si
      viven en otra propiedad del control o son generados por la plantilla de la plataforma para
      este tipo de control antes de decidir qué propiedad tocar).
- [x] 2.2 Con `modificar_control`, actualizar la propiedad correspondiente para que el título
      resultante sea "Tickets - Cerrados vs. Creados - últimos 7 días" y el header incluya un
      tercer badge "Tareas" con `onclick="toggleDataset(2, this)"`, mismo patrón visual (`<span
      class="badge active" style="cursor: pointer; ...">`) que los badges "Cerrados"/"Creados"
      existentes.

## 3. Gráfico (evento ya existente)

- [x] 3.1 En `eventos/170421184-FORM_SCRIPTS.js`, función `iniciarGraficoTendencia7d()`, agregar el
      mapeo `datosTareasSinTicket` desde `fila.CANTIDAD_TAREAS_SIN_TICKET ?? 0` y un tercer dataset
      "Tareas sin ticket" en `cerradosVsCreadosChart` (mismo estilo de barra que los datasets
      existentes -- `borderRadius: 4`, `borderSkipped: false`, `barPercentage: 0.6`,
      `categoryPercentage: 0.5` -- con un color propio que no repita `#27AE60`/`#CBD5E1`).

## 4. Compilación y verificación en frío

- [x] 4.1 Ejecutar `compilar_y_previsualizar` sobre `abm/dashboardDesarrollo` y esperar
      `exitoso: true`.
- [x] 4.2 Releer en frío `form.json`/`form.html` (buscar el ID puntual `PANEL_TENDENCIA_7D`, no
      listar el árbol completo) y confirmar que el título y el badge "Tareas" quedaron reflejados
      tal como se pidió en 2.2.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/dashboardDesarrollo.spec.js`: en el test "los 2 gráficos
      Chart.js se renderizan sin error de consola" (o uno nuevo dedicado), agregar
      aserciones de que el título del panel (`#PANEL_TENDENCIA_7D-TITLE` o el locator equivalente)
      contiene "Tickets", que existe un tercer badge "Tareas" en el header de
      `PANEL_TENDENCIA_7D`, y que al hacer click en ese badge se llama `toggleDataset(2, ...)` sin
      generar errores de
      consola (reutilizar el mecanismo de captura de `erroresConsola` ya presente en el archivo).
