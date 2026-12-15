## 1. Base de datos

- [x] 1.1 Escribir el script en `db-scripts/misTareas/pendientes/agregar-primer-adjunto-tablero.sql`
  con el `CREATE OR ALTER PROCEDURE` de `GET_ACTUAL_HORARIOS_DES` agregando las columnas de salida
  `ADJUNTO_NOMBRE VARCHAR(200)`, `ADJUNTO_EXTENCION VARCHAR(10)`, `ADJUNTO_RUTA VARCHAR(200)`,
  resueltas con una subconsulta `SELECT FIRST 1 ... ORDER BY COD_ARCHIVO_ASIGNACION_JK3 ASC` sobre
  `ARCHIVO_ASIGNACION_JK3` filtrada por `COD_ASIGNACION_JK3` (ver design.md - Decisions), sin tocar
  ninguna columna ni condición existente. Verificar comparando el nuevo `CREATE OR ALTER` contra el
  DDL actual (`extract_ddl` o `dependencias/webservices/GET_ACTUAL_HORARIOS_DES.md`) para confirmar
  que solo se agregan columnas.
- [x] 1.2 En el mismo script, agregar el `CREATE OR ALTER PROCEDURE` de
  `GET_ASIGNACION_DESARROLLADORES` con las mismas 3 columnas nuevas (`ADJUNTO_NOMBRE`,
  `ADJUNTO_EXTENCION`, `ADJUNTO_RUTA`) resueltas con el mismo criterio de subconsulta, agregadas al
  `SELECT`/`RETURNS`/`INTO` sin modificar ninguna columna, filtro u orden existente. Verificar de la
  misma forma que 1.1.
- [x] 1.3 Pedir confirmación explícita al desarrollador antes de ejecutar el script (regla de
  "Seguridad de datos" de `CLAUDE.md` - ningún DDL se corre directo contra la base). Una vez que el
  desarrollador confirme que lo aplicó (o se ejecute vía `query_database` tras su confirmación),
  mover el archivo a `db-scripts/misTareas/aplicados/<AAAAMMDD>-agregar-primer-adjunto-tablero.sql`.

## 2. Kanban-card (front-end)

- [x] 2.1 En `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, función
  `construirTarea(tarea)`: calcular si el primer adjunto es imagen reusando el mismo criterio ya
  usado en el listado de adjuntos del modal (extensión en
  `['jpg', 'jpeg', 'png', 'gif']`, comparando `tarea.ADJUNTO_EXTENCION`) y, si corresponde, armar la
  URL con `WebapiJKMT.webservice + '/' + tarea.ADJUNTO_RUTA`.
- [x] 2.2 Insertar el `<img>` del adjunto (cuando corresponda) entre el bloque del ID/badges (línea
  ~788-801 de la función) y el título de la tarea (línea ~803), con ancho 100% de la card y alto
  automático/responsive (sin recorte forzado tipo `object-fit-cover` fijo que agrande la card).
  Verificar visualmente que, cuando no hay imagen, no queda ningún hueco en su lugar.
- [x] 2.3 Cambiar la clase del `card-body` de `p-2` a `p-0` (línea ~786) y reponer el padding
  perdido en los contenedores internos (bloque ID/badges, título, footer) para que mantengan una
  separación visual equivalente a la actual respecto de los bordes de la card.
- [x] 2.4 Compilar y verificar: correr `compilar_y_previsualizar` tras guardar el `.js` (obligatorio
  incluso al editar un evento ya existente) y releer en frío la kanban-card en `form.html`/
  `form.json` buscando el control puntual, confirmando `exitoso: true`.

## 3. Verificación

- [x] 3.1 Testing automatizado (Playwright): actualizar/crear `playwright/specs/misTareas.spec.js`
  cubriendo: (a) una tarea con primer adjunto imagen muestra la imagen en la card entre ID y
  título; (b) una tarea con primer adjunto no-imagen o sin adjuntos no muestra imagen ni deja hueco;
  (c) el resto de los elementos de la card (título, badges, footer) se ven con el padding esperado
  en ambos casos.
- [x] 3.2 Verificación manual: confirmar con el desarrollador (captura de pantalla) que el ancho de
  la imagen respeta el ancho fijo de la card y que el alto no agranda la card de forma
  desproporcionada en casos reales con imágenes de distintas proporciones (esto depende de cómo se
  ve el layout real, no cubierto por el DOM-check de Playwright).
