## Purpose

Registrar qué facturas se presentan a cobrar a cada entidad (convenio/obra social) en un folio de
presentación, y cuáles rechaza la entidad para que puedan volver a presentarse en un folio nuevo.

## ADDED Requirements

### Requirement: Modo de trabajo único con alta y modificación
El formulario SHALL ofrecer dos modos excluyentes: "Nueva presentación" (por defecto al abrir) y
"Modificar presentación". Cambiar de modo, o cambiar la entidad, MUST vaciar la grilla de facturas,
el total y el número de comprobante mostrado.

#### Scenario: Apertura del formulario
- **WHEN** el usuario abre el formulario
- **THEN** el modo es "Nueva presentación", la fecha es la del día y la grilla está vacía

#### Scenario: Cambio de entidad con datos cargados
- **WHEN** hay facturas en la grilla y el usuario elige otra entidad
- **THEN** la grilla, el total y el número de comprobante se vacían

### Requirement: Datos de cabecera
El formulario SHALL permitir elegir la entidad (clientes que son entidades, por nombre), el tipo de
comprobante (solo los de tipo `Remito Presentación Fac.` asignados al usuario), el talonario (solo
talonarios activos del tipo de comprobante elegido) y la fecha de presentación. El talonario MUST
vaciarse y recargarse al cambiar el tipo de comprobante.

#### Scenario: Talonarios filtrados por tipo
- **WHEN** el usuario elige un tipo de comprobante
- **THEN** el combo de talonarios muestra solo los talonarios activos de ese tipo

### Requirement: Búsqueda de facturas a presentar
En modo "Nueva presentación", "Buscar facturas" SHALL cargar las facturas de servicios de sepelio de
la entidad que no están en ninguna presentación vigente (sin presentar, o presentadas y rechazadas).
Cada fila MUST venir tildada o no según el valor de selección que devuelve la base de datos. Sin
entidad elegida, la búsqueda MUST avisar y no buscar.

#### Scenario: Factura rechazada vuelve a estar disponible
- **WHEN** una factura fue presentada y su presentación tiene fecha de rechazo
- **THEN** la factura aparece en la búsqueda de facturas a presentar

#### Scenario: Factura ya presentada sin rechazo
- **WHEN** una factura está en una presentación sin fecha de rechazo
- **THEN** la factura no aparece en la búsqueda

### Requirement: Agregar facturas libres
En modo "Nueva presentación" el usuario SHALL poder agregar a la grilla, desde un buscador, facturas
de la entidad que no correspondan a un servicio de sepelio. La fila agregada MUST quedar tildada y
una factura que ya está en la grilla MUST NOT agregarse dos veces.

#### Scenario: Agregar factura libre
- **WHEN** el usuario elige una factura en el buscador de facturas libres
- **THEN** la factura se agrega a la grilla tildada y el total se actualiza

#### Scenario: Factura repetida
- **WHEN** el usuario elige una factura que ya está en la grilla
- **THEN** no se agrega y se le avisa

### Requirement: Total de lo seleccionado
El formulario SHALL mostrar el total de las facturas tildadas, recalculado al tildar o destildar.
"Guardar" MUST estar habilitado solo cuando el total es mayor a cero.

#### Scenario: Destildar todas
- **WHEN** el usuario destilda todas las facturas
- **THEN** el total es 0 y "Guardar" queda deshabilitado

### Requirement: Guardar una nueva presentación
Al guardar en modo "Nueva presentación" el sistema SHALL validar que haya entidad, tipo de
comprobante y talonario elegidos; luego registrar la presentación con las facturas tildadas, generar
el comprobante de presentación del talonario elegido y mostrar su número. Ante un error MUST
informarlo sin dar la presentación por guardada.

#### Scenario: Alta correcta
- **WHEN** hay entidad, tipo, talonario y facturas tildadas, y el usuario guarda
- **THEN** se crea la presentación con esas facturas, se muestra el número de comprobante y
  "Guardar" queda deshabilitado

#### Scenario: Faltan datos de cabecera
- **WHEN** falta la entidad, el tipo de comprobante o el talonario
- **THEN** se avisa "Se debe seleccionar una Entidad, un Tipo de Comprobante y un Talonario" y no se
  guarda nada

#### Scenario: Las facturas guardadas dejan de estar disponibles
- **WHEN** se guardó una presentación y el usuario vuelve a buscar facturas de esa entidad
- **THEN** las facturas presentadas no aparecen

### Requirement: Abrir una presentación existente
En modo "Modificar presentación" el usuario SHALL elegir, desde un buscador filtrado por la entidad
elegida, una presentación existente. El formulario MUST cargar sus facturas con los datos de rechazo
ya registrados, completar tipo de comprobante, talonario, fecha y número de la presentación, y
mostrar todas las filas tildadas sin permitir destildarlas. Sin entidad elegida MUST avisar y no
abrir el buscador.

#### Scenario: Abrir presentación
- **WHEN** el usuario elige una presentación en el buscador
- **THEN** la grilla muestra sus facturas con fecha, motivo y observación de rechazo, y la cabecera
  muestra los datos de esa presentación

### Requirement: Registrar rechazos
En modo "Modificar presentación" solo la fecha de rechazo, el motivo de rechazo (de la lista de
motivos) y la observación del rechazo SHALL ser editables. Al guardar, el sistema MUST actualizar
esos datos para cada factura de la presentación, registrando el usuario que rechaza; vaciar la fecha
de rechazo de una factura MUST quitarle el rechazo.

#### Scenario: Rechazar una factura
- **WHEN** el usuario carga fecha y motivo de rechazo a una factura y guarda
- **THEN** la factura queda rechazada en esa presentación y vuelve a aparecer en la búsqueda de
  facturas a presentar de la entidad

#### Scenario: Columnas no editables
- **WHEN** el usuario intenta editar una columna que no es de rechazo en modo "Modificar"
- **THEN** la celda no se puede editar

### Requirement: Exportar a Excel
El formulario SHALL exportar a Excel las filas visibles de la grilla de facturas, en ambos modos.
Con la grilla vacía MUST avisar y no exportar.

#### Scenario: Exportar
- **WHEN** hay facturas en la grilla y el usuario elige "Exportar a Excel"
- **THEN** se descarga un archivo Excel con las columnas visibles de la grilla
