**Ticket JKmate:** #75757 -- Conciliación de cartera de clientes vs. balance de prueba por tercero

# Proposal

## Why

Contabilidad necesita devolver los saldos a favor de `devolucion-masiva-saldos-favor-importacion- a dic.xlsx` para achicar la
diferencia entre Cuentas por Cobrar y el Balance por tercero en la 13050501. Al importar ese Excel, el formulario
`abm/devolucion_masiva_saldos_favor` falla en plenitud-prod. Por ahora se procesa el archivo con los mismos SPs del formulario.
La falla del formulario se revisa en otro change.

## What Changes

Relevado en plenitud-prod el 17/12/2026. Es un proceso de datos: no cambia código.

- **El archivo está bien.** Tiene 1.119 pares de movimiento y cliente, todos numéricos y sin repetir. Cada par tiene exactamente un
  saldo pendiente en `SALDOS_A_FAVOR` (`SALDO > 0` y `COD_MOVIMIENTO_FONDO_DEV IS NULL`). Suman 2.495.333,916, y los 1.119 pagos
  originales tienen el haber en la cuenta de fondos 13563 (1.3.05.05.01 Clientes nacionales). La falla no viene de los datos.
- **Se devuelven 1.102 saldos por 2.495.331,659.** Se excluyen 17 saldos menores a 1 (suman 2,257). Uno es de 0,001 y redondea a 0,
  lo que puede hacer fallar la generación completa. Quedan pendientes y listados en el script de controles.
- **Parámetros, iguales a los de la corrida masiva del 27/11/2026:** una devolución por saldo, tipo de comprobante 10368, talonario
  10307 (D-0001), haber en la cuenta de fondos 13797 ANTICIPOS PLANES (2.8.10.95.01), módulo `MOD_SERVSO` y caja 1304 CAJA
  TESORERIA. Genera el usuario 246 JAKEMATE, para que se distinga de la carga de un operador.
- **Fecha de devolución: 15/12/2026.** Los saldos del 16 y 17/12 se devuelven con su propia fecha. Así el control sigue
  conciliando tanto al 15/12 como a la fecha del día (ver `design.md`, D2).
- **Se procesa con los SPs del formulario,** sin cambiarlos: `PROC_INS_SEMI_DEV_SALDOS_XLS` → `PROC_GET_SEMI_DEV_SAL_PREVIEW` →
  `PROC_UPD_SEMI_DEV_SALDOS_FAV`. El estado previo de cada saldo queda en la tabla temporal `TMP_75757_DEV_RESP`.

Efecto contable, una vez importado el asiento: cada devolución debita la 1.3.05.05.01 y acredita la 2.8.10.95.01 del mismo tercero.
Los sobrantes salen de la cartera, tanto en CxC como en el Balance.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

Ninguna. Es un proceso de datos con el comportamiento ya especificado en `devolucion_masiva_saldos_favor/devolucion-masiva-saldos-favor`
(`skip_specs: true`).

## Impact

- **Código y formulario:** sin cambios. `abm/devolucion_masiva_saldos_favor` no se usa en este change. Su falla al importar el
  Excel queda para otro change.
- **Tools MCP:** ninguna de estructura. Todo se ejecuta con `firebird-clientes`, `base: "plenitud-prod"`, por la excepción vigente
  hasta el 31/12/2026.
- **Base de datos (plenitud-prod):** sin cambios de esquema permanentes. Se crea la tabla temporal `TMP_75757_DEV_RESP`, que se
  borra al cerrar la conciliación. Datos: 1.102 movimientos de fondos y comprobantes nuevos en el talonario 10307, y 1.102 filas
  de `SALDOS_A_FAVOR` con `SALDO = 0` y `COD_MOVIMIENTO_FONDO_DEV`. Scripts en
  `db-scripts/PLENITUD_DEV_SALDOS_XLS_T75757/otras-bases/`.
- **Contabilidad:** los asientos se generan con la importación contable habitual, no con este proceso. Hasta entonces, CxC ya no
  lista esos sobrantes y el Balance todavía no tiene el débito.
- **Dependencias:** ninguna nueva. Los SPs usados no se modifican, así que no se corre `JKMT_DONDE_SE_USA`.
