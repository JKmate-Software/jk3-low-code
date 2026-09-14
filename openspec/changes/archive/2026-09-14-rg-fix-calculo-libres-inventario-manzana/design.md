## Context

`PROC_GET_INVENTARIO_MANZANA` (COD_METODO_WEBSERVICE=111741850) hoy calcula:

- `CAPACIDAD_TOTAL` = `COUNT(*)` de `PARCELA` en la manzana, sin filtrar por estado.
- `VENDIDAS_TOTAL` = parcelas con un registro vigente en `CONTRATOS`/`CONTRATOS_PARCELAS`
  (`CP.IMPORTE_PARCELA IS NOT NULL`, `C.FECHA <= fecha corte`, `C.FECHA_BAJA IS NULL` o
  posterior a la fecha de corte).
- `LIBRES_TOTAL` = `CAPACIDAD_TOTAL - VENDIDAS_TOTAL` (resta aritmética).

El SP de referencia `LIST_CONSULTA_PARCELAS` (detrás del browser "Buscar Parcelas") ya
resuelve "disponible" correctamente vía `ESTADOS_PARCELA.DISPONIBLE_VENTA = 1`, join
`PARCELA.COD_ESTADO = ESTADOS_PARCELA.COD_ESTADO_PARCELA`. Ver proposal.md - Why para el caso
de regresión (jardín ALCATRAZ: 26 libres reportados vs. 7 reales).

Consumidores confirmados vía `JKMT_DONDE_SE_USA('PROC_GET_INVENTARIO_MANZANA', ...)`: el
control `btnExportar` de `abm/inventario_jardines` y el reporte
`reporteInventarioCriptasJardines` (ver proposal.md - Impact).

## Goals / Non-Goals

**Goals:**
- Que `LIBRES_TOTAL`/`LIBRES_CONSTRUIDAS`/`LIBRES_SIN_CONSTRUIR` reflejen el estado real de la
  parcela (`ESTADOS_PARCELA.DISPONIBLE_VENTA = 1`), no una resta contra contratos.
- Mantener la firma exacta del SP (mismos parámetros de entrada, mismos campos de salida) para
  no romper a `btnExportar` ni al reporte.

**Non-Goals:**
- No se toca el diseño/layout del reporte Stimulsoft ni el formulario
  `abm/inventario_jardines` (ver proposal.md - Fuera de alcance).
- No se modifica `LIST_CONSULTA_PARCELAS` — solo sirve de referencia de criterio.
- No se agregan campos de salida nuevos ni parámetros nuevos.

## Decisions

- **Reemplazar el cálculo de libres por conteo directo sobre estado, no por resta**: en vez de
  `LIBRES_TOTAL = CAPACIDAD_TOTAL - VENDIDAS_TOTAL`, contar explícitamente las parcelas de la
  manzana con `ESTADOS_PARCELA.DISPONIBLE_VENTA = 1` (mismo join que usa
  `LIST_CONSULTA_PARCELAS`: `PARCELA.COD_ESTADO = ESTADOS_PARCELA.COD_ESTADO_PARCELA`).
  Alternativa descartada: ajustar la resta para excluir además las "ocupadas sin contrato
  vigente" — se descarta porque seguiría acoplando "libre" a la ausencia de contrato en vez de
  al estado real de la parcela, y dejaría el mismo tipo de bug abierto ante cualquier otro
  estado intermedio que no esté modelado en `CONTRATOS`.
- **Desglose construidas/sin construir**: se deriva con el mismo criterio de estado, filtrando
  además por el campo que distingue parcela construida/sin construir (el mismo que ya usa el
  cálculo de `VENDIDAS_CONSTRUIDAS` existente en el SP), en vez de seguir restando contra
  `VENDIDAS_CONSTRUIDAS`.
- **Sin cambio de firma**: se prefiere no agregar parámetros/columnas nuevas, siguiendo
  `firebird-conventions` (evitar romper contratos existentes) y porque ninguno de los dos
  consumidores identificados necesita datos adicionales para corregir el bug — es puramente un
  cambio de lógica interna, set-based (join contra `ESTADOS_PARCELA`, sin cursores).
- **Verificación de objeto compartido antes de escribir el script final**: dado que
  `PROC_GET_INVENTARIO_MANZANA` puede ser un objeto compartido entre instancias/clientes (no
  exclusivo de Tepic — ver proposal.md - Criterios de aceptación), la tarea de implementación
  incluye confirmar esto contra la base antes de redactar el script definitivo en
  `db-scripts/inventario_jardines/pendientes/`.

## Risks / Trade-offs

- **[Riesgo] El cambio de criterio podría exponer datos inconsistentes en `ESTADOS_PARCELA`**
  (parcelas con `COD_ESTADO` sin `DISPONIBLE_VENTA` seteado, o en estados no contemplados) →
  Mitigación: validar contra el caso real de ALCATRAZ (7 libres esperados) y, si aparecen
  parcelas con estado ambiguo, tratarlas como no-libres por defecto (mismo criterio conservador
  que ya aplica `LIST_CONSULTA_PARCELAS`).
- **[Riesgo] `PROC_GET_INVENTARIO_MANZANA` es compartido por otras instancias/clientes** → 
  Mitigación: confirmarlo con `get_dependencies`/`search_objects` antes de aplicar el script en
  producción (criterio de aceptación explícito de la tarea); si es compartido, el fix beneficia
  a todos los clientes por igual dado que corrige un cálculo objetivamente incorrecto, pero se
  documenta en el script quién más lo usa.
- **[Riesgo] `btnExportar` (evento `BTNEXPORTAR_CLICK`) consume el mismo SP** → Mitigación: al
  no cambiar la firma, el evento sigue funcionando sin modificaciones; solo cambia el valor
  numérico exportado (efecto esperado del fix).

## Migration Plan

1. Redactar el script de modificación de `PROC_GET_INVENTARIO_MANZANA` en
   `db-scripts/inventario_jardines/pendientes/fix-calculo-libres-inventario-manzana.sql`
   (`CREATE OR ALTER PROCEDURE`), sin cambiar parámetros de entrada ni campos de salida.
2. Confirmar previamente si el SP es compartido por otras instancias/clientes (criterio de
   aceptación de la tarea) antes de dar el script por definitivo.
3. Esperar confirmación explícita del desarrollador para aplicar el script (protocolo
   `db-scripts/README.md` / CLAUDE.md "Seguridad de datos").
4. Tras aplicar, ejecutar `compilar_y_previsualizar` del formulario `abm/inventario_jardines` y
   validar el reporte contra el caso real de ALCATRAZ (7 libres, no 26).
5. Mover el script a `db-scripts/inventario_jardines/aplicados/` con prefijo de fecha una vez
   confirmada la aplicación.
6. Rollback: si el nuevo cálculo produce resultados inesperados en otro jardín, revertir con un
   segundo `CREATE OR ALTER PROCEDURE` que restaure el cuerpo anterior (conservado en el
   historial de `db-scripts/.../aplicados/` o en control de versiones del repo).
