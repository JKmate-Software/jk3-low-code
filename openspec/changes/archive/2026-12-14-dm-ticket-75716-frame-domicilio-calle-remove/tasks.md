## 1. Preparación

- [x] 1.1 Tomar `abm/frame_domicilios` (100384968, hoy "SOLICITUD APROBADA") con `jkmate-form-checkout` y verificar que aparece montado en `JK3-ADA/Forms/100384968-frame_domicilios/` con su `AGENTS.md`
- [x] 1.2 Leer `AGENTS.md` del frame y ubicar en `eventos/` el `.js` del evento de formulario tipo 1030 (vigente en BD: ID 171243); verificar que contiene `function inicializarCamposArevalo` y `function inicializarCamposArgentina`

## 2. Implementación

- [x] 2.1 En `inicializarCamposArevalo`, reemplazar `$(FrameContenido + "#FDomicilio_ddlcalle").parent().hide();` por `.parent().remove();`, dejando la línea original comentada con fecha y referencia al tk 75716 (convención: no borrar código); verificar releyendo el `.js` en frío que el resto del archivo quedó idéntico (mismo largo salvo las líneas tocadas)
- [x] 2.2 Mismo cambio en `inicializarCamposArgentina`; verificar igual que 2.1
- [x] 2.3 `compilar_y_previsualizar` del frame (100384968), esperar `exitoso: true` y verificar en la BD que la versión vigente del evento 1030 (mayor `COD_PROCESO_SISTEMA_EVENTO`) contiene `FDomicilio_ddlcalle").parent().remove()` en las dos funciones y ya no `FDomicilio_ddlcalle").parent().hide()` fuera del bloque `PRJ_COLOMBIA`
- [x] 2.4 Compilar Clientes (1111111486) y Clientes Resumido (1000110360) para que embeban el JS nuevo del frame. Como no están tomados, `compilar_y_previsualizar` lo rechaza: se compilan con `SELECT ... FROM PROC_COMPILAR_HTML_JS_ABM(<cod>)` por `firebird-desarrollo` (indicación del desarrollador) y se verifica que `PROCESOS_SISTEMAS.JAVASCRIPT` contenga el comentario `tk 75716`

## 3. Verificación

- [x] 3.1 En DESARROLLO, en Clientes, abrir un cliente cuyo domicilio tenga `COD_CALLE` poblado (buscar uno con `SELECT FIRST 5 ... FROM DOMICILIOS WHERE COD_CALLE IS NOT NULL`), cambiar la calle por texto y grabar; verificar con un `SELECT COD_CALLE, CALLE, DIRECCION FROM DOMICILIOS WHERE COD_DOMICILIO = ...` que `CALLE` tiene el texto nuevo y `COD_CALLE` es NULL, y que al reabrir se ve la calle nueva
- [x] 3.2 Mismo flujo con un domicilio sin `COD_CALLE` y con el alta de un domicilio nuevo; verificar que la calle se graba
- [x] 3.3 Verificar en consola del navegador que al abrir y grabar el domicilio no hay errores JS (el `selectItem` de `FDomicilio_ddlcalle` en `JKSelectInstances` no debe fallar con el control eliminado)

## 4. Testing automatizado (Playwright)

- [x] 4.1 Clientes (`clientes`) y Clientes Resumido (`clientes_resumido`) ya están en `playwright/formularios.json`: el smoke genérico los cubre, sin spec nuevo. Correr `npm test -- -g "[^_a-z](clientes|clientes_resumido) abre" --project=DESARROLLO` (`-g "clientes"` agarra otros formularios) (toolchain aparte, ver `playwright/README.md`) y verificar verde. El smoke no valida el guardado de la calle: eso queda en 3.1-3.3

## 5. Verificación manual y despliegue

- [x] 5.1 Verificación manual con el desarrollador (captura o descripción explícita): el escenario de 3.1 en Clientes; queda confirmado por el desarrollador
- [x] 5.2 Dejar listado para el pase a LA NATURALEZA: subir el frame y recompilar los formularios contenedores que use el cliente (al menos Clientes y Clientes Resumido; el frame se embebe al compilar, ver proposal.md - Impact)
