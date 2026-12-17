# Tasks

Todo se hace en plenitud-prod (`firebird-clientes`, `base: "plenitud-prod"`), por la excepción vigente hasta el 31/12/2026.
Scripts en `db-scripts/PLENITUD_TERCEROS_DOC_T7277/otras-bases/`. El que escribe se muestra completo y requiere el ok del
desarrollador.

## 1. Relevamiento

- [x] 1.1 Generar el Excel en `workspace/Plenitud/T-75757/responsable-de-pago-20261216.xlsx` (no versionado: tiene datos
  personales). Verificación: 8 recibos en "Movimiento vs factura" y 92 solicitudes en "Solicitudes", incluida la 594042.
- [x] 1.2 Documentar en `docs/explorations/75757-responsable-de-pago.md` los formularios que cambian el responsable de pago.
  Verificación: cada formulario figura con su ruta, ítems de menú y SP, y sin datos de personas.

## 2. Corrección

- [x] 2.1 Correr `plenitud-prod-08-controles-cliente.sql` y guardar el resultado en el scratchpad. Es el estado previo.
  Verificación: C1 devuelve 5 filas con el cliente anterior, y C2, 8 recibos.
- [x] 2.2 Con el ok del desarrollador, aplicar `plenitud-prod-07-cliente-movimiento.sql`. Rollback:
  `plenitud-prod-09-rollback-cliente.sql`. Verificación: devuelve 5 movimientos y 5 asientos.

## 3. Verificación

- [x] 3.1 Repetir el script 08. Verificación: en C1 el cliente, el documento y el tercero coinciden con la factura en las 5 filas;
  C2 devuelve solo los 3 recibos excluidos.
- [x] 3.2 Agregar el resultado a `docs/explorations/75757-responsable-de-pago.md`. Verificación: los totales coinciden con 2.2.
- [x] 3.3 Verificación manual: el desarrollador abre en JK3 el recibo X-0010-00199304 y confirma que el recibo impreso y su asiento
  muestran al cliente de la factura. (Testing automatizado con Playwright no aplica: no se toca ningún formulario.) Confirmado por el desarrollador el 17/12/2026.

## Workflow follow-up

- Con Plenitud: los 3 recibos excluidos, las 92 solicitudes y si se bloquea el cambio de responsable de pago.
