# Design

## Context

Ver `proposal.md` (Why). La función afectada es `actualizarnrocompgrilla()`, en
`1002011643-FORM_SCRIPTS.js:1159-1185`. Arma `nroCompleto` con largos fijos (3-3-8, o 3-3-7 con
`PRJ_FUTURO`), lo asigna a `fila.RECEPCION` en todas las filas de
`FuncionesGrillas.data("ORDENES_COMPRAS").filas` y llama a `actualizarInputsVisibles()`, que lo
divide por `-` y lo escribe en los inputs de la página visible.

El `maxlength` de los inputs de `NRO_COMP` viene de dos lados:

| Precompilador | Origen del `maxlength` | Valores |
|---|---|---|
| Por defecto | `form.html` (4-4-8), pisado por `FORM_ONLOAD` | 1-4-8 |
| `PRJ_PARAGUAY` | `FORM_ONLOAD` | 3-3-7 |
| `PRJ_SANTA_ROSA` | `FORM_ONLOAD` no lo toca | queda en 4-4-8 |
| `PRJ_FUTURO` | cae en la rama por defecto | 1-4-8 |

## Goals / Non-Goals

**Goals:**
- El formato de `RECEPCION` sale de la cabecera, sin una tabla paralela de largos por país.

**Non-Goals:**
- Tocar `actualizarInputsVisibles()`, los disparadores, el `change` de la cabecera ni
  `actualizarOrdenCompra()`.

## Decisions

1. **El relleno se lee del `maxlength` del input, con `$(...).prop("maxLength")`.** El `FORM_ONLOAD`
   ya decide el formato por precompilador, y el traslado lo hereda sin repetir la lógica.
   - Alternativa descartada: un `if` por precompilador con largos fijos en el traslado. Duplica el
     `FORM_ONLOAD` y se desincroniza en cuanto se agrega un país.
   - Defensa: si `prop("maxLength")` no es un entero positivo (los navegadores devuelven `-1` cuando
     no hay atributo), la parte se copia sin relleno. Hoy no se da, porque `form.html` siempre trae
     `maxlength`.
2. **Excepciones explícitas para `PRJ_FUTURO` (3-3-7) y `PRJ_SANTA_ROSA` (3-3-8).** Las dos
   mantienen su formato actual, una decisión del desarrollador para no cambiar su comportamiento:
   - En FUTURO, el `maxlength` (1-4-8) no coincide con el formato que usa hoy.
   - En Santa Rosa, el 4-4-8 de `form.html` rompería el 3-3-9 que arma la grabación.

   Van como un mapa local de largos fijos que se consulta antes de leer el `maxlength`.
3. **El código de la versión anterior se comenta, no se borra.** El bloque de largos fijos queda
   comentado con fecha y número de tarea, según la convención de JS de JK3, igual que el bloque
   comentado que ya existe arriba de la función.
4. **Solo se modifica la armada de `nroCompleto`.** El resto de la función y `actualizarInputsVisibles()`
   no cambian, porque ya trabajan con cualquier largo por parte (`split('-')`).

## Risks / Trade-offs

- **Instalaciones de la rama por defecto (PROMED, ARGENTINA, COLOMBIA, Plenitud, etc.).** La grilla
  pasa de 3-3-8 a 1-4-8, que es el objetivo, pero el número grabado en `NRO_COMPROBANTE` cambia de
  formato para esos clientes. Mitigación: es el formato que el operador ingresa en la cabecera.
  `actualizarOrdenCompra` envía lo que hay en la grilla sin validar largos por parte, salvo el
  límite de 15 caracteres (`1+4+8+2 = 15`).
- **Desfase de la cabecera (fuera de alcance).** Fuera de PROMED, ARGENTINA y COLOMBIA, el `change`
  de la cabecera rellena el número a 7, mientras que la grilla lo rellena a 8 (su `maxlength`). Queda
  documentado en `proposal.md`.
