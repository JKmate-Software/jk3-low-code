## Context

`CONTROL_FORM_10038923_CLICK` (ver `JK3-ADA/Forms/100384994-llamada_dat_per/eventos/100384994-10038923-CONTROL_FORM_10038923_CLICK.js`) abre el browser `buscarContratosPrenecesidad`/`buscarContratosPrenecesidad_fut`, cuya consulta es `CONSULTA_CO_TITULAR_FILTRTODOS`. Ese procedure resuelve `COD_PLAN_VENTA_MODELO`/`PLAN_VENTA_MODELO` con:

```sql
SELECT FIRST 1 CC.COD_PLAN_VENTA_MODELO, P.NOMBRE
FROM COBERTURA_PLAN_MODELO CC
INNER JOIN PLANES_VENTAS_MODELOS P ON P.COD_PLAN_VENTA_MODELO = CC.COD_PLAN_VENTA_MODELO
WHERE CC.COD_COBERTURA = :COD_COBERTURA
INTO :COD_PLAN_VENTA_MODELO, :PLAN_VENTA_MODELO;
```

repetida en 4 ramas del procedure (búsqueda por código, por nombre, por documento, por cliente de configuración). Es un `SELECT FIRST 1` sin orden explícito: cuando `COBERTURA_PLAN_MODELO` tiene más de una fila para la misma `COD_COBERTURA`, el resultado es no determinístico.

Se verificó (`search_objects`/`extract_ddl` vía MCP `jk3-PLENITEST`) que `COBERTURA_PLAN_MODELO` existe y que no hay hoy ningún webservice que liste sus filas por `COD_COBERTURA` (sí existe `Get_Plan_venta_modeloxSuc`, pero filtra por sucursal, no por cobertura).

`dependencias/dependencias.json` del formulario no declara ningún browser (array vacío) pese a que el evento ya usa `BrowsersJKMT.Iniciar` — dependencia faltante preexistente, fuera de alcance de este change (ver "Impact" en proposal.md).

## Goals / Non-Goals

**Goals:**
- Detectar, en el momento de elegir un contrato desde el browser, si su cobertura tiene más de un plan de venta modelo configurado.
- Dejar que el operador elija cuál usar, sin cambiar el caso de un solo plan (mayoría de los casos hoy).

**Non-Goals:**
- No se toca `CONSULTA_CO_TITULAR_FILTRTODOS` ni el browser que lo usa — evita impacto sobre otros flujos que ya dependen de ese `FIRST 1` (ver riesgo abajo).
- No se resuelve la dependencia faltante de browsers en `dependencias/dependencias.json` (preexistente, no introducida por este change).
- No se agrega ninguna regla de negocio sobre cuál plan "debería" ganar — la decisión es siempre manual del operador.

## Decisions

### Nuevo SP + webservice de solo lectura, en vez de modificar `CONSULTA_CO_TITULAR_FILTRTODOS`
Se agrega `PROC_LIST_PLANES_COBERTURA(P_COD_COBERTURA)`, que devuelve **todas** las filas de `COBERTURA_PLAN_MODELO` x `PLANES_VENTAS_MODELOS` para esa cobertura (en vez de alterar el `FIRST 1` existente para que devuelva todo el set). Webservice homónimo `PROC_LIST_PLANES_COBERTURA` (naming de `jk3-javascript-conventions`: el webservice toma el nombre exacto del SP).

- Alternativa descartada: modificar `CONSULTA_CO_TITULAR_FILTRTODOS` para que devuelva todas las combinaciones de plan por fila. Se descarta porque ese procedure alimenta directamente dos browsers (`buscarContratosPrenecesidad`, `buscarContratosPrenecesidad_fut`) consumidos también por otras ramas de búsqueda (nombre, documento, cliente de configuración) — multiplicar filas ahí rompería la grilla de resultados del browser (un contrato aparecería N veces) para todo consumidor existente, no solo para este flujo.
- `PROC_LIST_PLANES_COBERTURA` es público (prefijo `PROC_`, sin SP intermedio) e invocado directo por el webservice ⇒ lleva el contrato `RESULTADO`/`MENSAJE_ERROR` (`firebird-conventions`).

### La modal se dispara en el callback del browser, no en el SP de búsqueda
Tras `seleccionado` en `BrowsersJKMT.Iniciar(...)`, antes de armar `jsonPrevision`, el evento llama a `WebserviceJKMT.Ejecutar("PROC_LIST_PLANES_COBERTURA", { COD_COBERTURA: seleccionado.COD_COBERTURA }, ...)`:
- 1 fila → sigue el flujo actual tal cual (sin modal), usando esa fila como hoy usa `seleccionado.COD_PLAN_VENTA_MODELO`/`PLAN_VENTA_MODELO`.
- más de 1 fila → abre una modal nueva (radios, patrón del mockup de la tarea) con esas filas; solo al confirmar se arma `jsonPrevision`/se actualizan las variables globales/se llama `abrirModalNuevoTitular`/`logicaPrevision`, igual que hoy pero con el `COD_PLAN_VENTA_MODELO` elegido.
- cancelar la modal no agrega nada a `jsonPrevision` (requisito del spec).

### Modal como control nuevo del formulario, no HTML inyectado por JS
Se crea un control contenedor de modal (y sus radios internos) con `crear_control` en `100384994-llamada_dat_per`, siguiendo el patrón de otras modals ya existentes en el formulario (ver `abrirModalNuevoTitular`), en vez de construir el HTML a mano con `.replace()` de marcadores — es el mecanismo estándar de modals del formulario y evita manejar manualmente el ciclo de vida de Bootstrap modal.

## Risks / Trade-offs

- [El operador podría no notar que apareció una modal nueva en un flujo que antes era de un solo paso] → Mitigación: la modal solo aparece cuando hay ambigüedad real (>1 plan); el caso de 1 plan no cambia.
- [Un tercer SP leyendo `COBERTURA_PLAN_MODELO` con un criterio de selección distinto al de `CONSULTA_CO_TITULAR_FILTRTODOS` podría divergir si en el futuro alguien cambia el criterio del `FIRST 1`] → Mitigación: `PROC_LIST_PLANES_COBERTURA` no aplica ningún criterio de selección, solo lista; la decisión queda en el operador, no en el SP.
- [Dependencia de browser faltante preexistente en `dependencias/dependencias.json`] → Fuera de alcance; señalado en proposal.md para que el desarrollador decida si corresponde linkearla aparte.
