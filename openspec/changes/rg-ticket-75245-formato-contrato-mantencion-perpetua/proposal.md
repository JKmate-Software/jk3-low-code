**Tarea JKmate:** #6832 -- Formato regulación Chile en contrato de Mantención Perpetua (contratoMantencionPerpetuaVU) - Valles Unidos
**Ticket JKmate:** #75245 -- Actualización de contratos VALLES UNIDOS

## Why

Valles Unidos (Chile) tiene que emitir sus contratos con un formato estándar exigido por la regulación
chilena: Arial, cuerpo 12 pt, títulos 14 pt en negrita, justificado, interlineado 1,5, márgenes
izquierdo 3,0-4,0 cm, derecho 2,0-2,5 cm, superior e inferior 2,5 cm, papel Carta. El cliente pidió
empezar por los contratos de **mantención**. El reporte actual (`contratoMantencionPerpetuaVU`) está en
A4, márgenes de 1 cm y cláusulas en 9-11 pt con interlineado simple. Análisis previo:
`docs/explorations/75245-actualizacion-contratos-valles-unidos-validacion.md`.

## What Changes

- Reporte `contratoMantencionPerpetuaVU` (`REPORTES_WEB.COD_REPORTE_WEB` 11174172), solo su JSON
  Stimulsoft:
  - Papel Carta (21,59 × 27,94 cm) en todas las páginas; márgenes izq. 3,0 / der. 2,0 / sup. 2,5 /
    inf. 2,5 cm.
  - Todo el texto en Arial: cuerpo 12 pt (cláusulas **y** grilla de datos de la hoja 1: titular,
    precio, forma de pago), títulos de cláusula y de sección 14 pt negrita, interlineado 1,5.
  - Cláusulas justificadas (incluida `Text9`, hoy sin justificar).
  - Maquetación: las cláusulas dejan de estar en posiciones fijas por hoja y pasan a bandas que crecen
    y cortan página solas; la grilla de datos se rearma con filas más altas para el cuerpo de 12 pt.
    El documento pasa de 5 a ~8 hojas.
- Sin cambios de texto, de datos, de webservices ni de nombre del reporte: quien lo invoca hoy lo sigue
  invocando igual.
- Respaldo del JSON vigente antes de modificar y copia de trabajo sobre la que se aplican los cambios.

## Capabilities

### New Capabilities
- `contrato_mantencion_perpetua_vu/formato-contrato-regulacion-chile`: formato de impresión del
  contrato de Mantención Perpetua de Valles Unidos según la regulación chilena (papel, márgenes,
  tipografía, interlineado, alineación y paginación).

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Código/formulario afectado**: ningún formulario. Solo el reporte web `contratoMantencionPerpetuaVU`
  (COD_REPORTE_WEB 11174172) en DESARROLLO. No está montado en `JK3-ADA/Reportes/`; se trabaja por MCP.
- **Tools MCP**: `obtener_json_reporte` / `modificar_json_reporte` (inserta una versión nueva,
  `COD_MODIFICACION + 1`), `abrir_vista_previa_reporte` y `capturar_vista_previa_reporte` para validar.
- **Cambios de BD**: sin cambios de esquema; no hay scripts en `db-scripts/.../pendientes/`. El
  respaldo del JSON va en `db-scripts/contrato_mantencion_perpetua_vu/rollback/`.
- **Dependencias nuevas**: ninguna (mismos datasources: `wsListarDatosPreContratos`, `INFO_REPORTE`,
  `INFO_EMPRESA`, `INFO_USUARIO`).
- **Consumidores** (`JKMT_DONDE_SE_USA(NULL, NULL, 'contratoMantencionPerpetuaVU', NULL)` en
  DESARROLLO): sin resultados; en `valles-unidos-test` el procedure no existe. Riesgo BAJO: el nombre,
  los datasources y los parámetros no cambian, solo el diseño.
- **Contratos ya firmados**: al reimprimirlos salen con el formato nuevo; el texto no cambia, así que
  no altera lo firmado.
- **Fuera de alcance**: contratos de sepulturas y descanso de cenizas (siguientes etapas del ticket) y
  cualquier cambio de redacción de las cláusulas.
