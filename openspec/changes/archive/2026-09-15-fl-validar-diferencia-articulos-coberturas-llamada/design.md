## Context

`llamada_art` (100384996) y `llamada_cob_paq` (100384995) ya comparten la misma función
`cargarTotalesResumenLlamada(codLlamada)` (idéntica en ambos `eventos/*-FORM_SCRIPTS.js`), que
ejecuta `WebserviceJKMT.Ejecutar("PROC_GET_TOTALES_ART_COB_LLAM", {COD_LLAMADA: codLlamada}, ...)` y
guarda el resultado en `#lblDiferencia` (texto formateado) y `#hidDiferencia` (numérico,
`DIFERENCIA_NUM`), con manejo de error vía `BSNotify(..., "warning")`.

Los dos puntos de decisión que hoy leen ese estado de forma distinta:
- `llamada_art`, `iniciarValidacion()` (línea 1147): compara `$("#lblDiferencia").text()` contra los
  literales `"$ 0,00"` / `"$ -0,00"`.
- `llamada_cob_paq`, `obtenerDiferenciaTotal()`/`tieneDiferenciaEnCero()`
  (`CONTROL_FORM_10038942_CLICK.js`, línea 6-13): leen `$("#hidDiferencia").val()` con tolerancia
  `0.01`, sin volver a consultar el webservice.

Ver `proposal.md` - Why para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Que ambos formularios decidan "existe diferencia" con el mismo campo numérico (`DIFERENCIA_NUM`)
  y la misma tolerancia (`0.01`).
- Que la decisión se tome sobre un valor recién consultado a `PROC_GET_TOTALES_ART_COB_LLAM`, no
  sobre un texto formateado ni sobre un hidden potencialmente desactualizado.

**Non-Goals:**
- No se crea un módulo JS compartido entre `llamada_art` y `llamada_cob_paq`: el IDE JK3 compila cada
  formulario de forma independiente y no hay un mecanismo confirmado de include entre `eventos/*.js`
  de formularios distintos (la única referencia a JS "global" en este código, `jsFunModerno.js`, es un
  script de layout ajeno a esta validación). La unificación es de **criterio y tolerancia**, aplicado
  de forma duplicada en ambos formularios — igual que ya ocurre hoy con
  `cargarTotalesResumenLlamada()`, que está copiada idéntica en los dos.
- No se toca `PROC_GET_TOTALES_ART_COB_LLAM` ni su contrato — ya devuelve `DIFERENCIA_NUM`.
- No se toca el resto de `logicaConvertir()` ni el flujo de confirmación (`BSConfirmAsync`).

## Decisions

- **Refrescar antes de decidir, no reusar el último valor cacheado por `cargarTotalesResumenLlamada()`.**
  En ambos formularios, el punto de validación va a invocar `PROC_GET_TOTALES_ART_COB_LLAM`
  directamente (vía `await WebserviceJKMT.Ejecutar(...)`) e inspeccionar `DIFERENCIA_NUM` de la
  respuesta, en vez de leer `#hidDiferencia`. Alternativa descartada: confiar en que
  `cargarTotalesResumenLlamada()` ya corrió justo antes — se descarta porque es exactamente la causa
  raíz del bug en `llamada_cob_paq` (el hidden puede quedar desactualizado si otro flujo no lo
  refrescó).
- **Tolerancia `0.01` en ambos formularios**, igual a la que ya usa `llamada_cob_paq` hoy — no hay
  motivo de negocio para un valor distinto y ya es el criterio numérico correcto.
- **`iniciarValidacion()` en `llamada_art` se mantiene `async`** (ya lo es) y usa `await` sobre el
  nuevo llamado a `PROC_GET_TOTALES_ART_COB_LLAM`, con el mismo bloque `try/catch` que ya envuelve el
  resto de la función (línea 1149-1169), mostrando `BSAlert`/`alert(error)` como ya hace el resto de
  la función ante un error del webservice — no se introduce un patrón de manejo de error nuevo.
- **`tieneDiferenciaEnCero()` en `llamada_cob_paq` pasa a ser `async`** (hoy es síncrona, leyendo el
  hidden). Su único caller (línea 27 de `CONTROL_FORM_10038942_CLICK.js`) ya está dentro de una IIFE
  `async function() {...}` con `await` para otras llamadas (`BSConfirmAsync`, `logicaConvertir`), así
  que agregar `await tieneDiferenciaEnCero()` es consistente con el resto del bloque y no requiere
  reestructurar el flujo.
- **No se elimina `#hidDiferencia`/`#lblDiferencia`** ni la lógica de `cargarTotalesResumenLlamada()`:
  esos labels siguen mostrando el resumen en pantalla; solo cambia de dónde lee el *punto de decisión*
  que bloquea/permite la conversión.

## Risks / Trade-offs

- [Duplicar la nueva lógica en dos formularios en vez de compartir un helper] → Mitigación: mantener
  el mismo nombre de función (`obtenerDiferenciaTotal`) y misma tolerancia en ambos, documentado acá y
  en las specs de cada capability, para que un cambio futuro de tolerancia se note si solo se aplica en
  uno de los dos.
- [Una llamada de red adicional a `PROC_GET_TOTALES_ART_COB_LLAM` en el momento del click, donde antes
  `llamada_cob_paq` solo leía el DOM] → Mitigación: es la misma consulta que ya se dispara en
  `cargarTotalesResumenLlamada()`, de bajo costo, y solo ocurre una vez por click de conversión (no en
  loop).
- [`tieneDiferenciaEnCero()` pasa a ser async, y algún otro código no relevado podría estar
  llamándola de forma síncrona] → Mitigación: la tarea de implementación (tasks.md) incluye buscar
  otros usos de `obtenerDiferenciaTotal`/`tieneDiferenciaEnCero` dentro de `100384995-llamada_cob_paq`
  antes de dar el cambio por terminado.
