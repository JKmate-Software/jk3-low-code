**Tarea JKmate:** Ícono roto en tarjetas de tipo/categoría/subcategoría del asistente de reclamos
cuando ICONO no está cargado (creada en esta sesión; código de asignación no recuperado vía MCP)

## Why

En el asistente de `abm/ingreso_reclamo`, cuando un tipo, categoría o subcategoría de reclamo no
tiene `ICONO` cargado, su tarjeta muestra el ícono roto ("imagen no encontrada") del navegador en vez
de no mostrar nada. La causa es que las 3 funciones que arman las tarjetas
(`crearListadoTiposReclamos`, `crearListadoCategoriasReclamos`, `crearListadoSubCategoriasReclamos`,
en `eventos/1002011566-FORM_SCRIPTS.js`) arman el `<img src="...">` con
`ABMForm.webservice + "/" + icono` sin ningún resguardo cuando `icono` es `null`/`undefined` — a
diferencia del guard que ya existe para el campo `OBSERVACIONES` desde el change
`flc-observaciones-tipo-reclamo`.

Los 3 procedures que alimentan estas funciones (`PROC_GET_TIPO_CAT_MENSAJE_X_COD`,
`PROC_GET_CAT_MENS_X_ORI_TIP`, `PROC_GET_CAT_MEN_XORIXTIPXPADRE`) ya devuelven la columna `ICONO`
hoy (confirmado con `extract_ddl` en esta sesión) — a diferencia de lo que registra el change
archivado `2026-09-09-dm-ingreso-reclamo-cards-margen-icono`, que dejó anotado como "fuera de
alcance" agregar `ICONO` a los procedures de tipo/categoría. Ese gap de datos ya no existe; el
problema remanente es exclusivamente de renderizado en el JS, para los 3 niveles del árbol.

## What Changes

- En `crearListadoTiposReclamos`, `crearListadoCategoriasReclamos` y
  `crearListadoSubCategoriasReclamos` (`eventos/1002011566-FORM_SCRIPTS.js`), agregar un resguardo
  antes de armar el `<img>`: si `resultados[i].ICONO` es `null`/`undefined`/vacío, no incluir el
  bloque de imagen de esa tarjeta (en vez de dejar que el navegador intente cargar una URL rota).
- No se agrega ningún ícono placeholder genérico — si no hay `ICONO`, la tarjeta queda sin imagen,
  igual de "vacía" que ya queda `OBSERVACIONES` cuando no tiene texto.
- No se toca ningún procedure ni webservice — `ICONO` ya viaja correctamente en el resultset de los
  3 procedures involucrados, no hace falta ningún cambio de BD.

## Capabilities

### New Capabilities
- `ingreso_reclamo/icono-tipo-categoria-reclamo`: las tarjetas de tipo y de categoría de reclamo no
  muestran un ícono roto cuando `ICONO` no está cargado para ese tipo/categoría.

### Modified Capabilities
- `ingreso_reclamo/icono-subcategorias`: agrega el requisito explícito de que, cuando `ICONO` es
  `null`, la tarjeta de subcategoría no muestre el ícono roto del navegador — el spec actual solo
  exige que "el listado siga renderizando con normalidad", lo cual ya se cumple hoy pero no cubre el
  síntoma visual puntual que dispara este change.

## Impact

**Código/formulario afectado:**
- `JK3-ADA/Forms/1002011566-ingreso_reclamo/eventos/1002011566-FORM_SCRIPTS.js` — edición directa de
  evento ya existente (`FORM_SCRIPTS`), en las 3 funciones mencionadas arriba.

**Tools MCP para el cambio estructural:** ninguna — es edición directa de JS de un evento ya
existente, sin cambios de controles. Se cierra igual con `compilar_y_previsualizar` como protocolo
del repo.

**Cambios de BD:** ninguno — `ICONO` ya está expuesto por los 3 procedures (`PROC_GET_TIPO_CAT_MENSAJE_X_COD`,
`PROC_GET_CAT_MENS_X_ORI_TIP`, `PROC_GET_CAT_MEN_XORIXTIPXPADRE`), confirmado con `extract_ddl` en
esta sesión. No hace falta ningún `ALTER PROCEDURE` ni script en `db-scripts/`.

**Dependencias nuevas:** ninguna — los 3 webservices (`getTipoCategoriaFormReclamos`,
`getCategoriasFormReclamos`, `getSubCategoriasFormReclamos`) ya están linkeados al formulario
(`dependencias/dependencias.json`), sin cambio de firma.

**Relación con otros changes:** sigue el mismo patrón y el mismo archivo de evento que
`flc-observaciones-tipo-reclamo` (ya archivado), que resolvió el problema análogo para el campo
`OBSERVACIONES` en las mismas 3 funciones.
