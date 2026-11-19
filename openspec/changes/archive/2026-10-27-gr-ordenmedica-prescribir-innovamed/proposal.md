**Tarea JKmate:** #6472 -- Orden médica - Prescribir en Innovamed y ver los PDF generados en un modal (como en recetario)

## Why

La orden médica ya arma todo lo que Innovamed necesita (`PROC_GET_PRACTICA_INNOVAMED` /
`PROC_GET_DET_PRACTICA_INNOVAMED`, tarea #6466) y la función externa `innovamedPracticasGen` ya la
prescribe y guarda los PDF. Pero el formulario `ordenmedica` no tiene cómo dispararla ni cómo mostrar
los PDF: el médico no puede prescribir una práctica desde la pantalla, como sí hace con las recetas en
`recetario`.

## What Changes

- Botón nuevo `BPRESCRIBIR` en el pie (`ACCIONESORDEN`), junto a `BVER`, visible solo con la orden
  guardada. Ejecuta `innovamedPracticasGen` y abre un modal "Prácticas generadas" con un link al PDF
  (`s3Link`) y a la verificación (`verificador`) de cada práctica.
- Antes de llamar a Innovamed valida que la orden tenga al menos un renglón con práctica.
- Al abrir una orden existente, el formulario consulta si ya fue prescripta (webservice nuevo
  `PROC_GET_PRACTICAS_INNOVAMED`). Si lo fue:
  - oculta `BGENERAR`, la sección de alta de renglones (`BAGREGAR`) y `BELIMINAR`;
  - bloquea la cabecera y quita el ícono de eliminar de cada renglón de `GRILLADETALLES`;
  - el botón pasa a "Ver prácticas" y muestra los PDF ya guardados, sin volver a prescribir.
- `BVER` (reporte propio 1000002) se mantiene sin cambios.

## Capabilities

### New Capabilities
- `ordenmedica/prescripcion-innovamed`: prescribir la orden en Innovamed desde el formulario, ver los
  PDF generados y bloquear la orden una vez prescripta.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1000010195-ordenmedica/`
  - `eventos/1000010195-FORM_SCRIPTS.js` (funciones nuevas y ajuste de `verificarOrden()` y
    `getDetOrdenesMedicas()`);
  - evento click nuevo de `BPRESCRIBIR`.
- **Tools MCP para el cambio estructural**: `crear_control` (botón `BPRESCRIBIR` en `ACCIONESORDEN`),
  `mover_control` si hace falta ubicarlo después de `BVER`, `crear_evento_control` (click),
  `crear_webservice_desde_procedure` (`PROC_GET_PRACTICAS_INNOVAMED`, linkeado al formulario),
  `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema ni de procedures. Se usan los existentes
  `PROC_GET_PRACTICAS_INNOVAMED`, `PROC_SET_PRACTICA_INNOVAMED`, `PROC_SET_LOG_PRACTICA_INNOVAMED` y
  las tablas `PRACTICAS_INNOVAMED` / `LOG_PRACTICA_INNOVAMED`, a través de la función externa.
- **Dependencias nuevas en `dependencias.json`**: webservice `PROC_GET_PRACTICAS_INNOVAMED` (lo linkea
  `crear_webservice_desde_procedure`). La función externa `innovamedPracticasGen` no se declara ahí (las
  funciones externas no son dependencias del formulario, igual que `innovamedOS` /
  `innovamedDiagnostico` hoy).
- **Objetos existentes modificados**: ninguno fuera del formulario, así que no corresponde
  `JKMT_DONDE_SE_USA`.
- **Externo**: cada click en "Prescribir en Innovamed" sobre una orden no prescripta genera una
  prescripción real en el ambiente al que apunta `innovamedPracticasGen` (hoy homologación,
  `apirecipe.hml.qbitos.com`).
