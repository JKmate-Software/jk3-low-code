# tipo-servicio-otorgado-serv-sepelio Specification

## Purpose

Permite ver, en la pestaña Serv. sepelio de Consulta General de Cliente, el tipo de servicio
otorgado de cada servicio de sepelio del cliente, usando una columna que ya existe en la grilla pero
que hoy siempre queda vacía porque el webservice no trae ese dato.

## Requirements

### Requirement: La grilla GRILLA_SERV_SEPELIO muestra el tipo de servicio otorgado
La grilla `GRILLA_SERV_SEPELIO` (control `CONTROL_FORM_11250502`, ID grid `11250503`), poblada por
el webservice `ObtenerSerSepXCliente` desde el evento `cargarServiciosSepelios`, SHALL mostrar en su
columna `TIPO_SERVICIO` la descripción del tipo de servicio otorgado de cada servicio de sepelio
listado.

#### Scenario: Servicio de sepelio con tipo de servicio asignado
- **WHEN** el usuario consulta la pestaña Serv. sepelio de un cliente con servicios de sepelio que
  tienen `SERVICIO_SEPELIO.COD_TIPO_SERVICIO` asignado
- **THEN** la columna `TIPO_SERVICIO` de `GRILLA_SERV_SEPELIO` muestra la descripción
  (`TIPO_SERVICIO.DESCRIPCION`) de ese tipo de servicio, en vez de quedar vacía

#### Scenario: Servicio de sepelio sin tipo de servicio asignado
- **WHEN** un servicio de sepelio listado no tiene `COD_TIPO_SERVICIO` asignado
- **THEN** la columna `TIPO_SERVICIO` se muestra vacía para esa fila, sin generar error
