## Context

Motivación: ver proposal.md - Why.

- `GRILLA_COMP_PROV` (SELGRID 100203798) se llena en `FILTRAR_CLICK`
  (`eventos/1002011707-100203817-FILTRAR_CLICK.js`) con `getComprobanteProveedorXFiltrado`
  (DATASET_SQL, `COD_METODO_WEBSERVICE` 10020744, `SELECT * FROM PROC_GET_COMP_PROVEEDORES_FIL(...)`)
  y `FuncionesGrillas.llenarGrillaConPost`. Cada columna toma el valor de `resultados[i][CAMPO]`, y
  `null`/`undefined` se pintan como `""` (`api/cFuncionesGrillas.js:959`).
- Columnas actuales (`POSICION`/`ORDEN`): `DESCP_TALONARIO` 1/1, `NRO_COMPROBANTE` 2/2,
  `RAZON_SOCIAL` 3/3, `DESCP_TIPO_COMPROBANTE` 4/4, `FECHA` 5/5, `TOTAL` 6/6,
  `COD_COMPROBANTE_PROVEEDOR` (oculta) 7/8, `VER_PDF` 8/9, `VER_XML` 9/10. Todas INPUT TEXT
  (`COD_TIPO_CONTROL` 1), `col-md-4`, no editables.
- `COMPROBANTES_PROVEEDORES.NRO_DOCUMENTO_SOPORTE` existe en DESARROLLO: `INTEGER`, nullable.
- **El SP de DESARROLLO está desfasado.** El change archivado
  `2026-09-16-ap-optimizar-carga-grilla-comprobantes-proveedores` registró como aplicado
  (`db-scripts/ver_comprobantes_proveedores/aplicados/20260915-agregar-tiene-pdf-xml-comp-proveedores.sql`)
  un `PROC_GET_COMP_PROVEEDORES_FIL` con `TIPO_COMPROBANTE`, `TIENE_PDF`, `TIENE_XML`,
  `RAZON_SOCIAL VARCHAR(100)`, `ssql VARCHAR(10000)` y join a la vista `TIPOS_COMPRO_USU_ASIG`. En
  DESARROLLO (verificado con `extract_ddl` y `RDB$PROCEDURE_PARAMETERS` el 2026-11-03) sigue la
  versión anterior: sin esos tres campos, con `RAZON_SOCIAL VARCHAR(50)`, `ssql VARCHAR(1000)` y join
  al procedure `TIPOS_COMP_USUARIOS_ASIG`. `FILTRAR_CLICK` ya usa `TIENE_PDF`/`TIENE_XML`, por eso hoy
  en DESARROLLO no aparecen los botones "Ver PDF"/"Ver XML". No se pudo ver qué versión tiene
  Plenitud porque `firebird-clientes` no conectaba al proponer.

## Goals / Non-Goals

**Goals:**
- Que una sola versión del SP (la de `aplicados/` + `NRO_DOCUMENTO_SOPORTE`) sirva para DESARROLLO
  y para el despliegue en el cliente, sin perder campos que el JS ya consume.

**Non-Goals:**
- No se toca el JS del formulario ni el webservice.
- No se corrigen las observaciones de convenciones que ya existían en el formulario (ver Risks).

## Decisions

**1. Partir del script de `aplicados/`, no del SP vivo de DESARROLLO** (decisión del desarrollador).
- Motivo: el JS del formulario ya depende de `TIENE_PDF`/`TIENE_XML`. Si el script parte del SP de
  DESARROLLO y Plenitud tiene la versión de `aplicados/`, desplegarlo borraría esos campos y los
  botones de adjuntos (riesgo ALTO). Partiendo de `aplicados/`, el cambio es aditivo en cualquiera de
  las dos bases.
- Cambio de join: `TIPOS_COMPRO_USU_ASIG` (vista) y `TIPOS_COMP_USUARIOS_ASIG` (procedure) cruzan
  igual `TIPOS_COMPROBANTES` con `TIPOCOMPROB_USUARIOSAUTORIZADOS` y filtran por `COD_USUARIO`
  (verificado con `extract_ddl`). Devuelven los mismos tipos de comprobante, así que el conjunto
  de filas no cambia.
- Alternativa descartada: agregar solo `NRO_DOCUMENTO_SOPORTE` al SP vivo de DESARROLLO. Deja el
  desfase sin resolver y arriesga perder `TIENE_PDF`/`TIENE_XML` en el cliente.

**2. `NRO_DOCUMENTO_SOPORTE` al final de `RETURNS`, del `SELECT` dinámico y del `INTO`.**
- Motivo: mantiene el orden de los campos existentes (el webservice es `SELECT *` y el JS accede
  por nombre, así que el orden no rompe nada, pero agregar al final es lo menos invasivo). Tipo
  `INTEGER`, igual que la columna de la tabla.
- Sin contrato `RESULTADO`/`MENSAJE_ERROR`: es un SP de consulta que devuelve un dataset y no lo
  tenía. Agregarlo cambiaría la forma del resultado y queda fuera de alcance. Se agrega el bloque
  de encabezado `Nombre`/`Descripción`/`Última modificación` que piden las convenciones.

**3. Columna INPUT TEXT (`COD_TIPO_CONTROL` 1) sin `CLASE` numérica.**
- Motivo: es un número de documento, un identificador. Va sin separador de miles, como la
  excepción de CTRL-03 en `docs/convenciones/preferencias-formularios.md`. Mismo tipo, `RESPONSIVE`
  (`col-md-4`) y flags (no editable, no oculta) que las columnas vecinas.

**4. Ubicación: `POSICION` 3 / `ORDEN` 3, corriendo +1 a `RAZON_SOCIAL` y las siguientes**
(decisión del desarrollador). `agregar_columna_grilla` crea la columna. Si no reubica las
siguientes, se ajustan con `modificar_columna_grilla`, de la última a la primera para no duplicar
posiciones a mitad de camino. El ID que genere la plataforma (`CONTROL_GRID_100203798_<n>`) se toma
de la respuesta de la tool.

## Risks / Trade-offs

- **[Riesgo] La versión del SP en Plenitud no coincide con ninguna de las dos conocidas** → Antes de
  desplegar al cliente, comparar su `PROC_GET_COMP_PROVEEDORES_FIL` (con `firebird-clientes`, alias
  de Plenitud) contra el rollback y el script de este change. Si tiene algo propio, frenar y
  reconciliar antes de aplicar.
- **[Riesgo] En DESARROLLO el script cambia más que la columna** (vuelven los botones PDF/XML, cambia
  el join de permisos, se ensanchan `RAZON_SOCIAL` y `ssql`) → Es la versión ya aprobada y aplicada
  por el change anterior. El join es equivalente (Decisión 1) y el rollback guarda el estado actual.
- **[Riesgo] `CREATE OR ALTER` sobre un SP existente** → Task previa que extrae el DDL vivo a
  `rollback/`. Único consumidor según `JKMT_DONDE_SE_USA`: `FILTRAR_CLICK` de este formulario.
- **[Observación, fuera de alcance]** Según `docs/convenciones/preferencias-formularios.md`, la
  columna `TOTAL` (`CONTROL_GRID_100203798_6`) no tiene `jk_Numero` (GRID-02) y `FILTRAR_CLICK` la
  formatea con `toLocaleString('es-Ec')` (EVT-01). Se señala para un change aparte. No se modifica
  sin ok del desarrollador.

## Migration Plan

1. Extraer el DDL vivo del SP a `rollback/` (task 1.1).
2. `jkmate-apply` muestra el script de `pendientes/` y, con el ok del desarrollador, lo aplica en
   DESARROLLO.
3. Agregar la columna, compilar y verificar.
4. Rollback: aplicar `rollback/agregar-nro-documento-soporte-comp-proveedores-rollback.sql` y
   eliminar la columna con `eliminar_columna_grilla`. Si queda la columna sin el campo en el SP, la
   celda se ve vacía, sin error.
