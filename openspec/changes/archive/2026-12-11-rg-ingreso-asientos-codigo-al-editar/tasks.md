## 1. Preparación

- [x] 1.1 Buscar `1002011628` (`ingreso_asientos`) en la central y tomarlo con `jkmate-form-checkout`. Verificación: existe `JK3-ADA/Forms/1002011628-ingreso_asientos/` y se leyó su `AGENTS.md`.
- [x] 1.2 Elegir en DESARROLLO un asiento real con varias filas (`SELECT FIRST 5 COD_ASIENTO, CODIGO, COD_DATO_EJERCICIO, COD_EMPRESA FROM ASIENTOS ORDER BY COD_ASIENTO DESC` por `firebird-desarrollo`) y anotar su `COD_ASIENTO` y `CODIGO`. Verificación: datos anotados en esta task.
  - Elegido: `COD_ASIENTO` 96653, `CODIGO` 124238, ejercicio 35, empresa 23, 6 filas (2021-10-20).
- [x] 1.3 Reproducir el bug en la vista previa: abrir ese asiento y constatar que "Código" muestra un valor distinto del `CODIGO` guardado y que "Nro registro" queda vacío. Registrar `ABMForm.estado`, el contenido de `row` en `FORM_ONLOADRECORD` (`console.log` temporal) y el orden en que corren `FORM_ONLOADRECORD`, `ejercicio_ONSELECTITEM` y `empresa_ONSELECTITEM`. Verificación: hallazgos anotados en design.md (decisiones "Restaurar el código guardado" y "Nro registro").
  - Reproducido con Claude in Chrome: Código 124240 (`MAX + 1` de 35/23) y Nro registro vacío, con `estado = "1"`. Orden: `FORM_ONLOADRECORD` → `empresa_ONSELECTITEM` (borraba el código) → `ejercicio_ONSELECTITEM` (calculaba 124240). Hallazgos en design.md.

## 2. Código del asiento en edición

- [x] 2.1 En `eventos/1002011628-FORM_SCRIPTS.js`, `generarProxCodigo()` retorna sin llamar a `getProximoCodigoAsiento` ni tocar `codigo_asiento` cuando `ABMForm.estado != "2"`, con un comentario que explique por qué (los `onSelectItem` también corren al cargar un registro). Escribir el evento completo y releerlo en frío contra el original. Verificación: el diff muestra solo la guarda y su comentario.
  - La guarda va al principio de la función, así corta también el borrado de la rama sin contexto. El diff contra el original muestra solo la guarda y su comentario.
- [x] 2.2 Solo si 1.3 mostró que el valor ya se pisa antes de la guarda: en `eventos/1002011628-FORM_ONLOADRECORD.js`, conservar el `CODIGO` del registro y reponerlo en `codigo_asiento` después de cargar los combos. Si no hace falta, marcar la task como no aplicable, con el motivo. Verificación: escenario "La carga del registro dispara los eventos de los combos" en la vista previa.
  - No aplica: el binding carga `CODIGO` antes que los combos y la guarda corta las dos escrituras (ver design.md). Verificado en 4.2.

## 3. "Nro registro" en edición

- [x] 3.1 Corregir la causa encontrada en 1.3 para que "Nro registro" (`asiento`) muestre el `COD_ASIENTO` al abrir un asiento (requisito vigente de `ingreso_asientos/nro-registro-alta`). Si en DESARROLLO no se reproduce, anotarlo y dejar la verificación para Producción (task 5.2). Quitar los `console.log` temporales de 1.3. Verificación: al abrir el asiento de 1.2, "Nro registro" muestra su `COD_ASIENTO`.
  - Causa: `row` no trae `coD_ASIENTO` porque `asiento` no tiene `CAMPO`. Ahora se usa `ABMForm.clave`. Los logs temporales se quitaron.

## 4. Compilación y pruebas en DESARROLLO

- [x] 4.1 `compilar_y_previsualizar` (`exitoso: true`) y releer en frío `form.html` buscando `generarProxCodigo` y `FORM_ONLOADRECORD`. Verificación: la guarda de 2.1 (y lo de 2.2/3.1, si aplica) está en el HTML compilado.
  - Compilación exitosa. `form.html` no incluye el JS de los eventos, así que se verificó en la página servida: `generarProxCodigo` contiene la guarda.
- [x] 4.2 Escenarios "Apertura de un asiento existente" y "La carga del registro dispara los eventos de los combos": abrir el asiento de 1.2; "Código" muestra su `CODIGO` y en la red no aparece `getProximoCodigoAsiento`. Verificación: captura más la lista de requests.
  - Al abrir 96653: Código 124238 y Nro registro 96653. Las URLs de los webservices van codificadas en Base64, así que no se pudo filtrar por nombre en la red. Se verificó por la guarda, que retorna antes de `WebserviceJKMT.Ejecutar`, y por el código, que no cambia.
- [x] 4.3 Escenario "El usuario cambia el ejercicio o la empresa de un asiento existente": en el mismo asiento, cambiar la empresa y volver a la original sin grabar; el código no cambia y no se llama al webservice. Verificación: captura.
  - En edición (`estado = "3"`) se volvieron a elegir la empresa y el ejercicio. `onSelectItem` se disparó (el espía contó la llamada a `generarProxCodigo`), el código siguió en 124238 y el espía de `WebserviceJKMT.Ejecutar` no registró ninguna llamada.
- [x] 4.4 Escenario "Grabar una modificación no renumera el asiento": cambiar la leyenda de una fila del asiento de 1.2, grabar y consultar `SELECT CODIGO FROM ASIENTOS WHERE COD_ASIENTO = <1.2>`. Verificación: `CODIGO` igual al anotado en 1.2. Después, restaurar la leyenda original y grabar de nuevo.
  - Se grabó con el Concepto cambiado a "PRUEBA 75589" y `CODIGO` siguió en 124238 (6 filas, diferencia 0). Al restaurar el Concepto a "PRUEBA", `ASIENTOS` volvió, pero las 6 leyendas de `DET_ASIENTOS` quedaron en "PRUEBA 75589". Por decisión del desarrollador (2026-12-04) quedan así: es un asiento de prueba de 2021, y que la leyenda de cada fila tome el Concepto es comportamiento existente de `completarGrillaDetAsientos()`, fuera del alcance de este change.
- [x] 4.5 Regresión del alta ("El código sugerido corresponde al ejercicio y la empresa elegidos" y "El código se recalcula al cambiar el ejercicio o la empresa"): Nuevo, elegir ejercicio y empresa (aparece `MAX+1`), cambiar de empresa (recalcula) y cancelar sin grabar. Verificación: captura de los dos valores y `ABMForm.estado == "2"`.
  - Con `estado = "2"`: solo el ejercicio no da código; 35/23 da 124240 y 35/25 recalcula a 6779 (= `MAX + 1` en la base). Se canceló el alta y `MAX(COD_ASIENTO)` sigue en 96654.

## 5. Envío y Producción de Flores

- [x] 5.1 Enviar `1002011628` con `jkmate-form-checkout` (libera) y coordinar la sincronización a Producción de Flores. Verificación: el formulario figura liberado en la central.
  - Enviado y liberado en la central y en la local el 2026-12-04, sin dependencias tomadas. La sincronización a Producción de Flores la hace el desarrollador a mano.
- [x] 5.2 Con el desarrollador conectado a Producción de Flores, abrir el asiento 18102836 sin grabar: "Código" muestra 18102836 y "Nro registro" muestra 1813705. Verificación: captura del desarrollador.
  - 2026-12-09, captura del desarrollador (`workspace/captura_ingreso_asientos.png`, URL con `estado=1&clave=1813705`): Ejercicio 2027, Empresa Flores S.A., Código 18102836, Nro registro 1813705, 5 filas con el ítem en GASTOS TARJETA DE CREDITO, Debe = Haber = 238.280,52 y diferencia 0. El arreglo llegó a Producción.

## 6. Asientos renumerados por el bug en Producción de Flores

Detectado el 2026-12-09 con la consulta "fuera de orden" en Producción. El ejercicio 18 no tiene renumeraciones: lo que salía listado lo desordena un asiento tardío con código bajo, que no es del bug y queda por identificar (opcional). En el ejercicio 19 (`COD_DATO_EJERCICIO` 19, `COD_EMPRESA` 1) hay 8 asientos renumerados. Solo cambió `CODIGO`; importes, cuentas y fechas siguen iguales. `FECHA` es la fecha contable del asiento, no la de la edición. Los códigos originales se confirmaron por los vecinos por `COD_ASIENTO` (el anterior y el siguiente difieren en 2) y siguen libres.

| COD_ASIENTO | Fecha | Descripción | Código actual | Código original |
|---|---|---|---|---|
| 1813889 | 05/05/2026 | MARTINEZ OSCAR | 18108353 | 18103020 |
| 1814132 | 22/05/2026 | FAC 7016 | 18108295 | 18103262 |
| 1815531 | 30/06/2026 | A-0002-00000076 | 18108351 | 18104635 |
| 1816352 | 29/07/2026 | A-0002-00000762 | 18108352 | 18105456 |
| 1817025 | 21/08/2026 | PERALTA FACT C 07 | 18108354 | 18106121 |
| 1817179 | 27/08/2026 | Pago a Proveedor JUAREZ HNOS | 18108344 | 18106275 |
| 1817456 | 02/09/2026 | Pago a Proveedor CASTRO MATIAS | 18108343 | 18106537 |
| 1819131 | 28/10/2026 | REC 3409 FACT AVISO | 18108347 | 18108204 |

- [x] 6.1 Informar a la clienta (Rosita) la falla, que ya está corregida, que queda sin efecto el aviso del msj 26247 y que 8 asientos cambiaron de número, y preguntarle si quiere restaurar los números originales.
  - 2026-12-09: el desarrollador se lo envió a Rosita. Se espera su respuesta.
  - 2026-12-10: publicado también en el ticket (msj 27399).
- [x] 6.2 Si Rosita confirma la restauración: preparar las 8 sentencias y su rollback para que el desarrollador las corra a mano en Producción de Flores, en una sola transacción. No van en `db-scripts/`: es una corrección de datos del cliente. Cada sentencia debe afectar exactamente 1 fila; si alguna no, rollback de todo. Plantilla:
  ```sql
  UPDATE ASIENTOS SET CODIGO = <original>
  WHERE COD_ASIENTO = <cod> AND CODIGO = <actual>
    AND COD_DATO_EJERCICIO = 19 AND COD_EMPRESA = 1;
  ```
  Rollback: el mismo `UPDATE` con `<original>` y `<actual>` intercambiados. Antes de correrlo, volver a comprobar que ningún asiento del ejercicio 19 usa ya los códigos originales. Si Rosita no quiere restaurar, marcar la task como no aplicable, con su respuesta.
  - No aplica: el 2026-12-11 Rosita respondió "Puedo confirmar que este TK ya esta para colocar como finalizado" (msj 27758) sin pedir la restauración. Los 8 asientos quedan con el código actual.
- [x] 6.3 Verificar con la consulta "fuera de orden" en Producción que el ejercicio 19 ya no lista esos 8 asientos. Verificación: resultado pegado por el desarrollador.
  - No aplica: no hubo restauración (ver 6.2).
- [x] 6.4 Avisar a Andrés Peláez del bug y del alcance (el borrador se entregó el 2026-12-09; lo envía el desarrollador).
  - 2026-12-11: el desarrollador indicó marcarla como hecha al archivar. El ticket se cerró con FINALIZADO OK (msj 27849).

## Testing automatizado (Playwright)

- `ingreso_asientos` (1002011628) ya está en `playwright/formularios.json`: el smoke genérico confirma que el formulario abre y sus controles responden, sin spec propio. Se corre con `npm test -- -g "ingreso_asientos"` (toolchain aparte, ver `playwright/README.md`). No cubre la edición de un registro existente.

## Testing con Claude in Chrome

- Opcional: se pueden ejercitar las tasks 4.2 a 4.5 desde la vista previa de DESARROLLO, revisando la consola y los requests de red, para no depender solo de capturas manuales.

## Verificación manual

- 5.2 depende del acceso del desarrollador a Producción de Flores: requiere su captura.
