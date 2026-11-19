## 1. Base de datos — PROC_GET_BIEN_USO

- [x] 1.1 Volver a extraer el DDL vigente de `PROC_GET_BIEN_USO` con `extract_ddl` de `jk3-DESARROLLO` y
  compararlo con `db-scripts/articulos/rollback/PROC_GET_BIEN_USO-join-talonario-nif-rollback.sql`
  (extraído el 2026-11-16); si difiere, actualizar el respaldo y regenerar el script de 1.2 desde ese
  DDL. Verificación: el cuerpo del respaldo coincide con el DDL vigente.
- [x] 1.2 Aplicar `db-scripts/articulos/pendientes/PROC_GET_BIEN_USO-join-talonario-nif.sql` (solo cambia
  el `LEFT JOIN TALONARIOS TN` a `B.COD_TALONARIO_BAJA_AMOR_NIF`), con la confirmación del programador
  según el flujo de `jkmate-apply`. Verificación: `extract_ddl` muestra el join TN con
  `COD_TALONARIO_BAJA_AMOR_NIF` y la firma sigue con 1 entrada y 45 salidas.

## 2. Formulario 1111111731-articulos — FORM_SCRIPTS

- [x] 2.1 En `JK3-ADA/Forms/1111111731-articulos/eventos/1111111731-FORM_SCRIPTS.js`, función
  `cargarDatosArticuloBienDeUso`: dejar comentadas las líneas de `selectItem` de `talonario` y
  `talonario_nif` y agregar debajo de cada una, con comentario `// Tarea #6813 - 2026-11-16`,
  `cargarSelectBienUso("talonario", resultados[0].COD_TALONARIO_BAJA_AMOR, resultados[0].TALONARIO_BAJA_AMOR);`
  y `cargarSelectBienUso("talonario_nif", resultados[0].COD_TALONARIO_BAJA_AMOR_NIF, resultados[0].TALONARIO_BAJA_AMOR_NIF);`.
  Evento existente: editar el `.js` con Edit (nunca por shell), código completo, y releerlo en frío
  contra el original. Verificación: el diff contra el original solo agrega esas 4 líneas.
- [x] 2.2 Llamar `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar la última versión de
  `FORM_SCRIPTS` en `PROCESOS_SISTEMAS_EVENTOS` (`form.html` no incluye el JS de los eventos).
  Verificación: la versión vigente contiene las dos llamadas nuevas a `cargarSelectBienUso`.
  (Hecho: compilación OK; `COD_MODIFICACION` 217 con las dos llamadas.)

## 3. Prueba con datos de DESARROLLO

- [x] 3.1 Cargar el fixture `db-scripts/articulos/datos-prueba/talonarios-baja-bien-uso.sql` (bien
  `E.S001`, talonario normal 1073742319 y NIF 1073742318; DESARROLLO no tiene ningún bien con
  talonarios). Verificación: `SELECT` de `BIENES_USO` de `E.S001` muestra los dos códigos.
- [x] 3.2 `SELECT TALONARIO_BAJA_AMOR, TALONARIO_BAJA_AMOR_NIF FROM PROC_GET_BIEN_USO('E.S001')`.
  Verificación: devuelve "ACREDITACION COBROS BANCARD" y "ACREDITACION PAGO EXPRESS" respectivamente.
- [x] 3.3 Abrir `E.S001` en `abm/articulos`, cambiar `ubicacion` y guardar. Verificación: al abrir,
  `talonario` y `talonario_nif` muestran cada talonario; después de guardar, `BIENES_USO` de `E.S001`
  conserva los dos códigos (no `NULL`).
- [x] 3.4 Abrir un bien sin talonarios y guardarlo; y con `E.S001` abierto, usar "Nuevo" (copia).
  Verificación: el bien sin talonarios sigue sin ellos; anotar si la copia hereda los talonarios (ver
  design.md, Risks) sin cambiar código.
  (Resultado 2026-11-16, prueba manual del desarrollador: `E.S002` abre con los dos selects vacíos y
  sigue sin talonarios en base; con "Nuevo" desde `E.S001` la copia muestra los dos talonarios del bien
  de origen. Se canceló sin guardar.)
- [x] 3.5 Correr la limpieza comentada al final del fixture. Verificación: `E.S001` vuelve a tener los
  dos talonarios en `NULL`.

## Testing automatizado (Playwright)

`articulos` ya está en `playwright/formularios.json`: el ritual smoke genérico lo cubre (carga del
formulario sin errores). Comando: `npm test -- -g "articulos"`. No hace falta spec propio: la apertura
de un bien de uso puntual con datos de fixture no la infiere el genérico, y se cubre en 3.3.

## Testing con Claude in Chrome

Para 3.3 y 3.4: abrir `E.S001` en la instancia DESARROLLO, capturar los selects de talonario, modificar
`ubicacion`, guardar y verificar en base con `firebird-desarrollo`.
