## 1. Base de datos

- [x] 1.1 Extraído (ya hecho en esta propuesta) el DDL vigente de `PROC_GET_DASH_DES_RECONOC` a
  `db-scripts/dashboardDesarrollo/rollback/agregar-foto-mejor-dev-reconoc-rollback.sql` (vía
  `extract_ddl` de `jk3-CREAR`, tipo `procedure`).
- [x] 1.2 Escrito (ya hecho en esta propuesta)
  `db-scripts/dashboardDesarrollo/pendientes/agregar-foto-mejor-dev-reconoc.sql`: `CREATE OR ALTER
  PROCEDURE PROC_GET_DASH_DES_RECONOC` completo agregando `MEJOR_DEV_FOTO_USUARIO VARCHAR(500)` y
  `TICKET_VIEJO_FOTO_USUARIO VARCHAR(500)` al final de `RETURNS`: `LEFT JOIN USUARIOS UM ON
  UM.COD_DESARROLLADOR = DV.COD_DESARROLLADOR` (alias `UM`) para resolver `UM.FOTO_USUARIO` en el
  bloque de "Mejor Desarrollador", y sumar `U.FOTO_USUARIO` al `SELECT ... INTO` que ya resuelve
  `TICKET_VIEJO_DEV_ALIAS`/`TICKET_VIEJO_COLOR_PERFIL_JK` (sin JOIN nuevo, `U` ya está joineada) para
  "Destrabó el más viejo", dejando el resto del cuerpo igual al vigente (design.md - Decisions).
- [x] 1.3 Mostrarle al desarrollador el contenido de `agregar-foto-mejor-dev-reconoc.sql` y esperar
  su confirmación explícita antes de aplicarlo contra DESARROLLO (regla de "Seguridad de datos" del
  `CLAUDE.md` raíz) y, una vez aplicado, verificar con `query_database`/`extract_ddl` que
  `MEJOR_DEV_FOTO_USUARIO` aparece en el `RETURNS` vigente — esta task la ejecuta `jkmate-apply`, no
  se adelanta acá.

## 2. Frontend (abm/dashboardDesarrollo)

- [x] 2.1 En `eventos/170421184-FORM_SCRIPTS.js`, confirmar contra una lectura fresca de
  `form.html`/`form.json` cuál es el contenedor real de `#reconocimiento-mejor-dev-iniciales` y de
  `#reconocimiento-ticket-viejo-iniciales` (tag y clases de cada uno) antes de decidir si
  `pintarReconocimientoSemana` los reemplaza con `.replaceWith()` o los rellena con `.html()` usando
  `construirAvatarUsuario`.
- [x] 2.2 Modificar `pintarReconocimientoSemana` para que el bloque `if
  (datos.MEJOR_DEV_COD_DESARROLLADOR !== -1)` arme el avatar con
  `construirAvatarUsuario(1, datos.MEJOR_DEV_FOTO_USUARIO || datos.MEJOR_DEV_COLOR_PERFIL_JK ||
  "#3B82F6", datos.MEJOR_DEV_ALIAS)` en vez de las líneas que hoy fijan `background-color`/`color`/
  texto de iniciales a mano sobre `#reconocimiento-mejor-dev-iniciales`.
- [x] 2.3 Agregar el bloque `else` que falta para `MEJOR_DEV_COD_DESARROLLADOR === -1`: ocultar el
  contenedor del avatar (`.hide()`/clase `d-none`) y setear
  `#reconocimiento-mejor-dev-nombre`/`#reconocimiento-mejor-dev-detalle` al mensaje de vacío custom
  ("Sin datos en el período" / "Ningún desarrollador con tareas cerradas esta semana.").
- [x] 2.4 Modificar el bloque de "Destrabó el más viejo" (`if (datos.TICKET_VIEJO_COD_RECLAMO !==
  -1)`) para armar el avatar con `construirAvatarUsuario(1, datos.TICKET_VIEJO_FOTO_USUARIO ||
  datos.TICKET_VIEJO_COLOR_PERFIL_JK || "#3B82F6", alias)` en vez de `.text(obtenerIniciales(...))`
  + `background-color` a mano, manteniendo el fallback "?" ya existente cuando no hay alias (ver
  design.md - Non-Goals) y mostrando el avatar normalmente en ese caso (sí hay ticket).
- [x] 2.5 En la rama `else` ya existente de "Destrabó el más viejo"
  (`TICKET_VIEJO_COD_RECLAMO === -1`), agregar el ocultamiento del contenedor del avatar
  (`.hide()`/clase `d-none`) en vez de setear el texto `"-"`, dejando intacto el mensaje de vacío
  custom que ya pinta ese bloque.
- [x] 2.6 Verificar en el `.js` editado (relectura en frío, byte a byte contra la versión anterior)
  que el salto de línea final y el resto del archivo no cambiaron por fuera de estos bloques.
- [x] 2.7 Llamar a `compilar_y_previsualizar` y, recién con la respuesta `exitoso: true`, releer
  `eventos/170421184-FORM_SCRIPTS.js` en frío para confirmar que el cambio quedó persistido tal cual
  se escribió.

## 3. Verificación

- [x] 3.1 Testing con Claude in Chrome: abrir `abm/dashboardDesarrollo` (vista previa) con un
  "Mejor Desarrollador" de la semana que tenga `USUARIOS.FOTO_USUARIO` cargada y confirmar que el
  avatar muestra la foto real, no iniciales. Probado a mano y confirmado por el desarrollador.
- [x] 3.2 Testing con Claude in Chrome: repetir con un "Mejor Desarrollador" sin
  `USUARIOS.FOTO_USUARIO` (o sin usuario asociado, pero con tareas cerradas) y confirmar que el
  avatar cae al círculo de iniciales + color, igual que el comportamiento anterior a este change.
  Confirmado con captura real del desarrollador (Bautista Rodriguez, sin foto cargada): círculo "BR"
  sobre `#FF5722`.
- [x] 3.3 Repetir 3.1/3.2 para "Destrabó el más viejo" (foto cargada / sin foto pero con alias
  resuelto): avatar con foto real, y avatar de iniciales + color cuando no hay foto. Probado a mano
  y confirmado por el desarrollador.
- [x] 3.4 Testing con Claude in Chrome: forzar o confirmar un período sin ningún desarrollador con
  tareas cerradas y validar que "Mejor Desarrollador" no muestra ningún círculo de avatar y sí
  muestra el mensaje de vacío custom. Probado a mano y confirmado por el desarrollador.
- [x] 3.5 Testing con Claude in Chrome: forzar o confirmar un período sin ningún ticket cerrado y
  validar que "Destrabó el más viejo" no muestra ningún círculo de avatar (ni el "-" anterior) y
  sigue mostrando su mensaje de vacío. Confirmado con captura real: sin círculo, "Sin datos en el
  período" / "Ningún ticket cerrado esta semana.".
- [x] 3.6 Verificación manual (con captura o descripción explícita del desarrollador): confirmar que
  el tamaño/estilo de ambos avatares con foto es visualmente consistente con el resto de la tarjeta,
  y que ocultar el avatar en los casos vacíos no rompe el layout de
  `HTMLBOX_RECONOCIMIENTO_SEMANA` — `abm/dashboardDesarrollo` no está en `playwright/formularios.json`,
  así que el ritual smoke genérico no lo cubre y no hay comando de Playwright que correr para este
  change. Confirmado por el desarrollador ("ya probé a mano, te confirmo que quedó").

## 4. Ampliación: nombre real en vez de alias, avatar más grande

- [x] 4.1 Extraer el DDL vigente de `PROC_GET_DASH_DES_RECONOC` (ya incluye
  `MEJOR_DEV_FOTO_USUARIO`/`TICKET_VIEJO_FOTO_USUARIO` de la sección 1) a
  `db-scripts/dashboardDesarrollo/rollback/agregar-nombre-real-reconoc-rollback.sql` antes de tocarlo
  de nuevo.
- [x] 4.2 Escribir `db-scripts/dashboardDesarrollo/pendientes/agregar-nombre-real-reconoc.sql`:
  mismo `CREATE OR ALTER PROCEDURE PROC_GET_DASH_DES_RECONOC`, cambiando solo cómo se resuelven
  `MEJOR_DEV_ALIAS` (de `COALESCE(DV.ALIAS, DV.NOMBRE, '')` a `COALESCE(UM.NOMBRE, DV.ALIAS,
  DV.NOMBRE, '')`) y `TICKET_VIEJO_DEV_ALIAS` (de `COALESCE(DV.ALIAS, DV.NOMBRE, '')` a
  `COALESCE(U.NOMBRE, DV.ALIAS, DV.NOMBRE, '')`), sin cambiar nombres de campos de `RETURNS` ni el
  resto del cuerpo (design.md - Decisions).
- [x] 4.3 Mostrarle al desarrollador el contenido de `agregar-nombre-real-reconoc.sql` y esperar su
  confirmación explícita antes de aplicarlo contra DESARROLLO y, una vez aplicado, verificar con
  `query_database`/`extract_ddl` que la nueva resolución quedó vigente — requiere `jk3-CREAR`
  conectado para `extract_ddl`/verificación; si no está disponible, verificar con una consulta directa
  (`SELECT * FROM PROC_GET_DASH_DES_RECONOC(NULL)`) contra un caso real.
- [x] 4.4 En `pintarReconocimientoSemana`, cambiar el primer argumento de `construirAvatarUsuario` de
  `1` a `2` en ambas llamadas (Mejor Desarrollador y Destrabó el más viejo). El resto de los
  argumentos (foto/color, alias) no cambia de nombre — solo cambia lo que `MEJOR_DEV_ALIAS`/
  `TICKET_VIEJO_DEV_ALIAS` contienen, resuelto ya en el script de 4.2.
- [x] 4.5 Verificar en el `.js` editado (relectura en frío) que el único cambio de esta tanda es el
  tamaño `1` → `2` en las dos llamadas a `construirAvatarUsuario`, sin tocar el resto del archivo.
- [x] 4.6 Llamar a `compilar_y_previsualizar` y, con `exitoso: true`, releer
  `eventos/170421184-FORM_SCRIPTS.js` en frío para confirmar que el cambio quedó persistido.
- [x] 4.7 Verificación visual con `capturar_vista_previa_formulario` (o Claude in Chrome si el
  desarrollador lo pide explícitamente esa vez): confirmar que el nombre principal y las iniciales
  de ambos sub-bloques muestran el nombre real del usuario asociado cuando existe (ej. "Bautista
  Rodriguez" / "BR") y que el tamaño `2` del avatar se ve bien dentro de
  `HTMLBOX_RECONOCIMIENTO_SEMANA`, sin romper el layout.
