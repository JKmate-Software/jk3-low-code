## Context

Ver `proposal.md` - Why. El `JOIN` problemático es:

```sql
LEFT JOIN USUARIOS US ON US.COD_DESARROLLADOR = M.COD_DESARROLLADOR
```

`USUARIOS.COD_DESARROLLADOR` no es único (confirmado con `get_constraints`: la única PK de
`USUARIOS` es `COD_USUARIO`). Ejemplo real en la instancia: `COD_DESARROLLADOR = 100944` tiene dos
filas en `USUARIOS` (`COD_USUARIO = 22`, alias `YANINAN`, y `COD_USUARIO = 100944`, alias
`DEV-YLUDUENA`), lo que duplica cada mensaje de ese desarrollador en el `FOR SELECT` de
`PROC_GET_MENSAJES_ASIGNACION`.

`MENSAJES_ASIGNACION` ya guarda `COD_USUARIO` (el usuario puntual que escribió el mensaje), además
de `COD_DESARROLLADOR`.

## Goals / Non-Goals

**Goals:**
- Eliminar la duplicación sin cambiar la firma del procedure (mismos parámetros de entrada, mismas
  columnas de salida).
- No perder mensajes legítimos.

**Non-Goals:**
- No se revisa el resto de la lógica de `abm/misTareas` (grilla, modal de detalle, etc.) — solo el
  dataset que devuelve el procedure.
- No se normaliza `USUARIOS` (seguir permitiendo múltiples usuarios por `COD_DESARROLLADOR` es un
  comportamiento de negocio preexistente, fuera de alcance de este fix).

## Decisions

**Cambiar la condición del `JOIN` de `COD_DESARROLLADOR` a `COD_USUARIO`.**

```sql
LEFT JOIN USUARIOS US ON US.COD_USUARIO = M.COD_USUARIO
```

`COD_USUARIO` es la PK de `USUARIOS` (`PK_USUARIOS`), por lo que el join resuelve a lo sumo una
fila por mensaje — elimina el 1:N en el origen, sin necesidad de `DISTINCT`/agregación.
Adicionalmente es semánticamente más correcto: el nombre a mostrar como "DESARROLLADOR" del mensaje
pasa a resolverse por el usuario puntual que lo escribió (`M.COD_USUARIO`), no por cualquier
usuario que comparta el `COD_DESARROLLADOR` del mensaje.

**Alternativa descartada: agregar `DISTINCT` o `FIRST 1 ... ORDER BY` al join existente.**
Enmascararía el síntoma (filas duplicadas) sin corregir la causa (join por una columna no única),
y seguiría siendo ambiguo qué fila de `USUARIOS` se queda cuando hay más de una — con el join por
`COD_USUARIO` esa ambigüedad desaparece porque la relación pasa a ser 1:1 por definición de la PK.

El `JOIN` contra `DESARROLLADORES` (`U`, `INNER JOIN ... ON U.COD_DESARROLLADOR = M.COD_DESARROLLADOR`)
no se modifica: `DESARROLLADORES.COD_DESARROLLADOR` es su PK, por lo que ese join ya es 1:1 y no
aporta a la duplicación observada.

## Risks / Trade-offs

- [Un mensaje histórico con `COD_USUARIO` que ya no exista en `USUARIOS` (dato huérfano)] → el
  `LEFT JOIN` ya tolera esto hoy (devuelve `NULL` en `DESARROLLADOR`/`COLOR_PERFIL_JK` vía
  `COALESCE` con `U.NOMBRE`/`U.ALIAS`); el cambio de columna de join no empeora ni mejora ese caso.
- Cambio de BD: sigue el protocolo del repo — el script va a
  `db-scripts/misTareas/pendientes/` y requiere confirmación explícita del desarrollador antes de
  aplicarse (ver `tasks.md`).
