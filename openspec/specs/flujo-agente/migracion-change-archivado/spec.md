# migracion-change-archivado Specification

## Purpose

Define cómo los cambios DDL que un change aplicó en DESARROLLO llegan al repositorio central de
migraciones cuando el change se archiva: qué filas de auditoría se suben, cómo se adoptan las que
quedaron sin etiqueta, la previsualización obligatoria, la confirmación del desarrollador y qué pasa
ante conflictos o errores.

## Requirements

### Requirement: La migración se ofrece al archivar, después del archive

`jkmate-archive` SHALL ofrecer generar la migración del change solo después de que el archive terminó
bien, y solo si existen en DESARROLLO filas de auditoría pendientes (sin migración asociada)
etiquetadas con ese change o adoptables según el requisito de adopción. Si no hay ninguna, SHALL NOT
mencionar el paso. Un archive que falla SHALL NOT disparar la migración.

#### Scenario: Change sin DDL aplicado

- **WHEN** se archiva un change que no aplicó ningún script de BD y no hay filas pendientes con su nombre
- **THEN** `jkmate-archive` no menciona la migración

#### Scenario: Change con procedures aplicados por el agente

- **WHEN** se archiva `ap-ejemplo` y DESARROLLO tiene tres filas pendientes con ese change
- **THEN** después del resumen del archive, `jkmate-archive` ofrece generar la migración de `ap-ejemplo`

### Requirement: Adopción de filas sin change con confirmación

Antes de la previsualización, `jkmate-archive` SHALL buscar filas de auditoría pendientes y sin change
cuyo tipo y nombre de objeto coincidan con un objeto creado o modificado por los scripts del change en
`db-scripts/*/aplicados/` (identificados por el encabezado `-- Change: <nombre>`), y mostrarlas con
fecha, evento, host y proceso de origen. Solo las filas que el desarrollador confirme SHALL quedar
etiquetadas con el change. Sin confirmación, SHALL NOT etiquetar ninguna.

#### Scenario: Script aplicado a mano

- **WHEN** el script `20261103-proc-x.sql` del change se aplicó a mano con SQLHammer y su fila de auditoría quedó sin change
- **THEN** `jkmate-archive` muestra esa fila como candidata y la etiqueta con el change solo si el desarrollador lo confirma

#### Scenario: Fila de otro autor sobre el mismo objeto

- **WHEN** hay una fila pendiente sin change del mismo objeto pero de otro host o usuario
- **THEN** se muestra junto con su origen para que el desarrollador decida, y no se etiqueta si no la confirma

### Requirement: Sin adopción para objetos que ya tienen una fila del change

Las filas sin change de un objeto que ya tiene alguna fila pendiente con el change SHALL NOT ofrecerse
para adoptar. Viajan igual por RN-01 y se muestran en la previsualización.

#### Scenario: Objeto que ya tiene una fila con el change

- **WHEN** `PROC_X` tiene una fila pendiente con el change (aplicada por el agente) y otra sin change (un `ALTER` manual posterior)
- **THEN** la fila sin change no se ofrece para adoptar, y la previsualización la muestra como incluida por RN-01

### Requirement: Previsualización obligatoria antes de subir

`jkmate-archive` SHALL ejecutar la subida en modo de previsualización antes de cualquier subida real, y
SHALL mostrar al desarrollador las filas que entrarían, las filas arrastradas por RN-01 (de otro change,
sin change o de otro autor) y los conflictos de hash contra el repositorio. La previsualización SHALL
NOT confirmar nada en el repositorio central.

#### Scenario: Previsualización sin conflictos

- **WHEN** la previsualización devuelve cuatro filas del change y ningún conflicto
- **THEN** `jkmate-archive` muestra las cuatro filas agrupadas por objeto y pide confirmación para subir

#### Scenario: Fila arrastrada por RN-01

- **WHEN** un objeto del change tiene además una fila pendiente de otro change
- **THEN** la previsualización la muestra marcada como arrastrada por RN-01, y si el desarrollador confirma, se sube junto con las del change

### Requirement: Filas consolidadas visibles en la previsualización

Las filas pendientes del change que la previsualización no lista, porque la herramienta consolidó el
objeto en su último estado, SHALL mostrarse aparte como consolidadas, para que no parezcan excluidas.

#### Scenario: Filas consolidadas en el último estado del objeto

- **WHEN** `PROC_X` tiene un `CREATE` y un `ALTER` pendientes con el change y la previsualización lista solo el `ALTER`
- **THEN** `jkmate-archive` muestra el `CREATE` como consolidado en el último estado del objeto, no como excluido

### Requirement: La subida requiere ok explícito sobre la previsualización mostrada

La subida al repositorio central SHALL ejecutarse solo con un ok explícito del desarrollador dado
después de mostrar la previsualización. SHALL NOT valer como ok la aprobación del archive, del change ni
un "seguí" genérico. Si entre el ok y la subida cambia el conjunto de filas, SHALL mostrar la nueva
previsualización y pedir otro ok.

#### Scenario: Ok genérico previo

- **WHEN** el desarrollador dijo "archivá y hacé todo" antes de ver la previsualización
- **THEN** `jkmate-archive` igual muestra la previsualización y espera el ok antes de subir

#### Scenario: Desarrollador declina

- **WHEN** el desarrollador responde que no suba la migración
- **THEN** no se sube nada, las filas quedan pendientes con su change y el resumen lo informa

### Requirement: Conflictos de hash bloquean la subida

Si la previsualización informa conflictos de hash, `jkmate-archive` SHALL NOT ofrecer la subida real,
SHALL mostrar los objetos en conflicto y SHALL indicar que se resuelven en ClienteFlutterMigraciones. SHALL
NOT intentar resolverlos ni reintentar la subida.

#### Scenario: Objeto modificado en el repositorio

- **WHEN** la previsualización informa que `PROC_X` tiene hash oficial distinto al local
- **THEN** `jkmate-archive` no sube, lista `PROC_X` como conflicto y deja las filas pendientes

### Requirement: Datos de la migración generada

La migración subida SHALL llevar el nombre del change como identificación y, si `proposal.md` tiene
trazabilidad de tarea o ticket, esos números en la descripción. El resumen final de `jkmate-archive`
SHALL informar el código de script devuelto por el repositorio o el motivo por el que no se subió.

#### Scenario: Change con ticket

- **WHEN** se sube la migración de `ap-ticket-74481-factura-proveedor-moneda-extranjera`, cuyo proposal cita el ticket 74481
- **THEN** la migración queda con ese nombre de change, la descripción menciona el ticket 74481 y el resumen informa el código de script devuelto

### Requirement: Procesos de los formularios del change

La migración SHALL llevar los códigos de proceso de los formularios del change (los del primer tramo
de sus specs y las carpetas de `db-scripts/` con scripts del change aplicados). Cada código SHALL
resolverse desde la carpeta `JK3-ADA/Forms/<cod>-<nombre>/` montada o, si no está montada, desde
`PROCESOS_SISTEMAS` de DESARROLLO. La previsualización SHALL mostrar los procesos resueltos, y el
desarrollador SHALL poder corregirlos antes de dar el ok. Un formulario sin resolver SHALL avisarse y
SHALL NOT bloquear la subida.

#### Scenario: Formulario montado

- **WHEN** el change tiene specs bajo `imputyfacturacion/` y la carpeta `JK3-ADA/Forms/<cod>-imputyfacturacion/` está montada
- **THEN** el código `<cod>` se pasa como `--cod-proceso` y aparece en la previsualización

#### Scenario: Formulario no montado

- **WHEN** la carpeta del formulario no está montada en esta instancia
- **THEN** el código se resuelve con `PROCESOS_SISTEMAS.PROCESO = 'abm/<nombre>'` en DESARROLLO

#### Scenario: Formulario sin resolver

- **WHEN** un formulario del change no aparece ni montado ni en `PROCESOS_SISTEMAS`
- **THEN** la previsualización avisa que no se resolvió y la migración sale sin ese proceso

#### Scenario: Change sin formularios

- **WHEN** el change no tiene formularios (por ejemplo, solo `flujo-agente`)
- **THEN** no se pasa `--cod-proceso` y no se mencionan procesos

### Requirement: Herramienta de subida no disponible

Si la herramienta de subida no está configurada o no se puede ejecutar, `jkmate-archive` SHALL informar
qué falta, SHALL NOT intentar subir por otra vía (por ejemplo, llamando directo al webservice del
repositorio) y SHALL dejar las filas pendientes con su change para que el desarrollador las suba
después.

#### Scenario: Ruta del ejecutable sin configurar

- **WHEN** `.env` no define la ruta del ejecutable de ClienteFlutterMigraciones
- **THEN** `jkmate-archive` informa que falta esa variable, no sube nada y el archive queda hecho igual
