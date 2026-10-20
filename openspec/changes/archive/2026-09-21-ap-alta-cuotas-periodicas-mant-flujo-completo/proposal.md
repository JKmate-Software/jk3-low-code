## Why

El formulario `alta_cuotas_periodicas_mant` (proceso `111741591`, `abm/alta_cuotas_periodicas_mant`)
**nunca generó un registro productivo**. El SP `PROC_INSERT_CONFIG_MANT` marca todo lo que crea con
`DESCRIPCION = 'SOL.' || <nombre cliente>`, y en `CONFIG_CUOTAS_PERIODICAS` no hay ni un registro con
ese prefijo sobre 17.487 filas: todas vienen del Delphi `FichaCuotasPeriodicas`.

La causa es de alcance, no de bugs sueltos. Hoy la **plantilla** es la única puerta de entrada al
alta y de ella sale el `COD_CAT_CUOTA_PERIODICA`, pero hay **20 categorías en
`CAT_CUOTAS_PERIODICAS` contra solo 4 plantillas en `PLANTILLAS_CUOTAS_PERIODICAS`**. El formulario
alcanza 4 de 20 categorías, y las cuatro más usadas en producción no tienen plantilla:
`GRAMA SIN DISEÑO (NO USAR)` (3.794 configs), `GRAMA CRUZ NORMAL` (3.172), `GRAMA CORAZON DOBLE`
(2.502), `GRAMA CRUZ PEDESTAL` (2.263). Sin poder elegir la categoría, el operador no puede dar de
alta el caso real y vuelve al Delphi.

Se suma que en Honduras el cliente que paga el mantenimiento puede no tener ninguna relación con los
titulares de la propuesta, y hoy el formulario deriva el cliente de la propuesta sin alternativa.

## What Changes

- **Categoría seleccionable** (el desbloqueo principal): control combo nuevo `COD_CAT_CUOTA_PERIODICA`
  alimentado por el webservice ya existente `PROC_GET_CAT_CUOTAS_PERIODICAS` (COD `100081085`). La
  plantilla la precarga, el operador puede cambiarla, y el cambio recalcula importe y servicios —
  equivalente a `DbCodCatCuotaPeriodicaClick` del Delphi (`FichaCuotasPeriodicas.pas:1123`).
  `PROC_INSERT_CONFIG_MANT` recibe el parámetro nuevo y resuelve `COALESCE(param, el de la plantilla)`.
- **Cliente como paso propio, solo donde aplica**: browser de clientes independiente
  (`get_clientes_x_nombre_o_doc`, COD `111244`) visible cuando la instalación lo habilita. El
  formulario pasa a trabajar con un **cliente efectivo**: el cliente ingresado si lo hay, y si no el
  primer titular de la propuesta.
- **El cliente que paga no filtra la búsqueda de propuesta**: la propuesta se sigue buscando con el
  frame `FRAME_BUSCADOR_PROP`, que ya acepta las dos entradas (por número de propuesta o por
  titular) y siempre devuelve una propuesta. El cliente del bloque de cliente nunca se le pasa como
  filtro. El `Dlg.SqlWhere := ''` que el Delphi fuerza bajo `{$IFDEF PRJ_HONDURAS}`
  (`FichaCuotasPeriodicas.pas:2185`) no tiene equivalente acá: allá es el mismo diálogo el que queda
  filtrado, y acá son dos búsquedas distintas.
- **Reorganización visual en siete paneles**, siguiendo el orden en que trabaja el operador:
  búsqueda (propuesta y cliente, uno al lado del otro) → datos de la propuesta → datos del cliente →
  antecedentes → ingreso del operador → medio de cobro → confirmación.
- **Vendedor**: pasa a ser un combo `COD_VENDEDOR` alimentado por `PROC_GET_VENDEDORES_ACT` (solo
  vendedores activos). Donde la instalación lo habilita queda vacío y habilitado; donde no, se
  precarga desde la propuesta y queda deshabilitado, como hoy.
- **Fecha de inicio separada de la primera cuota**: control nuevo `FECHA_INICIO`, editable y
  precargado con la fecha del día, que es el que se persiste en
  `CONFIG_CUOTAS_PERIODICAS.FECHA_INICIO`. `FECHA_PRIMER_CUOTA` pasa a informativo de solo lectura.
- **Alta sin propuesta**, donde la instalación lo habilita. `CONFIG_CUOTAS_PERIODICAS.COD_PROPUESTA`
  es nullable y 338 de los 17.487 registros históricos no la tienen. Hoy
  `FRAME_BUSCADOR_PROP_Callback` lo corta con `BSAlert("El registro no cuenta con una propuesta
  asociada")`.
- **Control anti-duplicado por cliente**: SP nuevo `PROC_GET_CONFIG_X_CLIENTE` para llenar
  `GRILLA_CUOTAS` cuando no hay propuesta. Sin esto, el camino sin propuesta —el más propenso a
  duplicar, porque nada lo ata a un contrato— se queda justamente sin la verificación previa que hoy
  da `PROC_GET_CONFIG_X_PROPUESTA`.
- **Configuración de variantes centralizada**: un único objeto `CFG_ALTA_CUOTAS` en `FORM_SCRIPTS`
  resuelve los tres comportamientos anteriores leyendo `existePrecompilador("PRJ_HONDURAS")` una sola
  vez, en lugar de repartir el chequeo por los eventos. Habilitar el mismo comportamiento en otra
  instalación pasa a ser una línea.
- **`DESCRIPCION_CUOTA` deja de descartarse**: hoy el operador la completa y el SP la ignora,
  escribiendo `'SOL.' || NOMBRE`. Pasa a ser parámetro del SP y se persiste tal cual se ingresó.
- **`IMPORTE` pasa a solo lectura**: es informativo, lo resuelve la categoría.
- **Vencimiento a fin de mes, explícito**: el SP calcula hoy `FECHA_VENCIMIENTO` con
  `CAMPO_CALCULO_FECHA_VENCIMIENTO` / `PRIMER_VENCIMIENTO` / `REDONDEO_FIN_MES` y acto seguido lo
  descarta, reasignando `FECHA_CUOTA = FIRSTDAY(fecha_ing)`, `FECHA_HASTA = LASTDAY(fecha_ing)` e
  insertando `FECHA_VENCIMIENTO := FECHA_HASTA`. Se confirma mes calendario completo como la regla
  real y se elimina el cálculo muerto.
- **Mes de la primera cuota, por instalación**: con `PRJ_HONDURAS` la primera cuota es la del mes
  siguiente a `FECHA_INICIO`; sin él, la del mismo mes, como hasta ahora. El SP resuelve la variante
  leyendo `TABLA_PRECOMPILADORES` y el formulario la refleja en `FECHA_PRIMER_CUOTA`.
- **Medio de cobro del cliente correcto**: se toma siempre del cliente efectivo. Hoy el JS llama
  `FRAME_MODCOBRO_AsignarCliente(seleccionado2.COD_CLIENTE)` con el titular de la propuesta; con
  cliente separado eso daría de alta el mantenimiento a nombre de una persona y le debitaría a otra
  sin ningún aviso. Además se aprovecha `COD_MEDIO_COBRO_CLIENTE`, que
  `PROC_GET_CONTRATO_X_PROPUESTA` ya devuelve y el JS hoy descarta con `$("#COD_MEDIO_COBRO").val('')`
  (el Delphi sí lo usa, `FichaCuotasPeriodicas.pas:870`).
- **Historial de precios**: el alta pasa a registrar también `CONFIG_CUOTAS_PER_FECHAIMPORTE`
  (`COD_CONFIGURACION` + `FECHA_DESDE` + `IMPORTE`), como hace `AccionGuardar` en el Delphi.

Fuera de alcance: gastos fijos (`GASTOS_FIJOS_CUOTAS_PERIODICAS`) y cotitulares
(`CONFIG_CUOTA_PER_CLIENTES`, hoy comentado dentro del SP). Ninguna de las 20 categorías tiene
`CON_COTITULARES = 1`, así que no bloquea el flujo. Tampoco se filtra
`GRAMA SIN DISEÑO (NO USAR)` del combo: `CAT_CUOTAS_PERIODICAS` no tiene ningún campo de
baja/vigencia y excluirla exigiría cambio de esquema.

## Capabilities

### New Capabilities

- `alta_cuotas_periodicas_mant/alta-cuota-periodica-mantenimiento`: el alta en sí — secuencia
  cliente → propuesta → plantilla → categoría → vendedor → medio de cobro, resolución del cliente
  efectivo, qué campos son de entrada y cuáles informativos, y qué persiste
  `PROC_INSERT_CONFIG_MANT` (`CONFIG_CUOTAS_PERIODICAS`, `CUOTAS_PERIODICAS_SERVICIOS`,
  `CUOTAS_PERIODICAS`, `CONFIG_CUOTAS_PER_FECHAIMPORTE`, `MENSAJES_CLIENTES`).
- `alta_cuotas_periodicas_mant/variantes-por-instalacion`: cómo el formulario adapta su
  comportamiento según la instalación mediante `CFG_ALTA_CUOTAS` (`clienteSeparado`,
  `vendedorEditable`, `propuestaOpcional`), y qué comportamiento rige cuando los flags están
  apagados.
- `alta_cuotas_periodicas_mant/control-duplicados-cuota-cliente`: la verificación previa que evita
  cargarle dos veces la misma cuota al mismo cliente, por propuesta
  (`PROC_GET_CONFIG_X_PROPUESTA`) o por cliente (`PROC_GET_CONFIG_X_CLIENTE`) según el camino.

### Modified Capabilities

Ninguna: no existen specs previas para `alta_cuotas_periodicas_mant` bajo `openspec/specs/`.

## Impact

### Código / formulario afectado

`JK3-ADA/Forms/111741591-alta_cuotas_periodicas_mant/`

| Archivo | Cambio |
|---|---|
| `eventos/111741591-FORM_SCRIPTS.js` (evento 1030) | Define `CFG_ALTA_CUOTAS`; reescribe `FRAME_BUSCADOR_PROP_Callback` para resolver cliente efectivo y dejar de pisar cliente/vendedor/medio de cobro |
| `eventos/111741591-FORM_ONLOAD.js` (evento 1000) | Aplica los flags: visibilidad del bloque de cliente, estado del vendedor, readonly de `IMPORTE` |
| `eventos/111741591-1117410543-PLANTILLA_ONSELECTITEM.js` (control `1117410543`, evento 24) | Precarga la categoría además del importe |
| `eventos/111741591-1117410545-BTN_GENERAR_CLICK.js` (control `1117410545`, evento 2) | Envía `COD_CAT_CUOTA_PERIODICA` y `DESCRIPCION`; valida según flags |
| Evento nuevo del combo de categoría (tipo 24) | Recalcula importe/servicios al cambiar categoría |
| Evento nuevo del browser de clientes | Resuelve cliente efectivo y dispara medio de cobro |

### Tools MCP para el cambio estructural

`form.json` y `form.html` son de solo lectura; se regeneran al compilar.

- `crear_control`: combo de categoría, browser de clientes, browser de vendedor, contenedor del
  bloque de cliente.
- `modificar_control`: `IMPORTE` (`1117410549`) a solo lectura; `DESCRIPCION_CUOTA` (`1117410544`)
  pasa de `LONGITUD: 0` a longitud 50 para respetar `CONFIG_CUOTAS_PERIODICAS.DESCRIPCION VARCHAR(50)`
  (Firebird aborta con *string truncation*, no trunca en silencio, y el error llegaría crudo al
  operador por el `alert(error)` del evento); `VENDENDOR` (`1117410534`) según `vendedorEditable`.
- `crear_evento_control`: eventos del combo de categoría y de los browsers nuevos.
- `compilar_y_previsualizar` al cierre de cada tanda, con relectura en frío de `form.json`/`form.html`
  buscando el `ID` puntual.

### Cambios de BD

Sin cambios de esquema (ninguna tabla se crea ni se altera). Dos objetos de programa, ambos como
script en `db-scripts/alta_cuotas_periodicas_mant/pendientes/`, a la espera de confirmación explícita
del desarrollador:

| Objeto | Tipo | Detalle |
|---|---|---|
| `PROC_INSERT_CONFIG_MANT` | Modificación | Parámetros nuevos `COD_CAT_CUOTA_PERIODICA` y `DESCRIPCION`; salidas nuevas `RESULTADO`/`MENSAJE_ERROR` con todas las validaciones previas a la primera escritura; `COD_PROPUESTA` admite NULL; inserta en `CONFIG_CUOTAS_PER_FECHAIMPORTE`; se elimina el cálculo muerto de `FECHA_VENCIMIENTO` |
| `PROC_GET_CONFIG_X_CLIENTE` | Creación | Selectable, input `COD_CLIENTE_ING INTEGER`. Misma forma de salida que `PROC_GET_CONFIG_X_PROPUESTA` para no tocar las columnas de `GRILLA_CUOTAS`, pero con `LEFT JOIN` sobre `TIPOS_COMPROBANTES` y `MONEDAS`: el SP existente usa `INNER JOIN`, que ocultaría toda config sin comprobante de factura — lo contrario de lo que se busca en un control anti-duplicado |

**Riesgo de consumidores (`JKMT_DONDE_SE_USA`)**: `PROC_INSERT_CONFIG_MANT`, consultado tanto como
procedimiento como webservice, devuelve **un único consumidor**: `abm/alta_cuotas_periodicas_mant`,
función `BTN_GENERAR_CLICK`, control `BTN_GENERAR` — el propio formulario de este change. Agregar
parámetros de entrada clasifica **riesgo ALTO** por tabla; el mitigante es que ese único consumidor se
actualiza en este mismo change y no hay terceros afectados. `PROC_GET_CONFIG_X_CLIENTE` es nuevo, sin
consumidores previos.

**Bomba latente detectada, no corregida**: cuando `COD_MEDIO_COBRO` llega NULL, el SP crea uno con
`PROC_INSERT_MEDIOS_COBROS_API(COD_CLIENTE, COALESCE(COD_ZONA_COBRANZA_X_DEFECTO, 10), '')`. Esa
`COD_ZONA_COBRANZA_X_DEFECTO` sale de `CAT_CUOTAS_PERIODICAS`: 5 de las 20 categorías la tienen
NULL, y la zona de cobranza `10` no existe en Honduras, así que para esas 5 el camino apunta a una
zona inexistente. Hoy queda tapado porque el JS valida que haya medio de cobro antes de llamar. El
literal `10` queda sin tocar y registrado como tarea aparte; este change solo agrega una validación
que corta el alta antes de crear el medio de cobro inválido (ver `design.md`, Open Question 3).

### Dependencias a declarar en `dependencias/dependencias.json`

Hoy el archivo está **vacío** (`webservices`, `browsers` y `reportes` en `[]`) pese a que los eventos
ya consumen objetos. Se declaran las preexistentes no registradas y las nuevas, mostrando la tabla y
pidiendo confirmación explícita antes de linkear:

| Objeto | Tipo | Situación |
|---|---|---|
| `PROC_INSERT_CONFIG_MANT` | webservice | Ya se usa, sin declarar |
| `ws_plantilla_cuota_per_x_cod` | webservice | Ya se usa, sin declarar |
| `PROC_GET_IMPORTE_X_CAT_CUO` | webservice | Ya se usa, sin declarar |
| `PROC_GET_CONFIG_X_PROPUESTA` | webservice | Ya se usa, sin declarar |
| `PROC_GET_CONTRATO_X_PROPUESTA` | browser | Ya se usa, sin declarar |
| `PROC_GET_CAT_CUOTAS_PERIODICAS` (COD `100081085`) | webservice | Existe; se linkea |
| `PROC_GET_CONFIG_X_CLIENTE` | webservice | Nuevo; se crea y linkea |
| `get_clientes_x_nombre_o_doc` (COD `111244`) | browser | Existe; se linkea |
| `PROC_GET_PROPUESTAS_FAC` (COD `1123910`) | browser | Se linkeó, pero quedó **sin uso**: la propuesta se sigue buscando con el frame (ver `design.md`, Decisión 8) |
| `brwVendedoresXNombre` (COD `100201069`) | browser | Se linkeó, pero quedó **sin uso**: el vendedor pasó a combo sobre `PROC_GET_VENDEDORES_ACT` (ver `design.md`, Decisión 9) |
| `PROC_GET_VENDEDORES_ACT` | webservice | Nuevo; alimenta el combo de vendedor |
