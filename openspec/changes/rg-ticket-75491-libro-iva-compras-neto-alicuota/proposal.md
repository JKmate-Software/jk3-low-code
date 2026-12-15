**Tarea JKmate:** #7136 -- Libro IVA Compras: neto gravado por alícuota en el PDF argentino y reporte genérico para el resto
**Ticket JKmate:** #75491 -- Cambio en el formato del Libro IVA Compras (neto por alícuota)

## Why

En JK3 el Libro IVA Compras argentino (PDF `SR_Libro_IVA_Compra_ARG`) muestra el neto gravado en una
sola columna y, por alícuota, solo el impuesto. CEPAR (Aires de Paz) necesita, como en el sistema de
escritorio, el neto gravado de cada alícuota (10,5 %, 21 %, 27 %) para controlar y presentar el
libro. Ver `docs/explorations/75491-libro-iva-compras-neto-por-alicuota-validacion.md`.

## What Changes

- `PROC_GET_IVA_COMPRAS_GRAL` agrega `NETO_ALICUOTA1..15`: el neto de las líneas del comprobante que
  llevan esa alícuota de IVA (NULL en columnas de percepciones y otros impuestos; notas de crédito en
  negativo). Corrige además que, con agrupadores, el quinto agrupador no sumaba en su columna. Las
  columnas existentes no cambian. SQL de Carolina Guerra (asistencia del 04/12).
- `LIST_LIBRO_IVA_COMPRA_ARG_FMT` agrega `NETO_ALICUOTA1..6` (títulos "Neto <alícuota>", detalle,
  subtotal, transporte y total) y toma el tamaño de página según el país: 20 filas con
  `PRJ_ARGENTINA` (diseño de dos renglones) y 41 en el resto, como hoy. Conserva el título por tipo de
  documento en todas las páginas (ticket 75270).
- **Reporte `SR_Libro_IVA_Compra_ARG` (Argentina)**: cada columna de alícuota pasa a dos renglones,
  neto arriba e impuesto abajo, en la misma hoja A4 apaisada. Se modifica su JSON (respaldo previo en
  `db-scripts/LibroIVACompras/rollback/20261207-SR_Libro_IVA_Compra_ARG-11174183-backup.json`).
- **Reporte nuevo `SR_Libro_IVA_Compra` (formato genérico)**: copia del diseño actual, para todas las
  bases sin `PRJ_ARGENTINA`. Así el PDF de las bases con `PRJ_CHILE` (Valles Unidos, Protección
  Familiar) queda igual que hoy, y un país nuevo usa este formato.
- Botón Imprimir (`CONTROL_FORM_10080841_CLICK`) del formulario `abm/LibroIVACompras`: con
  `PRJ_ARGENTINA` invoca `SR_Libro_IVA_Compra_ARG`; si no, `SR_Libro_IVA_Compra`.
- **Excel** (botón Exportar, Argentina): sin cambios de código; por el SP nuevo trae además las
  columnas `NETO_ALICUOTA1..15` con su nombre técnico. Darle formato queda fuera de este change.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `libroivacompras/impresion-y-exportacion`: el PDF argentino muestra neto por alícuota; el PDF de
  Chile queda igual con un reporte propio; el Excel argentino suma columnas; la firma de
  `LIST_LIBRO_IVA_COMPRA_ARG_FMT` deja de ser invariante (agrega columnas de salida).

## Impact

**Formulario afectado:** `JK3-ADA/Forms/1008010180-LibroIVACompras/` (`abm/LibroIVACompras`). No está
montado en esta instancia: hay que tomarlo (`jkmate-form-checkout`) para el cambio del evento.

**Tools MCP para el cambio estructural:**
- Evento existente `CONTROL_FORM_10080841_CLICK`: edición del `.js` en `eventos/` (o
  `crear_evento_control` con el código completo).
- Reportes: `obtener_json_reporte` / `modificar_json_reporte` (11174183), `crear_reporte` con
  `codReporteWebPlantilla = 11174183`, `agregar_webservice_reporte`, `linkear_reporte_formulario`,
  `capturar_vista_previa_reporte`, `compilar_y_previsualizar`.

**Base de datos** (scripts en `db-scripts/LibroIVACompras/pendientes/`, sin cambios de esquema):
- `PROC_GET_IVA_COMPRAS_GRAL`: agrega columnas de salida.
- `LIST_LIBRO_IVA_COMPRA_ARG_FMT`: agrega columnas de salida y cambia `TAM_PAGINA` en Argentina.

**Consumidores (`JKMT_DONDE_SE_USA`)**:
- `PROC_GET_IVA_COMPRAS_GRAL` (agrega campos de resultado):
  - `abm/LibroIVACompras` → `BTN_EXPORTAR_CLICK` (riesgo BAJO): el Excel de Argentina suma las
    columnas `NETO_ALICUOTA1..15` (`json_to_sheet` vuelca todo el resultado).
  - `abm/LibroIVACompras` → `CONTROL_FORM_10080839_CLICK` (Procesar, grilla `COMPROBANTES_ARG`)
    (riesgo BAJO): los campos nuevos no tienen columna en la grilla.
  - `LIST_LIBRO_IVA_COMPRA_ARG_FMT` (dependencia de base): se actualiza en este mismo change.
- `LIST_LIBRO_IVA_COMPRA_ARG_FMT` (agrega campos y cambia la paginación en Argentina):
  - Reporte `SR_Libro_IVA_Compra_ARG` (riesgo MEDIO): el reporte y el SP tienen que cambiar juntos;
    con uno solo de los dos, el transporte de página queda desfasado.
  - Reporte nuevo `SR_Libro_IVA_Compra`: usa el SP con 41 filas por página, como hoy.
- Reporte `SR_Libro_IVA_Compra_ARG`: lo usa solo `abm/LibroIVACompras` (Imprimir).

**Dependencias nuevas a declarar en `dependencias.json`:** reporte `SR_Libro_IVA_Compra`, linkeado
al formulario.
