## Context

Ver proposal.md (Why). Estado relevado el 2026-11-13:

| Objeto | DESARROLLO | tepic-or-test |
|---|---|---|
| `PROC_GET_COMP_PROVEEDORES_FIL` | Con `TIENE_PDF`, `TIENE_XML`, `NRO_DOCUMENTO_SOPORTE`; sin `COD_ASIENTO_MODULO` | Con `COD_ASIENTO_MODULO` (`LEFT JOIN ASIENTOS_MODULOS`); sin los otros tres |
| Evento `BTN_VER_ASIENTO` click | Versión 2 (desarrollador, 2026-11-13): manda `COD_ASIENTO_MODULO` y `P_COD_ASIENTO_MODULO` | Versión 1: solo `COD_ASIENTO_MODULO` |
| `reporteAsientoModulos` linkeado al formulario | No | No |
| Resto del formulario | Versión nueva: adjuntos, filtro por identificación, PDF/XML desde el SP | Versión de enero 2026, sin lógica propia de Tepic (DESARROLLO la contiene) |

Parámetros registrados de los webservices de `reporteAsientoModulos`:
`PROC_GET_ASIENTOS_MODULOS(COD_ASIENTO_MODULO)`,
`PROC_GET_ASIENTOS_MODULOS_ENCAB(P_COD_ASIENTO_MODULO, P_FILTRO)`,
`PROC_GET_ASIENTOS_MODULOS_CUENT(P_COD_ASIENTO_MODULO, P_FILTRO)`,
`PROC_GET_ASIENTOS_MODULOS_CC(P_COD_ASIENTO_MODULO, ITEM, P_FILTRO)`.

Relación comprobante -> asiento de módulo: 1 a 1 en tepic-or-test (5.654 comprobantes); en
DESARROLLO 79.210 con uno y 3 con dos.

## Goals / Non-Goals

**Goals:**
- Que la versión de DESARROLLO del formulario y del SP funcione completa (asiento + PDF/XML +
  documento soporte), para que publicarla en Tepic resuelva el ticket sin perder nada.

**Non-Goals:**
- Publicar en Tepic ni en otros clientes.
- Ver varios asientos a la vez (selección múltiple con `P_FILTRO`, como "Ver Comprobantes").
- Reescribir el SQL dinámico del SP (concatenación de parámetros) ni otros detalles del formulario.

## Decisions

1. **Subconsulta `FIRST 1 ... ORDER BY COD_ASIENTO DESC` en lugar del `LEFT JOIN` de Tepic.**
   El `LEFT JOIN` duplica la fila del comprobante cuando tiene más de un asiento de módulo (3 casos
   en DESARROLLO), y la grilla mostraría el comprobante dos veces con el mismo total. Con la
   subconsulta cada comprobante sigue siendo una fila y se muestra el asiento más reciente. La
   alternativa de enviar todos los asientos con `P_FILTRO` (vía `PROC_INSERT_TABLA_TEMP_FILTRO`)
   cubre ese caso borde con más piezas (otro webservice a linkear y una llamada extra) para 3
   comprobantes: se descarta por ahora.
2. **Campo nuevo al final de `RETURNS` y del `INTO`.** Cambio aditivo, sin tocar nombres ni orden de
   los existentes; riesgo BAJO para el único consumidor.
3. **Partir de la versión vigente en DESARROLLO** (la de
   `aplicados/20261103-agregar-nro-documento-soporte-comp-proveedores.sql`, verificada igual al
   fuente vivo el 2026-11-13), no de la de Tepic.
4. **Evento: mantener la versión 2 del desarrollador** (manda los dos nombres, ambos registrados en
   los webservices del reporte). No se agrega `COD_SUCURSAL` bajo `PRJ_SANTA_ROSA` como en
   "Asientos Modulos": no está registrado en ningún webservice del reporte (la convención prohíbe
   enviar parámetros no definidos) y no aplica a Tepic.
5. **Linkear el reporte** con `linkear_reporte_formulario`: hoy funciona sin link (igual que
   `PROC_GET_FORMATO_COMPROBANTE` en Tepic), pero la regla del repo es declarar toda dependencia.

## Risks / Trade-offs

- [Comprobante con varios asientos de módulo: se ve solo el más reciente] -> Aceptado (3 casos en
  DESARROLLO, 0 en Tepic); si el cliente lo necesita, se suma `P_FILTRO` en otro change.
- [Una subconsulta por fila en el listado] -> `ASIENTOS_MODULOS.COD_COMPROBANTE_PROVEEDOR` tiene
  índice (`FK_ASIENTOS_MODULOS4`), y el listado ya está limitado por los filtros obligatorios.
- [Publicar solo una parte en Tepic] -> Si se publica el formulario sin el SP, el botón avisa "no
  tiene asiento"; si se publica el SP sin el formulario, el botón queda igual que hoy. Ambos van
  juntos, con los objetos de archivos adjuntos que Tepic no tiene (ver proposal.md, Impact).

## Migration Plan

1. Respaldo del SP vivo en `rollback/`, aplicar el script en DESARROLLO (con ok), linkear el reporte
   y compilar.
2. Publicación en Tepic (fuera de este change): formulario + SP + objetos de adjuntos juntos.
   Rollback en DESARROLLO: el script de `rollback/`.
