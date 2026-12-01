## Context

Ver `proposal.md`. El flujo vive en el JS del formulario: `LISTA` (100012723) → `getListaPrecio()` → modal `MODAL_LISTA_PRECIO` → `GuardarListadePrecioArticulos()`, que recorre las filas tildadas y llama a `insertArtEnListaPrecio`; las destildadas van a `quitarArtListaPrecio`. Hoy solo envía `COD_ARTICULO`, `COD_LISTA_PRECIO_ARTICULO`, `PRECIO_VENTA`, `TOTAL_LIQUIDAR` y `COD_MONEDA`.

## Goals / Non-Goals

- Goals: que `COD_USUARIO` llegue al SP en alta y baja.
- Non-Goals: tocar SP/WS, rechazar `COD_USUARIO` NULL en el SP (otros llamadores podrían romperse), loops → BLOB, `ES_ONLINE`.

## Decisions

1. **Usar `_usuario.COD_USUARIO`**: es un global de la plataforma (otros formularios, p. ej. 1111210200, lo usan sin declararlo ni llamar a `DATOSLOGIN()`). Alternativa descartada: llamar `DATOSLOGIN()` en Articulos, innecesario.
2. **Cambio solo en el JS**: el parámetro ya está registrado en los WS; así no hay DDL ni impacto en otros consumidores.
3. Se edita el `.js` existente de `FORM_SCRIPTS` (código completo, releído en frío).

## Risks / Trade-offs

- [`_usuario` indefinido en algún contexto de carga] → verificar en la prueba; si falla, evaluar `DATOSLOGIN()`.
- [Si el WS en DESARROLLO no tiene `@COD_USUARIO` registrado] → comprobar con `consultar_parametros_webservice` 10001467 y 10001469 antes de editar.

## Migration Plan

Sin BD. Rollback: quitar la propiedad `COD_USUARIO` de las dos llamadas.
