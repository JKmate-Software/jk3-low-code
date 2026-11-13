# Proposal

## Why

En `tepic-prod` el formulario `abm/costos_parcelas` informaba "Costos guardados" al cargar costos en
CRIPTAS / ETERNIDAD, letras A–O, números 1–10, pero no grababa nada. Las parcelas tenían
`UBICACION_LETRA`/`UBICACION_NUMERO` en NULL, así que el rango no encontraba ninguna parcela y
`PROC_INS_COSTOS_PARCELAS` igual devolvía `RESULTADO = 1`. El dato ya se corrigió a mano en esa base.
Falta que el formulario deje de informar éxito cuando no hizo nada, y que el mensaje de búsqueda sin
resultados diga qué pasa realmente.

El análisis de calidad del formulario encontró, además, otros defectos que pueden ocultar errores o
dejar la pantalla en un estado inconsistente.

## What Changes

- Al buscar sin resultados, en las dos solapas (`BuscarCostosVariables` y `BuscarCostosFijos` en
  `FORM_SCRIPTS`), el mensaje pasa de "No hay parcelas con costos" a
  **"Este rango de parcelas aun no tiene costos cargados"**.
- `PROC_INS_COSTOS_PARCELAS` y `PROC_INS_COSTOS_FIJOS_PARCELAS` devuelven `RESULTADO = 0` con
  `MENSAJE_ERROR = 'No hay parcelas en el rango indicado'` cuando zona/manzana/letras/números no
  encuentran ninguna parcela, en vez de informar éxito sin grabar.
- `BuscarCostosFijos` limpia `grillaCostosFijos` cuando no hay resultados (hoy limpia
  `grillaCostosParcelas`, que es la de la otra solapa).
- `BTN_GUARDAR_CLICK` y `BTNGUARDARCOSTOSFIJOS_CLICK` verifican que la respuesta tenga filas antes de
  leer `resultados[0]`. Si viene vacía, ocultan el spinner y muestran un error, en vez de cortarse en
  silencio.
- Los callbacks de error de los cuatro webservices pasan de `alert(error)` a `BSAlert(error)`.

Fuera de alcance (queda como deuda en `design.md`): refrescar la grilla después de guardar, eliminar
eventos huérfanos, validar que costos fijos tenga al menos un importe, limpiar el `#COSTO_TERRENO`
inexistente y declarar dependencias.

## Capabilities

### New Capabilities
- `costos_parcelas/carga-costos-parcelas`: consulta y carga de costos variables y fijos por rango de
  parcelas (zona, manzana, letra y número). Cubre los mensajes que ve el usuario cuando el rango no
  tiene costos o no tiene parcelas, y el manejo de respuestas vacías o con error.

### Modified Capabilities
_Ninguna._ `consultaDeParcelas/costo-parcela` trata la consulta del costo desde otro formulario y no
cambia.

## Impact

**Formulario afectado**: `JK3-ADA/Forms/111741392-costos_parcelas/` (`abm/costos_parcelas`)
- `eventos/111741392-FORM_SCRIPTS.js`: mensaje sin resultados, grilla correcta a limpiar y `BSAlert`.
- `eventos/111741392-111746380-BTN_GUARDAR_CLICK.js`: control de respuesta vacía y `BSAlert`.
- `eventos/111741392-1124652-BTNGUARDARCOSTOSFIJOS_CLICK.js`: control de respuesta vacía y `BSAlert`.

**Tools MCP para el cambio estructural**: ninguna. Solo se editan eventos existentes (edición directa
del `.js`) y después `compilar_y_previsualizar`.

**Cambios de BD** (sin cambios de esquema; solo lógica interna, misma firma):
- `PROC_INS_COSTOS_PARCELAS` → `db-scripts/costos_parcelas/pendientes/proc-ins-costos-parcelas-rango-vacio.sql`
- `PROC_INS_COSTOS_FIJOS_PARCELAS` → `db-scripts/costos_parcelas/pendientes/proc-ins-costos-fijos-parcelas-rango-vacio.sql`

**Consumidores (`JKMT_DONDE_SE_USA`)**:
- `PROC_INS_COSTOS_FIJOS_PARCELAS` → `abm/costos_parcelas` / `BTNGUARDARCOSTOSFIJOS_CLICK`
  (`btnGuardarCostosFijos`), riesgo **MEDIO**: cambia la lógica interna, no la firma. Un rango sin
  parcelas pasa a devolver `RESULTADO = 0`.
- `PROC_INS_COSTOS_PARCELAS` → `JKMT_DONDE_SE_USA` no devolvió consumidores en DESARROLLO, aunque
  `BTN_GUARDAR_CLICK` de este formulario lo invoca por nombre. Se asume ese único consumidor
  (riesgo **MEDIO**, mismo motivo).

**Dependencias nuevas a declarar en `dependencias.json`**: ninguna. Que los cuatro webservices que
ya usa el formulario no estén declarados es una deuda previa, fuera de alcance.
