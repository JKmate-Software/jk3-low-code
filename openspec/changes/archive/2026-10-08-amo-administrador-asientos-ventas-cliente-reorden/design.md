## Context

Ver proposal.md (Why). Estado actual relevado en `form.json`, eventos y BD:

- `GRILLA_LISTADO_COMPROBANTES` (control 100202189) tiene 15 columnas; su `POSICION` hoy va de 0 a 14
  (`VER_ASIENTO` en 0) y su `ORDEN` (parte del ID `CONTROL_GRID_100202189_<ORDEN>`) va de 1 a 15.
- `BTNACTUALIZAR_CLICK` llama a `getAsientosVentas` (`DATASET_SQL`, `SELECT * FROM PROC_TRAER_ASIENTOS_VENTAS(...)`),
  arma las celdas HTML (`VER_ASIENTO`, `VER_COMPROBANTE`, `CONDICIONALES`, estados) y llena la grilla con todos los
  campos de cada fila.
- `PROC_TRAER_ASIENTOS_VENTAS` devuelve `COD_CLIENTE` pero no nombre ni documento. Dentro del `FOR SELECT` hace
  `SELECT AM.COD_ASIENTO, AM.COD_ASIENTO_MODELO, A.CODIGO ... INTO :COD_ASIENTO_MODULO, :COD_ASIENTO_MODELO_AUX,
  :CODIGO_ASIENTO_CONTABLE` reseteando solo `CODIGO_ASIENTO_CONTABLE`: en Firebird, si no hay fila, las otras dos
  variables conservan el valor del comprobante anterior.
- `FORM_SCRIPTS` usa `COD_ASIENTO_MODULO` para decidir qué filas generar (`== null`), eliminar (truthy), imprimir y
  ver: el arrastre hace que Generar omita comprobantes sin asiento y que Eliminar/Imprimir actúen sobre un asiento
  ajeno.
- `CLIENTES.NOMBRE` es `VARCHAR(100)`, `CLIENTES.NRO_DOCUMENTO` es `VARCHAR(30)`.

## Goals / Non-Goals

**Goals:**
- Cambio de BD mínimo y retrocompatible (campos de salida al final + reset de variables), sin cambios de JS.

**Non-Goals:**
- Renombrar el SP al esquema de prefijos actual (`PROC_LIST_*`): es legacy y tiene consumidor activo.
- Tocar `reporteAsientoModulos` ni sus SPs de dataset.

## Decisions

1. **Datos del cliente desde el SP, no desde JS.** Se agregan `NRO_DOCUMENTO VARCHAR(30)` y `CLIENTE VARCHAR(100)` al
   final de `RETURNS` (tipos iguales a los de `CLIENTES`, al final para no alterar el orden existente). Se obtienen
   con un `LEFT JOIN CLIENTES C ON C.COD_CLIENTE = E.COD_CLIENTE` en el `FOR SELECT` (set-based, preferido por
   firebird-conventions) en lugar del subselect por fila que sugería la tarea; el `LEFT` evita perder comprobantes
   sin cliente. Alternativa descartada: un webservice adicional por fila desde JS (N llamadas).
   Como `getAsientosVentas` hace `SELECT *` y `BTNACTUALIZAR_CLICK` no filtra campos, ni el webservice ni el JS
   cambian: el `CAMPO` de las columnas nuevas coincide con el nombre del campo del SP.
2. **Reset de variables por iteración.** Antes del `SELECT ... INTO` de `ASIENTOS_MODULOS` se agregan
   `COD_ASIENTO_MODULO = NULL;` y `COD_ASIENTO_MODELO_AUX = NULL;` (junto al reset existente de
   `CODIGO_ASIENTO_CONTABLE`). Va en el mismo script del SP. Decidido con el desarrollador en la propuesta.
3. **Encabezado de comentario.** El script agrega/actualiza el encabezado `Nombre` / `Descripción` / `Última
   modificación` (firebird-conventions) e incluye como comentario el DDL actual para rollback.
4. **Columnas nuevas** con `agregar_columna_grilla` en el control 100202189: `NRO_DOCUMENTO` ("Nro. Documento") y
   `CLIENTE` ("Cliente"), `COD_TIPO_CONTROL` 1, no editables, `RESPONSIVE` `col-md-4`, mismas propiedades que las
   existentes.
5. **Reorden solo por `POSICION`** con `modificar_columna_grilla` (no se toca `ORDEN`, que es parte del ID). Se
   renumera desde 1:

   | POS | CAMPO | ID actual |
   |---|---|---|
   | 1 | VER_ASIENTO | CONTROL_GRID_100202189_1 |
   | 2 | VER_COMPROBANTE | CONTROL_GRID_100202189_13 |
   | 3 | CON_ASIENTO | CONTROL_GRID_100202189_8 |
   | 4 | BALANCEADO | CONTROL_GRID_100202189_9 |
   | 5 | CONTABILIZADO | CONTROL_GRID_100202189_10 |
   | 6 | CENTRO | CONTROL_GRID_100202189_11 |
   | 7 | CON_CUENTA | CONTROL_GRID_100202189_12 |
   | 8 | NRO_COMPROBANTE | CONTROL_GRID_100202189_2 |
   | 9 | NRO_DOCUMENTO | nueva |
   | 10 | CLIENTE | nueva |
   | 11 | TIPO_COMPROBANTE | CONTROL_GRID_100202189_3 |
   | 12 | TOTAL | CONTROL_GRID_100202189_6 |
   | 13 | ASIENTO_MODELO | CONTROL_GRID_100202189_7 |
   | 14 | CODIGO_ASIENTO_CONTABLE | CONTROL_GRID_100202189_15 |
   | 15 | CONDICIONALES | CONTROL_GRID_100202189_14 |
   | 16 | FECHA | CONTROL_GRID_100202189_4 |
   | 17 | FECHA_ASIENTO | CONTROL_GRID_100202189_5 |

   No hay JS que acceda a columnas por índice (verificado en `eventos/`), así que el reorden no afecta código.

## Risks / Trade-offs

- [El reset cambia lo que ven/hacen Ver Asiento, Generar, Eliminar e Imprimir en filas sin asiento] → es la
  corrección buscada (hoy actúan sobre el asiento de otra fila); cubrir con la regresión de selección mixta.
- [`COD_ASIENTO_MODELO` también se arrastraba vía `COD_ASIENTO_MODELO_AUX`] → con el reset, una fila sin asiento
  muestra el asiento modelo de `ESTADO_ASIENTOS_VENTAS_JK3`; verificar la columna "Asiento Modelo" en la prueba.
- [`LEFT JOIN` con `CLIENTES` sobre el SP selectable `ESTADO_ASIENTOS_VENTAS_JK3`] → comparar el tiempo de
  `getAsientosVentas` antes/después con un rango de fechas amplio; si empeora, volver al subselect por fila.

## Migration Plan

1. Aplicar el script del SP (con confirmación del desarrollador). Es retrocompatible: el formulario actual sigue
   funcionando, con los campos nuevos ignorados hasta que existan las columnas.
2. Columnas + reorden + compilación.
3. Rollback: reaplicar el DDL anterior (comentado en el script) y eliminar las 2 columnas / restaurar `POSICION`.
