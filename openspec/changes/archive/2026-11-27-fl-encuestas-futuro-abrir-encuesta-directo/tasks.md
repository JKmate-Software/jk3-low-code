# Tasks

## 1. Base de datos (DESARROLLO)

- [x] 1.1 Aplicar `db-scripts/encuestas_conf_ser_fut/pendientes/01-config-encuesta-conformidad.sql`
      (INSERT de catálogo de la macro `ENCCONFSEP` en `CONFIGURACION_GENERAL`) tras la confirmación
      explícita del desarrollador. Verificar con un `SELECT` por `firebird-desarrollo` que existe una
      sola fila `MACRO = 'ENCCONFSEP'`, `MODULO = 'MOD_FUNERA'`, `TIPO_DATO = 'Entero'` y
      `VALOR_ENTERO = 26` (plantilla `CONFSERV` de DESARROLLO).
- [x] 1.2 Aplicar `db-scripts/encuestas_conf_ser_fut/pendientes/02-proc-get-encuesta-conf-serv-sep.sql`
      (SP nuevo `PROC_GET_ENCUESTA_CONF_SERV_SEP`, requiere 1.1). Verificar contra un servicio de
      prueba sin encuesta: la primera llamada devuelve `RESULTADO = 1`, `ES_NUEVA = 1` y un
      `COD_FORM_HIST_SERV_SEP`; la segunda devuelve el mismo código con `ES_NUEVA = 0`, y
      `FORMULARIOS_SERV_SEPEL` queda con una sola fila para ese servicio y `COD_FORMULARIO = 26`. Con
      `P_COD_SERVICIO_SEPELIO` inexistente devuelve `RESULTADO = 0` y no inserta nada.

## 2. Webservice

- [x] 2.1 `crear_webservice_desde_procedure` con `nombreProcedure: PROC_GET_ENCUESTA_CONF_SERV_SEP`
      linkeado a `formId: 1125813956`. Verificar con `consultar_parametros_webservice` el nombre real
      del parámetro registrado (esperado `P_COD_SERVICIO_SEPELIO`) y que el webservice aparece en
      `JK3-ADA/Forms/1125813956-encuestasConfSerFut/dependencias/dependencias.json`.

## 3. abm/encuestasConfSerFut (1125813956)

- [x] 3.1 Reescribir `abrirServicioSepelio()` en `eventos/1125813956-FORM_SCRIPTS.js` según el diseño
      (decisión 3): flag contra doble click, `window.open('', '_blank')` en el click, llamada a
      `PROC_GET_ENCUESTA_CONF_SERV_SEP` con `WebserviceJKMT.Ejecutar`, `BSAlert` + cierre de la
      pestaña ante `callbackError`, `RESULTADO != 1` o respuesta vacía, el mismo seteo de sesión que
      hoy (`SERVICIO_SELECCIONADO`, `PCOD_SERVICIO_SEPELIO`, `PCOD_EXTINTO`, `CODIGO`, `NOMBRE_CLI`,
      `NOMBRE_EXT`) y navegación de la pestaña a `/abm/formulario_servicio_sepelios` con `macro`,
      `COD_SERVICIO_SEPELIO`, `COD_FORMULARIO`, `COD_FORM_HIST_SERV_SEP`,
      `DESCRIPCION` (`encodeURIComponent`), `INCLUIR_SERVICIOS_SEPELIOS` y `ORIGEN=encuestasConfSerFut`.
      Escribir el archivo completo y releerlo en frío contra el original: el resto de las funciones
      del `FORM_SCRIPTS` tienen que quedar intactas.
- [x] 3.2 `compilar_y_previsualizar` del 1125813956, esperar `exitoso: true` y verificar con una lectura
      fresca de `form.html` que contiene `PROC_GET_ENCUESTA_CONF_SERV_SEP` y
      `ORIGEN=encuestasConfSerFut`, y que ya no contiene `funeraria_formularios_checklist`.

## 4. abm/formulario_servicio_sepelios (100385004)

- [x] 4.1 Pedirle al desarrollador que tome el checkout de 100385004 y verificar que aparece
      `JK3-ADA/Forms/100385004-formulario_servicio_sepelios/`. Leer su `AGENTS.md` antes de tocar nada.
- [x] 4.2 En `eventos/100385004-FORM_SCRIPTS.js`: agregar `salirDelFormulario()` (decisión 4:
      `ORIGEN === 'encuestasConfSerFut'` -> `window.close()` con respaldo a
      `/abm/funeraria_formularios_checklist`; sin `ORIGEN`, navegación al checklist como hoy) y, en la
      rama de instancia existente sin respuestas de `cargarDataAnt()`, verificar `resultados.length > 0`
      antes de leer `COD_CONTRATO` de `Get_Contrato_Ser_Sep_Prenecesidad` (decisión 5). Escribir el
      archivo completo (unos 35.000 caracteres: comparar con el original línea por línea fuera de
      los dos bloques tocados) y releerlo en frío.
- [x] 4.3 Editar los eventos existentes `GUARDAR_CLICK` (control 100381280, dentro del callback de
      `BSAlert`) y `CANCELAR_CLICK` (control 100381281) para que llamen a `salirDelFormulario()` en
      lugar de `location.href = '/abm/funeraria_formularios_checklist'`. Releer ambos `.js` en frío:
      el resto de `GUARDAR_CLICK` (`Actualizar_Fec_Form_Ser_Sep`, `FRAMEFORMGEN_guardarResultados` y
      el código comentado) tiene que quedar igual.
- [x] 4.4 `compilar_y_previsualizar` del 100385004, esperar `exitoso: true` y verificar con una lectura
      fresca de `form.html` que contiene `salirDelFormulario` y la guarda `resultados.length > 0` de la
      rama existente de `cargarDataAnt()`.

## 5. Testing con Claude in Chrome (DESARROLLO)

No se corrió con Claude in Chrome (extensión no conectada): lo probó el desarrollador a mano en DESARROLLO y confirmó que funciona OK (2026-11-27).

- [x] 5.1 Desde `abm/encuestasConfSerFut`, en un servicio sin encuesta: el botón "servicio" abre en
      pestaña nueva `formulario_servicio_sepelios` con la encuesta "CONFORMIDAD DEL SERVICIO" sin
      respuestas, nombre de cliente y fallecido cargados, y sin errores en la consola. Guardar con
      respuestas: aparece el aviso y la pestaña se cierra. Volver a presionar el botón: abre la misma
      instancia (mismo `COD_FORM_HIST_SERV_SEP` en la URL) con las respuestas guardadas, y
      `FORMULARIOS_SERV_SEPEL` sigue con una sola fila para ese servicio.
- [x] 5.2 Cancelar la encuesta abierta desde encuestas: la pestaña se cierra y no se guardan
      respuestas.
- [x] 5.3 Servicio con dos instancias de la plantilla (la segunda agregada desde
      `abm/funeraria_formularios_checklist`): el botón abre la de mayor `ORDEN`.
- [x] 5.4 Servicio sin filas en `SERVICIOS_SEPELIOS_CONTRATOS`: la encuesta abre sin `TypeError` en
      la consola y con las variables del servicio precargadas (`PROC_GET_VALORES_VARIABLE`).
- [x] 5.5 Regresión del circuito de Funeraria: abrir una encuesta desde
      `abm/funeraria_formularios_checklist` (sin `ORIGEN`), guardar y cancelar: en ambos casos vuelve
      al checklist en la misma pestaña, como antes.

## 6. Verificación manual

Confirmado por el desarrollador 2026-11-27: con `ENCCONFSEP` vacía aparece la alerta. Valor restaurado a 26.

- [x] 6.1 Con el desarrollador: dejar vacía `ENCCONFSEP` desde Configuración general, presionar el
      botón en `encuestasConfSerFut` y confirmar que aparece el `BSAlert` pidiendo configurarla y que no
      queda ninguna pestaña abierta. Después, restaurar el valor 26. Confirmar con una captura o una
      descripción de lo que se vio.

## 7. Testing automatizado (Playwright)

Corrido 2026-11-27 con `--project=PLENITEST`: 1 passed cada uno, exit 0.

- [x] 7.1 `encuestasConfSerFut` y `formulario_servicio_sepelios` ya están en
      `playwright/formularios.json`: el smoke genérico (`playwright/specs/_smoke.spec.js`) los cubre y
      no hace falta un spec nuevo. Correr `npm test -- -g "encuestasConfSerFut"` y
      `npm test -- -g "formulario_servicio_sepelios"` y verificar que ambos quedan en verde.

## Workflow follow-up

- Archivar el change con `jkmate-archive` (sincroniza `encuestas_conf_ser_fut/consulta-servicios-sepelio`
  y crea `formulario_servicio_sepelios/salida-segun-origen`).
- En el pase a FUTURO S.A.: aplicar los dos scripts por migraciones y revisar `ENCCONFSEP` en
  Configuración general (si su encuesta no tiene macro `CONFSERV`, queda vacía hasta configurarla).
