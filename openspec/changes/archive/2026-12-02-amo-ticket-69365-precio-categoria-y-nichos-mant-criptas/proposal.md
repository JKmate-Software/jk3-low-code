**Tarea JKmate:** #6970 -- Alta masiva de mantenimiento de criptas: precio por categoría y textos para nichos (TK 69365)
**Ticket JKmate:** #69365 -- Campo de construcción en criptas y año

## Why

El alta masiva de mantenimiento (`abm/mantenimiento_criptas`) graba sus configuraciones con
`USAR_PRECIOS_CATEGORIA = 0`. Así, las cuotas de los años siguientes salen de un precio guardado en
la propia configuración (`CONFIG_CUOTAS_PER_FECHAIMPORTE`). El resto de los mantenimientos de Tepic
(unos 3000, criptas y nichos, del alta individual) usa `USAR_PRECIOS_CATEGORIA = 1` y cobra el
importe de la categoría (`CAT_CUOTAS_SERVICIOS.IMPORTE`). Hoy las dos fuentes dan 1575. Si Tepic
sube el mantenimiento, las altas masivas no toman el aumento, y no hay un proceso vigente que se lo
cargue. El riesgo quedó documentado en el design del primer change ("Precio congelado").

La validación del ticket (`docs/explorations/69365-estado-construccion-criptas-validacion.md`)
confirmó en `tepic-or-test` que los nichos (parcelas de 30 × 30, jardines "MODULO" con números
romanos) ya aparecen en la búsqueda y pagan el mismo 1575. Pero la pantalla y sus mensajes hablan
solo de "criptas", y el pedido original es para criptas y nichos.

Además, en Tepic la búsqueda no devuelve candidatas. Desde el ajuste de octubre el formulario no
manda `P_FECHA_CONS_DESDE`/`P_FECHA_CONS_HASTA`, el servidor de webservices les asigna una fecha en
vez de `NULL`, y `PROC_LIST_CRIPTAS_INI_MANT` descarta todas las criptas. Verificado el 2026-12-01:
directo en la base, 390 candidatas en JORDAN; por la pantalla (`wsmetodo`), `Table` vacía, aun con
los números de ubicación cargados.

## What Changes

- `PROC_INS_MANT_CRIPTAS_MASIVO` (v5): graba `USAR_PRECIOS_CATEGORIA = 1`, igual que el alta
  individual. El primer cargo proporcional sigue saliendo de la lista de precios. Las cuotas de los
  años siguientes pasan a cobrar el importe de la categoría, como el resto de los mantenimientos.
  Lo demás no cambia (fechas, importe de la configuración, cuota 1, aviso en `MENSAJES_CLIENTES`).
- `PROC_LIST_CRIPTAS_INI_MANT` (v5): ignora `P_FECHA_CONS_DESDE` y `P_FECHA_CONS_HASTA`, que se
  conservan en la firma por el webservice. Aprobado por Andres Pelaez el 2026-12-01.
- Corrección de datos: un `UPDATE` pasa a `USAR_PRECIOS_CATEGORIA = 1` las configuraciones activas
  que ya generó el alta masiva (2 en `tepic-or-test`), con su rollback.
- Textos "cripta" → "cripta o nicho":
  - motivos de exclusión de `PRV_GET_CRIPTA_INI_MANT` (v3);
  - mensajes de `FORM_SCRIPTS`;
  - títulos de `PANEL_CRIPTAS` y `GRILLA_CRIPTAS`.

  No cambian los IDs de controles, los nombres de los SP ni el nombre del proceso, ni el texto del
  aviso en `MENSAJES_CLIENTES`, porque los scripts de corrección y rollback identifican las altas
  masivas por ese texto.

**Supuesto no confirmado (Andres Pelaez no respondió):** Tepic actualiza el precio del
mantenimiento en el importe de la categoría (`CAT_CUOTAS_SERVICIOS.IMPORTE`). Lo respalda que todos
los mantenimientos existentes usan esa fuente. La tarea #6199 pedía la lista de precios como fuente
del importe anual; este change la mantiene solo para el primer cargo.

## Capabilities

### New Capabilities
- (ninguna)

### Modified Capabilities
- `mantenimiento_criptas/alta-masiva-mantenimiento-criptas`:
  - la búsqueda y los mensajes cubren criptas y nichos;
  - el alta graba `USAR_PRECIOS_CATEGORIA = 1` y se corrigen las ya generadas;
  - el proceso anual cobra las cuotas siguientes con el importe de la categoría.

## Impact

- **Formulario:** `JK3-ADA/Forms/111741704-mantenimiento_criptas` (`abm/mantenimiento_criptas`):
  - evento `eventos/111741704-FORM_SCRIPTS.js` (solo textos de `BSAlert`/`BSConfirm`);
  - propiedad `TITULO` de `PANEL_CRIPTAS` y `GRILLA_CRIPTAS`.
- **Tools MCP:** `modificar_control` (`TITULO`) y `compilar_y_previsualizar`.
- **Base de datos** (sin cambios de esquema), en `db-scripts/mantenimiento_criptas/pendientes/`:
  - `PROC_INS_MANT_CRIPTAS_MASIVO-v5.sql`: misma firma, cambia la lógica interna;
  - `PRV_GET_CRIPTA_INI_MANT-v3.sql`: misma firma, cambian los textos de `MOTIVO`;
  - `UPD_USAR_PRECIOS_CAT_MANT_MASIVO.sql`: `UPDATE` de corrección de datos;
  - `PROC_LIST_CRIPTAS_INI_MANT-v5.sql`: misma firma, cambia la lógica (ignora las fechas de
    construcción).
- **Consumidores** (`JKMT_DONDE_SE_USA`, 2026-11-26):
  - `PROC_INS_MANT_CRIPTAS_MASIVO` → webservice homónimo → `abm/mantenimiento_criptas`
    (`FORM_SCRIPTS`). Riesgo MEDIO: cambia la lógica interna con la misma firma.
  - `PRV_GET_CRIPTA_INI_MANT`: `JKMT_DONDE_SE_USA` no devuelve consumidores (no lo llama ningún
    webservice). Por dependencia lo usan `PROC_LIST_CRIPTAS_INI_MANT` y
    `PROC_INS_MANT_CRIPTAS_MASIVO`, del mismo formulario. Riesgo MEDIO: misma firma, cambia el texto
    de `MOTIVO`, que el formulario muestra tal cual.
  - `PROC_LIST_CRIPTAS_INI_MANT` (2026-12-01) → webservice homónimo → `abm/mantenimiento_criptas`
    (`FORM_SCRIPTS`). Riesgo MEDIO: cambia la lógica interna con la misma firma.
- **Otros sistemas:**
  - el proceso anual de cuotas (`GENERAR_CUOTAS_PERIODICAS`) cobra las configuraciones del alta
    masiva con el importe de la categoría, como las demás. No se modifica.
  - `abm/consultageneralcliente` no cambia.
- **Tepic:** los scripts se aplican en DESARROLLO por este flujo. En Tepic los corre el
  desarrollador a mano, como en los changes anteriores.
- **Dependencias:** no hay nuevas en `dependencias/dependencias.json`.
