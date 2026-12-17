# Ticket #75757: responsable de pago distinto del cliente facturado

Relevado en plenitud-prod el 16/12/2026. Change: `ap-tarea-7277-cliente-movimiento-igual-factura`. El detalle con personas está en
`workspace/Plenitud/T-75757/` (no versionado).

## Política de Plenitud

El responsable de pago de una solicitud es el mismo cliente al que se factura. El sistema permite que sean distintos.

- Responsable de pago: `CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE` (lo muestra Consulta Mostrador Servicios Sociales, por
  `CONS_CERTIFICADO_EXT`).
- Titular: integrante de `CONFIG_CUOTA_PER_CLIENTES` con `COD_CATEGORIA_AFILIADO` 23. Se toma el activo o, si no hay, el último con
  fecha de salida.

## Solicitudes vigentes con responsable de pago distinto del titular

| Caso | Titular activo | Titular con fecha de salida | Total |
|---|---:|---:|---:|
| Persona distinta | 9 | 29 | 38 |
| Mismo nombre, documento distinto | 5 | 17 | 22 |
| Misma persona, dos registros de cliente | 31 | 1 | 32 |
| **Total** | **45** | **47** | **92** |

De 81.937 vigentes, otras 6.652 nunca tuvieron un integrante con categoría TITULAR: en 6.646 el responsable de pago es integrante.

## Recibos de 2026 con cliente distinto al de la factura

Son 8, sobre cuotas periódicas. 5 se corrigen en el change y 3 pagan dos facturas de clientes distintos: R-1012-00019053,
X-0010-00283363 y X-0010-00317722. En créditos hay uno más, R-1012-00023411.

## Dónde se cambia el responsable de pago

Decisión del 16/12/2026: no se deshabilita nada por ahora.

| Formulario | Cómo lo cambia | Ítems de menú |
|---|---|---|
| `abm/ModificarCuota` (1111210252), Modificar Cuotas Periódicas | Botón "Act. Cliente" (`CONTROL_FORM_11239787`), ventana `MODAL_CLIENTE`, SP `PROC_UPDATE_CUOTAS_CLI` | 27101 y 28490 |
| `abm/cambio_titulares` (100385031), Cambio de Titulares | SP `PROC_GRABAR_CAMBIO_TITULARES`: pone al nuevo titular en las cuotas periódicas y créditos elegidos | 30076 |

- "Act. Cliente" es el único que cambia solo el responsable de pago. `PROC_UPDATE_CUOTAS_CLI` no valida que el cliente elegido sea el
  titular ni un integrante.
- `abm/ModificarCuota` también anula, genera y parte cuotas y cambia vencimientos: sacarlo del menú quita todo eso. Si se decide
  bloquear, alcanza con ocultar el botón.
- Otros formularios del menú editan la solicitud completa y no se revisó si permiten cambiar el cliente:
  `abm/abm_config_cuotas_periodicas` (27590 y 28700), y en Delphi `TABMCuotasPeriodicas` (27112 y 28024) y
  `TABMCuotasPeriodicasCompleto` (27116 y 28503).

## Resultado de la corrección

Aplicada en plenitud-prod el 17/12/2026 con `plenitud-prod-07-cliente-movimiento.sql`: 5 movimientos de fondos y 5 asientos.
Factura, recibo y asiento tienen el mismo cliente, documento y tercero en los 5. Con cliente distinto al de la factura quedan
solo los 3 recibos que pagan dos facturas. Rollback: `plenitud-prod-09-rollback-cliente.sql`.
