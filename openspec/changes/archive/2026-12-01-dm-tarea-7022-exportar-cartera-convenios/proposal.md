**Tarea JKmate:** #7022 -- Facturación de convenios: botón para exportar cartera (formato compatible con importación)

## Why

Ramón Oviedo necesita mandarle a cada entidad de convenio el detalle de la deuda a cobrar, en un archivo que después
la entidad devuelve con lo pagado y que el formulario de Facturación de convenios
(`111161005-facturacion_convenio_fact_individual`) importa para conciliar. Hoy no hay forma de exportar la cartera, y la
importación solo lee CSV. Además, la grilla de cuotas `GRILLA_SOLAPA_CUOTAS` no muestra datos: la carga al Actualizar
se desactivó por rendimiento, y los radios `LISTAR_TODOS`/`SOLO_TILDADOS`, que deberían cargarla, fallan por un
error de JavaScript.

## What Changes

- Botón nuevo **"Exportar cartera"** (habilitado tras Actualizar). Descarga un `.xlsx` con la cartera del `GENERADOR`
  actual (`ListarSemiFiltroTempFactConv`), con el mismo layout de 9 columnas que lee `PROC_IMP_CSV_SEMI_FACT_CONV`:
  una fila por cuota, `FECHA` = vencimiento y las tres claves de cruce (certificado, nro. documento, código externo 2).
- La importación (`ARCHIVO_CSV_CHANGE`) acepta también **`.xlsx`**: lo lee con SheetJS y lo normaliza al CSV `;` que
  espera `ImportarCSVsemiFactConv`, con fecha `YYYY-MM-DD` e importe con punto decimal. El CSV se sigue aceptando como
  hoy.
- Botón nuevo **"Ver cuotas"** junto a los radios. Carga `GRILLA_SOLAPA_CUOTAS` a demanda desde
  `ListarSemiFiltroTempFactConv` y marca las cuotas tildadas. Actualizar sigue sin cargar la grilla.
- Corrección de `LISTAR_TODOS_CHANGE` y `SOLO_TILDADOS_CHANGE`: le pasan los datos a `seleccionarItems`, que hoy
  recibe `undefined` y corta el callback. `SOLO_TILDADOS` trae los datos del webservice y filtra `SELECCION = 1`,
  en vez de filtrar lo que ya esté cargado en la grilla.
- Se elimina el botón **"Exportar"** de la solapa de cuotas (`CONTROL_FORM_111749861`, evento
  `CONTROL_FORM_111749861_CLICK` → `Resumen_Cuotas_Convenios.xlsx`). Exportaba las columnas visibles de la grilla sin
  encabezado y no se puede reimportar; queda reemplazado por "Exportar cartera". Decisión del desarrollador,
  2026-12-01. El "Exportar" de la solapa "No encontrados" (`btnExportar`) se mantiene.
- **Circuito guiado** (agregado 2026-12-01, a pedido del desarrollador tras la prueba en publicacion2):
  - Fechas agrupadas por período: Desde | Hasta en una fila y Desde ant. | Hasta ant. en la siguiente (hoy la primera
    fila es Desde | Desde ant. y se carga el "hasta" en el campo equivocado).
  - Pantalla de carga mientras corren "Preparar Tablas (2)" y "Tildar Cuotas (3)", y un mensaje al terminar cada uno
    que indica el paso siguiente. Implica pasar ambos a llamadas asincrónicas.
  - Se corrige el volcado del detalle de observaciones de Preparar a su solapa (selector sin `#`).
  - Actualizar y "Con créditos" pasan al final del bloque de fechas (hoy Actualizar queda debajo de los datos de
    facturación); Actualizar exige Fecha desde y Fecha hasta y, al terminar, informa cantidad y total de cuotas o avisa
    que no hay cuotas en el período.

**Supuestos a confirmar con el cliente** (si cambian, se ajusta con `jkmate-update`):
- `IMPORTE` exportado = `MONTO` bruto de la cuota, sin bonificación del convenio.
- La conciliación es contra la deuda **actual**, con el flujo existente (Preparar → Tildar → grilla "No encontrados" +
  cuotas no tildadas). No se guarda una foto de la cartera informada.
- Se exporta toda la cartera del `GENERADOR`, no solo las cuotas tildadas.

## Capabilities

### New Capabilities
- `facturacion_convenio_fact_individual/cartera-convenio-exportacion`: exportación de la cartera del convenio a Excel
  con el layout de importación, e importación de ese mismo Excel (ida y vuelta sin errores).
- `facturacion_convenio_fact_individual/grilla-cuotas-convenio`: carga a demanda de la grilla de cuotas
  ("Ver cuotas") y filtros Listar todos / Solo tildados con las cuotas tildadas marcadas.
- `facturacion_convenio_fact_individual/circuito-conciliacion-guiado`: fechas agrupadas por período, pantalla de
  carga en Preparar y Tildar, y mensaje de fin de paso con el paso siguiente.

### Modified Capabilities
(ninguna: el formulario no tiene specs previas)

## Impact

- **Formulario/código**: `JK3-ADA/Forms/111161005-facturacion_convenio_fact_individual/`
  - Eventos existentes a modificar (edición del `.js`): `eventos/111161005-11116286-ARCHIVO_CSV_CHANGE.js`,
    `eventos/111161005-1117410099-LISTAR_TODOS_CHANGE.js`, `eventos/111161005-1117410100-SOLO_TILDADOS_CHANGE.js`,
    `eventos/111161005-FORM_SCRIPTS.js` (funciones nuevas y `LlenarGrilla`/`limpiarform` para habilitar o
    deshabilitar los botones nuevos).
  - Eventos nuevos: `click` de los botones "Ver cuotas" y "Exportar cartera".
- **Tools MCP (estructura)**: `crear_control` ×2 (BUTTON `BTN_VER_CUOTAS`, `BTN_EXPORTAR_CARTERA`), `mover_control`
  si hace falta ubicarlos, `crear_evento_control` ×2 y `compilar_y_previsualizar`.
- **Base de datos**: sin cambios de esquema; no se modifica ningún SP, webservice, browser ni reporte (no aplica
  `JKMT_DONDE_SE_USA`).
- **Dependencias**: ninguna nueva. `ListarSemiFiltroTempFactConv` e `ImportarCSVsemiFactConv` ya están en
  `dependencias.json`. SheetJS (`XLSX`) ya lo carga la plataforma (lo usa `generateAsExcel`).
- **Concurrencia entre usuarios (fuera de alcance, probablemente cubierta en el cliente)**: en DESARROLLO,
  `PROC_PREPARAR_FACT_CONVENIO` trabaja sobre `TEMP_FACT_CONVENIOS`, una tabla persistente sin `GENERADOR`, y si dos
  usuarios concilian al mismo tiempo se mezclarían los datos. En publicacion2 (2026-12-01), en cambio,
  `PROC_PREPARAR_FACT_CONVENIO` y `PROC_TILDAR_FAC_CONVENIOS` no usan `TEMP_FACT_CONVENIOS`: trabajan sobre
  `SEMI_TEMP_FACT_CONVENIOS` y `SEMI_FILTRO_FACT_CONVENIOS`, separadas por corrida (`FILTRO`/`GENERADOR`), así que
  el riesgo no aplica a esa versión. Queda por confirmar que la base de Ramón Oviedo tenga la misma versión de los
  SPs; si no la tiene, va en otro change.
