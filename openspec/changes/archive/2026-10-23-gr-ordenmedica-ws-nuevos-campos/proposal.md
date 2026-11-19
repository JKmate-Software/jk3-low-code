**Tarea JKmate:** #6434 -- Orden Médica - Adaptar webservices/SP de grabación y lectura a los nuevos campos

## Why

El change `ordenmedica-nuevos-campos-bd` (archivado el 2026-10-23) agregó a `ORDENES_MEDICAS` y
`DET_ORDENES_MEDICAS` los campos que necesita el ABM Orden Médica (`1000010195-ordenmedica`)
rearmado sobre el modelo del Recetario (`1000010155-recetario`). Pero los webservices con los que la
pantalla graba y lee la orden todavía no los reciben ni los devuelven. Hasta que lo hagan, las
tareas de cabecera, detalle y botón "Generar Orden Médica" no tienen cómo guardar ni mostrar esos
datos.

## What Changes

- **`setInsertaOrdenMed` / `PROC_INSERT_ORDEN_MEDICA`** (grabación de cabecera): recibe además
  `COD_OBRA_SOCIAL`, `COD_PLAN_OBRA_SOCIAL`, `COD_MATRICULA_MEDICO`, `NRO_AFILIADO`, `DIAGNOSTICO`,
  `COD_DIAGNOSTICO`, `INDICACIONES` y `CONFIDENCIAL`, todos opcionales, y los graba. Sigue
  devolviendo `COD_ORDEN_MEDICA`.
- **`getOrdenMedica` / `PROC_GET_ORDEN_MEDICA`** (lectura de cabecera al abrir una orden, desde
  `verificarOrden()` → `getOrdenMedica()`): devuelve además esos 8 campos.
- **`setInsertaDetOrMed` / `PROC_INSERTA_DET_ORDEN_MEDICA`** (grabación de un renglón): recibe además
  `COD_PRACTICA`, `COD_DIAGNOSTICO` y `CANTIDAD`, opcionales, y los graba. `PRACTICA` y `DIAGNOSTICO`
  pasan a aceptar hasta 200 caracteres. `COD_ARTICULO` no se fuerza a NULL en el SP: el ABM no lo
  envía, así que sus renglones quedan con NULL, y `abm/teleconsulta` lo sigue grabando como hoy.
- **`getDetOrdenesMed` / `PROC_GET_ORDENES_MEDICAS`** (lectura de los renglones para
  `GRILLADETALLES`): el SP agrega las salidas `COD_PRACTICA`, `COD_DIAGNOSTICO` y `CANTIDAD`, y amplía
  `EXAMEN` y `DIAGNOSTICO` a 200 caracteres. El webservice devuelve además `PRACTICA` (alias de
  `EXAMEN`), `COD_PRACTICA`, `COD_DIAGNOSTICO`, `CANTIDAD` y `OBSERVACIONES`, y sigue devolviendo
  `EXAMEN`, porque hoy la grilla usa esa columna.
- `setEliminaDetOrMed` y `setEliminarOrdenMedica` no cambian.

## Capabilities

### New Capabilities
- `ordenmedica/grabacion-lectura-orden-medica`: qué datos recibe y devuelve el ABM Orden Médica al
  grabar y leer la cabecera y los renglones de una orden, y su compatibilidad con quienes ya llaman a
  esos webservices.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1000010195-ordenmedica/`. Este change no toca sus
  eventos: la pantalla actual sigue llamando a los webservices sin los parámetros nuevos. Usarlos
  desde la pantalla corresponde a las tareas de cabecera y detalle.
- **Tools MCP para cambio estructural**: `modificar_webservice` (de `jk3-DESARROLLO`) para el SQL de
  `setInsertaOrdenMed`, `setInsertaDetOrMed` y `getDetOrdenesMed`. `getOrdenMedica` hace
  `select *` y no cambia. No hay controles, columnas de grilla ni eventos, así que no hace falta
  compilar.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE` de 4 SPs existentes. Scripts en
  `db-scripts/ordenmedica/pendientes/`, con respaldo previo en `rollback/` (ver tasks.md). Sin
  cambios de esquema de tablas. No hay objetos PSQL que dependan de estos SPs (`RDB$DEPENDENCIES`).
- **Dependencias nuevas en `dependencias.json`**: ninguna. Hoy el formulario tampoco declara los
  webservices de orden médica que ya usa. Linkearlos queda fuera de este change: solo se hace a
  pedido.
- **Consumidores** (`JKMT_DONDE_SE_USA`, 2026-10-23, `AREVALO64_FINISHED`):
  - `PROC_INSERT_ORDEN_MEDICA` → `setInsertaOrdenMed`:
    - `abm/ordenmedica` (riesgo ALTO, parámetros de entrada nuevos): no los envía hasta la tarea de
      cabecera y llegan en NULL.
    - `abm/teleconsulta` (riesgo ALTO, mismo motivo): no los envía, llegan en NULL y sigue grabando
      igual.
  - `PROC_INSERTA_DET_ORDEN_MEDICA` → `setInsertaDetOrMed`:
    - `abm/ordenmedica` y `abm/teleconsulta` (riesgo ALTO, parámetros nuevos y `PRACTICA` /
      `DIAGNOSTICO` ampliados de 100 a 200): no envían los parámetros nuevos, y la ampliación no
      afecta los valores que mandan hoy. `teleconsulta` envía `COD_ARTICULO`, que se sigue grabando.
  - `PROC_GET_ORDEN_MEDICA` → `getOrdenMedica`:
    - `abm/ordenmedica` (riesgo BAJO, solo se agregan salidas).
  - `PROC_GET_ORDENES_MEDICAS` (riesgo ALTO, `EXAMEN` y `DIAGNOSTICO` pasan de 100 a 200; además se
    agregan salidas):
    - `getDetOrdenesMed` → `abm/ordenmedica`.
    - `getOrdenesMed` → `abm/doc_hcl_ambulatoria`, `abm/miagendamenu`, `abm/teleconsulta` y el
      reporte `SR_OrdenEstudio`.
    - `getReporteOrdMed` → los reportes `Solicitud de Examenes` y `solicitudExamenes`.

    La ampliación es compatible hacia arriba, pero los reportes podrían tener campos de ancho fijo.
    Sin ella, en cuanto el ABM grabe un texto de más de 100 caracteres, todos estos consumidores
    fallarían con string truncation.
