## Purpose

Hace que el cierre de un ticket (ya existente, operador-only) deje marcado automáticamente si ese cierre generó una obligación de facturar, en vez de depender de que alguien se acuerde de avisarle a administración por fuera del sistema.

## ADDED Requirements

### Requirement: El cierre decide entre resultado normal y A FACTURAR
`PROC_CERRAR_TICKET_PORTAL(P_COD_RECLAMO, P_COD_USUARIO, P_MOTIVO)` SHALL determinar, en el momento del cierre, si el reclamo tiene en `RECLAMOS_COMPROBANTES` un comprobante con `APROBADO=1` cuyo `COMPROBANTES.COD_TIPO_COMPROBANTE → TIPOS_COMPROBANTES.TIPO_COMPROBANTE = 'Presupuesto'`, sin ningún comprobante vinculado con `TIPO_COMPROBANTE = 'Factura'` todavía. Si lo tiene, SHALL usar el resultado configurado en la macro `TICKFACT` (`A FACTURAR`); si no, SHALL usar el resultado configurado en la macro `TICKCIERRE` (sin cambios respecto al comportamiento actual).

#### Scenario: Cierre de un ticket con presupuesto aprobado sin facturar
- **WHEN** un operador cierra un ticket que tiene un comprobante de tipo `Presupuesto` con `APROBADO=1` y ningún comprobante de tipo `Factura` vinculado
- **THEN** el hito insertado por el cierre usa el resultado `A FACTURAR`

#### Scenario: Cierre de un ticket que nunca tuvo presupuesto
- **WHEN** un operador cierra un ticket que nunca tuvo ningún comprobante vinculado en `RECLAMOS_COMPROBANTES`
- **THEN** el hito insertado por el cierre usa el mismo resultado de cierre normal que usa hoy (sin cambios de comportamiento)

#### Scenario: Cierre de un ticket con presupuesto ya facturado
- **WHEN** un operador cierra un ticket que tiene un comprobante de tipo `Presupuesto` aprobado Y un comprobante de tipo `Factura` ya vinculado
- **THEN** el hito insertado usa el resultado de cierre normal, no `A FACTURAR` (ya no hay nada pendiente de facturar)

### Requirement: Validaciones y efectos existentes del cierre se preservan
`PROC_CERRAR_TICKET_PORTAL` SHALL seguir exigiendo `P_MOTIVO` no nulo, SHALL seguir validando que `P_COD_USUARIO` sea un operador (`USUARIOS.DE_CREAR=1`), SHALL seguir rechazando el cierre de un ticket ya cerrado (`FINALIZADO`/`CERRADO`/`ARCHIVADO`), y SHALL seguir marcando `EVENTOS.REALIZADO=1` para todos los eventos del ticket — ninguno de estos comportamientos cambia con este requirement.

#### Scenario: Usuario no operador intenta cerrar
- **WHEN** se invoca `PROC_CERRAR_TICKET_PORTAL` con un `P_COD_USUARIO` cuyo `USUARIOS.DE_CREAR` es 0
- **THEN** devuelve `ERROR_MSG='Solo un operador puede cerrar el ticket.'` y no inserta ningún hito, igual que hoy
