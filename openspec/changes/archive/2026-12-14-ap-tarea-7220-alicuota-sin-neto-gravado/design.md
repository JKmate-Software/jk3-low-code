# Design

## Context

- El modal "Alícuotas" de `ordenescompra` (1002011537) carga una alícuota nueva con `tipoAlicuota`
  (100201094) y `selArticulos` (100201095), ambos SELECTDATASET (tipo 17). Solo `selArticulos` tiene
  `onSelectItem` (`SELARTICULOS_ONSELECTITEM`), que llama a `getSemiComprteNuevaAlicuota`
  (`PROC_GET_SEMI_COMP_PROV_NUEVA_A`) y vuelca `TIPO_MONTO`, `NETO`, `PORCENTAJE` y `MONTO_IVA`.
- `baseAlicuota` ya es editable y su `BASEALICUOTA_BLUR` llama a `calcularMontoIVA()`.
- `PROC_GET_SEMI_COMP_PROV_NUEVA_A` toma la base de `SEMI_DET_COMPROBANTES_PROV.NETO`. En DESARROLLO esa
  columna es `NOT NULL` (un artículo todo no gravado tiene `NETO` = 0); en Bonacorsi el SP devolvió
  `NETO` null (análisis en el comentario #1069 de la tarea).
- `agregarNuevaAlicuota()` manda `PIVA_BASE: $("#baseAlicuota").val()` sin validar; con `""` el
  servidor no convierte a `NUMERIC` y falla antes de ejecutar el SP.

## Goals / Non-Goals

**Goals:**
- Que la base propuesta nunca llegue vacía y que el usuario sepa que el artículo no tiene neto gravado.
- Que el orden de selección de tipo y artículo no importe.

**Non-Goals:**
- No se toca el cálculo de alícuotas al cerrar la carga (spec `ordenescompra/alicuotas-factura-proveedor`).
  `PROC_SET_SEMI_COMP_PROV_NUEVA_A` sí se corrige (ver Decisión 7).
- No se corrige la diferencia de esquema/SP de Bonacorsi más allá de que el SP nuevo tolere `NETO` null.

## Decisions

1. **Base = total de la línea cuando el neto es 0 o null, en el SP.** `NETO` de salida =
   `IIF(COALESCE(D.NETO, 0) <> 0, D.NETO, COALESCE(D.TOTAL, 0))`. Decidido por el desarrollador.
   Alternativa descartada: resolverlo solo en JS (el SP seguiría devolviendo una base inútil y el
   cálculo de `MONTO_IVA` quedaría distinto entre SP y JS).
2. **Campo de salida nuevo `SIN_NETO_GRAVADO SMALLINT` al final del `RETURNS`.** Así el JS sabe cuándo
   mostrar el aviso sin repetir la regla. Agregar un campo al final no rompe al único consumidor
   (`SELARTICULOS_ONSELECTITEM`). Se mantienen los nombres existentes (`ERROR`, parámetros sin `P_`):
   renombrarlos sería un cambio de firma de riesgo ALTO, fuera de alcance. Se suma el encabezado de
   comentario `Nombre`/`Descripción`/`Última modificación`.
3. **Aviso con un control STATIC nuevo `lblSinNetoGravado`** (tipo 6, `col-md-12`, debajo de la fila de
   Base/Monto IVA), oculto por defecto y mostrado con `.show()`/`.hide()` desde JS. Alternativa
   descartada: `BSNotify`, que desaparece y no deja la condición a la vista mientras se edita la base.
4. **Una sola función `cargarDatosNuevaAlicuota()` en `FORM_SCRIPTS`**, llamada desde
   `SELARTICULOS_ONSELECTITEM` y desde el `onSelectItem` nuevo de `tipoAlicuota` (tipo de evento 24,
   el mismo que ya usa `selArticulos`, que es tipo 17). Solo llama al webservice si los dos controles
   tienen valor; si falta alguno limpia los campos propuestos. Maneja `callbackError` y `ERROR` con
   `BSAlert`.
5. **`agregarNuevaAlicuota()` valida y respeta el resultado.** Exige artículo, tipo y base numérica
   (`isNaN(parseFloat(...))`) con `BSAlert`; usa una bandera `grabado` que solo se pone en `true` con
   `RESULTADO` = 1 y refresca/limpia solo en ese caso.
6. **`limpiarNuevaAlicuota()`**: se corrigen los selectores agregando `#`, se dejan vacíos (no `"0"`)
   y se oculta `lblSinNetoGravado`. Las líneas viejas se comentan con fecha, sin borrarlas
   (convención JS).

7. **(Agregada en apply, 2026-12-14, decidido por el desarrollador) Corregir `PROC_SET_SEMI_COMP_PROV_NUEVA_A`
   y validar Importe.** La prueba en DESARROLLO mostró que el SP devolvía `RESULTADO` = 1 con "YA EXISTE"
   (el `SELECT FIRST 1 1 ... INTO :RESULTADO` reutilizaba la salida) y `ERROR` informado también al grabar
   bien, así que la pantalla tomaba el rechazo como alta. El chequeo pasa a una variable propia
   (`YA_EXISTE`), el rechazo devuelve `RESULTADO` = 0 y el alta `ERROR` = null, sin cambiar la firma. El JS
   sigue decidiendo solo por `RESULTADO` = 1, para que el rollback del SP no rompa el alta. Además
   `agregarNuevaAlicuota()` valida Importe numérico: vacío producía "Input string was not in a correct
   format.". Alternativa descartada: resolverlo solo en JS mirando `ERROR`, que dejaba el SP con un
   contrato engañoso.

## Risks / Trade-offs

- [Bonacorsi tiene otra versión del SP o `NETO` nullable] → el SP nuevo usa `COALESCE`, así que tolera
  los dos casos; el pase a Bonacorsi va por migraciones y hay que revisar ahí la versión vigente.
- [`TOTAL` incluye conceptos que no deberían ser base de IVA] → la base sigue editable y el aviso lo
  hace visible; el usuario decide.
- [El `CREATE OR ALTER` pisa una versión del SP modificada por otro] → rollback extraído antes con
  `extract_ddl`.

## Migration Plan

1. Extraer rollback del SP vigente en DESARROLLO.
2. Aplicar `db-scripts/ordenescompra/pendientes/PROC_GET_SEMI_COMP_PROV_NUEVA_A.sql` (con ok, vía
   `jkmate-apply`).
3. Cambios del formulario y compilación.
4. Rollback: aplicar `db-scripts/ordenescompra/rollback/PROC_GET_SEMI_COMP_PROV_NUEVA_A-rollback.sql`;
   el JS nuevo tolera la ausencia de `SIN_NETO_GRAVADO` (queda `undefined` → aviso oculto).
