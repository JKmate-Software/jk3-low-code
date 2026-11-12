## Context

Motivo y alcance: ver `proposal.md`. Estado actual relevado en DESARROLLO (idéntico en Tepic según la
tarea #6622):

- `CATEGORIA_CC` (111746734) y `AGENDA_CC` (111746733) son SELECT AJAX (`COD_TIPO_CONTROL` 17).
  `CATEGORIA_CC` se llena con `PROC_GET_CAT_MENSAJE_PARAM(null, null, null, 1)` (categorías con
  `GESTION_COBRANZA = 1`); `AGENDA_CC` con `PROC_GET_AGENDA_EVENTOS_X_CAT(@COD_CAT_MENSAJE,
  @COD_USUARIO_ING, @COD_GESTOR)`, cuyos filtros carga `CATEGORIA_CC_ONSELECTITEM` en
  `JKSelectInstances["AGENDA_CC"].filtros`, dentro de un `if(value)`.
- `BTN_GUARDAR_CC_CLICK` llama a `PROC_GRABAR_MENSAJE_EVENTO` con `FECHA_EVENTO` y `FECHA_HORA_AGENDA` =
  hoy (sin hora), `FECHA_HASTA = moment($("#HASTA_CC").val(), "DD/MM/YYYY").format("YYYY-MM-DD")`
  (`"Invalid date"` si está vacío), sin `HORA_CC` (control 111746736, tipo 28), y con `alert` en los
  callbacks de error. El SP solo crea el `EVENTOS` si `COD_AGENDA > 0`.
  `FECHA_HASTA`/`FECHA_HORA_AGENDA` son `VARCHAR(18)` en el SP y `TIMESTAMP` en `EVENTOS` /
  `MENSAJES_CLIENTES`.
- `mostrarAgregarCC` (en `FORM_SCRIPTS`) solo alterna `DIV1`/`DIV2`; no limpia controles.
- Reporte `contactosCobranza`: datasource `PROC_GET_MENSAJESCLIE_X_CLIE` declara 11 columnas, sin `ALIAS`
  ni `CATEGORIA`; `Text10` (columna "Usuario") = `{PROC_GET_MENSAJESCLIE_X_CLIE.NOMBRE}` (= `C.NOMBRE`,
  el cliente); `Text8` usa `CATEGORIA` sin declararla. `PageHeaderBand1` (alto 2.8) tiene razón social y
  nombre de fantasía a la izquierda, `FECHA_HORA` a la derecha y el título centrado en y=1.8.
- El formulario no está tomado en esta instancia y DESARROLLO no tiene categorías con
  `GESTION_COBRANZA = 1` ni filas en `CAT_MENSAJE_AGENDA_EVENTOS`; su categoría 0 es "SISTEMA".

## Goals / Non-Goals

**Goals:**

- Corregir solo JS de dos eventos existentes y el JSON del reporte, sin tocar SPs, webservices ni
  estructura del formulario.

**Non-Goals:**

- Limpiar los campos del alta tras guardar, o validar campos obligatorios (no reportado).
- El `FECHA_HORA` de la derecha del encabezado del reporte (muestra la fecha del primer mensaje, no la de
  impresión): no reportado, queda igual.
- Corregir la causa de la categoría 2026 si resulta distinta (va a un change aparte).

## Decisions

### D1 — "Tiene valor" sin descartar 0

En `CATEGORIA_CC_ONSELECTITEM`, reemplazar `if(value)` por
`value !== null && value !== undefined && value !== ""`. Antes de evaluar, siempre
`JKSelectInstances["AGENDA_CC"].clean()` (mismo método que ya usa el formulario en `OBS_GUARDAR_CLICK`
para `OBS_CATEGORIA`/`OBS_GESTION`), así el cambio de categoría (o su borrado) deja la agenda vacía.

- Alternativa descartada: `if (value || value === 0)`: no cubre `"0"` si el control entrega string. La
  task de implementación registra con `console.log(typeof value, value)` qué tipo llega con la categoría
  0 y lo anota en el código; la condición elegida funciona con ambos.

### D2 — Fecha y hora en el guardado

En `BTN_GUARDAR_CC_CLICK`, leer `HASTA_CC` y `HORA_CC` en variables `let` y armar:

- `fechaBase` = `HASTA_CC` (`DD/MM/YYYY`) si tiene valor y es válida; si no, hoy.
- `FECHA_HASTA` = `fechaBase` + `HORA_CC` (`YYYY-MM-DD HH:mm`, o `YYYY-MM-DD` sin hora) **solo** si
  `HASTA_CC` tiene valor; si no, `undefined` (convención: nulos como `undefined`).
- `FECHA_HORA_AGENDA` = `fechaBase` + `HORA_CC` si hay hora; si no, `YYYY-MM-DD` de `fechaBase`.
- `FECHA_EVENTO` sigue siendo hoy.

`YYYY-MM-DD HH:mm` ocupa 16 caracteres (entra en `VARCHAR(18)`) y Firebird lo convierte a `TIMESTAMP`.
La hora se toma tal como la entrega `HORA_CC`, normalizada con `moment(hora, "HH:mm")`; la task registra
el formato real del control.

- Alternativa descartada: hora en `FECHA_EVENTO` (hoy + hora). El desarrollador definió que Hasta + Hora
  es el momento de la agenda.

### D3 — Mensajes de error

`alert(error)` → `BSAlert(error)` en ambos callbacks de error de `BTN_GUARDAR_CC_CLICK` (convención
`jk3-javascript-conventions`; el resto del formulario ya usa `BSAlert`). No se toca el resto del flujo
(`mostrarAgregarCC(true)` + recarga de `GRILLA_CC`).

### D4 — Reporte: reenlazar en vez de cambiar el SP

`PROC_GET_MENSAJESCLIE_X_CLIE` ya devuelve `ALIAS`: se agrega `ALIAS` (y `CATEGORIA`, que `Text8` ya
usa) a las columnas del datasource, `Text10` pasa a `{PROC_GET_MENSAJESCLIE_X_CLIE.ALIAS}`, y se agrega
en `PageHeaderBand1` un `StiText` `Text13` centrado debajo del título con
`Cliente: {PROC_GET_MENSAJESCLIE_X_CLIE.NOMBRE}` (la banda crece de 2.8 a 3.4; el título queda en y=1.8 y
el cliente en y=2.6). Como todas las filas son del mismo cliente, el valor de la primera fila de la
página es correcto.

- Alternativa descartada: banda de cabecera de grupo por cliente: agrega estructura para un reporte que
  es siempre de un cliente.

### D5 — Datos de prueba en DESARROLLO

Fixture descartable `db-scripts/consultageneralcliente/datos-prueba/contactos-cobranza-categoria-0.sql`:
marca la categoría 0 con `GESTION_COBRANZA = 1` y la vincula a la agenda pública 1 ("CENTRAL DE
SERVICIOS") en `CAT_MENSAJE_AGENDA_EVENTOS`. Reproduce exactamente el caso de Tepic (código 0); el
encabezado trae el `UPDATE`/`DELETE` inverso. Al ser una agenda pública, cualquier usuario de prueba la ve
en el primer bloque de `PROC_GET_AGENDA_EVENTOS_X_CAT`.

### D6 — Respaldo del reporte

`modificar_json_reporte` reemplaza el JSON completo. Antes, el JSON actual (`obtener_json_reporte`
1117492) se guarda en `db-scripts/consultageneralcliente/rollback/contactosCobranza-reporte-rollback.json`
para poder restaurarlo con la misma tool.

### D7 — Longitud de FECHA_EVENTO y FECHA_HASTA en el webservice

Encontrado al probar en DESARROLLO (4.2): `PROC_GRABAR_MENSAJE_EVENTO` (111121092) declara `FECHA_EVENTO` y
`FECHA_HASTA` como VarChar longitud 8 (estado previo, para revertir con `modificar_parametro_webservice`),
contra `VARCHAR(18)` en el SP. Se amplían a 18 con `modificar_parametro_webservice` (decisión del
desarrollador). Es la segunda causa del ticket: aun con la agenda elegida, el guardado fallaba.

- Alternativa descartada: mandar fechas de 8 caracteres solo desde este formulario: no admite la hora (D2)
  y deja el defecto para los demás consumidores.
- Alternativa descartada: change aparte: el vínculo con la agenda, objetivo del ticket, seguiría roto.

En el JS, `HORA_CC` llega del timepicker en 12 horas (`"4:10 PM"`), así que se parsea en modo estricto con
`["h:mm A", "hh:mm A", "H:mm", "HH:mm"]` en lugar de `"HH:mm"` (que perdía el PM). `value` de
`CATEGORIA_CC_ONSELECTITEM` llega como number (`0`), confirmado en ejecución.

### D8 — AGENDA_CC muestra el NOMBRE de la agenda

Encontrado en la verificación manual (8.1): `AGENDA_CC` usaba `CAMPO_DESC_DATASET = DESCRIPCION`, y en
DESARROLLO 117 de 134 agendas no tienen descripción (ninguna sin `NOMBRE`). La opción queda sin texto y con
alto 0, así que el usuario no la puede elegir y el seguimiento se graba sin evento. Se cambia a `NOMBRE`
con `modificar_control`, igual que los demás selectores de agenda del sistema (incluido `USUARIO_AGENDA` de
este formulario). Se pasan las 4 propiedades de dataset (si no, las no pasadas quedan en NULL). Estado
previo para revertir: `CAMPO_DESC_DATASET = DESCRIPCION`.

### D9 — AGENDA_CC sin filtro COD_GESTOR

Encontrado al probar en Tepic (6.1): `CATEGORIA_CC_ONSELECTITEM` cargaba `COD_GESTOR` desde
`$("#DatosCliente_Gestor").val()`, que es el **nombre** del gestor (`NOMBRE_GESTOR` de
`PROC_DATOS_PERSONAL_CLIENTES`), no su código. Con un cliente con gestor, `PROC_GET_AGENDA_EVENTOS_X_CAT`
falla por conversión a `INTEGER` (500 en `wsmetodo`) y `AGENDA_CC` queda vacío. En DESARROLLO no se vio
porque el cliente de prueba no tenía gestor. El SP usa `COD_GESTOR` solo para la columna de salida
`COD_AGENDA_GESTOR`, que el selector no usa. Se deja de mandar `COD_GESTOR` (línea vieja comentada).

- Alternativa descartada: mandar el código real (`COD_GESTOR` de `PROC_DATOS_PERSONAL_CLIENTES`):
  exige tocar `FORM_SCRIPTS` para guardarlo y no cambia qué agendas se listan.

## Risks / Trade-offs

- [Ampliar parámetros de un webservice compartido] → solo afectan el bloque `COD_AGENDA > 0` del SP; se
  prueba este formulario y se lista a los consumidores en el Impact del proposal.

- [Edición de un evento existente pierde código sin error] → escribir el código completo y releerlo en
  frío contra el original (regla del VFS); compilar y verificar el `.js` y `form.html`.
- [Formulario sin tomar: la escritura del `.js` se descarta en silencio] → tomarlo con
  `tomar_formulario_inspeccion` y confirmar `PROCESOS_SISTEMAS.COD_DESARROLLADOR` antes de editar.
- [`modificar_json_reporte` con JSON mal formado deja el reporte roto] → respaldo D6 y vista previa con
  `capturar_vista_previa_reporte` antes de cerrar.
- [El fixture altera la categoría "SISTEMA" de DESARROLLO] → revertirlo al terminar las pruebas con el
  inverso del encabezado.
- [La categoría 2026 tiene una segunda causa] → task de diagnóstico de solo lectura en tepic-test; si la
  causa está fuera de estos dos eventos, se documenta y se abre otro change.
