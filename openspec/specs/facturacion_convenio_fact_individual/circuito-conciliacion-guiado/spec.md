# facturacion_convenio_fact_individual/circuito-conciliacion-guiado Specification

## Purpose

Guiar al usuario por el circuito de conciliación de Facturación de convenios (Actualizar → Subir archivo (1) →
Preparar Tablas (2) → Tildar Cuotas (3) → Generar factura), para que cargue bien los rangos de fechas y sepa cuándo
terminó cada paso y cuál sigue.

## Requirements

### Requirement: Rangos de fechas agrupados por período
Los campos de fecha de la cartera SHALL mostrarse agrupados por período: "Fecha desde" y "Fecha hasta" en la misma fila,
y "Fecha desde ant." y "Fecha hasta ant." en la fila siguiente. Cada fila SHALL leerse de izquierda a derecha como
desde → hasta.

#### Scenario: Carga del período principal
- **WHEN** el usuario carga el período de la cartera
- **THEN** "Fecha desde" y "Fecha hasta" están uno al lado del otro, y el período anterior queda en una fila aparte

### Requirement: Indicador de proceso en Preparar y Tildar
Al presionar "Preparar Tablas (2)" o "Tildar Cuotas (3)", el formulario SHALL mostrar la pantalla de carga
(`GIFCARGANDO`) mientras dura el proceso, y SHALL ocultarla al terminar, tanto si termina bien como si da error.

#### Scenario: Preparar en curso
- **WHEN** el usuario presiona "Preparar Tablas (2)"
- **THEN** se ve la pantalla de carga hasta que el proceso termina

#### Scenario: Tildar en curso
- **WHEN** el usuario presiona "Tildar Cuotas (3)"
- **THEN** se ve la pantalla de carga hasta que se terminan de cargar las grillas de cuotas y de no encontrados y los
  totales

#### Scenario: Error durante el proceso
- **WHEN** el proceso de Preparar o de Tildar devuelve un error
- **THEN** se oculta la pantalla de carga y se muestra el error

### Requirement: Mensaje de fin de paso con el paso siguiente
Al terminar bien cada paso, el formulario SHALL mostrar un mensaje que diga que el paso terminó y cuál es el siguiente:
- Preparar: el siguiente paso es "Tildar Cuotas (3)". Si el proceso informó registros con observaciones, el mensaje
  SHALL decir cuántos son y que el detalle está en la solapa "Observaciones".
- Tildar: el siguiente paso es revisar las solapas "Cuotas" y "No encontrados" y, si está todo bien, generar la factura.
El mensaje SHALL mostrarse siempre al terminar, aunque el proceso no devuelva filas.

#### Scenario: Preparar sin observaciones
- **WHEN** Preparar termina sin registros con observaciones
- **THEN** se muestra un mensaje de tablas preparadas que indica continuar con "Tildar Cuotas (3)"

#### Scenario: Preparar con observaciones
- **WHEN** Preparar termina y devuelve registros con observaciones
- **THEN** el detalle queda en el campo de la solapa "Observaciones" y el mensaje informa la cantidad e indica continuar
  con "Tildar Cuotas (3)"

#### Scenario: Tildar terminado
- **WHEN** Tildar termina y se cargaron las grillas y los totales
- **THEN** se muestra un mensaje de cuotas tildadas que indica revisar "Cuotas" y "No encontrados" y después generar la
  factura

### Requirement: Actualizar junto al período de la cartera
El botón Actualizar y la opción "Con créditos" SHALL ubicarse al final del bloque de fechas (`DIV_FECHAS`), debajo de
los rangos de fechas, para que los datos que definen la cartera (zona, fechas, con créditos) y el botón que la genera
queden juntos. Los datos de facturación (perfil, condición de venta, tipo de factura, talonario, recibo individual)
SHALL quedar en su bloque, separados.

#### Scenario: Ubicación de Actualizar
- **WHEN** el usuario carga el período de la cartera
- **THEN** "Con créditos" y Actualizar están inmediatamente debajo de las fechas, sin campos de facturación en el medio

### Requirement: Fechas completas para Actualizar
Actualizar SHALL exigir "Fecha desde" y "Fecha hasta". Si falta alguna, SHALL mostrar un mensaje que indique qué fecha
falta y SHALL NOT generar la cartera. El período anterior ("Fecha desde ant." / "Fecha hasta ant.") SHALL seguir siendo
opcional y sin validación, como hasta ahora (en Tepic, `PRJ_TEPIC`, se precarga solo "Fecha desde ant.").

#### Scenario: Falta Fecha hasta
- **WHEN** el usuario presiona Actualizar con "Fecha desde" cargada y "Fecha hasta" vacía
- **THEN** se muestra un mensaje que pide la fecha hasta y no se genera la cartera

#### Scenario: Período anterior incompleto
- **WHEN** el usuario carga solo una de las fechas del período anterior
- **THEN** Actualizar genera la cartera igual que antes del cambio, sin pedir la otra fecha

### Requirement: Mensaje al terminar Actualizar
Al terminar Actualizar, el formulario SHALL informar el resultado con la cantidad de cuotas y el total de la cartera
generada (los devuelve `PROC_GEN_SEMIFIL_FACTCONV_XEZ`):
- Con cuotas: la cantidad, el total y el paso siguiente (elegir el criterio de búsqueda y subir el archivo (1); también
  "Ver cuotas" o "Exportar cartera").
- Sin cuotas: que no se encontraron cuotas pendientes del convenio en el período, que revise las fechas, y "Ver cuotas"
  y "Exportar cartera" SHALL quedar deshabilitados.

#### Scenario: Cartera con cuotas
- **WHEN** Actualizar genera una cartera con cuotas
- **THEN** se muestra la cantidad de cuotas, el total y el paso siguiente, y "Ver cuotas" y "Exportar cartera" quedan
  habilitados

#### Scenario: Cartera vacía
- **WHEN** Actualizar no encuentra cuotas pendientes en el período
- **THEN** se muestra un mensaje que lo informa y sugiere revisar las fechas, y los dos botones quedan deshabilitados
