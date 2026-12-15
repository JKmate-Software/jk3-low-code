# boton-registrar-horas-presupuesto-aprobado Specification

## Purpose

Permite al usuario interno acceder directamente desde `abm/detalleTicketInterno` al registro de
horas trabajadas de un ticket cuyo presupuesto ya fue aprobado, sin perder el número de ticket como
contexto.

## Requirements

### Requirement: Visibilidad condicional del botón "Registrar horas"
En `abm/detalleTicketInterno`, el panel "Presupuesto asociado" SHALL mostrar un botón "Registrar
horas" en `.wrapper-boton-columna-derecha`, debajo de `#btn-asociar-presupuesto`, únicamente cuando
al menos uno de los presupuestos devueltos por `PROC_GET_PRES_TICKET_PORTAL` y renderizados por
`cargarPresupuesto(datos)` tiene `ESTADO_PRESUPUESTO === "Aprobado"`. Si ningún presupuesto está en
ese estado (todos "Rechazado"/"Pendiente de aprobacion", o no hay presupuesto), el botón SHALL
permanecer oculto.

#### Scenario: Hay un presupuesto aprobado
- **WHEN** `cargarPresupuesto(datos)` recibe al menos un presupuesto con
  `ESTADO_PRESUPUESTO === "Aprobado"`
- **THEN** el botón "Registrar horas" se muestra debajo de "Asociar presupuesto"

#### Scenario: No hay ningún presupuesto aprobado
- **WHEN** todos los presupuestos recibidos tienen `ESTADO_PRESUPUESTO` en ("Rechazado", "Pendiente
  de aprobacion"), o no hay presupuestos
- **THEN** el botón "Registrar horas" no se muestra

### Requirement: Navegación al registro de horas
Al hacer click en el botón "Registrar horas", el sistema SHALL abrir
`registrotrabajo?nroTicket=${codReclamo}` (URL relativa, sin el prefijo `abm/`) **en una pestaña
nueva**, sin navegar la pestaña actual, usando el mismo valor de `codReclamo` (número de ticket,
tomado de `urlParams.get('nroTicket')`) que ya usa el resto de `abm/detalleTicketInterno`.

#### Scenario: Click en "Registrar horas" con ticket activo
- **WHEN** el usuario hace click en "Registrar horas" estando en
  `abm/detalleTicketInterno?nroTicket=<nro>`
- **THEN** se abre una pestaña nueva en `registrotrabajo?nroTicket=<nro>` con el mismo `<nro>`, y la
  pestaña original permanece en `abm/detalleTicketInterno?nroTicket=<nro>`

### Requirement: Estilo visual consistente con el panel
El botón "Registrar horas" SHALL usar las clases `btn btn-primary w-100 text-white d-flex
justify-content-center align-items-center`, las mismas que usa `#btn-cotizacion-interna` ("Enviar
Cotización Interna"), sin estilos en línea adicionales ni anchos fijos.

#### Scenario: Botón visible respeta el estilo del panel
- **WHEN** el botón "Registrar horas" se muestra
- **THEN** tiene las clases `btn btn-primary w-100 text-white d-flex justify-content-center
  align-items-center` y ningún estilo en línea de ancho o color propio
