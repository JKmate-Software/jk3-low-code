# icono-subcategorias Specification

## Purpose

Garantiza que cada card de subcategoría de reclamo en `abm/ingreso_reclamo` muestre su ícono
correspondiente, alineando su comportamiento visual con el de tipos y categorías (que sí reciben el
dato `ICONO` desde sus propios procedures).

## Requirements

### Requirement: Ícono disponible para tarjeta de subcategoría
El sistema DEBE devolver la columna `ICONO` de `CAT_MENSAJE` en el resultado de
`PROC_GET_CAT_MEN_XORIXTIPXPADRE`, invocado por el webservice `getSubCategoriasFormReclamos`, para que
`crearListadoSubCategoriasReclamos` pueda pintar el ícono de cada card de subcategoría. Cuando ese
`ICONO` es `null`/`undefined`/vacío, la tarjeta de esa subcategoría NO DEBE mostrar el ícono roto del
navegador.

#### Scenario: Subcategoría con ícono configurado muestra la imagen
- **WHEN** el usuario hace click en una categoría con subcategorías y el formulario ejecuta
  `obtenerSubCategorias` → webservice `getSubCategoriasFormReclamos` → `PROC_GET_CAT_MEN_XORIXTIPXPADRE`,
  para una subcategoría cuya fila en `CAT_MENSAJE` tiene `ICONO` no nulo
- **THEN** la card de esa subcategoría muestra la imagen correspondiente a esa ruta de ícono, en vez
  de un `<img>` roto

#### Scenario: Subcategoría sin ícono configurado no rompe el listado
- **WHEN** la fila de `CAT_MENSAJE` de una subcategoría tiene `ICONO` nulo
- **THEN** el listado sigue renderizando esa card con normalidad, sin afectar al resto de las
  subcategorías listadas, y esa card en particular se muestra sin el ícono roto del navegador (sin
  bloque de imagen para esa subcategoría)
