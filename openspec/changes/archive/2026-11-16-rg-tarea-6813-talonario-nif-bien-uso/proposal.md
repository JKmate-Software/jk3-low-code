**Tarea JKmate:** #6813 -- Corregir JOIN duplicado sobre TALONARIOS en PROC_GET_BIEN_USO (talonario NIF)

## Why

En el ABM Artículos, los talonarios de baja de un bien de uso (normal y NIF) no se ven ni se conservan:
`PROC_GET_BIEN_USO` une el alias `TN` con `COD_TALONARIO_BAJA_AMOR` en vez de
`COD_TALONARIO_BAJA_AMOR_NIF`, así que `TALONARIO_BAJA_AMOR_NIF` devuelve la descripción del talonario
normal (falla silenciosa detectada por JK3.VcsAnalyzer el 13/11/2026). Además, `cargarDatosArticuloBienDeUso`
tiene comentada desde 2021 (sin motivo registrado) la carga de los selects `talonario` y `talonario_nif`:
al editar, quedan vacíos, `FORM_ONAFTERUPDATERECORD` omite los dos códigos y
`PROC_GRABAR_BIENES_DE_USO_WEB` los asigna sin `COALESCE`, por lo que cada modificación del bien borra
ambos talonarios.

## What Changes

- `PROC_GET_BIEN_USO`: el `LEFT JOIN TALONARIOS TN` pasa a usar `B.COD_TALONARIO_BAJA_AMOR_NIF`. Misma
  firma (parámetros y columnas de salida sin cambios).
- `FORM_SCRIPTS.js` de `1111111731-articulos`, función `cargarDatosArticuloBienDeUso`: las dos líneas
  comentadas de `selectItem` se reemplazan por `cargarSelectBienUso("talonario", ...)` y
  `cargarSelectBienUso("talonario_nif", ...)`, igual que los demás selects del bien.

Fuera de alcance: agregar `COALESCE` a los talonarios en `PROC_GRABAR_BIENES_DE_USO_WEB` (el usuario
seguiría pudiendo vaciar un talonario a propósito) y recuperar talonarios ya perdidos en bases de
clientes.

## Capabilities

### New Capabilities

### Modified Capabilities
- `articulos/bienes-uso`: nuevo requirement sobre la visualización y conservación de los talonarios de
  baja (normal y NIF) al abrir y modificar un bien de uso.

## Impact

- **Formulario/código**: `JK3-ADA/Forms/1111111731-articulos/eventos/1111111731-FORM_SCRIPTS.js`
  (evento existente: se edita el `.js` directo, código completo releído contra el original). Sin
  cambios en `FORM_ONAFTERINSERTRECORD`/`FORM_ONAFTERUPDATERECORD`: ya envían los códigos cuando el
  select tiene valor.
- **Tools MCP**: ninguna de estructura (no hay controles nuevos); `compilar_y_previsualizar` después
  de editar el evento.
- **BD**: `CREATE OR ALTER PROCEDURE PROC_GET_BIEN_USO` (sin cambios de esquema), script en
  `db-scripts/articulos/pendientes/PROC_GET_BIEN_USO-join-talonario-nif.sql`, respaldo en
  `db-scripts/articulos/rollback/PROC_GET_BIEN_USO-join-talonario-nif-rollback.sql`.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - Webservice `getArticuloBienDeUso` → `abm/articulos` (`FORM_SCRIPTS`), riesgo MEDIO: cambia solo
    la lógica interna, misma firma. Es el único consumidor y es el formulario que este change corrige.
- **Dependencias**: ninguna nueva en `dependencias.json` (`getArticuloBienDeUso` y
  `grabarBienesUsoWeb` ya están linkeados).
