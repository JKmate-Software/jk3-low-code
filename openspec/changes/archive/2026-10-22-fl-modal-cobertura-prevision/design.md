## Context

`CONTROL_FORM_10038923_CLICK` (ver `JK3-ADA/Forms/100384994-llamada_dat_per/eventos/100384994-10038923-CONTROL_FORM_10038923_CLICK.js`) abre el browser `buscarContratosPrenecesidad`/`buscarContratosPrenecesidad_fut`, cuya consulta es `CONSULTA_CO_TITULAR_FILTRTODOS`. Ese procedure resuelve `COD_COBERTURA` con:

```sql
(SELECT FIRST 1 PC.COD_COBERTURA
FROM PLAN_SERV_SOC_COBERTURAS PC
WHERE PC.COD_PLAN_SERVICIO_SOCIAL = PP.COD_PLAN_SERVICIO_SOCIAL)
```

repetida en las ramas por código, por cliente de configuración y por configuración entrante (las ramas por nombre/documento delegan recursivamente en el mismo procedure y heredan el comportamiento). Es un `SELECT FIRST 1` sin orden explícito: cuando `PLAN_SERV_SOC_COBERTURAS` tiene más de una fila para el mismo `COD_PLAN_SERVICIO_SOCIAL`, el resultado es no determinístico.

El browser expone `COD_PLAN_SERVICIO` (alias de `COD_PLAN_SERVICIO_SOCIAL` del contrato) en el objeto `seleccionado` del callback — confirmado contra el `RETURNS` real de `CONSULTA_CO_TITULAR_FILTRTODOS` (`extract_ddl`) — por lo que no hace falta tocar el browser ni ese procedure para disponer del dato de entrada de este change.

Ya existe un caso resuelto de forma análoga para `COD_PLAN_VENTA_MODELO`: change archivado en `openspec/changes/archive/2026-10-22-fl-modal-plan-venta-modelo/` (tarea #6428), capability `llamada_dat_per/seleccion-plan-venta-modelo-prevision`. Ese cambio agregó `PROC_LIST_PLANES_COBERTURA(P_COD_COBERTURA)` (contrato `RESULTADO`/`MENSAJE_ERROR`) + webservice homónimo + una modal que se dispara en el callback del browser, antes de armar `jsonPrevision`. El evento ya invoca ese webservice con `seleccionado.COD_COBERTURA`.

Se verificó (`get_dependencies` sobre `PLAN_SERV_SOC_COBERTURAS`) que ya existen dos procedures que leen esa tabla por `COD_PLAN_SERVICIO_SOCIAL`:
- `PROC_GET_COBERT_X_PLAN_SS(COD_PLAN_SERVICIO)`: devuelve **todas** las columnas de `COBERTURA` (incluido un `MONTO` calculado), sin contrato `RESULTADO`/`MENSAJE_ERROR`, sin prefijo `P_` en el parámetro. Sin webservice linkeado (confirmado con `consultar_webservice_por_nombre`: no existe).
- `PROC_COBERT_X_PLAN_SS(COD_PLAN_SERVICIO)`: devuelve `DESCRIPCION` concatenada ("cobertura / plan modelo"), `COD_COBERTURA`, `COD_PLAN_MODELO`, vía `INNER JOIN` con `COBERTURA_PLAN_MODELO` — excluiría coberturas sin plan de venta modelo configurado, y tampoco sigue el contrato `RESULTADO`/`MENSAJE_ERROR` ni el prefijo `P_`.

Ninguno de los dos sigue el patrón ya establecido por `PROC_LIST_PLANES_COBERTURA`, que es el procedure inmediatamente aguas abajo en el mismo flujo.

`dependencias/dependencias.json` del formulario sigue sin declarar ningún browser — señalamiento preexistente, ya hecho en `fl-modal-plan-venta-modelo`, fuera de alcance de este change.

## Goals / Non-Goals

**Goals:**
- Detectar, en el momento de elegir un contrato desde el browser, si su plan de servicio social tiene más de una cobertura configurada.
- Dejar que el operador elija cuál cobertura usar, sin cambiar el caso de una sola cobertura (mayoría de los casos hoy), y encadenar la elección con el paso de plan de venta modelo ya existente sin tocarlo.

**Non-Goals:**
- No se toca `CONSULTA_CO_TITULAR_FILTRTODOS` ni el browser que lo usa — mismo criterio que `fl-modal-plan-venta-modelo`, evita impacto sobre otros consumidores del browser.
- No se modifica `PROC_LIST_PLANES_COBERTURA` ni su modal (`abrirModalPlanVentaModelo`): siguen recibiendo una `COD_COBERTURA` como entrada, solo que ahora puede venir de la elección del operador en vez de `seleccionado.COD_COBERTURA` directo.
- No se reutilizan ni modifican `PROC_GET_COBERT_X_PLAN_SS` ni `PROC_COBERT_X_PLAN_SS` (ver Decisions).
- No se agrega ninguna regla de negocio sobre cuál cobertura "debería" ganar — la decisión es siempre manual del operador.

## Decisions

### Nuevo SP + webservice de solo lectura, en vez de reusar `PROC_GET_COBERT_X_PLAN_SS`/`PROC_COBERT_X_PLAN_SS`
Se agrega `PROC_LIST_COBERTURAS_PLAN_SS(P_COD_PLAN_SERVICIO_SOCIAL)`, que devuelve únicamente `COD_COBERTURA` + `DESCRIPCION` de `PLAN_SERV_SOC_COBERTURAS` x `COBERTURA` para ese plan, con el contrato `RESULTADO`/`MENSAJE_ERROR` — mismo patrón que `PROC_LIST_PLANES_COBERTURA`, el procedure inmediatamente siguiente en el flujo.

- Alternativa descartada: reusar `PROC_GET_COBERT_X_PLAN_SS`. Devuelve ~20 columnas de `COBERTURA` (incluido un `MONTO` agregado) que la modal no necesita, no valida `P_COD_PLAN_SERVICIO_SOCIAL` ni sigue el contrato `RESULTADO`/`MENSAJE_ERROR` — adoptarlo tal cual rompería el manejo de error uniforme que ya usa el webservice de `PROC_LIST_PLANES_COBERTURA` en el mismo evento, y exponer un webservice nuevo sobre un SP que no sigue las convenciones no es más barato que escribir uno nuevo que sí las sigue.
- Alternativa descartada: reusar `PROC_COBERT_X_PLAN_SS`. Su `INNER JOIN` con `COBERTURA_PLAN_MODELO` excluye coberturas sin plan de venta modelo configurado — cambiaría el universo de coberturas mostradas de forma no equivalente a lo que hoy resuelve `CONSULTA_CO_TITULAR_FILTRTODOS` (que no filtra por eso), y mezclaría en un solo paso una responsabilidad (listar coberturas) que este change mantiene separada de la siguiente (listar planes de venta modelo por cobertura), para no tener que tocar `PROC_LIST_PLANES_COBERTURA`/su modal.
- `PROC_LIST_COBERTURAS_PLAN_SS` es público (prefijo `PROC_`, sin SP intermedio) e invocado directo por el webservice ⇒ lleva el contrato `RESULTADO`/`MENSAJE_ERROR` (`firebird-conventions`).

### La modal se dispara en el callback del browser, antes del paso de plan de venta modelo
Tras `seleccionado` en `BrowsersJKMT.Iniciar(...)`, antes de la llamada ya existente a `PROC_LIST_PLANES_COBERTURA`, el evento llama primero a `WebserviceJKMT.Ejecutar("PROC_LIST_COBERTURAS_PLAN_SS", { P_COD_PLAN_SERVICIO_SOCIAL: seleccionado.COD_PLAN_SERVICIO }, ...)`:
- 1 fila → sigue el flujo actual tal cual (sin modal de cobertura), usando esa fila como la `COD_COBERTURA` que hoy se arma con `seleccionado.COD_COBERTURA` para invocar `PROC_LIST_PLANES_COBERTURA`.
- más de 1 fila → abre una modal nueva (radios, mismo patrón visual que `abrirModalPlanVentaModelo`) con esas coberturas; solo al confirmar se invoca `PROC_LIST_PLANES_COBERTURA` con la `COD_COBERTURA` elegida, y de ahí el flujo sigue exactamente igual que hoy (incluida la modal de plan de venta modelo si corresponde).
- cancelar la modal no invoca `PROC_LIST_PLANES_COBERTURA` ni agrega nada a `jsonPrevision` (requisito del spec).

### Modal como control nuevo del formulario, no HTML inyectado por JS
Se crea un control contenedor de modal (y sus radios internos) con `crear_control` en `100384994-llamada_dat_per`, siguiendo el mismo patrón ya usado para la modal de plan de venta modelo (`abrirModalPlanVentaModelo`) y otras modals del formulario (`abrirModalNuevoTitular`), en vez de construir el HTML a mano con `.replace()` de marcadores.

## Risks / Trade-offs

- [Dos modals encadenadas (cobertura → plan de venta modelo) en el peor caso, si ambas tienen más de una opción] → Mitigación: cada modal solo aparece cuando hay ambigüedad real en ese nivel; la mayoría de los contratos no dispara ninguna de las dos.
- [Un tercer SP leyendo `PLAN_SERV_SOC_COBERTURAS` con un criterio de selección distinto al de `CONSULTA_CO_TITULAR_FILTRTODOS` podría divergir si en el futuro alguien cambia el criterio del `FIRST 1`] → Mitigación: `PROC_LIST_COBERTURAS_PLAN_SS` no aplica ningún criterio de selección, solo lista; la decisión queda en el operador, no en el SP.
- [Dependencia de browser faltante preexistente en `dependencias/dependencias.json`] → Fuera de alcance; ya señalado en `fl-modal-plan-venta-modelo`.
