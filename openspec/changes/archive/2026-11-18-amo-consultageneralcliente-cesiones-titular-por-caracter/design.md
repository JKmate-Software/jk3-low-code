## Context

Ver proposal.md - Why. La lógica de la cadena vive en `PRV_GET_CESIONES_X_CONTRATO(COD_CONTRATO)`;
`PROC_GET_CESIONES_X_CLIENTE(COD_CLIENTE)` lo llama dos veces por contrato candidato (para decidir si el cliente
es cedente o receptor y para devolver la cadena con `ROL`), así que cambiar el privado alcanza para el filtro y
para la salida.

Cómo graba el historial `PROC_GRABAR_CAMBIO_TITULARES` (verificado en el código del SP, 2026-10-21):

| Fila | Cuándo | Carácter guardado |
|---|---|---|
| Eliminación | el cliente estaba en `CONTRATOS_CLIENTES` y no está en el estado nuevo | anterior |
| Inserción | el cliente no estaba y entra | nuevo |
| Modificación | el cliente sigue y cambió `COD_CARACTER_TITULAR` | anterior |

Un cliente que sigue con el mismo carácter (aunque cambie de `ORDEN`) no genera fila. Todas las filas de un
trámite llevan la misma `FECHA_MODIFICACION` (la `FECHA_TRAMITE`). Con el precompilador `PRJ_TEPIC` el SP exige
exactamente un Titular por contrato. `HIST_CONTRATOS_CLIENTES.COD_CARACTER_TITULAR` es `NOT NULL` con FK a
`CARACTER_TITULARES`; en DESARROLLO `TIPO_CARACTER` toma los valores `Titular`, `Co-Titular` y `Beneficiario`.

Consecuencia: el titular anterior siempre deja una fila con carácter Titular (Eliminación si sale, Modificación
si queda con otro carácter), pero un cotitular que asciende deja una Modificación con su carácter anterior; el
carácter Titular nuevo no queda en ninguna fila del trámite.

## Goals / Non-Goals

**Goals:**
- Cambiar solo `PRV_GET_CESIONES_X_CONTRATO`, con la misma firma y las mismas columnas de salida.
- Que `ORDEN` no intervenga en ninguna regla.

**Non-Goals:**
- Tocar `PROC_GET_CESIONES_X_CLIENTE`: su lógica y su encabezado siguen siendo correctos (la descripción ya dice
  "sin importar el ORDEN").
- Cambiar el criterio de qué trámite es cesión o la fecha de cesión.
- Mostrar `RECEPTOR_INFERIDO` en la grilla.

## Decisions

**Carácter vía `CARACTER_TITULARES.TIPO_CARACTER = 'Titular'`.** Mismo literal que usan
`PROC_GRABAR_CAMBIO_TITULARES` y `PROC_CESIONES_DERECHO_SINFAC`. Es ASCII, así que no tiene el problema de
codificación de los literales acentuados; `TIPO_CAMBIO` se sigue comparando con `STARTING WITH 'Inserci'` /
`'Eliminaci'` / `'Modificaci'` por la misma razón que en el change anterior. Alternativa descartada: comparar
`COD_CARACTER_TITULAR = 1` (depende del código de cada base).

**Cedente: fila Eliminación o Modificación con carácter Titular, `FIRST 1` por `COD_HISTORIAL`.** Con un solo
titular por contrato no debería haber más de una; el `FIRST 1` solo evita un error si los datos lo violan.

**Receptor directo: fila Inserción con carácter Titular** (`RECEPTOR_INFERIDO` = 0). Es el criterio de la
facturación de cesiones.

**Receptor inferido: Modificación cuyo carácter posterior es Titular** (`RECEPTOR_INFERIDO` = 1; decisión del
desarrollador, 2026-10-21). Solo se miran los clientes con Modificación en el trámite, distintos del cedente: un
insertado ya muestra su carácter nuevo, y quien no cambió de carácter no puede haber pasado a Titular. El
carácter posterior es el de la primera fila Eliminación o Modificación del cliente en el mismo contrato en un
trámite posterior (esas filas guardan el carácter vigente justo antes de ese trámite); si no hay, el de
`CONTRATOS_CLIENTES`. "Posterior" = `FECHA_MODIFICACION` mayor, o igual con `COD_CAMBIO_TITULAR` mayor: es el
mismo orden cronológico con el que el privado ya recorre los trámites. Se consideran trámites posteriores de
cualquier motivo, porque cualquiera puede haber cambiado el carácter. Se resuelve en un solo `SELECT FIRST 1`
con un `COALESCE` de dos subconsultas (set-based, `firebird-conventions`), ordenado por `COD_HISTORIAL`.
Alternativas descartadas: dejar el receptor vacío (regla literal; elegida por el desarrollador en contra) y
"cedente del siguiente trámite" (falla si en el medio hubo un trámite sin cesión que cambió al titular).
No se ordena por `COD_HISTORIAL` entre trámites: en DESARROLLO la columna no tiene generador ni identity
visibles, así que no hay garantía de que sea creciente en el tiempo.

**Trámite sin cedente Titular: no se emite** (decisión del desarrollador, 2026-10-21). El privado hace `SUSPEND`
solo si encontró cedente. Como el público usa el privado para el filtro, el trámite desaparece de la grilla y un
cliente que solo participaba en esos trámites deja de ver el contrato.

**Script único `CREATE OR ALTER` con rollback previo.** `CREATE OR ALTER` de un objeto existente es destructivo
(`db-scripts/README.md`): la task previa guarda el DDL actual en
`rollback/prv-get-cesiones-x-contrato-titular-rollback.sql`. Encabezado del privado con `Ultima modificacion:
2026-10-21` y Precondiciones/Postcondiciones actualizadas. Script solo ASCII.

## Risks / Trade-offs

- [El carácter de las filas en Tepic no se pudo verificar al proponer (`firebird-testing` no conectado): si
  datos migrados o viejos tienen el carácter mal cargado, trámites hoy visibles quedarían excluidos] → Task 1.1
  cuenta en Tepic, antes de aplicar, los trámites de cesión sin cedente Titular (se excluirían) y sin Inserción
  Titular (receptor inferido), y revisa los de referencia 190, 191, 293, 294 y 596.
- [El escenario del trámite 190 supone que 43372 se insertó con carácter Titular (hoy es el Titular del
  contrato y ninguna fila del trámite indica un ascenso), sin verificar en Tepic] → Task 1.1 (c) lo confirma; si
  entró con otro carácter, la regla nueva daría otro receptor y el change se revisa con `jkmate-update` antes de
  aplicar.
- [Cambia el significado de `RECEPTOR_INFERIDO`: antes valía 1 en 190 y 191, ahora solo en los ascensos] → No se
  muestra en la grilla ni lo usa otro consumidor (`JKMT_DONDE_SE_USA`).
- [Rendimiento: dos subconsultas por candidato] → Pocos candidatos por trámite; filtran por `COD_CONTRATO` y
  `COD_CLIENTE`, que tienen índice en `HIST_CONTRATOS_CLIENTES`.

## Migration Plan

1. Guardar el rollback (DDL actual del privado).
2. Aplicar en DESARROLLO por el flujo de `jkmate-apply` (confirmación explícita; DESARROLLO no tiene cesiones,
   solo se verifica que compile y que el público siga ejecutando).
3. El desarrollador replica el script en la base de testing de Tepic y verifica los casos de la spec.
4. Rollback: ejecutar `rollback/prv-get-cesiones-x-contrato-titular-rollback.sql` (vuelve a la regla por `ORDEN`).
