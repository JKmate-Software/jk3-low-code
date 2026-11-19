## Context

Ver `proposal.md` - Why. El motor de checklists dinámicos (`FORMULARIO_TEMA_ITEMS_CONFIG` →
`TEMAS` → `ITEMS_TEMAS` → `FORMULARIO_TEMAS_ITEMS_TEMAS`, guardado en `HIST_FORM_TEMAS_ITEMS_TEMAS`
vía `PROC_SET_VALORFORMSERVSEP`) ya soporta `ITEMS_TEMAS.TIPO IN ('Menu','Lógico','Memo', ...)`
pero hoy `TIPO='Menu'` solo tiene un ejemplo de prueba (`COD_ITEM_TEMA=166`, dataset
`SELECT CATEGORIA FROM CAT_CLIENTES`) — 0 preguntas reales en producción. `COD_TEMA`/
`COD_ITEM_TEMA`/`COD_FORMULARIO` son enteros con PK singular (`COD_TEMA`, no `COD_TEMAS`),
generados por trigger+`GEN_ID` en `TEMAS`/`ITEMS_TEMAS` cuando el valor va `NULL`
(`CRE_TEMAS`/`CRE_ITEMS_TEMAS`), pero asignados a mano en `FORMULARIO_TEMA_ITEMS_CONFIG` (sin
trigger/generador).

## Goals / Non-Goals

**Goals:**
- Catálogo de escalas de respuesta cerrada reutilizable dentro de esta encuesta (6 de las 10
  preguntas usan solo 2 escalas).
- Encaje exacto con el mecanismo `TIPO='Menu'` ya implementado en
  `FRAMEFORMGEN_guardarResultados` (1000010306), sin tocar ese JS.

**Non-Goals:**
- No se diseña un catálogo de escalas genérico para *todo* el sistema JK3 (otros módulos fuera de
  servicio de sepelio) — alcance acotado a esta encuesta; si otro formulario quiere reusar
  `ESCALAS_RESPUESTA_CERRADA`, es una decisión a tomar en ese momento, no ahora.
- No se agrega ninguna UI de administración para mantener las escalas — se cargan/editan por SQL
  directo, igual que el resto de `TEMAS`/`ITEMS_TEMAS` hoy (no tienen ABM propio en el IDE JK3).
- No se modela un seguimiento/recordatorio automático de la encuesta — alta manual, como se definió
  con el desarrollador (`POR_DEFECTO_SERV_SEP=0`).

## Decisions

**Catálogo de escalas (`ESCALAS_RESPUESTA_CERRADA` / `ESCALAS_RESPUESTA_CERRADA_OPC`) en vez de SQL
literal por ítem.** 6 de las 10 preguntas reusan una de 2 escalas; un catálogo evita repetir el
`UNION ALL` en cada `ITEMS_TEMAS.DATASET` y permite corregir el texto de una opción en un solo lugar.
Alternativa descartada: `SELECT 'Excelente' FROM RDB$DATABASE UNION ALL ...` literal por ítem —
más simple pero duplicado 6 veces y sin un único lugar para corregir texto.

**PK singular (`COD_ESCALA`, no `COD_ESCALAS_RESPUESTA_CERRADA`).** `firebird-conventions` pide
`COD_[TABLA]` (plural), pero las tablas vecinas de este mismo subsistema (`TEMAS.COD_TEMA`,
`ITEMS_TEMAS.COD_ITEM_TEMA`) usan PK singular por concepto, no por nombre de tabla. Se prioriza
consistencia con las tablas que esta misma feature referencia directamente sobre la convención
genérica.

**`ITEMS_TEMAS.DATASET` con `SELECT` directo a `ESCALAS_RESPUESTA_CERRADA_OPC`, no vía SP.**
`firebird-conventions` pide siempre acceso vía SP para lógica de negocio, pero `DATASET` es un
campo de **UI** del motor low-code (puebla un `<select>`), no lógica de negocio — el único
precedente existente (`COD_ITEM_TEMA=166`, `MenuAjax`) ya hace `SELECT CATEGORIA FROM CAT_CLIENTES`
directo, sin SP. Se documenta como excepción consciente, no como desvío accidental.

**`COD_ESCALA` fijo (1 y 2), sin generador/trigger.** Es un catálogo chico y estático (2 filas,
mantenimiento manual por SQL) — un `GEN_ID`/trigger agregaría una pieza más sin necesidad real,
dado que no hay flujo de alta de escalas desde la UI.

**IDs de `TEMAS`/`ITEMS_TEMAS`/`FORMULARIO_TEMA_ITEMS_CONFIG` asignados explícitos (no `NULL`), con
`SET GENERATOR` posterior.** `CRE_TEMAS`/`CRE_ITEMS_TEMAS` autogeneran el ID solo si va `NULL`; si
el script asignara `NULL` necesitaría capturar el valor generado para usarlo en
`FORMULARIO_TEMAS_ITEMS_TEMAS` (requeriría `EXECUTE BLOCK`/`RETURNING`, más complejo de validar a
simple vista). Se asignan explícitos a partir del máximo actual (`COD_TEMA` 21-30, `COD_ITEM_TEMA`
167-176, `COD_FORMULARIO` 26 — sin trigger) y el script ajusta `GEN_TEMAS`/`GEN_ITEMS_TEMAS` al
final para que el próximo alta por UI (`COD_TEMA`/`COD_ITEM_TEMA` en `NULL`) no colisione.

## Risks / Trade-offs

- [Colisión de nombres `MACRO`/`TEMA`/`ITEM` con filas creadas por otro desarrollador entre el
  diseño y la aplicación de este change] → el script de aplicación re-verifica estos `SELECT` de
  colisión inmediatamente antes de ejecutar los `INSERT` (ya verificados al proponer: sin
  colisiones a la fecha de este change).
- [Generador desincronizado si no se ajusta `SET GENERATOR` tras los `INSERT` explícitos] →
  incluido como paso final de los mismos scripts de `pendientes/`, no una task aparte.
- [Catálogo de escalas sin ABM propio] → aceptado (Non-Goals); cualquier ajuste futuro de texto es
  un `UPDATE` manual simple sobre 2 tablas chicas.

## Migration Plan

Orden de aplicación (ver `tasks.md` para los scripts exactos): 1) `CREATE TABLE` de las 2 tablas
nuevas + `INSERT` de las 2 escalas y sus opciones, 2) `INSERT` en `FORMULARIO_TEMA_ITEMS_CONFIG`
(nuevo `COD_FORMULARIO`), 3) `INSERT` de los 10 `TEMAS` + 10 `ITEMS_TEMAS` (con `SET GENERATOR` al
final de cada uno), 4) `INSERT` de los 10 `FORMULARIO_TEMAS_ITEMS_TEMAS` (dependen de los IDs de 2
y 3). Nada de esto altera una fila existente — no hace falta script de rollback destructivo; para
deshacer alcanza con `DELETE`/`DROP` en orden inverso si hiciera falta (no se arma script de
rollback porque no hay estado previo que preservar, sólo filas nuevas).
