**Tarea JKmate:** #7277 -- Plenitud: listado Excel de terceros con documento distinto entre comprobante, movimiento de fondo y asiento
**Ticket JKmate:** #75757 -- Conciliación de cartera de clientes vs. balance de prueba por tercero

# Proposal

## Why

Por política de Plenitud, el responsable de pago de una solicitud es el mismo cliente al que se factura. El sistema permite que
sean distintos, y por eso hay recibos de 2026 a nombre de un cliente que pagan la factura de otro. La corrección anterior
(`ap-tarea-7277-corregir-documento-terceros-2026`) igualó el documento en las líneas, pero no el cliente del recibo: el recibo
impreso sigue mostrando a otra persona, y un recálculo de terceros volvería a poner el documento viejo.

## What Changes

Medido en plenitud-prod el 16/12/2026.

- **Corrección de datos**: 5 recibos y sus asientos pasan al cliente de la factura.

  | Recibo | Movimiento | Asiento | Cliente actual | Cliente de la factura | Factura |
  |---|---:|---:|---:|---:|---|
  | X-0010-00199304 | 1318242 | 3129042 | 7186831 | 7491313 | P-0022-00000630 |
  | R-1012-00016928 | 1369200 | 2413825 | 7493876 | 7510223 | R-0022-00074953 |
  | X-0010-00264907 | 1458929 | 2635923 | 7510014 | 7510017 | M-0012-00778061 |
  | X-0010-00285512 | 1489854 | 2728768 | 7510014 | 7510017 | M-0012-00778061 |
  | X-0010-00309042 | 1557967 | 2832788 | 7510014 | 7510017 | M-0012-00778061 |

- **Excel para Plenitud**, con dos hojas de casos:
  - Recibos con cliente distinto al de la factura: 8, los 5 anteriores y los 3 excluidos.
  - Solicitudes vigentes cuyo responsable de pago no es el titular: 92. En 38 es otra persona, en 22 coincide el nombre pero no
    el documento, y en 32 es la misma persona con dos registros de cliente.
- **Documentación** de los formularios que permiten cambiar el responsable de pago. No se deshabilita ninguno.

Fuera de alcance, decidido por el desarrollador el 16/12/2026:

- R-1012-00019053, X-0010-00283363 y X-0010-00317722: pagan dos facturas de clientes distintos, y un recibo admite un solo
  cliente. Quedan marcados en el Excel para que decida Plenitud.
- Deshabilitar "Act. Cliente" o sacar formularios del menú.

También fuera de alcance:

- Corregir el responsable de pago de las 92 solicitudes. Mientras no se corrija, pueden aparecer recibos nuevos con esta diferencia.
- R-1012-00023411: paga un crédito, no una cuota periódica, y el documento de su factura es provisorio.
- Unificar los clientes duplicados.

## Capabilities

### New Capabilities

Ninguna. Es una corrección de datos, sin cambio de comportamiento del sistema (`skip_specs: true`).

### Modified Capabilities

Ninguna.

## Impact

- **Código / formulario afectado**: ninguno. El recibo impreso (`reporteReciboCaja`) y las consultas de movimientos por cliente
  muestran al cliente de la factura en estos 5 recibos.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD**: sin cambios de esquema. En plenitud-prod se actualiza `COD_CLIENTE` en 5 filas de `MOVIMIENTOS_FONDOS` y 5 de
  `ASIENTOS`. Usa la excepción temporal `EX_TMP_75757`, que ya existe. No se aplica nada en DESARROLLO ni se sube por migraciones.
- **Scripts**: `db-scripts/PLENITUD_TERCEROS_DOC_T7277/otras-bases/`, 07 a 09.
- **Dependencias nuevas** en `dependencias.json`: ninguna.
