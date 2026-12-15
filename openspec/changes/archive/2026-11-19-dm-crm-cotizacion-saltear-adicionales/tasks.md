## 1. Preparación

- [x] 1.1 Pedirle al desarrollador que tome `abm/crm_cotizacion_productos` (111741626) en el IDE y verificar que
      aparece montado en `JK3-ADA/Forms/111741626-crm_cotizacion_productos/` con `AGENTS.md` y
      `eventos/111741626-FORM_SCRIPTS.js`. Leer el `AGENTS.md` del formulario
- [x] 1.2 Comparar el `FORM_SCRIPTS.js` montado con la versión de mayor `COD_PROCESO_SISTEMA_EVENTO` en
      `PROCESOS_SISTEMAS_EVENTOS` y verificar que coinciden (hay cambios del 2026-11-18)

## 2. Dependencia

- [x] 2.1 Linkear el webservice `PROC_GET_DATOS_CONFIG_CRM` (111741820) con `linkear_webservice_formulario` al
      formulario 111741626 y verificar que figura en `listar_webservices_del_formulario` y en
      `dependencias/dependencias.json`

## 3. Evento FORM_SCRIPTS

- [x] 3.1 Agregar en `111741626-FORM_SCRIPTS.js` una función que, dado el `cod_configuracion`, ejecute
      `PROC_GET_DATOS_CONFIG_CRM`, valide que haya filas (si no, `BSAlert` y cortar), guarde
      `planSeleccionado` y `grupoFamiliarDatos` con la estructura de la spec y, en el callback del último
      guardado, navegue a `/abm/crm_paso3`. Agregar un comentario fechado que apunte a `guardarSesiones()` de
      `crm_cotizacion_adicionales`
- [x] 3.2 Modificar `seleccionarPlan(cod_configuracion)`: si `CRMPLNADI` está activa, seguir yendo a adicionales
      (sin cambios); si no, llamar a la función de 3.1
- [x] 3.3 Escribir el `.js` completo y releerlo en frío contra el original: verificar que solo cambió
      `seleccionarPlan` y se sumó la función nueva, sin pérdida de código

## 4. Compilación

- [x] 4.1 `compilar_y_previsualizar` del formulario 111741626, esperar `exitoso: true` y verificar en una lectura
      fresca de la BD (`PROCESOS_SISTEMAS_EVENTOS`, mayor `COD_PROCESO_SISTEMA_EVENTO`) que el FORM_SCRIPTS vigente
      tiene el código nuevo

## 5. Testing

- [x] 5.1 ~~Testing automatizado (Playwright): `crm_cotizacion_productos` ya está en `playwright/formularios.json`
      y tiene `playwright/specs/crm_cotizacion_productos.spec.js`; correr `npm test -- -g "crm_cotizacion_productos"`
      y verificar que pasa (smoke de carga, sin regresión). El flujo cotizar → seleccionar → paso3 depende de
      la macro y de datos de cotización, así que no se agrega a ese spec~~
      **Anulada por el desarrollador (2026-11-19).** El smoke genérico falla al cargar con
      `No se encontró el contenedor: divShowStep` (`crearStepperConfigurado` en `inicializarValores`), código que
      este change no toca; el spec puntual (`selSucursal` oculto) pasa.
- [x] 5.2 Testing con Claude in Chrome, con `CRMPLNADI` activa (estado actual de DESARROLLO): cotizar, hacer clic
      en "Seleccionar" y verificar que va a `crm_cotizacion_adicionales` con el `cod_configuracion`
      (verificado a mano por el desarrollador el 2026-11-19: cotiza y va a adicionales)
- [x] 5.3 Testing con Claude in Chrome, con `CRMPLNADI` apagada (la apaga y la restaura el desarrollador desde
      la configuración del sistema, fuera de este change): cotizar con titular más un integrante, hacer clic en
      "Seleccionar" y verificar que llega a `crm_paso3` con contrato `#<cod_configuracion>`, nombre del plan, monto
      y los integrantes cargados
      (verificado a mano por el desarrollador el 2026-11-19: llega a paso3 con los datos correctos)
- [x] 5.4 Verificación manual (confirmación del desarrollador, con captura): con `CRMPLNADI` apagada, que el
      stepper de paso3 no confunda al usuario. Si sí, registrarlo como change aparte (fuera de alcance)
      (confirmado por el desarrollador el 2026-11-19, sin captura: el stepper queda bien así, no hace falta change)
