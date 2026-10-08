## Context

Ver proposal.md (Why). Estado actual relevado vía MCP y desde el formulario ya montado:

- `GRILLA_LISTADO_COMPROBANTES` (control 100202070, multiselección) tiene 15 columnas; su `POSICION` hoy es
  1..15 y su `ORDEN` (parte del ID `CONTROL_GRID_100202070_<ORDEN>`) va de 2 a 17 con huecos (1 y 11 no existen).
- La grilla se llena en `cargarGrilla()` (`eventos/1002011603-FORM_SCRIPTS.js`) con el webservice
  `getAsientosCompras` (`SELECT * FROM PROC_TRAER_ASIENTOS_COMPRAS(...)`); ahí mismo, en el loop sobre
  `resultados`, se arman las celdas HTML (`VER_ASIENTO` → `levantarModal(COD_ASIENTO_MODULO)`, íconos de
  estado, `TOTAL`). `BTNACTUALIZAR_CLICK` solo llama a `cargarGrilla()`.
- `eliminarAsientoXFila()` ya filtra las filas seleccionadas con `fila.COD_ASIENTO_MODULO != null` usando
  `FuncionesGrillas.seleccionado`/`data(...).filas`: es el patrón local a reusar en `imprimirAsiento()`.
- `PROC_TRAER_ASIENTOS_COMPRAS` devuelve `COD_PROVEEDOR` pero no nombre ni NIT. Además hace
  `SELECT AM.COD_ASIENTO ... INTO :COD_ASIENTO_MODULO` sin resetear la variable: si un comprobante no tiene
  fila en `ASIENTOS_MODULOS`, en Firebird la variable conserva el valor de la fila anterior.
- `PROC_GET_ASIENTOS_MODULOS_ENCAB` (dataset del encabezado de `reporteAsientoModulos`) ya devuelve
  `CLIENTE_PROV`/`CLIENTE_RUT` desde `PROVEEDORES.RAZON_SOCIAL`/`CUIT` para asientos de compras.
- Pie: `CONTROL_FORM_100202082` (`justify-content-end`) con `btnGenerarAsiento` (ORDEN 1) y `btnEliminarAsiento`
  (ORDEN 2), ambos `col-md-3`.
- Referencia: `abm/administradorAsientosVentas` (1002011618) ya implementa `verComprobante()` e
  `imprimirAsiento()` en su `FORM_SCRIPTS`.

## Goals / Non-Goals

**Goals:**
- Reusar el patrón y los objetos de `administradorAsientosVentas` sin crear SPs, webservices ni reportes nuevos.
- Cambio de BD mínimo y retrocompatible (solo campos de salida al final + reset de variable).

**Non-Goals:**
- Modificar `administradorAsientosVentas`, `reporteAsientoModulos` ni sus SPs de dataset.
- Cambiar el contenido de los asientos generados.

## Decisions

1. **NIT/proveedor desde el SP, no desde JS.** Se agregan `RAZON_SOCIAL VARCHAR(50)` y `CUIT VARCHAR(30)` al final
   de `RETURNS` de `PROC_TRAER_ASIENTOS_COMPRAS`, con un subselect a `PROVEEDORES` por `COD_PROVEEDOR` dentro del
   loop (mismo patrón que `CODIGO_COMP`). Tipos iguales a los de `PROVEEDORES`. Al final para no alterar el orden
   de los campos existentes. Alternativa descartada: un segundo webservice por fila desde JS (N llamadas,
   prohibido por convención de llamadas en bloque).
   Los nombres de campo coinciden con las columnas de `PROVEEDORES` y con el `CAMPO` de las columnas de grilla
   nuevas; como `getAsientosCompras` hace `SELECT *`, el webservice no necesita cambios.
2. **Reset de `COD_ASIENTO_MODULO` por iteración.** Se agrega `COD_ASIENTO_MODULO = NULL;` antes
   del `SELECT ... INTO` (`CODIGO_COMP` ya se resetea). Necesario para que "Imprimir Asiento" pueda filtrar
   correctamente las filas sin asiento; también corrige el filtro que ya usa `eliminarAsientoXFila()`, que hoy
   deja pasar una fila sin asiento si la anterior lo tenía. Se aprovecha el mismo script del SP.
3. **Ver comprobante = patrón de ventas.** Función `verComprobante(codComprobanteProveedor)` en `FORM_SCRIPTS`:
   `WebserviceJKMT.Ejecutar('PROC_GET_FORMATO_COMPROBANTE', { COD_COMPROBANTE_PROVEEDOR: ... })` (resto de
   parámetros omitidos/`undefined`); con `RESULTADO = 0` → `BSAlert` con `MENSAJE_ERROR`; si no,
   `ReporteJKMT.stimulsoft(REPORTE_JK3, JSON.parse(JSON_PARAMETROS), '', false)`. La celda `VER_COMPROBANTE` se
   arma en el loop de `cargarGrilla()`, junto a `VER_ASIENTO` y con el mismo estilo de ícono `<i class='fas ...'>`
   (tomar el ícono de ventas). Validar que la
   respuesta no venga vacía antes de leer `[0]`.
4. **Imprimir asiento = patrón de ventas + filtro.** Función `imprimirAsiento()` en `FORM_SCRIPTS`: recorrer las
   filas seleccionadas igual que `eliminarAsientoXFila()`, juntar los `COD_ASIENTO_MODULO` no nulos separados por `|`, una sola
   llamada a `PROC_LLENAR_TABLA_TEMP_FILTRO` (`CLAVES`) y luego
   `ReporteJKMT.stimulsoft('reporteAsientoModulos', { P_FILTRO: FILTRO }, '', false)`. Sin selección o sin
   asientos → `BSAlert` y return. El evento `BTNIMPRIMIRASIENTO_CLICK` solo llama a `imprimirAsiento()`.
   Grafía `ReporteJKMT.stimulsoft`: la misma que usa el formulario de referencia (verificada al leer su código).
5. **Reorden solo por `POSICION`.** Se cambia `POSICION` con `modificar_columna_grilla`; `ORDEN` no se toca porque
   forma parte del ID de la columna (y de cualquier referencia en JS). Columnas nuevas con
   `agregar_columna_grilla` y luego su `POSICION`. Posiciones finales:

   | POS | CAMPO | ID actual |
   |---|---|---|
   | 1 | VER_ASIENTO | CONTROL_GRID_100202070_16 |
   | 2 | VER_COMPROBANTE | nueva |
   | 3 | CON_ASIENTO | CONTROL_GRID_100202070_17 |
   | 4 | BALANCEADO | CONTROL_GRID_100202070_12 |
   | 5 | CONTABILIZADO | CONTROL_GRID_100202070_13 |
   | 6 | CENTRO | CONTROL_GRID_100202070_14 |
   | 7 | CON_CUENTA | CONTROL_GRID_100202070_15 |
   | 8 | NRO_COMPROBANTE | CONTROL_GRID_100202070_2 |
   | 9 | CODIGO_COMP | CONTROL_GRID_100202070_3 |
   | 10 | CUIT | nueva |
   | 11 | RAZON_SOCIAL | nueva |
   | 12 | TIPO_COMPROBANTE | CONTROL_GRID_100202070_4 |
   | 13 | TOTAL | CONTROL_GRID_100202070_10 |
   | 14 | ASIENTO_MODELO | CONTROL_GRID_100202070_7 |
   | 15 | FECHA | CONTROL_GRID_100202070_5 |
   | 16 | FECHA_CONTABLE | CONTROL_GRID_100202070_6 |
   | 17 | FECHA_IVA | CONTROL_GRID_100202070_8 |
   | 18 | FECHA_ASIENTO | CONTROL_GRID_100202070_9 |

5b. **Ver Asiento sin asiento (agregado durante la prueba manual).** `levantarModal(codAsientoModulo)` valida que
   el código no sea nulo/vacío antes de abrir el iframe; si lo es, `BSAlert` con "El comprobante seleccionado no
   posee un asiento contable" (mismo texto y criterio que `abrirAsiento()` de `administradorAsientosVentas`).
   Motivo: el ícono se dibuja en todas las filas y con `clave=null` el ABM `asientos_modulos` falla con
   "conversion error from string null" (comportamiento previo al change, más visible tras el reset de
   `COD_ASIENTO_MODULO`). Alternativa descartada: no dibujar el ícono en filas sin asiento, que cambia el aspecto
   de la grilla sin necesidad.
6. **Botón en el pie.** `btnImprimirAsiento` (`COD_TIPO_CONTROL` 25, `col-md-3`, ORDEN 3) dentro de
   `CONTROL_FORM_100202082`, consistente con los otros dos botones.
7. **Sin cambios en el reporte.** El encabezado de `reporteAsientoModulos` ya trae proveedor/NIT; solo se verifica
   visualmente que el layout los muestre.

## Risks / Trade-offs

- [El NIT del cliente podría estar en `PROVEEDORES.NUMERO_DOCUMENTO` y no en `CUIT`] → pendiente de confirmar con
  el cliente; si fuera así, se cambia solo el subselect (`COALESCE(CUIT, NUMERO_DOCUMENTO)`) sin afectar specs.
- [El reset de `COD_ASIENTO_MODULO` cambia lo que ve `VER_ASIENTO` en filas sin asiento] → hoy esas filas podían
  mostrar el asiento de otro comprobante (bug); verificar en la prueba de regresión que el ícono `VER_ASIENTO`
  solo aparece/funciona en filas con asiento.
- [Grafía/forma de leer selección de `FuncionesGrillas` distinta a la de ventas] → copiar desde el código real de
  `administradorAsientosVentas`, no desde documentación.

## Migration Plan

1. Aplicar el script del SP (con confirmación del desarrollador). Es retrocompatible: el formulario actual sigue
   funcionando con las columnas nuevas ignoradas.
2. Cambios del formulario + compilación.
3. Rollback: reaplicar el DDL anterior del SP (guardado en el script como comentario) y revertir columnas/botón.

## Open Questions

- Confirmación del cliente sobre `PROVEEDORES.CUIT` como NIT (no cambia specs ni tareas, solo el subselect).
