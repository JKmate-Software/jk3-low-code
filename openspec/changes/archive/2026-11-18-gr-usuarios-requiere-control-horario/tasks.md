## 1. Base de datos

- [x] 1.1 Aplicar `db-scripts/usuarios/pendientes/usuarios-requiere-control-horario.sql` (idempotente; en AREVALO la columna ya existe y no debe cambiar nada). Verificar después con `RDB$RELATION_FIELDS` que `USUARIOS.REQUIERE_CONTROL_HORARIO` existe con dominio `T_BOOLEAN_NULL` y que los valores siguen igual (742 usuarios, 1 con `1`).
  - 2026-11-17: **no se ejecutó en AREVALO** por decisión del desarrollador (la columna ya existía, verificada con dominio `T_BOOLEAN_NULL`). El script queda en `pendientes/` para las bases que no la tienen; no pasa a `aplicados/`.

## 2. Formulario [JK3] Usuarios (`abm/usuarios`, 1111111512)

- [x] 2.1 Tomar/montar el formulario en `JK3-ADA/Forms/1111111512-usuarios/` y leer su `AGENTS.md` y `skills/esquema-*.json` antes de tocar nada.
  - 2026-11-17: tomado con `tomar_formulario_vcs` (central + local). El checkout trajo un check más en el DIV (`VER_TODOS_LINK_T_PAGO`, `111749518`, orden 30).
- [x] 2.2 Con `crear_control`, crear el check bajo el DIV `10084208`: `CAMPO` `REQUIERE_CONTROL_HORARIO`, `TITULO` "Requiere control de horario", `COD_TIPO_CONTROL` 2 (INPUT CHECK), `ORDEN` 28, `RESPONSIVE` `col-md-4 no-label`, `ACTIVO` 1, `VISIBLE` 1 (modelo: `ES_ASESOR_FUNERARIA`, `100842320`).
  - Creado como `170811248` (`CONTROL_FORM_170811248`) con `ORDEN` **31** en vez de 28, para quedar después de `VER_TODOS_LINK_T_PAGO` (orden 30).
- [x] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `form.json`/`form.html` el control nuevo con `CAMPO` `REQUIERE_CONTROL_HORARIO`, padre `10084208` y `col-md-4 no-label`.

## 3. Testing automatizado (Playwright)

- [X] 3.1 Smoke del formulario `usuarios` (ya está en `playwright/formularios.json`, cubierto por el ritual genérico, sin spec puntual): `npm test -- -g "usuarios"`.

## 4. Verificación manual

- [X] 4.1 En la solapa "Configuraciones", el check "Requiere control de horario" se ve al final del DIV de checks con el mismo estilo que sus hermanos (confirmar con captura).
- [X] 4.2 Usuario con `NULL` se muestra destildado; tildar y guardar deja `1`; destildar y guardar deja `0`; al reabrir el check refleja lo guardado (consultar `USUARIOS` por `COD_USUARIO`).
- [X] 4.3 Alta de un usuario nuevo con el check tildado y otra sin tildar: guardan sin error.
- [X] 4.4 En un usuario existente, cambiar otro check (p. ej. `REQUIERE_ARQUEO`) sin tocar el nuevo: se guarda igual que antes y `REQUIERE_CONTROL_HORARIO` no cambia.
