## Context

Los tres formularios tienen una copia propia de `validarSaldoFavorCliente(codCliente)` en su
`FORM_SCRIPTS`, cada una en un estado distinto (ver proposal.md — Why):

| Formulario | Lee | Guarda de vacío | Formato |
|---|---|---|---|
| `imputyfacturacion` (`getCliente()`) | `resultados[0].SALDO` | `resultados.length > 0` | `"$" + formatearNumeroinicio()` |
| `consultageneralcliente` (`MostrarTablas()`) | `resultados[0].SALDO` | `!resultados \|\| length === 0` | `formatearNumeroVisual()` + `D_CANT_DECIMALES` (#6098) |
| `ConsultaMostradorServiciosSociales` (browser `CONSULTA_CO_TITULAR_FILTRO`) | `resultados[0].SALDO` | ninguna → error JS | `"$" + formatearNumeroinicio()` |

`PROC_GET_SALDOS_A_FAVOR_PARAM` devuelve una fila por saldo a favor con `SALDO > 0`
(`NUMERIC(18,3)`), ordenadas por `FECHA` ascendente. `formatearNumeroVisual()` y las variables
`D_*` son globales del framework (no están definidas en ningún `FORM_SCRIPTS` del repo);
`consultageneralcliente` ya las usa en producción.

## Goals / Non-Goals

**Goals:**
- Las tres copias de `validarSaldoFavorCliente()` quedan con la misma lógica (suma, guarda, formato).

**Non-Goals:**
- No se extrae la función a un script compartido: cada formulario es independiente y no hay un
  mecanismo de librería común entre formularios en este repo; se replica el mismo bloque en los tres.
- No se cambia el callback de error (`alert(error)`), aunque la convención JK3 prefiera `BSAlert`:
  no es parte del pedido y no tiene relación con el bug.

## Decisions

**1. Sumar en el JS, no en el procedure.** El SP ya devuelve todas las filas y otros consumidores
(la selección de saldo puntual de `imputyfacturacion`, `GRID_SALDO_FAVOR` de
`consultageneralcliente`) necesitan el detalle por fila. Alternativa descartada: un SP nuevo que
devuelva `SUM(SALDO)` — agrega un objeto de BD y una dependencia para algo que el resultado actual
ya permite calcular.

Bloque común en el callback de éxito:

```js
// 2026-10-09 (#6242): total de todos los saldos a favor, no solo resultados[0].
let total = (resultados || []).reduce(function (acc, fila) {
    return acc + Number(fila.SALDO || 0);
}, 0);
if (total <= 0) return;
let saldo = formatearNumeroVisual(Number(total).toFixed(D_CANT_DECIMALES));
// BSAlert (BS4) / BSNotify(..., "info") con "El cliente tiene un saldo a favor de: " + saldo
```

La guarda `total <= 0` cubre a la vez resultado vacío/`null` y suma nula, así que reemplaza las
guardas por longitud que hay hoy. Se usa `function` en el `reduce` para no mezclar estilos con el
resto del `FORM_SCRIPTS` (todo con `function`); `let` según la convención JK3.

**2. Comentar el código reemplazado, no borrarlo**, con fecha y número de tarea (convención JS de
JK3: no borrar código, sin firmas personales), igual que se hizo con #6098 en
`consultageneralcliente`.

**3. Formato `formatearNumeroVisual()` + `D_CANT_DECIMALES` en los tres** (decidido con el
desarrollador): el símbolo de moneda sale de la configuración de la instalación. En instalaciones
argentinas, donde hoy se ve `"$"`, el prefijo pasa a ser el configurado en `D_PREFIJO`.

## Risks / Trade-offs

- [`formatearNumeroVisual`/`D_CANT_DECIMALES` no disponibles en runtime de `imputyfacturacion` o
  `ConsultaMostradorServiciosSociales`] → Mitigación: verificarlo en la consola del navegador con el
  formulario abierto antes de editar (task 1.1). Si falta alguna, parar y consultar con el
  desarrollador en vez de improvisar un formato propio.
- [En una instalación con `D_PREFIJO` vacío el aviso deja de mostrar `"$"`] → Es el comportamiento
  buscado (formato de la instalación); se verifica en DESARROLLO en el testing.
- [Suma en punto flotante de `NUMERIC(18,3)`] → Se redondea con `toFixed(D_CANT_DECIMALES)` antes de
  formatear; el error de flotante queda muy por debajo de la precisión mostrada.

## Migration Plan

Sin migración de datos. Rollback: descomentar el bloque anterior en cada `FORM_SCRIPTS` y
`compilar_y_previsualizar`.
