## 1. Base de datos

- [x] 1.1 Extraído (ya hecho en esta propuesta) el DDL vigente de `PROC_GET_DASH_DES_RECONOC` a
  `db-scripts/dashboardDesarrollo/rollback/agregar-foto-mejor-dev-reconoc-rollback.sql` (vía
  `extract_ddl` de `jk3-CREAR`, tipo `procedure`).
- [x] 1.2 Escrito (ya hecho en esta propuesta)
  `db-scripts/dashboardDesarrollo/pendientes/agregar-foto-mejor-dev-reconoc.sql`: `CREATE OR ALTER
  PROCEDURE PROC_GET_DASH_DES_RECONOC` completo agregando `MEJOR_DEV_FOTO_USUARIO VARCHAR(500)` al
  final de `RETURNS` y `LEFT JOIN USUARIOS UM ON UM.COD_DESARROLLADOR = DV.COD_DESARROLLADOR` (alias
  `UM`) para resolver `UM.FOTO_USUARIO`, dejando el resto del cuerpo igual al vigente (design.md -
  Decisions).
- [ ] 1.3 Mostrarle al desarrollador el contenido de `agregar-foto-mejor-dev-reconoc.sql` y esperar
  su confirmación explícita antes de aplicarlo contra DESARROLLO (regla de "Seguridad de datos" del
  `CLAUDE.md` raíz) y, una vez aplicado, verificar con `query_database`/`extract_ddl` que
  `MEJOR_DEV_FOTO_USUARIO` aparece en el `RETURNS` vigente — esta task la ejecuta `jkmate-apply`, no
  se adelanta acá.

## 2. Frontend (abm/dashboardDesarrollo)

- [ ] 2.1 En `eventos/170421184-FORM_SCRIPTS.js`, confirmar contra una lectura fresca de
  `form.html`/`form.json` cuál es el contenedor real de `#reconocimiento-mejor-dev-iniciales` (tag y
  clases) antes de decidir si `pintarReconocimientoSemana` lo reemplaza con `.replaceWith()` o lo
  rellena con `.html()` usando `construirAvatarUsuario`.
- [ ] 2.2 Modificar `pintarReconocimientoSemana` para que el bloque `if
  (datos.MEJOR_DEV_COD_DESARROLLADOR !== -1)` arme el avatar con
  `construirAvatarUsuario(1, datos.MEJOR_DEV_FOTO_USUARIO || datos.MEJOR_DEV_COLOR_PERFIL_JK ||
  "#3B82F6", datos.MEJOR_DEV_ALIAS)` en vez de las líneas que hoy fijan `background-color`/`color`/
  texto de iniciales a mano sobre `#reconocimiento-mejor-dev-iniciales`, dejando intacto el bloque de
  "Destrabó el más viejo" (`TICKET_VIEJO_*`, fuera de alcance).
- [ ] 2.3 Verificar en el `.js` editado (relectura en frío, byte a byte contra la versión anterior)
  que el salto de línea final y el resto del archivo no cambiaron por fuera de este bloque.
- [ ] 2.4 Llamar a `compilar_y_previsualizar` y, recién con la respuesta `exitoso: true`, releer
  `eventos/170421184-FORM_SCRIPTS.js` en frío para confirmar que el cambio quedó persistido tal cual
  se escribió.

## 3. Verificación

- [ ] 3.1 Testing con Claude in Chrome: abrir `abm/dashboardDesarrollo` (vista previa) con un
  "Mejor Desarrollador" de la semana que tenga `USUARIOS.FOTO_USUARIO` cargada y confirmar que el
  avatar muestra la foto real, no iniciales.
- [ ] 3.2 Testing con Claude in Chrome: repetir con un "Mejor Desarrollador" sin
  `USUARIOS.FOTO_USUARIO` (o sin usuario asociado) y confirmar que el avatar cae al círculo de
  iniciales + color, igual que el comportamiento anterior a este change.
- [ ] 3.3 Verificación manual (con captura o descripción explícita del desarrollador): confirmar que
  el tamaño/estilo del avatar de "Mejor Desarrollador" con foto es visualmente consistente con el
  resto de la tarjeta y no rompe el layout de `HTMLBOX_RECONOCIMIENTO_SEMANA` — `abm/dashboardDesarrollo`
  no está en `playwright/formularios.json`, así que el ritual smoke genérico no lo cubre y no hay
  comando de Playwright que correr para este change.
