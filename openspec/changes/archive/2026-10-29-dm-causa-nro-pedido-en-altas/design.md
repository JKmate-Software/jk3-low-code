## Context

Ver `proposal.md` (Why). El mecanismo ya existe desde `2026-10-23-dm-ticket-69158-causa-nro-pedido-modif-config` (D3-D6): todo cuelga de `esModifRegistrable()` en `eventos/111161007-FORM_SCRIPTS.js`, hoy `existePrecompilador("PRJ_PLENITUD") && EDICION`.

- `validarDatosModificacion()`, `validarDatosModificacionOpcional()` y `registrarModificacion()` salen sin hacer nada si `!esModifRegistrable()`.
- `mostrarPanelModificacion()` primero vacía los campos (`limpiarDatosModificacion()`) y después muestra `PANEL_DATOS_MODIF` si `esModifRegistrable()`. Hoy solo se llama desde `CargarDtsContrato()`.
- `CONTROL_FORM_111121519_CLICK` = `if (!validarDatosModificacion()) return; GenerarCertificado();` (versión vigente en `PROCESOS_SIS_CONTROL_EVENTOS`, ID 351863; el VFS no proyecta los eventos de control de este formulario).
- `GenerarCertificado(esRenovacion)` llama a `registrarModificacion(codConfiguacion)` si `!esRenovacion || hayDatosModificacion()`, después del guardado completo y antes de `PROC_GET_TODOS_BAJA_CONFIG`.
- `NuevaSolicitud()` (click de `CONTROL_FORM_111121514`) corre en los dos modos: el botón dice "Nueva Solicitud" en el alta y "Modificar Solicitud" con una afiliación cargada (`CargarDtsContrato()`). Cuando `PROC_NUEVA_SOLICITUD` devuelve `ERROR == ""`, pone `txtCodConfiguracion`, habilita Generar Certificado, entra en `if (!EDICION) {…}` (abre `#modal_solicitud`) y al final pone `NUEVA_SOLICITUD = true`. `limpiarFormulario()` vuelve `NUEVA_SOLICITUD` y `EDICION` a `false`.
- El contenedor `CP1_CONTROL_FORM_11258234` ya está visible en el alta: lo muestra `CargarClientedts()` vía `ocultarMostrarControles(true)`.

## Goals / Non-Goals

**Goals:**
- Que el alta pase por el mismo circuito (panel, validación, log) cambiando solo la condición de entrada y el punto donde se muestra el panel.

**Non-Goals:**
- Tocar eventos de control, la base, los webservices o Consulta Mostrador.
- Cambiar textos ("Datos de la modificación", mensajes de aviso, "Modificaciones registradas").

## Decisions

### D1. Condición: `PRJ_PLENITUD && (EDICION || NUEVA_SOLICITUD)`
`esModifRegistrable()` pasa a `existePrecompilador("PRJ_PLENITUD") && (EDICION || NUEVA_SOLICITUD)`.
- `NUEVA_SOLICITUD` ya existe y marca justo lo que hace falta: la solicitud se creó bien y tiene `COD_CONFIGURACION`. Se resetea en `limpiarFormulario()`, igual que `EDICION`.
- **Descartado: cambiar `EDICION`.** `GenerarCertificado()` la usa para decidir `PROC_CREAR_PRIMER_CUOTA` en el alta; tocarla rompe el alta.
- **Descartado: `$("#txtCodConfiguracion").val()` como condición.** Ese campo también se llena desde búsquedas (`BuscarCarnetCliente`) antes de que el flujo esté definido; la variable de estado es más precisa.
- Con esto, sin tocar nada más, la validación de `CONTROL_FORM_111121519_CLICK` y la grabación de `GenerarCertificado()` (rama `!esRenovacion`) cubren el alta. La renovación y los botones de edición no cambian: en el alta no se usan (confirmado por el desarrollador).

### D2. Mostrar el panel en el alta: dentro de `if (!EDICION) {…}` de `NuevaSolicitud()`
Se agrega `mostrarPanelModificacion()` en la rama `!EDICION` del éxito de `PROC_NUEVA_SOLICITUD`.
- Como `mostrarPanelModificacion()` evalúa `esModifRegistrable()`, la llamada tiene que quedar **después** de `NUEVA_SOLICITUD = true`, o hay que poner `NUEVA_SOLICITUD = true` antes. Se elige mover la llamada al final, justo después de `NUEVA_SOLICITUD = true`, envuelta en `if (!EDICION)`: así no se reordena código existente.
- **Solo en el alta:** en edición, `NuevaSolicitud()` ("Modificar Solicitud") también corre, y `mostrarPanelModificacion()` vaciaría la Causa y el N° Pedido que el usuario ya cargó. En edición el panel ya lo mostró `CargarDtsContrato()`.
- **Descartado: mostrarlo en `CargarClientedts()`** (al elegir el cliente). Ahí todavía no hay solicitud ni `COD_CONFIGURACION`, y Generar Certificado sigue deshabilitado.

### D3. Sin distinguir alta de modificación
No hay columna de operación en `LOG_MODIF_CONFIGS` (D1 del change anterior) y el cliente confirmó que no hace falta: si quiere distinguirlas, usa una Causa propia en `CAT_MENSAJE`.

### D4. Comentarios
Se actualiza el comentario de la región "Datos de la modificación" ("Se registran solo las modificaciones de una afiliación existente (EDICION)") para que diga que también se registra el alta. La línea anterior de `esModifRegistrable()` se reemplaza, no se comenta: es una condición de una línea, y el historial queda en el change.

## Risks / Trade-offs

- [`#modal_solicitud` se abre en el alta justo cuando aparece el panel] → El panel queda detrás del modal y se completa al cerrarlo; la validación está en Generar Certificado, no antes.
- [`btnRecupero` queda visible en el alta por `$("#btnRecupero").parent().show()` de `NuevaSolicitud()`, código previo a este change] → Con D1, si alguien lo presiona en un alta, solo pide Causa y N° Pedido. No se corrige acá.
- [Un alta cancelada después de crear la solicitud] → `limpiarFormulario()` pone `NUEVA_SOLICITUD = false` y oculta el panel; no se graba nada porque el log solo se graba en `GenerarCertificado()`.
- [Prueba en DESARROLLO] → Requiere `PRJ_PLENITUD` activo y que `PROC_NUEVA_SOLICITUD` funcione con datos de prueba. Si no se puede ejercitar, se verifica por revisión de código y en `PLENITUD_TEST`.

## Migration Plan

Solo JS: se publica al compilar. Rollback: volver `esModifRegistrable()` a `PRJ_PLENITUD && EDICION` y quitar la llamada de `NuevaSolicitud()`.
