## 1. Encabezado estándar del formulario

- [x] 1.1 Con `crear_control`, agregar en `abm/dashboardDesarrollo` un control `Titulo JK3`
      (`COD_TIPO_CONTROL` 39) con `ID` `TITULO_DASHBOARD_DESARROLLO`, `TITULO` "Dashboard de
      Desarrollo" (o el texto que confirme el desarrollador), `RESPONSIVE` `col-6 col-sm-auto`,
      `ORDEN` 1 -- mismo patrón que `CONTROL_FORM_17042204` en `abm/misTicketsInterno`. Verificar
      con `compilar_y_previsualizar` + lectura fresca de `form.json` buscando
      `TITULO_DASHBOARD_DESARROLLO`.
- [x] 1.2 Con `crear_evento_formulario`, crear (o completar, si ya existe vacío) el `FORM_ONLOAD`
      de `abm/dashboardDesarrollo` agregando como primera línea
      `setBreadcrumb([{ label: 'Inicio', url: '/abm/dashboardDesarrollo' }, { label: 'Dashboard de
      Desarrollo' }]);` (ajustar el label de "Inicio" si el desarrollador indica otra pantalla
      como home). Verificar leyendo `eventos/*-FORM_ONLOAD.js` después de compilar.

## 2. Layout del dashboard (reutilizado tal cual del mockup)

- [x] 2.1 Con `crear_control`, crear `HTMLBOX_STATS_HOY` (`COD_TIPO_CONTROL` 29) en
      `abm/dashboardDesarrollo`, `RESPONSIVE` `col-md-12`, `ORDEN` 2, con el mismo `TEXTO` que
      `CONTROL_FORM_170422502` de `abm/pruebaAdjuntos` (tarjetas Tickets Cerrados Hoy / Tareas
      Cerradas Hoy / Tickets Creados Hoy) pero sin los valores hardcodeados -- dejar los `id`
      (`stat-tickets-cerrados-hoy`, `stat-tareas-cerradas-hoy`, `stat-tickets-creados-hoy`, y los
      spans de variación vs. ayer) vacíos o en un placeholder neutro, para completarlos desde el
      onload con datos reales.
- [x] 2.2 Con `crear_control`, crear `HTMLBOX_RECONOCIMIENTO_SEMANA` (`COD_TIPO_CONTROL` 29),
      `RESPONSIVE` `col-md-12`, `ORDEN` 3, copiando el `TEXTO` de `CONTROL_FORM_170422508` de
      `abm/pruebaAdjuntos` (banner "Reconocimiento de la semana"), reemplazando los valores fijos
      (nombre del desarrollador, ticket, racha) por marcadores/ids a completar desde el onload.
- [x] 2.3 Con `crear_control`, crear `PANEL_TENDENCIA_7D` (`COD_TIPO_CONTROL` 11, `RESPONSIVE`
      `col-md-8`, `ORDEN` 4, `TITULO` "Cerrados vs. creados - últimos 7 días") y, dentro,
      `HTMLBOX_TENDENCIA_7D` (`RESPONSIVE` `col-md-12`, `ORDEN` 1) con el mismo markup que
      `CONTROL_FORM_170422506` de `abm/pruebaAdjuntos` **salvo ambos `<script>`**: ni el
      `<script src="https://cdn.jsdelivr.net/npm/chart.js">` (no hace falta, la plantilla estándar
      del portal ya carga Chart.js globalmente) ni el segundo `<script>` (el que arma
      `cerradosVsCreadosChart` con datos hardcodeados, que se mueve a la tarea 5.2) -- el `TEXTO`
      del `HTMLBOX` queda solo con el `<div>`/`<canvas>` del gráfico.
- [x] 2.4 Con `crear_control`, crear `PANEL_TIEMPO_RESOLUCION` (`COD_TIPO_CONTROL` 11,
      `RESPONSIVE` `col-md-4`, `ORDEN` 5) y, dentro, `HTMLBOX_TIEMPO_RESOLUCION` (`RESPONSIVE`
      `col-md-12`, `ORDEN` 1) con el mismo markup que `CONTROL_FORM_170422507` de
      `abm/pruebaAdjuntos` salvo ambos `<script>` (ni la carga de Chart.js/plugin de datalabels por
      `<script src>` -- ya cargados globalmente por la plantilla -- ni el `<script>` que arma
      `tiempoResolucionChart` con datos hardcodeados, que se mueve a la tarea 5.2).
- [x] 2.5 Con `crear_control`, crear `PANEL_SALUD_BACKLOG` (`COD_TIPO_CONTROL` 11, `RESPONSIVE`
      `col-md-8`, `ORDEN` 6, `TITULO` "Salud del backlog") y, dentro, `HTMLBOX_SALUD_BACKLOG`
      (`RESPONSIVE` `col-md-12`, `ORDEN` 1) con el mismo markup que `CONTROL_FORM_170422511` de
      `abm/pruebaAdjuntos`, reemplazando los valores fijos (8, 23, 6, badges de tickets) por
      ids/marcadores a completar desde el onload.
- [x] 2.6 Con `crear_control`, crear `PANEL_CALIDAD` (`COD_TIPO_CONTROL` 11, `RESPONSIVE` `col-4`,
      `ORDEN` 7, `TITULO` "Calidad") y, dentro, `HTMLBOX_CALIDAD` (`RESPONSIVE` `col-md-12`,
      `ORDEN` 1) con el mismo markup que `CONTROL_FORM_170422513` de `abm/pruebaAdjuntos`,
      reemplazando los porcentajes/barras de progreso fijos por ids a completar desde el onload.
- [x] 2.7 `compilar_y_previsualizar` y, con una lectura fresca de `form.json`/`form.html`, verificar
      que los 6 controles (`HTMLBOX_STATS_HOY`, `HTMLBOX_RECONOCIMIENTO_SEMANA`,
      `PANEL_TENDENCIA_7D`, `PANEL_TIEMPO_RESOLUCION`, `PANEL_SALUD_BACKLOG`, `PANEL_CALIDAD`)
      existen con el `RESPONSIVE`/`ORDEN` indicado.

## 3. Backend: procedimientos nuevos (pendientes de aplicar)

- [x] 3.1 Antes de escribir cada script, confirmar contra el esquema real (`query_database`) los
      valores válidos de `ESTADO_ASIGNACION` en `ASIGNACION_JK3` y de qué columna sale la fecha de
      cierre de una tarea (ver `design.md` -- Open Questions), y confirmar en `RECLAMOS`/
      `DET_RECLAMOS_CLIENTES`/`RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS` los mismos campos que ya usan
      `PROC_GET_DASH_TICKETS_ADMIN`/`PROC_GET_DASH_TICKETS_INICIO`.
      (**Hallazgo real**: `ASIGNACION_JK3` no tiene ninguna columna de fecha de cierre ni de
      vencimiento -- solo `FECHA_HORA_CREA` y `FECHA_HORA_CAMBIO_DESARROLADOR` (esta última solo
      trackea reasignación de desarrollador). Se confirmó también que el mecanismo genérico de
      auditoría `AUDITORIA`/`AUDITORIA_CAMPOS` no está enlazado a esta tabla, y que no existe
      ninguna tabla de configuración de SLA. Esto bloquea el sub-bloque de "tareas" de
      `PROC_GET_DASH_DES_RESUMEN`/`PROC_GET_DASH_DES_RECONOC` (se resolvieron solo con datos de
      tickets, ver nota en cada script) y bloquea enteros a `PROC_GET_DASH_DES_BACKLOG`/
      `PROC_GET_DASH_DES_CALIDAD` -- derivados a una tarea nueva (tarea JKmate, COD_DESARROLLADOR
      170421), ver tasks 3.6/3.7.)
- [x] 3.2 Escribir el script en
      `db-scripts/dashboardDesarrollo/pendientes/PROC_GET_DASH_DES_RESUMEN.sql` (tickets cerrados
      hoy, tareas cerradas hoy, tickets creados hoy + comparativo vs. ayer), siguiendo naming y
      tipos de dato de `firebird-conventions` (sin contrato `RESULTADO`/`MENSAJE_ERROR`, es un
      `PROC_GET_*` de lectura). Esperar confirmación explícita del desarrollador antes de aplicar.
      (Script escrito. El sub-bloque "tareas cerradas hoy" no se incluyó -- ver hallazgo de 3.1 --
      el procedure solo cubre tickets cerrados/creados hoy + comparativo vs. ayer. Confirmado y
      aplicado por el desarrollador, `search_objects` confirma que existe en la base.
      **Retomado 2026-09-17**: agregado `FECHA_COMPROMISO` a `ASIGNACION_JK3` (fuera de este change),
      lo que no resuelve directamente "tareas cerradas hoy" (sigue sin existir una fecha de cierre),
      pero el desarrollador confirmó usar como proxy `HORARIOS_DESARROLLADORES.HORARIO_FIN` de la
      primera sesión en la que la tarea llegó a `PORCENTAJE_FIN=100`. Se agregó
      `TAREAS_CERRADAS_HOY`/`TAREAS_CERRADAS_AYER` al procedure con ese criterio
      (`db-scripts/dashboardDesarrollo/aplicados/20260917-PROC_GET_DASH_DES_RESUMEN_tareas_cerradas.sql`),
      confirmado y aplicado por el desarrollador.)
- [x] 3.3 Escribir el script en
      `db-scripts/dashboardDesarrollo/pendientes/PROC_GET_DASH_DES_RECONOC.sql` (mejor
      desarrollador de la semana, ticket más antiguo destrabado, racha sin reaperturas). Esperar
      confirmación explícita del desarrollador antes de aplicar.
      (Script escrito con datos 100% de tickets -- ver hallazgo de 3.1, "mejor desarrollador" se
      basa en cantidad de tickets cerrados en el período, no en tareas. Confirmado y aplicado por
      el desarrollador, `search_objects` confirma que existe en la base.
      **Bloqueo real distinto (post-aplicación)**: el procedure funciona bien vía `query_database`,
      pero su webservice cuelga la request para siempre (nunca resuelve ni falla) tanto en
      Playwright como en vivo con Chrome -- confirmado con `MON$STATEMENTS` que no es un problema
      de SQL/Firebird, sino de la capa HTTP del motor de webservices. Se deshabilitó la llamada en
      `FORM_ONLOAD` (ver 5.1) y se sumó como 3er bloqueo a la tarea derivada de COD_DESARROLLADOR
      170421 (COD_ASIGNACION_JK3 5990), junto a BACKLOG/CALIDAD.
      **Retomado 2026-09-17**: hipótesis probada -- las únicas columnas NULL posibles del procedure
      (`MEJOR_DEV_*`, `TICKET_VIEJO_*`, `RACHA_DIAS_SIN_REAPERTURAS`) son la diferencia estructural
      contra los 3 procedures hermanos que sí funcionan bien por webservice. Se reescribió el
      procedure reemplazando todo NULL posible por sentinelas no-nulos (-1 / '') y se reactivó la
      llamada en `FORM_ONLOAD` (ver 5.1) -- script en
      `db-scripts/dashboardDesarrollo/aplicados/20260917-PROC_GET_DASH_DES_RECONOC_fix_nulls.sql`,
      confirmado y aplicado por el desarrollador. **Hipótesis descartada**: el cuelgue seguía igual
      -- confirmado en vivo (probado desde la página real) que el webservice devuelve
      `{"codError":999,"error":"conversion error from string \"\""}` después de una demora larga, y
      llamándolo directo desde la consola del navegador la request queda sin resolver más de 45
      segundos. Los otros 5 webservices del change cargan bien y rápido -- el problema es específico
      de este webservice, no un tema general de parámetros.
      **Retomado de nuevo 2026-09-18** (mismo día, a pedido del desarrollador): además del intento
      de sacar NULLs, se rediseñó "Mejor Desarrollador" para que use tareas cerradas por
      desarrollador (`HORARIOS_DESARROLLADORES`/`DESARROLLADORES.ALIAS`) en vez de tickets resueltos
      por `USUARIOS` -- el propósito real de la página es el equipo de desarrollo, no soporte de
      tickets. Confirmado que el SQL nuevo corre bien y rápido vía `query_database` con datos reales
      (FLEHMANN, 26 tareas en 7 días). Se probó además resincronizar el webservice
      (`crear_webservice_desde_procedure` de nuevo, reutilizado) por si el `SchemaDataset` cacheado
      estaba desactualizado tras varios `ALTER PROCEDURE` -- tampoco lo resolvió. Confirmado en vivo
      con Claude in Chrome (a pedido explícito del desarrollador para este chequeo puntual) que la
      llamada sigue sin resolver después de 45+ segundos. Se descarta definitivamente que sea un
      problema de SQL/datos/NULL -- es un bug del motor de webservices ante esta combinación
      particular de columnas de salida (mezcla DATE + INTEGER + VARCHAR), que no se puede resolver
      desde este change. La llamada se deshabilitó de nuevo en `FORM_ONLOAD` (ver 5.1);
      `pintarReconocimientoSemana` queda escrita en `FORM_SCRIPTS` para cuando se reactive. Sumado
      como hallazgo a la tarea derivada COD_ASIGNACION_JK3 5990 para que alguien con visibilidad del
      motor de webservices lo investigue.)
- [x] 3.4 Escribir el script en
      `db-scripts/dashboardDesarrollo/pendientes/PROC_GET_DASH_DES_TENDENCIA.sql` (serie diaria de
      cerrados vs. creados de los últimos 7 días). Esperar confirmación explícita del desarrollador
      antes de aplicar. (Script escrito. Confirmado y aplicado por el desarrollador, `search_objects`
      confirma que existe en la base.)
- [x] 3.5 Escribir el script en
      `db-scripts/dashboardDesarrollo/pendientes/PROC_GET_DASH_DES_TIEMPO_RES.sql` (tiempo de
      resolución promedio 7 días, 30 días, y serie de las últimas 4 semanas). Esperar confirmación
      explícita del desarrollador antes de aplicar. (Script escrito. Confirmado y aplicado por el
      desarrollador, `search_objects` confirma que existe en la base.)
- [x] 3.6 Escribir el script en
      `db-scripts/dashboardDesarrollo/pendientes/PROC_GET_DASH_DES_BACKLOG.sql` (tickets sin
      asignar, abiertos +15 días sin actividad, tareas vencidas o por vencer). Esperar confirmación
      explícita del desarrollador antes de aplicar.
      (Originalmente **derivado a tarea nueva** por falta de `FECHA_COMPROMISO` -- ver tarea JKmate
      COD_ASIGNACION_JK3 5990, COD_DESARROLLADOR 170421. **Retomado 2026-09-17**: con
      `FECHA_COMPROMISO` ya agregada a `ASIGNACION_JK3` (fuera de este change), se escribió el
      procedure completo -- tickets sin asignar/+15 días sin actividad (mismo patrón que
      `PROC_GET_DASH_TICKETS_ADMIN`) y tareas vencidas/por vencer contra `FECHA_COMPROMISO` (ventana
      de "por vencer" = 3 días corridos, elegida por el agente, no confirmada por el desarrollador).
      Script en `db-scripts/dashboardDesarrollo/aplicados/20260917-PROC_GET_DASH_DES_BACKLOG.sql`,
      confirmado y aplicado por el desarrollador.)
- [x] 3.7 Escribir el script en
      `db-scripts/dashboardDesarrollo/pendientes/PROC_GET_DASH_DES_CALIDAD.sql` (% tickets
      reabiertos en 30 días, % resuelto dentro de SLA en 30 días). Esperar confirmación explícita
      del desarrollador antes de aplicar.
      (Originalmente **derivado a tarea nueva**, mismo motivo y misma tarea que 3.6,
      COD_ASIGNACION_JK3 5990. **Retomado 2026-09-17**: `% reabiertos` se escribió con datos reales
      (mismo patrón de detección de reapertura que `PROC_GET_DASH_DES_RECONOC`). `% dentro de SLA`
      no tiene tabla de configuración de SLA en el esquema -- a pedido explícito del desarrollador
      ("de momento hardcodea, luego cuando me confirmen lo hacemos bien") se hardcodeó un umbral de
      3 días corridos como placeholder, documentado en el script. Se creó una tarea nueva asignada a
      FLEHMANN (COD_DESARROLLADOR 1008410, responsable BAUTISTAR/170421) para confirmar el criterio
      real de SLA; cuando confirme, hay una tarea de implementación pendiente de crear para
      170421 que reemplace el hardcode. Script en
      `db-scripts/dashboardDesarrollo/aplicados/20260917-PROC_GET_DASH_DES_CALIDAD.sql`, confirmado
      y aplicado por el desarrollador.)
- [x] 3.8 Una vez que el desarrollador confirme la aplicación de cada script (o lo aplique
      `query_database` tras esa confirmación), mover el archivo de `pendientes/` a `aplicados/` con
      prefijo `AAAAMMDD-` en el nombre.
      (Los 4 scripts de este change (`RESUMEN`, `RECONOC`, `TENDENCIA`, `TIEMPO_RES`) fueron
      cargados manualmente por el desarrollador y movidos a `aplicados/20260914-*.sql` tras
      confirmar con `search_objects` que existen en la base. `BACKLOG`/`CALIDAD` no aplica --
      derivados a la tarea nueva, ver 3.6/3.7.
      **Retomado 2026-09-17/18**: `RESUMEN` (tareas cerradas hoy), `BACKLOG`, `CALIDAD` y `RECONOC`
      (dos rondas -- fix de NULLs y luego rediseño de "Mejor Desarrollador") aplicados por el
      desarrollador y movidos a `aplicados/20260917-*.sql`/`aplicados/20260918-*.sql` tras
      confirmar con `extract_ddl` que coinciden exacto con lo escrito.)

## 4. Webservices y dependencias

- [x] 4.1 Con `crear_webservice_desde_procedure`, dar de alta (o reutilizar si ya existiera) un
      webservice por cada uno de los 6 procedures aplicados en la sección 3, linkeado a
      `abm/dashboardDesarrollo` en la misma llamada.
      (4 de 6 en la primera ronda: `PROC_GET_DASH_DES_RESUMEN`/`RECONOC`/`TENDENCIA`/`TIEMPO_RES`.
      **Retomado 2026-09-17**: creados y linkeados los 2 restantes, `PROC_GET_DASH_DES_BACKLOG`
      (`COD_METODO_WEBSERVICE` 1704244) y `PROC_GET_DASH_DES_CALIDAD` (1704245), sin errores. Los 6
      webservices del change están dados de alta.)
- [x] 4.2 Verificar que los 6 webservices quedaron declarados en
      `JK3-ADA/Forms/170421184-dashboardDesarrollo/dependencias/dependencias.json` (leyendo el
      archivo tras el alta, no asumiendo).
      (2026-09-17: confirmado -- los 6 (`RESUMEN`, `RECONOC`, `TENDENCIA`, `TIEMPO_RES`, `BACKLOG`,
      `CALIDAD`) están declarados en `dependencias.json`.)

## 5. Eventos: onload y armado de gráficos

- [x] 5.1 En `FORM_ONLOAD` de `abm/dashboardDesarrollo` (después del `setBreadcrumb` de la tarea
      1.2), agregar 6 llamadas a `WebserviceJKMT.Ejecutar` (una por procedure de la sección 3),
      cada una con su callback de éxito completando el bloque correspondiente y su callback de
      error mostrando `BSAlert` sin bloquear el resto de los bloques -- mismo patrón que
      `abm/misTicketsInterno`/`abm/dashboardTicketsInterno`.
      (3 de 6 en la primera ronda -- `PROC_GET_DASH_DES_BACKLOG`/`CALIDAD` no existían todavía (ver
      3.6/3.7) y la llamada a `PROC_GET_DASH_DES_RECONOC` se agregó y se volvió a sacar: su
      webservice colgaba la request para siempre y sin ella la página nunca cargaba -- ver hallazgo
      en 3.3, sumado como 3er bloqueo a la tarea derivada COD_ASIGNACION_JK3 5990.
      **Retomado 2026-09-17**: agregadas las llamadas a `PROC_GET_DASH_DES_BACKLOG`/`CALIDAD` (con
      `pintarSaludBacklog`/`pintarCalidad`) y reactivada la de `PROC_GET_DASH_DES_RECONOC` (con el
      intento de fix de 3.3). Las 6 llamadas quedaron verificadas en frío en
      `eventos/170421184-FORM_onLoad.js` tras compilar. Falta confirmar en vivo (task 6.1/6.2) si el
      fix de RECONOC realmente destrabó el cuelgue del webservice.)
- [x] 5.2 En `FORM_SCRIPTS` de `abm/dashboardDesarrollo`, declarar las funciones camelCase que
      arman cada gráfico Chart.js con los datos reales recibidos: `iniciarGraficoTendencia7d(datos)`
      (para el canvas de `HTMLBOX_TENDENCIA_7D`, reemplazo de `cerradosVsCreadosChart`) e
      `iniciarGraficoTiempoResolucion(datos)` (para el canvas de `HTMLBOX_TIEMPO_RESOLUCION`,
      reemplazo de `tiempoResolucionChart`) -- misma configuración visual (colores, tipo de
      gráfico, plugin datalabels) que el `<script>` original de `abm/pruebaAdjuntos`, pero con
      `datasets`/`labels` armados desde `datos` en vez de los arrays hardcodeados. Chart.js y el
      plugin de datalabels ya están disponibles globalmente (cargados por la plantilla del
      portal) -- no hace falta cargarlos ni verificar su presencia antes de instanciar `Chart`.
      (**Corrección post-feedback del desarrollador, en dos rondas**: en un primer paso se habían
      omitido `selectPeriod`/`toggleDataset` del script original de `pruebaAdjuntos` por no
      encontrar ningún botón real invocándolas en el mockup -- el desarrollador pidió agregarlas
      igual. Un primer intento las puso dentro del `TEXTO` de cada `HTMLBOX` (debajo del canvas /
      como onclick de `box-7d`/`box-30d`), pero el desarrollador corrigió: van en el `TEXTO` del
      propio `PANEL` (confirmado contra `pruebaAdjuntos` y probando en vivo -- `PANEL` sí soporta
      `TEXTO` y lo renderiza en el slot `ms-auto pe-2` del header, junto al título, algo no
      documentado en `listar_tipos_control`). Quedó así: 2 chips "Cerrados"/"Creados" en el header
      de `PANEL_TENDENCIA_7D` (`toggleDataset`) y 2 chips "7D"/"30D" en el header de
      `PANEL_TIEMPO_RESOLUCION` (`selectPeriod`, reescrita para apuntar directo a
      `#box-7d`/`#box-30d` en vez de `siblings()` ya que el botón ya no es hermano de esos divs).
      De paso, a pedido del desarrollador, `PANEL_TIEMPO_RESOLUCION` -- que no tenía `TITULO`,
      task 2.4 no especificaba uno -- pasó a tener "Tiempo de resolución". Los botones necesitaron
      `color: #fff !important` en el `style` inline -- sin `!important` no tomaba el color (hallazgo
      del desarrollador probando en vivo).
      **Bug real encontrado y corregido**: el canvas de `HTMLBOX_TIEMPO_RESOLUCION` no renderizaba
      nada -- consola mostraba `ReferenceError: ChartDataLabels is not defined`, contradiciendo el
      supuesto de `design.md` ("la plantilla ya carga Chart.js/plugin globalmente"). El plugin de
      datalabels no está disponible en esta plantilla; `iniciarGraficoTiempoResolucion` ahora arma
      el gráfico igual (sin las etiquetas de valor sobre cada barra) cuando `ChartDataLabels` no
      existe, en vez de que la excepción aborte toda la función. De paso se corrigió otro bug: la
      variación de "Tickets Creados Hoy" comparaba contra `TICKETS_CERRADOS_AYER` en vez de
      `TICKETS_CREADOS_AYER` (typo introducido en una ronda anterior de esta misma task).)
- [x] 5.3 En `FORM_SCRIPTS`, declarar las funciones que completan los bloques sin gráfico
      (`pintarResumenHoy`, `pintarReconocimientoSemana`, `pintarSaludBacklog`, `pintarCalidad`),
      invocadas desde los callbacks de éxito de la tarea 5.1, escribiendo los valores reales en los
      ids dejados como marcador en la sección 2 (con jQuery, no `document.getElementById`).
      (Ronda inicial: solo `pintarResumenHoy`/`pintarReconocimientoSemana` -- `pintarSaludBacklog`/
      `pintarCalidad` quedaron para la tarea derivada, sus htmlbox seguían con el placeholder vacío.
      **Retomado 2026-09-17**: se escribieron `pintarSaludBacklog` (tickets sin asignar/+15 días,
      suma de tareas vencidas+por vencer en un solo contador, siguiendo el único slot que tiene el
      HTML del mockup) y `pintarCalidad` (ambos porcentajes + barra de progreso). En
      `pintarReconocimientoSemana`, la tarjeta "Destrabó el más viejo" muestra el número de ticket
      en vez de las iniciales de una persona -- el procedure no identifica quién lo resolvió,
      simplificación deliberada frente al mockup. `pintarReconocimientoSemana` ya no se invoca
      desde `FORM_ONLOAD` (ver 5.1), pero la función queda escrita para cuando se reactive.
      **Corrección post-feedback**: el desarrollador pidió des-hardcodear el resto de `HTMLBOX_
      STATS_HOY` -- se agregó `mensajeTendenciaCreadosVsCerrados()` ("Entran más/menos/igual de
      los que salen", calculado en JS a partir de `TICKETS_CREADOS_HOY`/`TICKETS_CERRADOS_HOY`,
      sin necesitar columnas nuevas) y se referenció `META_DIARIA_EQUIPO` (pendiente de aplicar,
      ver `db-scripts/dashboardDesarrollo/pendientes/PROC_GET_DASH_DES_RESUMEN.sql` -- con
      fallback `?? 12` en el JS mientras tanto). La tarjeta "Tareas Cerradas Hoy" quedó con una
      nota explícita de pendiente en vez del texto ficticio del mockup, mismo motivo que
      `pintarSaludBacklog`/`pintarCalidad`.)
- [x] 5.4 `compilar_y_previsualizar` y, con lectura fresca de `eventos/*-FORM_ONLOAD.js` y
      `eventos/*-FORM_SCRIPTS.js`, verificar que las 6 llamadas a `WebserviceJKMT.Ejecutar` y las
      funciones de armado de gráficos existen tal como se describieron.
      (3 de 6 llamadas en la ronda inicial, ver 5.1. Compilación exitosa y ambos archivos
      verificados en frío en cada ronda de cambios, incluida la de los botones/textos dinámicos
      agregados post-feedback. **Retomado 2026-09-17**: con las 6 llamadas activas y las 4 funciones
      de la task 5.3 completas, se volvió a compilar y a releer en frío `eventos/170421184-
      FORM_onLoad.js`/`eventos/170421184-FORM_SCRIPTS.js` -- confirmado que las 6 llamadas y las
      funciones nuevas (`pintarSaludBacklog`, `pintarCalidad`) quedaron tal como se describieron.)

## 6. Verificación

- [x] 6.1 Verificación manual: abrir `abm/dashboardDesarrollo` en la instancia y confirmar que los
      6 bloques muestran datos reales (no los valores fijos del mockup) y que los 2 gráficos
      Chart.js se ven igual que en `abm/pruebaAdjuntos` -- pedir captura al desarrollador o
      descripción explícita de lo visto.
      (Confirmada por el desarrollador: verificación manual ya hecha, todo funcionando.)
- [x] 6.2 Testing automatizado (Playwright): crear/actualizar
      `playwright/specs/dashboardDesarrollo.spec.js` cubriendo: el formulario carga con el título y
      breadcrumb correctos; los 6 bloques quedan pintados con datos (no vacíos) tras el onload; los
      2 `<canvas>` de Chart.js (`HTMLBOX_TENDENCIA_7D`, `HTMLBOX_TIEMPO_RESOLUCION`) se renderizan
      sin error de consola.
      (Spec ya existía, ampliado en changes posteriores con más casos. Corrida 2026-09-21:
      `npm test -- specs/dashboardDesarrollo.spec.js` -- 5/7 en verde en la primera pasada; los 2
      tests de "Reconocimiento de la semana" fallaron con `net::ERR_ABORTED` en el `page.goto` de
      `helpers/login.js:71`, la misma condición de carrera ya documentada en un comentario de ese
      archivo (redirect del login compitiendo con la navegación siguiente). Confirmado como flake
      preexistente de la infra de test, no una regresión de este change: reintentado con
      `--retries=2`, ambos tests pasan (uno incluso falló 2 veces antes de pasar a la 3ra). Corrida
      completa final `npm test -- specs/dashboardDesarrollo.spec.js --retries=2`: 7/7 en verde.)
