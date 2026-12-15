## 1. Base de datos

- [x] 1.1 Escribir el script en
  `db-scripts/salidas_funeraria/pendientes/cierre-y-sin-coordinacion-salidas-fun-dia.sql` con el
  `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` actualizado:
  - Eliminar por completo el branch de Instalación del `UNION ALL` (sin tocar el `WHERE` del branch
    de sala).
  - Cambiar el literal `'Traslado' AS TIPO_SALIDA` a `'Cierre' AS TIPO_SALIDA` en el branch de sala.
  - Agregar el branch nuevo `'Sin coordinación'` (ver `design.md` -- Decisiones, filtro por
    `FECHA >= CURRENT_DATE`, `COD_SALA IS NULL`, `COD_ENTIDAD_DESTINO IS NULL`).
  - Actualizar el `ORDER BY` a dos grupos (`Cierre` = 0, resto = 1).
- [x] 1.2 Mostrarle el script al desarrollador humano y esperar su confirmación explícita antes de
  ejecutarlo -- no correr DDL sin esa confirmación (regla dura de "Seguridad de datos" del
  `CLAUDE.md` raíz). Aprovechar para reconfirmar el único consumidor relevado
  (`abm/salidasFuneraria` / `FORM_SCRIPTS`), dado que ahora el cambio es de comportamiento y no solo
  de texto.
- [x] 1.3 Tras la confirmación, ejecutar el script con la tool MCP `query_database` (o pedirle al
  desarrollador que lo corra manualmente si el agente no puede) y mover el archivo a
  `db-scripts/salidas_funeraria/aplicados/AAAAMMDD-cierre-y-sin-coordinacion-salidas-fun-dia.sql`
  (prefijo de fecha del día en que se aplicó).

## 2. Estructura del formulario (controles)

- [x] 2.1 Crear el control de navegación de fecha (día anterior / día siguiente + fecha mostrada) en
  el dashboard con `crear_control`, dentro del layout existente de `#salidasFunTV`.
  (Implementado como markup nuevo dentro del `TEXTO` de `CONTROL_FORM_11258207` vía
  `modificar_control` en vez de un `crear_control` separado -- el formulario tiene un solo control
  en todo el árbol, un `crear_control` nuevo hubiera quedado fuera del div `#salidasFunTV`; acordado
  con el desarrollador antes de aplicar.)
- [x] 2.2 Agregar el `@keyframes` de parpadeo rojo sutil (y la clase de fila resaltada, y la clase de
  badge para "Sin coordinación") al bloque `<style>` embebido en `CONTROL_FORM_11258207` con
  `modificar_control`.
- [x] 2.3 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true` antes de seguir con los
  eventos.

## 3. Eventos (`eventos/1125813951-FORM_SCRIPTS.js`)

- [x] 3.1 Agregar estado de fecha navegada (por defecto hoy) y wirear el control de navegación del
  punto 2.1 para que al cambiar de día dispare `sfCargarSalidas` con esa fecha.
- [x] 3.2 Modificar `sfCargarSalidas` para enviar `{ PFECHA: <fecha navegada> }` a
  `WebserviceJKMT.Ejecutar("PROC_GET_SALIDAS_FUN_DIA", ...)` en vez de `{}`.
- [x] 3.3 Agregar un `setInterval` corto (30-60s) que recalcule, sobre las filas ya pintadas, cuáles
  tienen `TIPO_SALIDA === "Cierre"` y `HORA_SALIDA` a 30 minutos o menos (y no pasada), aplicando o
  quitando la clase de parpadeo sin volver a pedir datos al servidor.
- [x] 3.4 Actualizar `sfBadgeClase` para el nuevo caso `"Sin coordinación"` (clase propia); el
  fallback existente sigue cubriendo `"Cierre"` sin cambios.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/salidasFuneraria.spec.js`: el caso que esperaba
  "Traslado"/"Destino Final" ahora espera "Cierre"; eliminar o adaptar el caso de salidas de
  instalación (ya no las devuelve el SP); agregar caso para la categoría "Sin coordinación".
- [x] 4.2 Agregar caso de navegación de fecha (cambiar de día y verificar que se vuelve a consultar
  con el `PFECHA` correspondiente).
- [x] 4.3 Agregar caso de resaltado: una fila `Cierre` con `HORA_SALIDA` dentro de los 30 minutos
  debe tener la clase de parpadeo; una ya pasada, no.

## 5. Verificación manual

- [x] 5.1 Verificar visualmente en `#salidasFunTV` que las salidas retiradas desde sala muestran
  "Cierre", que ya no aparecen salidas de instalación, y que los servicios sin coordinación
  (hoy/futuros) aparecen al final como "Sin coordinación".
  (Confirmado por el desarrollador; detectó de paso que el título "Salidas de hoy" y el placeholder
  vacío quedaban fijos aunque se navegara a otro día -- corregido: ambos son dinámicos según
  `sfEsHoy()`, con regresión agregada al test de navegación.)
- [x] 5.2 Verificar que una salida próxima a partir (dentro de 30 min) titila en rojo sutil, y que
  deja de hacerlo pasada la hora.
- [x] 5.3 Verificar que la navegación de fecha cambia el listado consultado y que el auto-refresh
  periódico respeta la fecha navegada.
