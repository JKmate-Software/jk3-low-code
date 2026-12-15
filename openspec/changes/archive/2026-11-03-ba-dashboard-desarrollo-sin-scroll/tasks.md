## 1. Preparación

- [x] 1.1 Tomar `abm/dashboardDesarrollo` (170421184) en inspección (`tomar_formulario_inspeccion`)
      y releer en frío `eventos/170421184-FORM_ONLOAD.js`, `eventos/170421184-FORM_SCRIPTS.js` y el
      `TEXTO` actual de `HTMLBOX_TENDENCIA_7D`, `HTMLBOX_TIEMPO_RESOLUCION`, `HTMLBOX_SALUD_BACKLOG`
      y `HTMLBOX_CALIDAD` vía `obtener_estado_formulario` (buscando cada ID puntual), confirmando
      que el markup/JS coincide con lo descripto en `specs/dashboard_desarrollo/dashboard-estadisticas-equipo/spec.md`
      antes de tocar nada.

## 2. "Tickets - Cerrados vs. Creados - últimos 7 días" (reducción de altura)

- [x] 2.1 Medir el ancho actual ocupado por los 3 botones del header de
      `HTMLBOX_TENDENCIA_7D` (necesario como referencia para la Sección 5) y ajustar
      altura/espaciado interno del bloque (`modificar_control` sobre `HTMLBOX_TENDENCIA_7D` y/o
      `PANEL_TENDENCIA_7D`) sin tocar su contenido ni el gráfico. Verificar con
      `compilar_y_previsualizar` + relectura en frío de `form.html` que el bloque ocupa menos
      altura y el gráfico sigue mostrando los mismos datos.

## 3. "Salud del backlog" (texto a tooltip)

- [x] 3.1 Reemplazar el bloque de texto descriptivo fijo debajo del gráfico de
      `HTMLBOX_SALUD_BACKLOG` por un icono de info (o `title`/`data-toggle="tooltip"` de Bootstrap
      sobre el título/gráfico) usando jQuery para inicializar el tooltip (prohibido
      `document.getElementById`/`querySelector`), vía `modificar_control` sobre
      `HTMLBOX_SALUD_BACKLOG`. El texto viejo se comenta con fecha + desarrollador en vez de
      borrarse, según convención del repo.
- [x] 3.2 Compilar (`compilar_y_previsualizar`) y verificar en frío en `form.html` que el texto ya
      no aparece como bloque fijo y que el tooltip existe en el markup.

## 4. "Calidad" (visualización simplificada)

- [x] 4.1 Rediseñar el `TEXTO` de `HTMLBOX_CALIDAD` para mostrar `% dentro de SLA` y `%
      Reabiertos` en un formato más compacto que las dos barras de progreso actuales (ej. valores
      numéricos destacados con indicador de color, sin agregar ninguna llamada nueva a
      `PROC_GET_DASH_DES_CALIDAD` ni cambiar el parseo de su resultado en `FORM_ONLOAD`/`FORM_SCRIPTS`),
      vía `modificar_control` sobre `HTMLBOX_CALIDAD`.
- [x] 4.2 Compilar (`compilar_y_previsualizar`) y verificar en frío en `form.html` que
      `HTMLBOX_CALIDAD` ocupa menos altura y sigue mostrando los mismos dos valores.

## 5. "Tiempo de resolución" (quitar switch 7D/30D)

- [x] 5.1 En el `TEXTO` de `HTMLBOX_TIEMPO_RESOLUCION`, comentar (con fecha + desarrollador, sin
      borrar) el markup de los 3 botones del switch "7D/30D" y reemplazarlo por un elemento vacío
      del mismo ancho medido en la tarea 2.1, para que el header quede alineado con el de
      `HTMLBOX_TENDENCIA_7D`. Aplicar vía `modificar_control` sobre `HTMLBOX_TIEMPO_RESOLUCION`.
      (El switch real vive en el `TEXTO` del `PANEL_TIEMPO_RESOLUCION` -- 170422522 -- no en el de
      `HTMLBOX_TIEMPO_RESOLUCION`; se comentó ahí y se reemplazó por un clon invisible
      (`visibility:hidden`, sin `onclick`) de los 3 badges de `PANEL_TENDENCIA_7D`, garantizando el
      mismo ancho exacto en vez de medirlo a ojo.)
- [x] 5.2 Agregar en `HTMLBOX_TIEMPO_RESOLUCION` una aclaración explícita de qué mide el gráfico
      (tooltip con icono de info, mismo patrón jQuery que el de "Salud del backlog" en 3.1, o texto
      breve bajo el título) indicando que muestra el promedio de días que tardaron en resolverse
      los tickets cerrados, por semana (S-3, S-2, S-1, Esta semana). Vía `modificar_control` sobre
      `HTMLBOX_TIEMPO_RESOLUCION`.
- [x] 5.3 En `eventos/170421184-FORM_SCRIPTS.js`, localizar y comentar (fecha + desarrollador) la
      función que manejaba el click del switch 7D/30D (la que cambiaba opacidad/color sin refiltrar
      datos), dejando intacta la función que arma el gráfico de 4 barras
      (`PROMEDIO_DIAS_SEMANA_1..4`) a partir de `PROC_GET_DASH_DES_TIEMPO_RES`. No modificar la
      llamada al procedure ni sus parámetros.
- [x] 5.4 Compilar (`compilar_y_previsualizar`) y verificar en frío en `form.html`/`FORM_SCRIPTS.js`
      que no queda ningún botón "7D"/"30D" activo, que el espacio vacío tiene el ancho esperado, que
      el gráfico de 4 barras sigue mostrando los mismos valores que antes del cambio, y que la
      aclaración sobre qué mide el gráfico está presente en el markup.
      (También se corrigió, de paso, un hueco vertical reportado por el desarrollador entre
      "Tendencia 7D" y "Salud del backlog": las tarjetas `PANEL_TENDENCIA_7D`/`PANEL_TIEMPO_RESOLUCION`
      comparten fila Bootstrap pero tenían distinta altura efectiva -- se agregó CSS en el `TEXTO` de
      `HTMLBOX_TIEMPO_RESOLUCION` para que ambas `.card` se estiren a la misma altura de fila.)

## 6. Verificación integral de layout sin scroll

- [x] 6.1 Con los 4 ajustes anteriores ya compilados, revisar visualmente (captura con
      `capturar_vista_previa_formulario` o `abrir_vista_previa_formulario`) que los 6 bloques del
      dashboard entran sin scroll vertical en una resolución de desktop estándar (ej. 1366x768 o
      1920x1080) y en una resolución de tablet grande tipo iPad landscape (ej. 1024x768 o
      1180x820), y que `HTMLBOX_STATS_HOY` y `HTMLBOX_RECONOCIMIENTO_SEMANA` no cambiaron de
      contenido ni comportamiento.

## 7. Testing

- [x] 7.1 Testing automatizado (Playwright): crear/actualizar
      `playwright/specs/dashboardDesarrollo.spec.js` cubriendo: (a) el switch 7D/30D ya no está
      presente en el DOM de `HTMLBOX_TIEMPO_RESOLUCION`; (b) el gráfico de "Tiempo de resolución"
      renderiza 4 barras con los valores devueltos por `PROC_GET_DASH_DES_TIEMPO_RES`; (c) la
      aclaración de qué mide el gráfico (tooltip o texto) está presente en el DOM de
      `HTMLBOX_TIEMPO_RESOLUCION`; (d) el texto descriptivo de "Salud del backlog" no está visible
      como bloque fijo pero sí accesible vía tooltip; (e) "Calidad" muestra `% dentro de SLA` y `%
      Reabiertos`.
- [x] 7.2 Verificación manual (solo para lo no automatizable por Playwright): confirmar con captura
      que, en una resolución de desktop estándar y en una tablet grande, el dashboard completo
      entra sin scroll vertical, y que el header de "Tiempo de resolución" queda visualmente
      alineado con el de "Tendencia 7D". Requiere confirmación explícita del desarrollador
      (preferentemente con captura).
