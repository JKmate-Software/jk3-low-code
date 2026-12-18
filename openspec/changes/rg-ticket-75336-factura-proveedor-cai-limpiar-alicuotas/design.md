## Context

Ver proposal.md (Why) y `docs/explorations/75336-medellin-test-analisis.md`.

- El JS del formulario `1002011537` es distinto en las dos bases. Medellín tiene los eventos del
  2026-05-11 (`FORM_SCRIPTS` de 3.616 líneas) y DESARROLLO los de diciembre (4.966 líneas, con 74481,
  73367, 75203, 75646, 75774, 75240 y #7220). `FORM_SCRIPTS` es un único evento: copiar el de
  DESARROLLO a Medellín arrastraría todas esas diferencias.
- Las tres funciones del change difieren poco entre las bases:
  - `grabarSemiDetCompProvAlicuota()` es idéntica.
  - `validarNroComprobante()`: DESARROLLO tiene además la rama Honduras (75203) y `NOTACREDITO` en
    Santa Rosa. La rama general es igual.
  - `limpiar()`: DESARROLLO suma la habilitación de botones de búsqueda, `codigo_proveedor = ""` y la
    restauración de rótulos (74481).
- `PROC_CTRL_NRO_COMPPROV` tiene la misma firma en las dos bases. Solo difieren el formato y el largo de
  la variable `TIPO_COMPROBANTE` (15 en Medellín, 50 en DESARROLLO).
- `PROC_INSERT_SEMI_DET_PROV_ALI` de Medellín difiere de DESARROLLO solo en lo que cambió 75240.
  `JKMT_TOTAL_IMP_ART_PROV_NU`, de la que depende, tiene la misma firma (con `PERCEP_IVA` y
  `PERCEP_IMPUESTO`) en las dos bases.
- DESARROLLO no tiene `PRJ_COLOMBIA`: la rama nueva solo se puede ejercitar en `medellin-test`.

## Goals / Non-Goals

**Goals:**
- Los tres acuerdos funcionando en Medellín sin alterar el comportamiento de otros países.
- El mismo código fuente en DESARROLLO y en Medellín para las tres funciones y el SP, para que un pase
  futuro del formulario no los pise.

**Non-Goals:**
- Sincronizar el resto del formulario o de sus SP con Medellín.
- Rete IVA y los SP `_JK3` de retenciones.
- Depurar las facturas duplicadas ya grabadas.

## Decisions

### D1. Reutilizar `ValidarNroComp` / `PROC_CTRL_NRO_COMPPROV` con una rama `PRJ_COLOMBIA`
El SP ya recibe `PNRO_CAI` y ya resuelve Paraguay por precompilador: se suma otro bloque `IF` al
principio, antes del control actual por número. Si encuentra el timbrado repetido, setea
`COD_COMPROBANTE_PROVEEDOR`, `MENSAJE` y `RESULTADO = 0`, y sale. Si no, sigue el flujo actual intacto.
- *Alternativa descartada*: SP y webservice nuevos (`PROC_VAL_NRO_CAI_COMP_PROV`). Duplicaría la
  llamada desde el JS y sumaría dependencias, cuando el contrato existente ya alcanza.
- *Alternativa descartada*: proxy con un `PRV_*` por país (patrón de `firebird-conventions`). El SP ya
  tiene la lógica de Paraguay inline. Separar solo Colombia dejaría el SP a medio refactorizar, y
  refactorizar Paraguay está fuera del alcance.
- La firma no cambia: riesgo MEDIO para `modificarComprobantesProveedores`, que en Colombia no envía
  `PNRO_CAI` y por lo tanto no entra en la rama nueva.

### D2. Criterio del control
Mismo proveedor + mismo `NRO_CAI` (`UPPER(TRIM(...))`), solo entre comprobantes cuyo
`TIPO_COMPROBANTE = 'Factura'`, sin anulados, y solo cuando el comprobante que se carga es una factura.
- Milton pidió "que no se haya usado en otra factura". En medellin-test hay 476 números de factura
  compartidos por proveedores distintos en 2026 (la factura 160 la emitieron 8 proveedores): un control
  global bloquearía facturas legítimas. Queda documentado para comentárselo al cliente.
- No hace falta excluir "el comprobante que se edita": en `abm/ordenescompra` la validación corre sobre
  una factura nueva (antes de `PROC_GUARDAR_SEMI_COMPPROVEEDOR` no existe en `COMPROBANTES_PROVEEDORES`),
  y el único otro consumidor no envía `PNRO_CAI` en Colombia.
- `UPPER(TRIM(NRO_CAI))` no usa índice. Se filtra primero por `COD_PROVEEDOR` (índice de FK), lo que deja
  pocas filas por proveedor.

### D3. JS: cambiar las funciones existentes, no crear nuevas
- `validarNroComprobante()`: en la rama general se agrega
  `parametros.PNRO_CAI = ($("#NRO_CAI").val() || "").trim() === "" ? undefined : $("#NRO_CAI").val().trim();`.
  Va sin `existePrecompilador("PRJ_COLOMBIA")` en el JS: el SP decide por precompilador, y fuera de
  Colombia ignora `PNRO_CAI` en esa rama. Así el JS no duplica la regla.
- `limpiar()`: se agregan las líneas que vacían `NRO_CAI`, `FECHA_VENCIMIENTO_CAI` y
  `stNroDocumentoSoporte`, y que ponen las cinco fechas con `moment().format("DD/MM/YYYY")`. No se crea
  una función nueva: sus tres llamadas buscan dejar la pantalla como nueva.
- `grabarSemiDetCompProvAlicuota()`: se quita el `result.ERROR = 1` (variable no declarada) y se agregan
  `BSAlert` en el `callbackError` y para `RESULTADO == 0`, devolviendo el texto. En `btnCerrar`, las dos
  llamadas asignan el retorno a `resultado_function`, que ya se revisa a continuación (hoy se revisa
  pero nunca se reasigna).
- Código reemplazado: se comenta con fecha y ticket, sin borrarlo (`jk3-javascript-conventions`).

### D4. Entrega a Medellín
- **SP**: los mismos `CREATE OR ALTER` de DESARROLLO, copiados a
  `db-scripts/ordenescompra/otras-bases/medellin-75336-*.sql`. Los corre el desarrollador a mano en
  `medellin-test` y después en producción; el agente no escribe en bases de clientes.
- **JS**: para cada evento tocado (`FORM_SCRIPTS`, `btnCerrar`) se arma la versión de Medellín = su
  código actual (leído de `medellin-test`) con los mismos parches de D3, aplicados en las mismas
  funciones. Se dejan en `docs/tickets/75336-pase-medellin/` (un `.js` por evento más un `README.md` con
  el diff contra el código actual de Medellín), y el desarrollador los pega con la herramienta de JK3.
- *Alternativa descartada*: llevar el formulario completo de DESARROLLO (2–3 días más, y SP de Medellín
  con lógica propia de Colombia que habría que fusionar).

## Risks / Trade-offs

- [El cliente carga el timbrado con o sin prefijo o ceros, de forma inconsistente] → El control compara
  el texto tal como se escribe. Si aparecen falsos negativos por formato, se evalúa normalizar en un
  change aparte.
- [Desde el 27/10 `NRO_CAI` se graba vacío en Medellín, aunque el formulario lo pide obligatorio] → En
  la prueba en `medellin-test` (task 5.x) se confirma que el valor cargado llega a
  `COMPROBANTES_PROVEEDORES.NRO_CAI`. Si no llega, el control no tiene contra qué comparar y hay que
  revisarlo antes del pase a producción.
- [Los parches de Medellín se arman sobre un `FORM_SCRIPTS` que alguien podría modificar en el medio] →
  Antes de pegar, el desarrollador relee el evento del cliente y lo compara con la copia usada.
- [DESARROLLO no tiene `PRJ_COLOMBIA`] → En DESARROLLO se verifica que no hay regresión (rama general
  sin cambios); la rama Colombia se prueba en `medellin-test`.

## Migration Plan

1. DESARROLLO: respaldo y script de `PROC_CTRL_NRO_COMPPROV` (con ok del desarrollador), edición de los
   dos eventos, `compilar_y_previsualizar`, pruebas sin regresión.
2. `medellin-test` (a mano): rollback de los dos SP, los dos scripts de `otras-bases/`, eventos
   parcheados, prueba de los escenarios de las specs.
3. Producción de Medellín: lo mismo, con el ok del cliente.
4. Rollback: los `-rollback.sql` de cada SP y la versión anterior de los eventos (historial en
   `PROCESOS_SISTEMAS_EVENTOS`/`PROCESOS_SIS_CONTROL_EVENTOS`).
