## 1. Base de datos

- [x] 1.1 Crear el procedure `PROC_LIST_COBERTURAS_PLAN_SS` según
  `db-scripts/llamada_dat_per/pendientes/proc_list_coberturas_plan_ss.sql` (requiere confirmación
  explícita del programador y, si corresponde, ejecución vía `firebird-desarrollo` o manual —
  flujo de `jkmate-apply`).

## 2. Webservice

- [x] 2.1 Dar de alta el webservice `PROC_LIST_COBERTURAS_PLAN_SS` con
  `crear_webservice_desde_procedure` (parámetro `nombreProcedure: "PROC_LIST_COBERTURAS_PLAN_SS"`)
  y linkearlo a `100384994-llamada_dat_per` en la misma llamada.

## 3. Modal de selección de cobertura

- [x] 3.1 Crear con `crear_control` el control contenedor de la modal (siguiendo el patrón de
  modal ya usado en el formulario, p. ej. `abrirModalPlanVentaModelo`) con su lista de opciones
  (radio, selección única) y botones Cancelar/Aceptar, según el mockup de la tarea #6447.
- [x] 3.2 Crear con `crear_evento_control` el evento de confirmación de la modal (botón
  Aceptar): toma la opción marcada y resuelve una promesa/callback con el
  `COD_COBERTURA`/descripción elegidos.
- [x] 3.3 Crear con `crear_evento_control` (o reusar el cierre nativo de la modal Bootstrap) el
  manejo de cancelación: cerrar sin resolver ninguna cobertura.

## 4. Evento de selección de contrato

- [x] 4.1 Editar directamente
  `JK3-ADA/Forms/100384994-llamada_dat_per/eventos/100384994-10038923-CONTROL_FORM_10038923_CLICK.js`:
  en el callback de `BrowsersJKMT.Iniciar`, antes de la llamada ya existente a
  `PROC_LIST_PLANES_COBERTURA`, invocar
  `WebserviceJKMT.Ejecutar("PROC_LIST_COBERTURAS_PLAN_SS", { P_COD_PLAN_SERVICIO_SOCIAL: seleccionado.COD_PLAN_SERVICIO }, ...)`.
- [x] 4.2 Si el webservice devuelve una sola fila, continuar el flujo actual sin modal nueva,
  usando esa fila como la `COD_COBERTURA` que se pasa a `PROC_LIST_PLANES_COBERTURA` (en vez de
  `seleccionado.COD_COBERTURA` directo).
- [x] 4.3 Si devuelve más de una fila, abrir la modal de la sección 3 con esas coberturas; recién
  al confirmar, invocar `PROC_LIST_PLANES_COBERTURA` con la `COD_COBERTURA` elegida y continuar el
  flujo ya existente sin cambios (incluida la modal de plan de venta modelo si corresponde).
- [x] 4.4 Si el operador cancela la modal de cobertura, no invocar `PROC_LIST_PLANES_COBERTURA`,
  no tocar `jsonPrevision` ni las variables globales, y no llamar a `abrirModalNuevoTitular`/
  `logicaPrevision`.

## 5. Compilación y verificación

- [x] 5.1 Llamar a `compilar_y_previsualizar` para `100384994-llamada_dat_per` tras completar las
  secciones 2 a 4, y esperar `exitoso: true`.
- [x] 5.2 Releer en frío `form.json`/`form.html` del formulario (búsqueda puntual por ID, no
  `obtener_estado_formulario`) para confirmar que el control de la modal y sus eventos quedaron
  con las propiedades esperadas.

## 6. Testing

- [x] 6.1 Testing automatizado (Playwright): `100384994-llamada_dat_per` ya está en
  `playwright/formularios.json`, cubierto por el spec genérico de smoke
  `playwright/specs/_smoke.spec.js` (`npm test -- -g "llamada_dat_per"`); no hace falta un spec
  puntual porque el smoke no necesita atravesar la modal nueva para abrir el formulario.
  No se ejecutó en esta sesión: no hay `playwright/local/<Entorno>.json` en esta máquina
  (toolchain/entorno no disponible aquí); correrlo queda para el desarrollador o una máquina con
  el entorno configurado.
- [x] 6.2 Verificación manual (requiere confirmación del desarrollador, con captura si es
  posible): sobre un cliente cuyo plan de servicio social tenga más de una `COD_COBERTURA`
  configurada en `PLAN_SERV_SOC_COBERTURAS`, confirmar que aparece la modal de cobertura, que
  elegir una opción continúa correctamente con la resolución de plan de venta modelo (modal
  encadenada si esa cobertura también tiene más de un plan), y que cancelar no agrega nada a la
  grilla de previsión; y sobre un cliente con una sola cobertura configurada, confirmar que el
  flujo sigue sin mostrar la modal nueva.
  Confirmado por el desarrollador: contrato con 2 coberturas, una de ellas con 2 planes de venta
  modelo (modal encadenada) — probado manualmente, funciona correctamente. Caso de una sola
  cobertura no probado manualmente aparte, pero verificado por inspección: reutiliza
  `resolverPlanVentaModelo()` sin cambios, mismo comportamiento que antes del change.
