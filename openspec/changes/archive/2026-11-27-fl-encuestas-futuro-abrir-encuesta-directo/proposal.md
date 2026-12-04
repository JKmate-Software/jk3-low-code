**Tarea JKmate:** #7002 -- Encuestas Conformidad Futuro: abrir directo la encuesta en formulario_servicio_sepelios sin duplicar

## Why

En `abm/encuestasConfSerFut` el operador de FUTURO recorre los servicios de sepelio finalizados para
cargar la encuesta de conformidad con la familia. Hoy el botón de cada fila abre
`abm/funeraria_formularios_checklist`, y desde ahí el operador tiene que buscar y abrir la encuesta a
mano. Se necesita que el botón abra la encuesta del servicio directamente, sin duplicarla, y sin dejar
fijo en el código qué formulario es (cambia en cada cliente).

## What Changes

- Nueva configuración `CONFIGURACION_GENERAL` macro `ENCCONFSEP` (módulo `MOD_FUNERA`, tipo Entero,
  referencia `FORMULARIO_TEMA_ITEMS_CONFIG.COD_FORMULARIO`): define qué plantilla de formulario es la
  encuesta de conformidad. Se inicializa con la plantilla de macro `CONFSERV` si existe en la base.
- Nuevo SP `PROC_GET_ENCUESTA_CONF_SERV_SEP` (+ webservice homónimo): dado un servicio de sepelio,
  devuelve la encuesta a abrir. Si el servicio ya tiene una o más instancias de esa plantilla en
  `FORMULARIOS_SERV_SEPEL`, devuelve la más reciente (mayor `ORDEN`); si no tiene ninguna, la crea
  (vía `PROC_INS_FORMULARIO_SERV_SEPEL`, el mismo camino que usa hoy el formulario). Valida con el
  contrato `RESULTADO`/`MENSAJE_ERROR` (servicio inexistente, configuración vacía o inválida).
- `abm/encuestasConfSerFut`: el botón de la grilla abre en pestaña nueva
  `abm/formulario_servicio_sepelios` con la encuesta resuelta por el SP (en vez del checklist).
  Mantiene el seteo de sesión que ya hace hoy. Si falta la configuración, avisa con `BSAlert`.
- `abm/formulario_servicio_sepelios`: nuevo parámetro opcional de URL `ORIGEN`. Con
  `ORIGEN=encuestasConfSerFut`, Guardar y Cancelar cierran la pestaña en lugar de volver a
  `abm/funeraria_formularios_checklist`. Sin el parámetro, el comportamiento no cambia.
- `abm/formulario_servicio_sepelios`: corrección puntual en `cargarDataAnt()` (rama de encuesta
  existente sin respuestas): no indexar `resultados[0]` de `Get_Contrato_Ser_Sep_Prenecesidad` sin
  verificar que haya filas. Hoy esa rama rompe en servicios sin contrato de prenecesidad, y es la rama
  por la que va a entrar siempre la encuesta abierta desde `encuestasConfSerFut`.

`abm/funeraria_formularios_checklist` no se modifica.

## Capabilities

### New Capabilities
- `formulario_servicio_sepelios/salida-segun-origen`: a dónde vuelve el formulario de checklist del
  servicio al guardar o cancelar, según desde dónde se abrió.

### Modified Capabilities
- `encuestas_conf_ser_fut/consulta-servicios-sepelio`: el botón de la grilla deja de abrir el
  checklist y abre directamente la encuesta de conformidad configurada, sin duplicarla.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/1125813956-encuestasConfSerFut/` (ya tomado): `abrirServicioSepelio()` en
    `eventos/1125813956-FORM_SCRIPTS.js`.
  - `JK3-ADA/Forms/100385004-formulario_servicio_sepelios/` (**hay que tomarlo**, hoy no está en
    checkout): eventos `GUARDAR_CLICK` (control 100381280), `CANCELAR_CLICK` (control 100381281) y
    `FORM_SCRIPTS` (`cargarDataAnt()`, nueva función de salida). Es un formulario compartido por
    todos los clientes de Funeraria: el cambio queda detrás del parámetro `ORIGEN`.
- **Tools MCP**: `crear_webservice_desde_procedure` (webservice `PROC_GET_ENCUESTA_CONF_SERV_SEP`
  linkeado a 1125813956), `compilar_y_previsualizar` de ambos formularios. Los eventos existentes se
  editan en su `.js`; no se crean controles ni eventos nuevos.
- **Cambios de BD**: sin cambios de esquema. Un `INSERT` de catálogo en `CONFIGURACION_GENERAL` y un
  SP nuevo, en `db-scripts/encuestas_conf_ser_fut/pendientes/`. Ningún objeto existente se modifica
  (`PROC_INS_FORMULARIO_SERV_SEPEL` se reutiliza tal cual), así que no aplica `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas**: webservice `PROC_GET_ENCUESTA_CONF_SERV_SEP` en
  `dependencias/dependencias.json` de `encuestasConfSerFut` (lo linkea la tool de alta).
- **Por cliente**: en cada base, revisar `ENCCONFSEP` en Configuración general. Si la plantilla de
  la encuesta no tiene macro `CONFSERV`, queda vacía y el botón avisa hasta que se configure.
