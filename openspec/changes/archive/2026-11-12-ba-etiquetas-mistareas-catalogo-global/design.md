## Context

Ver `proposal.md` - Why. Estado actual confirmado contra el código/BD real (no solo el análisis de
la tarea dev):

- `ETIQUETAS_PERSONALES (COD_ETIQUETAS_PERSONALES PK, COD_USUARIO NOT NULL FK → USUARIOS, NOMBRE,
  COLOR, FECHA_ALTA)`, generador `GEN_ETIQUETAS_PERSONALES`.
- `ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES` (nullable, FK `FK_ASIGNACION_JK3_ETIQUETA` →
  `ETIQUETAS_PERSONALES`, `ON DELETE SET NULL`) — única columna que liga tarea↔etiqueta hoy.
- `PROC_LIST_ETIQUETAS_PERSONALES(P_COD_USUARIO)`, `PROC_INS_ETIQUETA_PERSONAL(P_COD_USUARIO,
  P_NOMBRE, P_COLOR)`, `PROC_DEL_ETIQUETA_PERSONAL(P_COD_USUARIO, P_COD_ETIQUETAS_PERSONALES)` (hoy
  valida dueño y pone `COD_ETIQUETAS_PERSONALES = NULL` en `ASIGNACION_JK3` antes del `DELETE`).
- `BRW_ETIQUETAS_PERSONALES(P_COD_USUARIO)` sobre la misma tabla.
- `GET_ACTUAL_HORARIOS_DES`/`GET_ASIGNACION_DESARROLLADORES` hacen `LEFT JOIN ETIQUETAS_PERSONALES
  EP ON EP.COD_ETIQUETAS_PERSONALES = A.COD_ETIQUETAS_PERSONALES` y devuelven
  `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`/`COD_ETIQUETAS_PERSONALES`; `GET_ASIGNACION_DESARROLLADORES`
  además filtra por `IN_COD_ETIQUETAS` (lista de códigos separada por coma) contra la columna única
  `A.COD_ETIQUETAS_PERSONALES`.
- `JKMT_DONDE_SE_USA` confirma que `GET_ACTUAL_HORARIOS_DES`/`GET_ASIGNACION_DESARROLLADORES` se
  consumen también desde `abm/agendaEventoTickets`, `abm/control_horarios_desarrolladores` y
  `abm/detalleTicketInterno` — ver `proposal.md` - Impact. `PROC_LIST_ETIQUETAS_PERSONALES`,
  `PROC_DEL_ETIQUETA_PERSONAL` y `BRW_ETIQUETAS_PERSONALES` solo se usan desde `abm/misTareas`.

## Goals / Non-Goals

**Goals:**
- Minimizar el radio de ruptura sobre los 3 consumidores externos de
  `GET_ACTUAL_HORARIOS_DES`/`GET_ASIGNACION_DESARROLLADORES`, agregando columnas en vez de
  renombrar/quitar las existentes.
- Dejar un único punto de verdad (tabla puente) para la relación tarea↔etiqueta, sin columnas
  redundantes en `ASIGNACION_JK3`.
- Sacar "PERSONAL(ES)" del nombre de la tabla/generador/procedures/browser del catálogo, ya que deja
  de tener sentido una vez que el catálogo es global (ver Decisión 3) — se recrean con nombre nuevo
  en vez de solo dejar de filtrar por usuario.

**Non-Goals:**
- No se renombra la columna PK/FK `COD_ETIQUETAS_PERSONALES` (ver Decisión 3) — sí se recrean con
  nombre nuevo la tabla, el generador, los 3 procedures y el browser del catálogo (ver Decisión 3),
  pero la columna se mantiene para no tener que tocar las columnas de salida de
  `GET_ACTUAL_HORARIOS_DES`/`GET_ASIGNACION_DESARROLLADORES` ya acordadas en Decisión 2, ni los
  nombres de columna usados en la tabla puente (Decisión 1) y los procedures nuevos (Decisión 5).
- No se agrega edición de etiqueta existente (cambiar nombre/color) — confirmado que no existe hoy
  (`PROC_INS_ETIQUETA_PERSONAL`/`PROC_DEL_ETIQUETA_PERSONAL` son las únicas operaciones de catálogo;
  no hay `PROC_UDP_*`), y la tarea original ya la marca fuera de alcance.
- No se toca `PROC_LIST_ETIQUETAS_PERSONALES` más allá de sacar el filtro por usuario — mantiene su
  firma `(P_COD_USUARIO)` con el parámetro ahora ignorado (ver Decisión 5), para no romper el único
  consumidor (`abm/misTareas`) ni el browser que comparte la misma forma de parámetro.

## Decisions

### 1. Tabla puente `ASIGNACION_ETIQUETAS_TAREA` (N a N), PK compuesta

Nombre elegido en vez de `TAREA_ETIQUETAS` (nombre original de esta decisión) para no colisionar con
el catálogo recreado como `ETIQUETAS_TAREAS` (ver Decisión 3) — ambos nombres con las mismas dos
palabras invertidas habrían sido muy fáciles de confundir/tipear mal en el JS y en los procedures.
Por el mismo motivo, los 3 procedures de esta tabla puente (ver Decisión 5) se llaman
`PROC_LIST_ASIGNACION_ETIQUETAS`/`PROC_INS_ASIGNACION_ETIQUETA`/`PROC_DEL_ASIGNACION_ETIQUETA` en vez
de `PROC_LIST_TAREA_ETIQUETAS`/`PROC_INS_TAREA_ETIQUETA`/`PROC_DEL_TAREA_ETIQUETA`.

```sql
CREATE TABLE ASIGNACION_ETIQUETAS_TAREA (
    COD_ASIGNACION_JK3 INTEGER NOT NULL,
    COD_ETIQUETAS_PERSONALES INTEGER NOT NULL,
    FECHA_ALTA TIMESTAMP NOT NULL
);
ALTER TABLE ASIGNACION_ETIQUETAS_TAREA ADD CONSTRAINT PK_ASIGNACION_ETIQUETAS_TAREA
    PRIMARY KEY (COD_ASIGNACION_JK3, COD_ETIQUETAS_PERSONALES);
ALTER TABLE ASIGNACION_ETIQUETAS_TAREA ADD CONSTRAINT FK_ASIG_ETIQUETAS_TAREA_ASIG
    FOREIGN KEY (COD_ASIGNACION_JK3) REFERENCES ASIGNACION_JK3 (COD_ASIGNACION_JK3)
    ON DELETE CASCADE ON UPDATE NO ACTION;
ALTER TABLE ASIGNACION_ETIQUETAS_TAREA ADD CONSTRAINT FK_ASIG_ETIQUETAS_TAREA_ETIQ
    FOREIGN KEY (COD_ETIQUETAS_PERSONALES) REFERENCES ETIQUETAS_TAREAS (COD_ETIQUETAS_PERSONALES)
    ON DELETE NO ACTION ON UPDATE NO ACTION;
```

La columna `COD_ETIQUETAS_PERSONALES` conserva su nombre pese al rename de la tabla que referencia
(ver Non-Goal correspondiente) — todos los nombres de columna de este change quedan sin cambios,
solo cambian nombres de tabla/generador/procedure/browser.

- PK compuesta (sin generador propio): no hace falta un identificador surrogate, la combinación
  tarea+etiqueta ya es única por definición del dominio.
- `FECHA_ALTA` define el orden de asociación — usado para determinar "la primera etiqueta" en el
  Kanban (ver Decisión 2) y para precargar el picker en el mismo orden en que se asociaron.
- FK hacia `ASIGNACION_JK3` con `ON DELETE CASCADE`: si se borra una tarea, sus asociaciones de
  etiqueta dejan de tener sentido y se limpian solas (mismo criterio ya usado en otras tablas
  hijas de `ASIGNACION_JK3`, ej. `HORARIOS_DESARROLLADORES`, `MENSAJES_ASIGNACION`).
- FK hacia `ETIQUETAS_TAREAS` SIN cascada (`NO ACTION`): la validación de "no borrar una
  etiqueta con tareas asociadas" se hace explícitamente en `PROC_DEL_ETIQUETA_TAREAS` (mismo
  patrón ya usado ahí para la validación de dueño, sin depender de que la FK dispare una excepción
  no capturada — serían del tipo `WHEN ... DO`, prohibido por `firebird-conventions` salvo pedido
  explícito).
- Alternativa descartada: agregar una columna `ORDEN` editable por el usuario para elegir cuál
  etiqueta es "la primera". La tarea original deja esto a criterio del desarrollador y no pide
  reordenar manualmente — se usa `FECHA_ALTA` (orden de asociación) como criterio, más simple y sin
  UI adicional.

### 2. `GET_ACTUAL_HORARIOS_DES`/`GET_ASIGNACION_DESARROLLADORES`: agregar `CANT_ETIQUETAS`, no romper columnas existentes

En vez de reemplazar `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`/`COD_ETIQUETAS_PERSONALES` por una
estructura de array (no soportado de forma simple en un `DATASET_SQL` plano de JK3), ambos
procedures mantienen esas 3 columnas con el mismo tipo y el mismo significado de siempre
("una etiqueta de la tarea"), apuntando ahora a la PRIMERA etiqueta asociada (`FIRST 1 ... ORDER BY
FECHA_ALTA ASC` en `ASIGNACION_ETIQUETAS_TAREA`), y agregan una columna nueva `CANT_ETIQUETAS INTEGER` (default
`0`) con el conteo total de etiquetas asociadas. El cliente ya no necesita tratar "sin etiqueta"
distinto de antes (`CANT_ETIQUETAS = 0` ⟺ `ETIQUETA_NOMBRE IS NULL`), y renderiza `+N` como
`CANT_ETIQUETAS - 1` cuando `CANT_ETIQUETAS > 1`.

Reemplazo del join/columna en ambos procedures:

```sql
LEFT JOIN ETIQUETAS_TAREAS EP ON EP.COD_ETIQUETAS_PERSONALES = (
    SELECT FIRST 1 TE.COD_ETIQUETAS_PERSONALES
    FROM ASIGNACION_ETIQUETAS_TAREA TE
    WHERE TE.COD_ASIGNACION_JK3 = A.COD_ASIGNACION_JK3
    ORDER BY TE.FECHA_ALTA ASC
)
-- ... y como columna de salida nueva, en el SELECT y en el INTO:
(SELECT COUNT(*) FROM ASIGNACION_ETIQUETAS_TAREA TEC WHERE TEC.COD_ASIGNACION_JK3 = A.COD_ASIGNACION_JK3) AS CANT_ETIQUETAS
```

(en `GET_ACTUAL_HORARIOS_DES` el `JOIN` es contra `H.COD_ASIGNACION_JK3`, mismo patrón). Esto baja
el riesgo de ambos cambios de ALTO a BAJO para los 3 consumidores externos detectados — ver
`proposal.md` - Impact.

`GET_ASIGNACION_DESARROLLADORES.IN_COD_ETIQUETAS` (filtro) deja de compararse contra
`A.COD_ETIQUETAS_PERSONALES` y pasa a un `EXISTS` contra `ASIGNACION_ETIQUETAS_TAREA`:

```sql
(
  :IN_COD_ETIQUETAS IS NULL
  OR
  EXISTS (
    SELECT 1 FROM ASIGNACION_ETIQUETAS_TAREA TEF
    WHERE TEF.COD_ASIGNACION_JK3 = A.COD_ASIGNACION_JK3
    AND (',' || :IN_COD_ETIQUETAS || ',') LIKE ('%,' || CAST(TEF.COD_ETIQUETAS_PERSONALES AS VARCHAR(20)) || ',%')
  )
)
```

### 3. Catálogo recreado como `ETIQUETAS_TAREAS` (DROP + CREATE); se le quita `COD_USUARIO`

El catálogo ya existe en producción como `ETIQUETAS_PERSONALES`, y "PERSONAL(ES)" en el nombre deja
de tener sentido una vez que es global — a diferencia de la decisión original de esta sección, acá sí
se paga el costo de recrear la tabla y sus dependientes, porque fue pedido explícitamente. Se recrea
(no `ALTER`) como `ETIQUETAS_TAREAS`, junto con su generador (`GEN_ETIQUETAS_TAREAS`, antes
`GEN_ETIQUETAS_PERSONALES`) y los 3 procedures/browser del catálogo (ver Decisión 6):
`PROC_LIST_ETIQUETAS_TAREAS`, `PROC_INS_ETIQUETA_TAREAS`, `PROC_DEL_ETIQUETA_TAREAS` y
`BRW_ETIQUETAS_TAREAS`. La columna PK `COD_ETIQUETAS_PERSONALES` conserva su nombre (no se pidió
renombrarla, y mantenerla evita tocar las columnas de salida de Decisión 2, los nombres de columna de
la tabla puente de Decisión 1 y los procedures de Decisión 5). Pasos:

```sql
CREATE TABLE ETIQUETAS_TAREAS (
    COD_ETIQUETAS_PERSONALES INTEGER NOT NULL,
    NOMBRE VARCHAR(100) NOT NULL,
    COLOR VARCHAR(30),
    FECHA_ALTA TIMESTAMP NOT NULL
);
ALTER TABLE ETIQUETAS_TAREAS ADD CONSTRAINT PK_ETIQUETAS_TAREAS PRIMARY KEY (COD_ETIQUETAS_PERSONALES);
CREATE GENERATOR GEN_ETIQUETAS_TAREAS;
SET GENERATOR GEN_ETIQUETAS_TAREAS TO (SELECT COALESCE(MAX(COD_ETIQUETAS_PERSONALES), 0) FROM ETIQUETAS_PERSONALES);

INSERT INTO ETIQUETAS_TAREAS (COD_ETIQUETAS_PERSONALES, NOMBRE, COLOR, FECHA_ALTA)
SELECT COD_ETIQUETAS_PERSONALES, NOMBRE, COLOR, FECHA_ALTA
FROM ETIQUETAS_PERSONALES;
```

La migración conserva el valor de `COD_ETIQUETAS_PERSONALES` de cada fila (no se regeneran los
códigos) para que las referencias que ya existan en `ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES` sigan
siendo válidas hasta que se migren a la tabla puente (ver Decisión 4) y para no tener que tocar la
columna en la migración de esa tabla. `ETIQUETAS_PERSONALES` (con su columna `COD_USUARIO` y
generador `GEN_ETIQUETAS_PERSONALES`) se borra recién al final (ver Decisión 4, paso 4), una vez que
nada la referencia.

### 4. Migración de datos (scripts separados, en el mismo lote de `db-scripts/`)

Antes del `DROP` de `ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES` y de `ETIQUETAS_PERSONALES`:

```sql
INSERT INTO ASIGNACION_ETIQUETAS_TAREA (COD_ASIGNACION_JK3, COD_ETIQUETAS_PERSONALES, FECHA_ALTA)
SELECT A.COD_ASIGNACION_JK3, A.COD_ETIQUETAS_PERSONALES, CURRENT_TIMESTAMP
FROM ASIGNACION_JK3 A
WHERE A.COD_ETIQUETAS_PERSONALES IS NOT NULL;
```

Renombrado de duplicados por `NOMBRE` entre usuarios distintos (mantener todas las filas, nunca
fusionar): para cada `NOMBRE` repetido en `ETIQUETAS_TAREAS` (ya migrada desde `ETIQUETAS_PERSONALES`
en Decisión 3), ordenar por `COD_ETIQUETAS_PERSONALES` (orden de aparición/alta) y renombrar la 2ª,
3ª, etc. ocurrencia con sufijo `" (2)"`, `" (3)"`, etc. — se implementa con un bloque `EXECUTE BLOCK`
en el script de migración (no un procedure permanente), ya que es una operación de una sola vez.

Orden de aplicación de los scripts en `db-scripts/misTareas/etiquetas/pendientes/` (a reflejar en sus nombres
de archivo con prefijo numérico, ej. `01-...`, `02-...`):
1. Crear `ETIQUETAS_TAREAS` + `GEN_ETIQUETAS_TAREAS` y migrar las filas desde `ETIQUETAS_PERSONALES`
   (Decisión 3), y renombrar duplicados por `NOMBRE` (Decisión 4).
2. Crear `ASIGNACION_ETIQUETAS_TAREA` (tabla + constraints, Decisión 1) y migrar datos (`INSERT`
   desde `ASIGNACION_JK3`, Decisión 4).
3. Crear/recrear los procedures: `PROC_LIST_ETIQUETAS_TAREAS`, `PROC_INS_ETIQUETA_TAREAS`,
   `PROC_DEL_ETIQUETA_TAREAS` (recreados desde los viejos `PROC_LIST_ETIQUETAS_PERSONALES`/
   `PROC_INS_ETIQUETA_PERSONAL`/`PROC_DEL_ETIQUETA_PERSONAL`), los nuevos
   `PROC_INS_ASIGNACION_ETIQUETA`/`PROC_DEL_ASIGNACION_ETIQUETA`/`PROC_LIST_ASIGNACION_ETIQUETAS`, y
   `GET_ACTUAL_HORARIOS_DES`/`GET_ASIGNACION_DESARROLLADORES` (estos últimos dos sí con
   `CREATE OR ALTER`, no cambian de nombre).
4. Recién al final: `ALTER TABLE ASIGNACION_JK3 DROP CONSTRAINT FK_ASIGNACION_JK3_ETIQUETA` +
   `DROP COD_ETIQUETAS_PERSONALES`; `DROP PROCEDURE PROC_LIST_ETIQUETAS_PERSONALES`,
   `DROP PROCEDURE PROC_INS_ETIQUETA_PERSONAL`, `DROP PROCEDURE PROC_DEL_ETIQUETA_PERSONAL`;
   `DROP TABLE ETIQUETAS_PERSONALES` (que arrastra su generador `GEN_ETIQUETAS_PERSONALES` y la FK
   `FK_ETIQ_PERSONALES_USUARIOS`) — una vez confirmado que los datos ya están en
   `ETIQUETAS_TAREAS`/`ASIGNACION_ETIQUETAS_TAREA` y que ningún procedure/browser nuevo lee los
   objetos viejos. El browser `BRW_ETIQUETAS_PERSONALES` no se borra por script SQL (es un objeto
   JK3, no una tabla/procedure Firebird) — queda a cargo del desarrollador sacarlo del catálogo JK3 y
   desvincularlo del formulario, igual que los demás objetos viejos (ver `proposal.md` - Impact).

Cada script es independiente en `db-scripts/misTareas/etiquetas/pendientes/`, para que el desarrollador pueda confirmarlos y
aplicarlos uno por uno si lo prefiere, pero el orden entre ellos es estricto.

### 5. Procedures nuevos para la relación N a N

```
PROC_LIST_ASIGNACION_ETIQUETAS(P_COD_ASIGNACION_JK3)
  RETURNS (COD_ETIQUETAS_PERSONALES, NOMBRE, COLOR, FECHA_ALTA)
  -- lista las etiquetas de una tarea puntual, ORDER BY FECHA_ALTA ASC;
  -- usado para precargar el picker multi-select al editar una tarea.

PROC_INS_ASIGNACION_ETIQUETA(P_COD_ASIGNACION_JK3, P_COD_ETIQUETAS_PERSONALES)
  RETURNS (RESULTADO, MENSAJE_ERROR)
  -- valida que ambos códigos existan, inserta si no existe ya la combinación (idempotente).

PROC_DEL_ASIGNACION_ETIQUETA(P_COD_ASIGNACION_JK3, P_COD_ETIQUETAS_PERSONALES)
  RETURNS (RESULTADO, MENSAJE_ERROR)
  -- borra una asociación puntual.
```

Nombres elegidos en vez de `PROC_LIST_TAREA_ETIQUETAS`/`PROC_INS_TAREA_ETIQUETA`/
`PROC_DEL_TAREA_ETIQUETA` (nombres originales de esta decisión) para no colisionar con los
procedures del catálogo recreado (`PROC_LIST_ETIQUETAS_TAREAS`/etc., ver Decisión 3) — ver nota en
Decisión 1.

Alternativa descartada: un único procedure "reemplazar todas las etiquetas de la tarea" que reciba
una lista de códigos separada por coma y haga `DELETE` + `INSERT` masivo dentro del mismo SP. Se
descarta por ahora a favor de los 3 procedures granulares de arriba, más simples de validar y de
reusar (el modal de alta/edición de tarea ya tiene que diffear selección actual vs. previa en JS
para no perder otras llamadas en vuelo); queda como posible refactor futuro si el flujo de guardado
resulta demasiado chatty, pero no es parte de este change.

`PROC_DEL_ETIQUETA_TAREAS` (recreado desde `PROC_DEL_ETIQUETA_PERSONAL`) agrega la validación de uso
antes del `DELETE`:

```sql
IF (EXISTS (SELECT 1 FROM ASIGNACION_ETIQUETAS_TAREA TE
            WHERE TE.COD_ETIQUETAS_PERSONALES = :P_COD_ETIQUETAS_PERSONALES)) THEN
BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No se puede eliminar una etiqueta con tareas asociadas.';
    SUSPEND;
    EXIT;
END
```
(reemplaza el bloque actual que hacía `UPDATE ASIGNACION_JK3 SET COD_ETIQUETAS_PERSONALES = NULL`
antes del `DELETE` — ya no aplica, esa columna desaparece).

`PROC_INS_ETIQUETA_TAREAS` (recreado desde `PROC_INS_ETIQUETA_PERSONAL`) no cambia de firma (sigue
recibiendo `P_COD_USUARIO` aunque ya no se use para asociar dueño — ver Decisión 6 sobre qué hacer
con ese parámetro).

### 6. `P_COD_USUARIO` en `PROC_LIST_ETIQUETAS_TAREAS`/`PROC_INS_ETIQUETA_TAREAS`/`BRW_ETIQUETAS_TAREAS`: se mantiene el parámetro, sin usarlo en el filtro

Se recrean estos 3 objetos con nombre nuevo (ver Decisión 3), pero sin tocar su firma de parámetros:
ninguna de las 2 tareas pendientes (filtrar o no filtrar, y sacar "PERSONAL(ES)" del nombre) depende
de quitar `P_COD_USUARIO`, alcanza con dejar de usarlo en el `WHERE`. Se mantiene `P_COD_USUARIO` en
la firma de los 3 objetos recreados (ya no se usa en la query), documentado con un comentario en el
SP explicando por qué sigue ahí (compatibilidad del contrato de parámetros, no se usa en la lógica).
El JS cliente sigue enviando `codUsuario` sin cambios en esas 3 llamadas (solo cambia el nombre del
webservice/browser al que apuntan, ver `proposal.md` - Impact).

Alternativa descartada: quitar el parámetro también. Se descarta por ser una limpieza cosmética sin
beneficio funcional adicional sobre lo ya pedido (el rename), que obligaría a tocar el JS en 3
llamadas más sin que ningún criterio de aceptación lo pida.

## Risks / Trade-offs

- [El `EXISTS`/subconsulta `FIRST 1` agregado a `GET_ASIGNACION_DESARROLLADORES` corre por cada fila
  del listado principal (ya tiene varias subconsultas correlacionadas similares, ej. `ADJUNTO_*`,
  `MENSAJE_SIN_LEER`)] → Mitigación: mismo patrón ya usado en el procedure, aceptable mientras el
  volumen de tareas por consulta se mantenga en el orden actual (paginado/filtrado por fecha); no se
  agrega índice nuevo en este change salvo que el desarrollador lo pida al revisar el script SQL.
- [Mantener `P_COD_USUARIO` sin usar en 3 objetos puede confundir a quien lea el código más
  adelante, pensando que todavía filtra por usuario] → Mitigación: comentario explícito en cada SP
  (ver Decisión 6) aclarando que el parámetro ya no se usa en la lógica.
- [El orden "primera etiqueta = más antigua por `FECHA_ALTA`" es una decisión del desarrollador, no
  un pedido explícito del usuario] → Mitigación: la tarea original lo deja a criterio del
  desarrollador; si no es el criterio esperado, es un ajuste de una sola cláusula `ORDER BY` en
  diseño ya identificado (Decisión 1/2), sin impacto en el resto del modelo.
- [El modal de detalle de tarea pasa a mostrar TODAS las etiquetas (no solo la primera), decisión
  tomada por consistencia con el modelo 1-a-muchas pero no pedida explícitamente en la tarea
  original, que solo menciona el render "primera + +N" para la kanban-card] → Mitigación: si el
  desarrollador prefiere que el detalle también muestre solo "primera + contador" (igual que el
  Kanban), es un cambio acotado al bloque de render de `#etiqueta-ticket` en el JS, sin tocar BD.

## Migration Plan

Ver Decisión 4 (orden de scripts SQL). Todos los scripts quedan en
`db-scripts/misTareas/etiquetas/pendientes/`, sin ejecutarse hasta confirmación explícita del desarrollador;
una vez aplicados, se mueven a `db-scripts/misTareas/etiquetas/aplicados/` con prefijo de fecha (`AAAAMMDD-nombre.sql`), según el
protocolo estándar del repo. No hay rollback automatizado: si hiciera falta revertir, el primer paso
a deshacer sería el 4 (recrear la columna/FK en `ASIGNACION_JK3` y repoblarla desde
`ASIGNACION_ETIQUETAS_TAREA` tomando la primera etiqueta de cada tarea, y volver a crear
`ETIQUETAS_PERSONALES` migrando los datos de vuelta desde `ETIQUETAS_TAREAS`), antes de tocar los
procedures o las tablas nuevas.
