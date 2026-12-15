## Context

Ver proposal.md - Why. `GRILLA_CATEGORIAS` ya tiene `MULTISELECCION: 1` y
`generarCuotasPendientesYEmitirReporte()` ya arma un ciclo `genfiltro` + `InsertTablaTempFiltro` para
pasarle las categorías seleccionadas a `GENERAR_CUOTAS_PER_GRAL` (vía `FILTRO_CAT_CUOTAS`). Ese
procedure borra las filas de `TABLA_TEMPORAL_FILTRO` de su propio código al terminar. El reporte
Stimulsoft se abre con `ReporteJKMT.stimulsoft(...)`, que dispara la consulta real a
`PROC_LIST_PADRON_COBRANZA`/`PROC_PADRON_COB_RESUMEN` de forma asíncrona desde el visor, después de
que el JS ya retornó -- no hay forma de saber desde el evento cuándo terminó de leer el filtro para
borrarlo con seguridad.

## Goals / Non-Goals

**Goals:**
- Que el reporte reciba y respete las categorías seleccionadas, sin regresión cuando no hay
  selección.
- No modificar `GENERAR_CUOTAS_PER_GRAL` ni su manejo de `TABLA_TEMPORAL_FILTRO`.
- No afectar al reporte `padronCompletoAfiliados`, que comparte los mismos dos procedures.

**Non-Goals:**
- Limpiar las filas de `TABLA_TEMPORAL_FILTRO` que quedan bajo el código de filtro del reporte.
- Cambiar el modo de selección de `GRILLA_CATEGORIAS` (ya soporta multiselección).
- Unificar o refactorizar el mecanismo genérico de filtro (`genfiltro`/`InsertTablaTempFiltro`).

## Decisions

- **Código de filtro propio para el reporte, no reusar el de `GENERAR_CUOTAS_PER_GRAL`.**
  `GENERAR_CUOTAS_PER_GRAL` borra su código de `TABLA_TEMPORAL_FILTRO` al final de su propia
  ejecución, que termina antes de que se dispare `ReporteJKMT.stimulsoft(...)`. Reusar ese código
  dejaría al reporte con un filtro que ya no tiene filas (resultado vacío, peor que no filtrar).
  Alternativa descartada: sacarle el `DELETE` final a `GENERAR_CUOTAS_PER_GRAL` -- aunque
  `JKMT_DONDE_SE_USA` confirma que solo lo usa este formulario, se descartó por precaución ante la
  posibilidad de un falso negativo de esa búsqueda de texto.
- **Parámetro nuevo (`FILTRO_CAT_CUOTAS`) en vez de reutilizar `COD_CAT_CUOTA_PERIODICA`.**
  `COD_CAT_CUOTA_PERIODICA` ya es consumido por `padronCompletoAfiliados` como código único; cambiar
  su semántica a una lista sería un cambio de tipo/contrato (riesgo ALTO con doble impacto). Agregar
  un parámetro nuevo, nullable, es aditivo: ningún llamador existente se ve afectado si no lo envía.
- **Filtro vía `EXISTS` contra `TABLA_TEMPORAL_FILTRO`, no una lista serializada.**
  Reutiliza el mismo mecanismo que ya usa `GENERAR_CUOTAS_PER_GRAL` para múltiples categorías, en vez
  de introducir parsing de una lista de códigos en SQL.

## Risks / Trade-offs

- [Las filas de `TABLA_TEMPORAL_FILTRO` bajo el código del reporte nunca se borran, porque no hay un
  punto determinístico para hacerlo dado el timing asíncrono del visor Stimulsoft] → Aceptado
  explícitamente por el desarrollador; sin mitigación en este change.
- [Agregar un parámetro de entrada a dos procedures compartidos es riesgo ALTO por convención] →
  Mitigado siendo nullable y aditivo (no se toca `COD_CAT_CUOTA_PERIODICA` ni ninguna columna de
  salida); `padronCompletoAfiliados` sigue sin enviar el parámetro y mantiene su comportamiento.

## Migration Plan

1. Aplicar en DESARROLLO (con confirmación explícita del programador, vía `jkmate-apply`) el rollback
   del DDL actual y después el `CREATE OR ALTER` de `PROC_LIST_PADRON_COBRANZA` y
   `PROC_PADRON_COB_RESUMEN`.
2. Agregar `FILTRO_CAT_CUOTAS` a los métodos de webservice del reporte `cuentasPorCobrarDetallado`
   (tools MCP).
3. Editar `eventos/1125813952-FORM_SCRIPTS.js` para armar el segundo filtro y enviarlo en
   `parametrosReporte`.
4. Compilar y verificar (`compilar_y_previsualizar`), probar con 0, 1 y varias categorías
   seleccionadas.

No requiere backfill ni tiene downtime. Rollback: restaurar el DDL de `rollback/` para ambos
procedures (vuelven a su firma anterior) y revertir el `.js` con git; no hay dato persistente nuevo
que depender.
