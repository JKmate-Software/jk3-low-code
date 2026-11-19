## 1. Base de datos

- [x] 1.1 Crear el procedure `PROC_LIST_PLANES_COBERTURA` según
  `db-scripts/llamada_dat_per/pendientes/proc_list_planes_cobertura.sql` (requiere confirmación
  explícita del programador y, si corresponde, ejecución vía `firebird-escritura` o manual —
  flujo de `jkmate-apply`).

## 2. Webservice

- [x] 2.1 Dar de alta el webservice `PROC_LIST_PLANES_COBERTURA` con
  `crear_webservice_desde_procedure` (parámetro `nombreProcedure: "PROC_LIST_PLANES_COBERTURA"`)
  y linkearlo a `100384994-llamada_dat_per` en la misma llamada.

## 3. Modal de selección de plan de venta modelo

- [x] 3.1 Crear con `crear_control` el control contenedor de la modal (siguiendo el patrón de
  modal ya usado en el formulario, p. ej. la que abre `abrirModalNuevoTitular`) con su lista de
  opciones (radio, selección única) y botones Cancelar/Aceptar, según el mockup de la tarea
  #6428.
- [x] 3.2 Crear con `crear_evento_control` el evento de confirmación de la modal (botón
  Aceptar): toma la opción marcada y resuelve una promesa/callback con el
  `COD_PLAN_VENTA_MODELO`/`PLAN_VENTA_MODELO` elegido.
- [x] 3.3 Crear con `crear_evento_control` (o reusar el cierre nativo de la modal Bootstrap) el
  manejo de cancelación: cerrar sin resolver ningún plan.

## 4. Evento de selección de contrato

- [x] 4.1 Editar directamente
  `JK3-ADA/Forms/100384994-llamada_dat_per/eventos/100384994-10038923-CONTROL_FORM_10038923_CLICK.js`:
  en el callback de `BrowsersJKMT.Iniciar`, antes de armar `jsonPrevision`, invocar
  `WebserviceJKMT.Ejecutar("PROC_LIST_PLANES_COBERTURA", { COD_COBERTURA: seleccionado.COD_COBERTURA }, ...)`.
- [x] 4.2 Si el webservice devuelve una sola fila, continuar el flujo actual sin modal, usando esa
  fila como `COD_PLAN_VENTA_MODELO`/`PLAN_VENTA_MODELO` (mismo comportamiento que hoy).
- [x] 4.3 Si devuelve más de una fila, abrir la modal de la sección 3 con esas opciones; recién al
  confirmar, armar `jsonPrevision`, actualizar `GRIDPREVISION` y las variables
  `COD_COBERTURA_PREV`/`COD_PLAN_VENTA_MODELO_PREV`/`COD_CONFIGURACION_SS`/`ORDEN_SS`/
  `COD_CLIENTE_SS`/`COD_CLIENTE_NUEVO_SS`, y continuar con `abrirModalNuevoTitular`/
  `logicaPrevision` según `PARENTESCO`, igual que el flujo actual.
- [x] 4.4 Si el operador cancela la modal, no tocar `jsonPrevision` ni las variables globales, y no
  llamar a `abrirModalNuevoTitular`/`logicaPrevision`.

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
- [x] 6.2 Verificación manual (requiere confirmación del desarrollador, con captura si es
  posible): sobre un cliente cuya cobertura tenga más de un `COD_PLAN_VENTA_MODELO` configurado
  en `COBERTURA_PLAN_MODELO`, confirmar que aparece la modal, que elegir una opción continúa el
  alta con ese plan, y que cancelar no agrega nada a la grilla de previsión; y sobre un cliente
  con un solo plan configurado, confirmar que el flujo sigue sin mostrar la modal. Confirmado por
  el desarrollador con documento 2YE0F20M7 (2 planes); se corrigieron en el camino el nombre del
  parámetro del webservice (`P_COD_COBERTURA`, no `COD_COBERTURA`) y el orden
  ocultarSeleccion/modal.show en `abrirModalPlanVentaModelo`.
