# Design

## Context

Cómo abre hoy `abm/funeraria_formularios_checklist` (100385010) una encuesta de
`abm/formulario_servicio_sepelios` (100385004):

- **Instancia existente** (`verForm()` en su `FORM_SCRIPTS`): navega con `macro`,
  `COD_SERVICIO_SEPELIO`, `COD_FORMULARIO`, `COD_FORM_HIST_SERV_SEP`, `DESCRIPCION` e
  `INCLUIR_SERVICIOS_SEPELIOS`, tomados de `Get_Formularios_Ser_Sep` (`PROC_GET_FORMULARIOS_SEPELIO`).
- **Agregar una nueva** (control 100381362, browser `buscarFormularioTemas`): navega con
  `COD_FORM_HIST_SERV_SEP=0`. Al cargar, `cargarDataAnt()` del destino llama a `InsertarCabHisSerSep`
  (`PROC_INS_FORMULARIO_SERV_SEPEL`), que inserta otra fila en `FORMULARIOS_SERV_SEPEL` con
  `ORDEN = MAX + 1`. Por eso abrir siempre con `0` duplicaría la encuesta cada vez.
- El destino toma de sesión `PCOD_SERVICIO_SEPELIO`, `NOMBRE_CLI`, `NOMBRE_EXT`, `PCOD_EXTINTO` y
  `CODIGO` (`FORM_ONLOAD`). `abrirServicioSepelio()` de `encuestasConfSerFut` ya los deja seteados,
  así que el checklist no aporta nada más que la URL y no hace falta tocarlo.
- `GUARDAR_CLICK` y `CANCELAR_CLICK` del destino navegan siempre a
  `/abm/funeraria_formularios_checklist`.
- Rama "instancia existente sin respuestas" de `cargarDataAnt()`: indexa `resultados[0].COD_CONTRATO`
  de `Get_Contrato_Ser_Sep_Prenecesidad` (`PROC_GET_CONTRATOS_SERV_SEPELIO`) sin verificar filas, y ese
  SP no devuelve filas si el servicio no tiene contrato. La rama de alta (`COD_FORM_HIST_SERV_SEP=0`)
  sí lo verifica.

## Goals / Non-Goals

**Goals:**
- Resolver en la base, en una sola llamada, qué instancia abrir (o crearla), así JS no decide nada y
  no hay duplicados al reabrir.
- Que la plantilla sea configurable por cliente con el mecanismo estándar.

**Non-Goals:**
- Mostrar en la grilla de `encuestasConfSerFut` si la encuesta ya está cargada.
- Impedir que desde el checklist se agreguen más instancias de la misma plantilla.
- Cambiar el contenido de la encuesta o el guardado del motor `FRAMEFORMGEN_*`.

## Decisions

### 1. Configuración en `CONFIGURACION_GENERAL` macro `ENCCONFSEP`
Fila nueva: `MODULO = 'MOD_FUNERA'`, `TIPO_DATO = 'Entero'`, `TABLA_REFERENCIA =
'FORMULARIO_TEMA_ITEMS_CONFIG'`, `CAMPO_REFERENCIA = 'COD_FORMULARIO'`, `CAMPO_MUESTRA =
'DESCRIPCION'`, `ETIQUETA = 'Formulario encuesta conformidad servicio'`. Se edita desde la pantalla de
Configuración general como el resto de los parámetros.
- `VALOR_ENTERO` inicial = la plantilla de macro `CONFSERV` si existe (en DESARROLLO, 26); si no, nulo.
  Así el mismo script sirve en cualquier base y el cliente solo ajusta si su encuesta es otra.
- `COD_CONFIGURACION = MAX + 1`, no `GEN_CONFIGURACION_GENERAL`: en DESARROLLO el generador está en
  9200 y ya hay filas cargadas a mano hasta 11003, así que `GEN_ID` podría chocar con la PK.
- El `INSERT ... SELECT ... WHERE NOT EXISTS` por `MACRO` (que tiene `UK_CONFIGURACION_GENERAL`) lo
  hace idempotente.
- Alternativa descartada: una columna flag en `FORMULARIO_TEMA_ITEMS_CONFIG`. Es un `ALTER` de una
  tabla compartida y no garantiza que haya una sola plantilla marcada.

### 2. SP `PROC_GET_ENCUESTA_CONF_SERV_SEP` que resuelve o crea la instancia
Firma: `P_COD_SERVICIO_SEPELIO INTEGER` -> `COD_FORMULARIO`, `MACRO`, `DESCRIPCION`,
`INCLUIR_SERVICIOS_SEPELIOS`, `COD_FORM_HIST_SERV_SEP`, `ES_NUEVA`, `RESULTADO`, `MENSAJE_ERROR`.
- Lo invoca la app directo (webservice), así que usa el contrato `RESULTADO`/`MENSAJE_ERROR` para sus
  validaciones con `IF` (servicio nulo o inexistente, configuración vacía o inválida). Sin `WHEN ... DO`.
- Busca `FIRST 1` en `FORMULARIOS_SERV_SEPEL` por servicio y plantilla, con `COD_FORM_HIST_SERV_SEP`
  no nulo, `ORDER BY ORDEN DESC` (si hay varias, la más reciente; lo normal es una sola).
- Si no hay, llama a `PROC_INS_FORMULARIO_SERV_SEPEL` (el mismo SP que usa el formulario al dar de
  alta), así la fila queda igual que una creada desde el checklist.
- Se llama `PROC_GET_` aunque pueda insertar: lo que hace para quien lo llama es "dame la encuesta de
  este servicio", y el alta es un detalle para garantizar que exista. 31 caracteres.
- Alternativa descartada: buscar la instancia desde JS (con `Get_Formularios_Ser_Sep`) y abrir con `0`
  si no hay. `PROC_GET_FORMULARIOS_SEPELIO` también da de alta las plantillas de la cobertura, mezcla
  responsabilidades, y deja la decisión en el cliente, entre dos llamadas.

### 3. Pestaña abierta antes de la llamada asincrónica
`abrirServicioSepelio()` abre la pestaña vacía en el mismo click (`window.open('', '_blank')`), después
llama al webservice y guarda la sesión, y al final le asigna la URL (`ventana.location.href`). Si algo
falla, cierra esa pestaña y muestra `BSAlert`. Abrir la pestaña recién dentro del callback del
webservice la expone al bloqueador de ventanas emergentes del navegador. Un flag local evita que dos
clicks seguidos disparen dos llamadas.

### 4. Parámetro `ORIGEN` en `formulario_servicio_sepelios`
Función nueva `salirDelFormulario()` en `FORM_SCRIPTS`: con `ORIGEN === 'encuestasConfSerFut'` hace
`window.close()` y, si la pestaña sigue abierta (el navegador no lo permitió), navega al checklist.
Sin el parámetro, navega al checklist como hoy. `GUARDAR_CLICK` (en el callback de `BSAlert`) y
`CANCELAR_CLICK` llaman a esa función. Un parámetro con nombre de origen, en lugar de un `VOLVER=<url>`
genérico, evita abrir una redirección arbitraria por URL.

### 5. Guarda de filas en `cargarDataAnt()`
En la rama de instancia existente sin respuestas, antes de leer `COD_CONTRATO` se verifica
`resultados.length > 0`, igual que en la rama de alta. Si no hay contrato, se llama a
`cargarVariables(NUM_SOLICITUD_FORMATO)` directo. Desde ahora esta es la rama de entrada de toda
encuesta nueva abierta desde `encuestasConfSerFut` (el SP ya la creó, `COD_FORM_HIST_SERV_SEP != 0`).

## Risks / Trade-offs

- [Formulario compartido por todos los clientes de Funeraria] -> Todo cambio de comportamiento queda
  detrás de `ORIGEN`. La guarda de filas solo evita un `TypeError` y no cambia el resultado cuando hay
  contrato. El smoke de Playwright de 100385004 se corre igual.
- [La instancia se crea al abrir, aunque el operador cancele] -> Es el mismo comportamiento que hoy
  tiene el alta desde el checklist. La instancia queda sin `FECHA` en `FORMULARIOS_HIST_SERV_SEP`
  (`LLENADO = 0` en el checklist) y se reutiliza la próxima vez, así que no se acumulan.
- [`window.close()` bloqueado por el navegador] -> Solo funciona en pestañas abiertas por script, que
  es el caso de `encuestasConfSerFut`. Si falla, se navega al checklist como respaldo.
- [Base sin plantilla `CONFSERV`] -> `ENCCONFSEP` queda vacía y el botón avisa con el mensaje del SP
  hasta que se configure. Se avisa en el pase a cada cliente.

## Migration Plan

1. Aplicar en DESARROLLO, en orden, `01-config-encuesta-conformidad.sql` y
   `02-proc-get-encuesta-conf-serv-sep.sql` (`db-scripts/encuestas_conf_ser_fut/pendientes/`).
2. Alta del webservice y cambios de JS en ambos formularios, compilar.
3. En cada cliente (FUTURO en su pase): aplicar los scripts por migraciones y revisar `ENCCONFSEP` en
   Configuración general.

Rollback: los dos scripts traen en el encabezado el `DELETE`/`DROP` inverso. El JS vuelve a la
versión anterior del evento (cada cambio genera una versión nueva en `PROCESOS_SIS_CONTROL_EVENTOS` /
`PROCESOS_SISTEMAS_EVENTOS`).
