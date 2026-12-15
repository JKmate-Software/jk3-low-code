## 1. Base de datos

- [x] 1.1 Escribir el script del SP nuevo `PROC_GET_USUARIOS_CONSULTA_CAJA(COD_USUARIO_LOGUEADO,
      COD_USUARIO_CAJA, INCLUIR_BAJAS)` en `db-scripts/consulta_caja/pendientes/`, con el
      comportamiento descrito en `specs/consulta_caja/cajas-usuarios-dados-de-baja/spec.md`
      (Requirement: Resolución de usuarios y permiso en un único stored procedure). Verificar: el
      archivo existe en `pendientes/` y el nombre del SP mide 31 caracteres (dentro del límite de
      Firebird 3).
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de ejecutar el script. Tras
      confirmación, ejecutarlo (si el agente puede vía `query_database`) o esperar que el
      desarrollador confirme haberlo corrido manualmente, y mover el archivo a
      `db-scripts/consulta_caja/aplicados/` con prefijo `AAAAMMDD-`. Verificar: el SP existe en la
      base (`extract_ddl` o `query_database` contra `RDB$PROCEDURES`) y el archivo quedó en
      `aplicados/`.

## 2. Webservice

- [x] 2.1 Dar de alta el webservice `PROC_GET_USUARIOS_CONSULTA_CAJA` con
      `crear_webservice_desde_procedure` (nombre igual al SP, sin prefijo, según
      `jk3-javascript-conventions`), que linkea al formulario `ConsultaCaja` en la misma llamada.
      Verificar: la respuesta de la tool confirma alta o reutilización (`reutilizado: true/false`)
      y el webservice figura linkeado en `dependencias/dependencias.json` de `ConsultaCaja`.

## 3. Control Cb_Usuario y checkbox nuevo

- [x] 3.1 Modificar el control `Cb_Usuario` (`COD_PROCESO_SISTEMA_CONTROL` 111121572) con
      `modificar_control`: `COD_TIPO_CONTROL` 15 → 17 (SELECT AJAX), `DATASET` = `SELECT * FROM
      PROC_GET_USUARIOS_CONSULTA_CAJA(@COD_USUARIO_LOGUEADO, @COD_USUARIO_CAJA, @INCLUIR_BAJAS)`,
      `CAMPO_FILTRO` = `COD_USUARIO_LOGUEADO;COD_USUARIO_CAJA;INCLUIR_BAJAS`,
      `CAMPO_CLAVE_DATASET` = `COD_USUARIO`, `CAMPO_DESC_DATASET` = `ALIAS`, `LONGITUD` con un
      máximo de opciones razonable (no 0). Verificar tras `compilar_y_previsualizar`: leer
      `form.json` buscando el ID 111121572 y confirmar `COD_TIPO_CONTROL = 17` y el `DATASET`
      esperado. Si ADA no aplicó el cambio de `COD_TIPO_CONTROL`, aplicar el fallback: eliminar el
      control con `eliminar_control` y recrearlo con `crear_control` usando el mismo nombre técnico
      `Cb_Usuario` y tipo 17.
- [x] 3.2 Crear el checkbox nuevo con `crear_control` (tipo CHECK) dentro del DIV 111121573, título
      "Incluir usuarios dados de baja", con la condición de visibilidad ligada a
      `VER_TODAS_CAJAS_RESUELTO = 1` (según el patrón de controles condicionales ya usado en el
      formulario). Verificar tras `compilar_y_previsualizar`: leer `form.json`/`form.html`
      buscando el nuevo control y confirmar que quedó dentro del DIV 111121573.
- [x] 3.3 Correr `compilar_y_previsualizar` tras 3.1 y 3.2 (una sola tanda) y esperar
      `exitoso: true` antes de seguir con el JS.

## 4. FORM_SCRIPTS

- [x] 4.1 Reescribir `CargarUsuarios()` para hacer una sola llamada a
      `WebserviceJKMT.Ejecutar('PROC_GET_USUARIOS_CONSULTA_CAJA', ...)`, setear
      `$("#Cb_Usuario").SelectJKMT().filtros = { COD_USUARIO_LOGUEADO, COD_USUARIO_CAJA,
      INCLUIR_BAJAS }`, mostrar/ocultar el checkbox nuevo según `VER_TODAS_CAJAS_RESUELTO`, y
      reemplazar `$("#Cb_Usuario").prop("disabled", x)` por `.SelectJKMT().disabled()`/
      `.enabled()`. Verificar: el archivo `.js` del evento en `eventos/` edita directo (evento ya
      existente) y `compilar_y_previsualizar` corre sin error.
- [x] 4.2 Reemplazar la preselección `$("#Cb_Usuario").val(cod)` por
      `$("#Cb_Usuario").SelectJKMT().selectItem(cod, alias)`, usando el `ALIAS` que ahora llega en
      la respuesta de `PROC_GET_USUARIOS_CONSULTA_CAJA`. Verificar: al cargar el formulario con un
      usuario sin permiso, el combo queda preseleccionado y deshabilitado en su propio usuario
      (Requirement: Checkbox opt-in, Scenario "Usuario sin permiso no ve el checkbox").
- [x] 4.3 Implementar el `onChange` del checkbox nuevo: `.clean()` sobre `Cb_Usuario`, resetear su
      selección, y volver a setear `.filtros` con el `INCLUIR_BAJAS` actualizado, siguiendo el
      patrón de cascada de `skills/api/api-selectores.md`. Verificar: destildar el checkbox con un
      usuario de baja seleccionado limpia la selección (Requirement: Checkbox opt-in, Scenario
      "Destildar el checkbox limpia una selección de baja").
- [x] 4.4 Corregir en `BT_Actualizar_Click` la validación `if ($("#Cb_Usuario").length > 0)` (no
      valida nada hoy) por una validación real del valor seleccionado antes de consultar la grilla.
      Verificar: presionar "Actualizar" sin usuario seleccionado no dispara la consulta.
- [x] 4.5 Ajustar `Previsualizar_ConsultaCaja` para armar `T_TITULO` con el `ALIAS` del usuario
      seleccionado obtenido de `SelectJKMT()` en vez de `$("#Cb_Usuario option:selected").text()`.
      Verificar: previsualizar el reporte con un usuario de baja seleccionado muestra su alias en
      el título (Requirement: Consulta de cajas de un usuario dado de baja, Scenario "Título del
      reporte con usuario de baja").
- [x] 4.6 Eliminar la definición duplicada de `CargarDdl()` (queda sin uso tras el pasaje a AJAX).
      Verificar: `grep`/búsqueda en el `.js` de `FORM_SCRIPTS` no encuentra más de una definición ni
      referencias activas a `CargarDdl()`.
- [x] 4.7 Correr `compilar_y_previsualizar` tras los cambios de JS y confirmar `exitoso: true`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/consultacaja.spec.js` cubriendo: usuario sin permiso
      no ve el checkbox y el combo queda deshabilitado en su propio usuario; usuario con permiso ve
      el checkbox destildado y el combo solo lista activos; tildar el checkbox permite seleccionar
      un usuario de baja y trae sus cajas al presionar "Actualizar"; destildar el checkbox con un
      usuario de baja seleccionado limpia la selección.

## 6. Verificación manual

- [x] 6.1 Confirmar visualmente con el desarrollador (captura o descripción explícita) que el
      título del reporte `CR_ConsultaCaja_JK3` muestra correctamente el alias al previsualizar con
      un usuario dado de baja seleccionado (no cubierto por Playwright: requiere abrir el
      previsualizador de reporte).
