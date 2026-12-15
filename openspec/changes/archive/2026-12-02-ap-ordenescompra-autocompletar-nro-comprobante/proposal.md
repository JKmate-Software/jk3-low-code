# Proposal

## Why

En `ordenescompra` (1002011537) el control del número de comprobante (`NROTALONARIO`) completa con ceros
sus tres cuerpos solo en algunas ramas de precompilador (`PRJ_PLENITUD`, `PRJ_HONDURAS` en FC/NC/ND),
en otras completa uno solo (`PRJ_PARAGUAY`, solo el número) o recién al grabar (`PRJ_SANTA_ROSA`), y en
el resto no completa nada: el operador tiene que tipear los ceros a mano y la validación de largo
(13 a 15) lo rechaza si se olvida. El comportamiento tiene que ser el mismo en todas las instalaciones.

## What Changes

- Al perder el foco, cada cuerpo de `NROTALONARIO` (`NRO_COMPROBANTE_EMPRESA_NROTALONARIO`,
  `NRO_COMPROBANTE_PUNTO_NROTALONARIO`, `NRO_COMPROBANTE_VALOR_NROTALONARIO`) se completa con ceros a la
  izquierda en todas las ramas de precompilador y todas las modalidades, con estos largos:

  | Rama | FC / NC / ND de proveedor | `ORDENCOMPRA` / `NOTAPEDIDO` |
  |---|---|---|
  | `PRJ_HONDURAS` | 3-3-8 (ya vigente) | 1-4-8 |
  | `PRJ_SANTA_ROSA` | 3-3-9 (hoy solo al grabar FC) | 1-4-8 |
  | `PRJ_PLENITUD` | 1-4-8 (ya vigente) | 1-4-8 |
  | `PRJ_PARAGUAY` | 3-3-7 (hoy solo el número) | 1-4-8 |
  | `PRJ_ECUADOR` | 3-3-9 | 1-4-8 |
  | Resto (Argentina, México, Colombia, Futuro, Odontos, AMSA, sin precompilador) | 1-4-8 | 1-4-8 |

- Solo se completa un valor de solo dígitos que no supere el largo; vacío, con letras (ej. letra `P` o
  `A`) o más largo queda como lo cargó el operador, y lo rechaza la validación existente.
- `PRJ_PARAGUAY` sigue llamando a `validarCompParaguay` al salir del número.
- `PRJ_PLENITUD` deja de truncar la caja de la letra a 1 carácter (hoy `slice(-1)`): un valor más largo
  queda sin cambios.
- Sin cambios en validaciones, armado del número a grabar ni webservices.

## Capabilities

### New Capabilities
- `ordenescompra/autocompletar-numero-comprobante`: completado con ceros de los tres cuerpos del número de
  comprobante al perder el foco, por rama de precompilador y modalidad.

### Modified Capabilities
- `ordenescompra/numero-comprobante-proveedor-honduras`: el requirement "Autorrelleno con ceros al perder
  el foco" deja de decir que fuera de FC/NC/ND de Honduras las cajas no se completan; ahora remite a la
  capability nueva (en Honduras, `ORDENCOMPRA`/`NOTAPEDIDO` completan 1-4-8, que conserva el formato
  `P-0011-NNNNNNNN`).

## Impact

- **Código / formulario**: `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js`
  (bloques de `PRJ_PLENITUD`, `completarCerosHonduras` y el blur de `PRJ_PARAGUAY`, reemplazados por un
  único registro de blur) y, si hace falta ajustar `maxlength` por rama,
  `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_ONLOAD.js`. Ambos son eventos
  existentes: se editan los `.js` directamente.
- **Tools MCP**: ninguna de estructura (no se crean controles ni eventos); `compilar_y_previsualizar`
  al terminar.
- **BD**: sin cambios de esquema ni scripts.
- **Dependencias**: ninguna nueva en `dependencias.json`.
