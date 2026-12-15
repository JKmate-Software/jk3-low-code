**Tarea JKmate:** #6199 -- Alta masiva de inicio de mantenimiento de criptas con primer cargo proporcional (TK 69365)
**Ticket JKmate:** #69365

## Why

El cliente (Tepic) probó el alta masiva de mantenimiento de criptas (change archivado
`amo-alta-masiva-mantenimiento-criptas`) y devolvió cinco observaciones:
- los filtros de fecha de construcción le sobran;
- cargar el primer cargo fila por fila es lento, porque siempre lo redondea (918,75 → 919);
- al abrir la consulta general del cliente después de generar aparece un alert "error" varias veces;
- la consulta muestra la configuración con el precio anual (1575) y el 01/01/2027, en vez de lo que
  generó (919 desde el 01/06/2026), y eso no coincide con lo que muestra el alta individual;
- "Iniciar el año siguiente" vacía la grilla y después "Generar" pide buscar de nuevo, así que no se
  entiende qué hace.

## What Changes

- **Filtros:** se quitan `FILTRO_FECHA_CONS_DESDE` y `FILTRO_FECHA_CONS_HASTA` del formulario. Los
  parámetros del SP quedan (son opcionales) y el JS deja de mandarlos.
- **Primer cargo en serie:** se agregan el input `PRIMER_CARGO_SERIE` y el botón
  `BTN_APLICAR_PRIMER_CARGO`, que copian el importe a la columna `PRIMER_CARGO` de todas las filas
  de la grilla. Después se puede seguir editando cada fila.
- **Redondeo:** `PROC_LIST_CRIPTAS_INI_MANT` (v4) sugiere el primer cargo redondeado a entero.
- **Configuración igual al alta individual:** con primer cargo, `PROC_INS_MANT_CRIPTAS_MASIVO` (v4)
  graba en `CONFIG_CUOTAS_PERIODICAS` `FECHA_INICIO` = fecha de inicio elegida (día 1) e `IMPORTE` =
  primer cargo. El precio anual sigue en `CONFIG_CUOTAS_PER_FECHAIMPORTE` desde el 01/01 del año
  siguiente, así que la cuota anual no cambia. Sin primer cargo ("Iniciar el año siguiente") queda
  como hoy: 01/01 y precio anual.
- **Corrección de datos:** un script corrige las configuraciones que ya generó el alta masiva
  (`FECHA_INICIO` e `IMPORTE` desde su cuota 1).
- **"Iniciar el año siguiente":** si cambian la casilla, la plantilla o la fecha de inicio y había
  una búsqueda cargada, la búsqueda se repite sola con los mismos filtros en vez de vaciar la grilla.
  La leyenda de la casilla muestra la fecha concreta ("empieza el 01/01/2027, sin primer cargo").
- **Alert "error" en la consulta general:** diagnóstico manual en Tepic para identificar qué
  webservice falla. La corrección se define con ese dato y puede ir a otro change.

## Capabilities

### New Capabilities
- (ninguna)

### Modified Capabilities
- `mantenimiento_criptas/alta-masiva-mantenimiento-criptas`: cambian los requisitos de búsqueda (sin
  filtro de fecha de construcción y repetición automática), del primer cargo (redondeo a entero y
  carga en serie) y del alta (fecha de inicio e importe de la configuración con primer cargo).

## Impact

- **Formulario:** `JK3-ADA/Forms/111741704-mantenimiento_criptas` (`abm/mantenimiento_criptas`):
  - eventos `111741704-FORM_SCRIPTS.js` y `111741704-FORM_onLoad.js`;
  - los change de `PLANTILLA` y `CHK_INICIAR_ANIO_SIGUIENTE`;
  - el click nuevo de `BTN_APLICAR_PRIMER_CARGO`.
- **Tools MCP:**
  - `eliminar_control` (`FILTRO_FECHA_CONS_DESDE`, `FILTRO_FECHA_CONS_HASTA`);
  - `crear_control` (`PRIMER_CARGO_SERIE`, `BTN_APLICAR_PRIMER_CARGO`);
  - `crear_evento_control`;
  - `compilar_y_previsualizar`.
- **Base de datos** (sin cambios de esquema), en `db-scripts/mantenimiento_criptas/pendientes/`:
  - `PROC_LIST_CRIPTAS_INI_MANT-v4.sql`: misma firma, cambia la lógica interna;
  - `PROC_INS_MANT_CRIPTAS_MASIVO-v4.sql`: misma firma, cambia la lógica interna;
  - `UPD_CONFIG_MANT_CRIPTAS_MASIVO.sql`: `UPDATE` de corrección de datos.
- **Consumidores** (`JKMT_DONDE_SE_USA`, 2026-10-13):
  - `PROC_LIST_CRIPTAS_INI_MANT` → webservice homónimo → `abm/mantenimiento_criptas` (`FORM_SCRIPTS`).
    Riesgo MEDIO: cambia la lógica interna con la misma firma.
  - `PROC_INS_MANT_CRIPTAS_MASIVO` → webservice homónimo → `abm/mantenimiento_criptas`
    (`FORM_SCRIPTS`). Riesgo MEDIO: cambia la lógica interna con la misma firma.
  - No hay otros consumidores.
- **Otros sistemas:** `abm/consultageneralcliente` (1002011519) va a mostrar fecha e importe nuevos
  para las configuraciones del alta masiva. No se modifica. Su alert "error" queda en diagnóstico.
- **Dependencias:** no hay nuevas en `dependencias/dependencias.json`, porque los webservices ya
  están linkeados.
