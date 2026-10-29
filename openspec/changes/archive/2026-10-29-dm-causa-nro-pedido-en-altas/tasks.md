## 1. Preparación

- [x] 1.1 Leer `JK3-ADA/Forms/111161007-generacion_servicios_sociales/AGENTS.md` y confirmar que `eventos/111161007-FORM_SCRIPTS.js` está montado y coincide con la versión vigente en la BD (formulario tomado). Verificación: `esModifRegistrable()`, `NuevaSolicitud()` y `NUEVA_SOLICITUD = true` se encuentran en el archivo.
- [x] 1.2 Confirmar en `PROCESOS_SIS_CONTROL_EVENTOS` (mayor `COD_PROC_SIST_CTRL_EVENTO` de `COD_PROCESO_SISTEMA_CONTROL = 111121519`) que `CONTROL_FORM_111121519_CLICK` sigue llamando a `validarDatosModificacion()` antes de `GenerarCertificado()`. Verificación: el SELECT devuelve ese código; si cambió, parar y revisar el design.

## 2. JS de Generación de Servicios Sociales (111161007)

- [x] 2.1 En `eventos/111161007-FORM_SCRIPTS.js`, cambiar `esModifRegistrable()` a `existePrecompilador("PRJ_PLENITUD") && (EDICION || NUEVA_SOLICITUD)` y actualizar el comentario de la región "Datos de la modificación" (design D1, D4). Verificación: relectura en frío de la región.
- [x] 2.2 En `NuevaSolicitud()`, rama de éxito de `PROC_NUEVA_SOLICITUD`, justo después de `NUEVA_SOLICITUD = true`, agregar `if (!EDICION) mostrarPanelModificacion();` (design D2). Verificación: relectura en frío de `NuevaSolicitud()`; la llamada queda dentro del `if (ERROR == "")` y no se ejecuta en edición.
- [x] 2.3 Relectura en frío del `FORM_SCRIPTS.js` completo contra el original (mismo largo ± las líneas agregadas; ninguna función perdida, en especial `GenerarCertificado()`, `limpiarFormulario()` y la región "Datos de la modificación").
- [x] 2.4 `compilar_y_previsualizar` de 111161007 (`exitoso: true`) y relectura fresca de `form.json` buscando `PANEL_DATOS_MODIF`, `ddlCausaModif` y `txtNroPedidoModif` (siguen dentro de `CP1_CONTROL_FORM_11258234`).

## 3. Testing automatizado (Playwright)

- [x] 3.1 ~~`generacion_servicios_sociales` (111161007) ya está en `playwright/formularios.json`: lo cubre el smoke genérico. Correr `npm test -- -g "generacion_servicios_sociales"` (toolchain según `playwright/README.md`, sin `npm install` en `playwright/`). Verificación: verde. Es smoke: no valida el alta ni el log.~~ **Anulada** (2026-10-29, decisión del desarrollador: ignorar el smoke). Corrido igual: falló con `$ is not defined` y `Maximum call stack size exceeded`, errores que no pasan por el código del change (el ritual no presiona "Nueva Solicitud"); sin línea base anterior.

## 4. Verificación manual (Plenitud, `PRJ_PLENITUD` activo)

Cada ítem requiere confirmación del desarrollador (captura o descripción de lo visto).

- [x] 4.1 Alta: elegir cliente → el panel no se ve; "Nueva Solicitud" → se ve `PANEL_DATOS_MODIF` con Causa sin seleccionar y N° Pedido vacío.
- [x] 4.2 Alta: Generar Certificado con Causa o N° Pedido vacío → aviso "Complete Causa y N° de Pedido…" y no se genera nada.
- [x] 4.3 Alta: Generar Certificado con ambos cargados → el alta termina bien y hay exactamente una fila nueva en `LOG_MODIF_CONFIGS` con el `COD_CONFIGURACION` del alta (`SELECT` por `firebird-desarrollo`); aparece en Consulta Mostrador › Contactos › Titular actual.
- [x] 4.4 Edición: cargar una afiliación, completar Causa y N° Pedido, presionar "Modificar Solicitud" → los valores se conservan; Generar Certificado graba una fila como antes.
- [x] 4.5 Renovación sobre afiliación existente con ambos campos vacíos → renueva sin aviso y sin fila (sin regresión de D11).
- [x] 4.6 Instalación sin `PRJ_PLENITUD`: alta completa sin panel ni validación.
