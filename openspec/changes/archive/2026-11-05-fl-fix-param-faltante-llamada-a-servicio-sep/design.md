## Context

Ver `proposal.md` - Why. `PROC_INGRESO_ARTS_SERVICIO_SEP` tiene hoy 21 parámetros en DESARROLLO
(confirmado con `extract_ddl`); `PROC_LLAMADA_A_SERVICIO_SEP` es su único `usedBy` (`get_dependencies`)
y la invoca con 20, sin el último (`COD_LISTA_PRECIO_ARTICULO INTEGER`, nullable, sin `DEFAULT`,
agregado por `2026-11-03-fl-lista-precios-ingreso-art-servicio-sep`).

Ese change había detectado la señal correcta (`JKMT_DONDE_SE_USA` reportó un consumidor en
`abm/llamada_art`) pero la descartó como posible falso positivo tras gregar el JS de `llamada_art`
buscando el texto `Insertar_Art_Ind` (el webservice de alta individual) — buscó en la capa equivocada.
El consumidor real no pasa por JS ni por webservice: es `PROC_LLAMADA_A_SERVICIO_SEP` invocando el
procedure directo en SQL, dentro de un `FOR` que recorre `CALL_CENTER_LLAMADAS_ARTICULOS`. Un grep de
texto sobre JS nunca iba a encontrar una llamada SQL-a-SQL.

## Goals / Non-Goals

**Goals:**
- Restaurar la cantidad de argumentos de la llamada a `PROC_INGRESO_ARTS_SERVICIO_SEP` dentro de
  `PROC_LLAMADA_A_SERVICIO_SEP`, sin alterar ningún otro comportamiento de ese procedure.

**Non-Goals:**
- Resolver `COD_LISTA_PRECIO_ARTICULO` a partir de algo real para este llamador. El flujo de
  conversión de llamada a servicio no tiene un control de lista de precios análogo a `#ddlLisPre` de
  `funeraria_art` — la llamada ya resuelve su moneda por `COD_PLAN_VENTA_MODELO` (ver
  `PROC_LLAMADA_A_SERVICIO_SEP`, columna `CCLA.COD_PLAN_VENTA_MODELO` ya leída y reenviada). Enviar
  `NULL` es la opción correcta, no una mitigación temporal.
- Revisar si `JKMT_DONDE_SE_USA` debería expandir más allá de JS/webservice para detectar llamadas
  SQL-a-SQL entre procedures — queda fuera de alcance de este fix puntual.

## Decisions

**D1 — Agregar `NULL` como 21er argumento, no resolver un valor real.** Mismo criterio que el resto de
los cambios de pesificación de este formulario (parámetros de moneda nullable, sin `DEFAULT`, para que
un llamador que no tiene la fuente de datos mantenga el comportamiento previo). Alternativa descartada:
buscar algún `COD_LISTA_PRECIO_ARTICULO` asociado a la llamada — no existe tal dato en
`CALL_CENTER_LLAMADAS`/`CALL_CENTER_LLAMADAS_ARTICULOS`, inventarlo sería alcance nuevo no pedido.

**D2 — Un solo `CREATE OR ALTER` sobre `PROC_LLAMADA_A_SERVICIO_SEP`, sin tocar
`PROC_INGRESO_ARTS_SERVICIO_SEP`.** El bug está en el llamador, no en el procedure llamado (su firma
actual es la correcta). Tocarlo de nuevo sería alcance innecesario.

## Risks / Trade-offs

- [El `CREATE OR ALTER` reemplaza el procedure completo; un error de tipeo en cualquier otra parte del
  cuerpo (726 líneas) podría introducirse al reescribirlo] → Mitigación: el script solo modifica la
  línea de la llamada a `PROC_INGRESO_ARTS_SERVICIO_SEP` agregando `, NULL)`; el resto del cuerpo se
  copia tal cual del DDL vigente extraído de DESARROLLO (`extract_ddl`), no se retipea a mano.

## Migration Plan

Un solo script `CREATE OR ALTER PROCEDURE PROC_LLAMADA_A_SERVICIO_SEP` con el cuerpo vigente más el
argumento faltante. Rollback: estado actual completo del procedure (ya roto, pero es el estado real en
DESARROLLO hoy) extraído a `db-scripts/funeraria_art/rollback/` antes de aplicar el fix.
