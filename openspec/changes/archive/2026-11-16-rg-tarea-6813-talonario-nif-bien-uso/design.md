## Context

Ver proposal.md (Why). `cargarDatosArticuloBienDeUso` (`FORM_SCRIPTS.js`) ya carga los demás selects del
bien con el helper `cargarSelectBienUso(idSelect, codigo, descripcion)`, que hace `selectItem` o
`clean()` si el código es nulo (Tarea #6396). Las dos líneas de talonario (`:321` y `:327`) están
comentadas desde la primera versión guardada del evento (2021-12-14, 304 versiones en
`PROCESOS_SISTEMAS_EVENTOS`, ninguna activa y sin `OBS_PROGRAMADOR`). `FORM_ONAFTERINSERTRECORD` y
`FORM_ONAFTERUPDATERECORD` ya envían `COD_TALONARIO_BAJA_AMOR(_NIF)` solo cuando el select tiene valor.

## Goals / Non-Goals

**Goals:** que lectura (SP) y pantalla muestren el talonario correcto, y que editar un bien no los borre.

**Non-Goals:** tocar `PROC_GRABAR_BIENES_DE_USO_WEB` ni los eventos de grabado; recuperar talonarios
perdidos.

## Decisions

- **Reactivar la carga en el formulario en vez de `COALESCE` en el SP de grabado.** Con el select
  cargado, el evento de update vuelve a mandar el código y el SP lo graba igual que hoy. `COALESCE`
  impediría que el usuario vacíe un talonario a propósito, y no arregla la pantalla vacía.
  Alternativa descartada por el desarrollador (alcance C).
- **Usar `cargarSelectBienUso` y no descomentar `selectItem`.** El helper cubre el bien sin talonario
  (`clean()`), que `selectItem(null, null)` no garantiza, y sigue el patrón de la función.
- **No borrar las líneas comentadas**: se dejan y se agrega debajo la línea nueva con un comentario
  `// Tarea #6813 - 2026-11-16`, según la convención JK3 de no borrar código.
- **SP: solo la condición del join TN**, `CREATE OR ALTER` con misma firma; el resto del cuerpo sale
  del DDL vigente (incluye las salidas de tipo de comprobante y regla de distribución de #6396).

## Risks / Trade-offs

- [Motivo desconocido del comentado de 2021, p. ej. que `selectItem` fallara al cargar] → La prueba
  con datos reales (task 3) abre el bien y verifica los dos selects; el mismo helper ya funciona con
  `sel_tipo_comprobante*` y `sel_regla_distribucion*` en la misma función.
- [Bienes que ya perdieron el talonario] → Siguen sin él; no hay forma de recuperarlo desde la base.
  Queda fuera de alcance.
- [`ABMForm.estado == "2"` (Nuevo desde un bien abierto)] → `limpiarDatosCompraBienUso` no limpia
  talonarios; el alta copiada hereda los talonarios del bien de origen, igual que el resto de los datos
  de amortización. Se verifica en task 3.4; si no es lo esperado, es un cambio aparte.

## Migration Plan

Aplicar `db-scripts/articulos/pendientes/PROC_GET_BIEN_USO-join-talonario-nif.sql` (con ok del
programador) y editar el evento. Rollback: `rollback/PROC_GET_BIEN_USO-join-talonario-nif-rollback.sql`
y volver a la versión anterior de `FORM_SCRIPTS` (historial en `PROCESOS_SISTEMAS_EVENTOS`).
