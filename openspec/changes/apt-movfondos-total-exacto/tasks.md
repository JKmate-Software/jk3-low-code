# Tasks

## 1. Validación en `PROC_PROCESAR_PAGOS_YF` (BD)

- [ ] 1.1 Extraer el estado actual de `PROC_PROCESAR_PAGOS_YF` con `extract_ddl` de `jk3-TEPIC` a `db-scripts/imputyfacturacion/rollback/proc-procesar-pagos-yf-valida-total-mov-rollback.sql`, en formato ejecutable (`SET TERM` + `CREATE OR ALTER`). Verificación: el cuerpo extraído coincide con el de `db-scripts/imputyfacturacion/aplicados/20261117-pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF.sql`, que es la base del script nuevo. Si difiere, rehacer el script de 1.2 sobre lo vigente antes de seguir.
- [ ] 1.2 Revisar `db-scripts/imputyfacturacion/pendientes/proc-procesar-pagos-yf-valida-total-mov.sql`. Es un `CREATE OR ALTER` con la misma firma; solo agrega `IMPORTE_IMPUTAR`/`TOTAL_DEBE_MOV`/`TOTAL_HABER_MOV` `DECIMAL(18,3)` y el bloque de validación antes de `--Aplico el descuento ganado por promocion`, más la línea de "Ultima modificacion". Verificación: el diff contra la base de 1.1 muestra solo esas líneas y el archivo no tiene caracteres fuera de `ISO8859_1`. Se aplica en DESARROLLO con `jkmate-apply` y la confirmación del programador.
- [ ] 1.3 Verificar el rechazo en DESARROLLO con una corrida de prueba de `abm/imputyfacturacion`. Forzar el movimiento semi a un total distinto de Σ `CANCELA` (por ejemplo, con la versión vieja del JS antes de la task 2.1, o ajustando a mano `SEMI_DET_MOVIMIENTOS_FONDOS` de esa corrida). Verificación: `setProcesarPagosYF` devuelve `RESULTADO = 0` con el `ERROR` "El total del movimiento de fondos (Debe … / Haber …) no coincide con el importe a imputar a las cuotas (…). No se grabo el cobro.", y no aparece fila nueva en `MOVIMIENTOS_FONDOS` ni cambios en `CUOTAS`/`CUOTAS_PERIODICAS` para esa corrida.
- [ ] 1.4 Verificar en DESARROLLO que no hay regresión. Un cobro por el total exacto sigue grabando el movimiento, factura e imputa. Un pago con saldo a favor (`COD_MOVIMIENTO_FONDO_A_FAVOR`, sin semi) se procesa sin el error nuevo.

## 2. Igualdad exacta en `abm/movimientosfondos` (JS)

- [ ] 2.1 En `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-FORM_SCRIPTS.js`, función `DatosValidosParaGrabar()`: reemplazar `sumaDebe < totalEsperado` y `sumaHaber < totalEsperado` por `!==` y ordenar los chequeos Debe contra total, Haber contra total, Debe contra Haber, con `BSAlert` y el monto correcto. Las líneas viejas quedan comentadas con `// 2026-11-18 apt-movfondos-total-exacto` y se reescribe el comentario "permitir guardar aunque el saldo no sea 0". Es edición de un evento existente sobre el VFS: no hace falta tool MCP de estructura. Verificación: se escribe el código completo del evento y se relee en frío contra el original, sin pérdida de código fuera de la función.
- [ ] 2.2 `compilar_y_previsualizar` de `abm/movimientosfondos` con `exitoso: true`. Verificación: lectura fresca de `form.html` buscando `DatosValidosParaGrabar` con la comparación `!==` y sin `< totalEsperado`.
- [ ] 2.3 Verificar en `abm/imputyfacturacion` contra DESARROLLO los escenarios de `specs/movimientos_fondos/total-movimiento-exacto/spec.md`. Con total 1000: Debe/Haber 1200 se rechaza, 800 se rechaza, Debe 1000 con Haber 900 se rechaza, 1000 repartido en dos cuentas graba. Y `abm/movimientosfondos` abierto desde el menú sigue exigiendo saldo 0.

## 3. Testing automatizado (Playwright)

- [ ] 3.1 Correr el smoke de los dos formularios, que ya están en `playwright/formularios.json`: `npm test -- -g "movimientosfondos"` y `npm test -- -g "imputyfacturacion"`. No hace falta spec nuevo: el cambio no agrega controles ni pasos previos. Verificación: ambos en verde. Un verde es solo smoke y no reemplaza las verificaciones de 1.3, 1.4 y 2.3.

## 4. Verificación manual

- [ ] 4.1 El desarrollador confirma, con captura o descripción de lo visto, los mensajes de 1.3 y 2.3 tal como los ve el usuario: el `BSAlert` del formulario de movimientos y el `ERROR` del SP en `abm/imputyfacturacion`. Se pide confirmación manual porque son importes y estado de caja reales de la corrida, que el smoke no ejercita.

## Workflow follow-up

- Avisar a los responsables de los formularios llamadores listados en el Impact del proposal (en particular Promed, origen del `<` en la versión VCS 27893) que dejan de poder grabar un movimiento por un importe distinto del informado.
- Archivar con `jkmate-archive` una vez verificado.
