## Context

La motivación está en `proposal.md` (sección Why). Este es el estado vivo de lo que se toca: DDL extraído el 2026-10-08 y eventos del VFS.

- **`PROC_GET_CUENTA_FONDO_X_CODIGO`** (webservice 111121275, `DATASET_SQL`, parámetro registrado `COD_CUENTA_ENTRA` `Integer`):
  - Hace `INNER JOIN CUENTAS ON CU.COD_CUENTA = C.COD_CUENTA_CONTABLE`, así que devuelve vacío exactamente cuando la cuenta no tiene cuenta contable (nula o inexistente).
  - Devuelve `ASIGNA_CUENTA_CLIENTE/PROVEEDOR/EMPLEADO` sin `COALESCE` y `ASIGNA_CENTRO_COSTO` de `CUENTAS`.
- **`PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE`**:
  - Valida en este orden: cuenta ya agregada, reglas 1 a 5, importe.
  - `MENSAJE_ERROR VARCHAR(100)`.
  - Las reglas 1 y 2 usan `EXISTS ... INNER JOIN CUENTAS`, así que hoy no aplican si no hay cuenta contable.
- **`PROC_UPD_SEMI_PAGOS_PASI_JK3`** (14 parámetros, `MENSAJE_ERROR VARCHAR(400)`):
  - Valida el encabezado, la caja, la fecha y el período cerrado.
  - Después aplica las reglas 1 a 5 sobre `COD_CUENTA_HABER` y resuelve la sucursal de la imputación del haber.
  - Recién entonces llama a `GEN_ID`.
  - Los renglones del debe se copian de `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE` sin revalidar. Su imputación usa `INNER JOIN CENTROS_COSTOS` y `COALESCE(CC.COD_SUCURSAL, S.COD_SUCURSAL)`.
- **UI del debe** (`SELCUENTASFONDOS_ONSELECTITEM`):
  - Lógica inline que llama a `PROC_GET_CTA_FONDOS_XUSUCTA_JK3` y oculta terceros con `.parent()`.
  - Si no hay filas, no hace nada.
  - No toca sucursal ni centro de costo.
- **UI del haber** (`mostrarTercerosHaber(codCuenta)` en `FORM_SCRIPTS`, llamada desde `selCuenta_ONSELECTITEM` después de `limpiarHaberTerceroCentroCosto()`):
  - Muestra los tres terceros y, si hay cuenta, consulta `PROC_GET_CTA_FONDOS_XUSUCTA_JK3` y hace `toggle(flag != "0")`.
  - Un flag nulo hoy se muestra.
- **Datos en DESARROLLO:**
  - De 883 cuentas de fondos, 12 no tienen cuenta contable y 493 tienen algún `ASIGNA_CUENTA_*` nulo.
  - `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE` tiene 14 filas.

## Goals / Non-Goals

**Goals:**
- Una sola fuente para decidir qué se muestra (`PROC_GET_CUENTA_FONDO_X_CODIGO`), con el mismo criterio en el debe y en el haber, encapsulado en `FORM_SCRIPTS`.
- Que el SP del pago sea la barrera final para todas las cuentas del movimiento, no solo para el haber.

**Non-Goals:**
- Revalidar al pagar los renglones de pasivos de `SEMI_PAGOS_CUENTAS_PASIVOS` (los pasivos seleccionados). La tarea limita la revalidación a la cuenta del haber y a los renglones de `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE`.
- Hacer obligatoria la sucursal en los renglones del debe. Queda fuera de alcance (ver Riesgos).
- Deslinkear `PROC_GET_CTA_FONDOS_XUSUCTA_JK3` del formulario.
- Extraer las reglas a un `PRV_` compartido. Se mantiene la decisión D1 del change anterior, ahora con tres puntos de aplicación (ver D3).

## Decisions

**D1: La regla 0 va antes de las reglas 1 a 5 y usa la misma semántica que `PROC_GET_CUENTA_FONDO_X_CODIGO`.**
La condición es `NOT EXISTS (SELECT 1 FROM CUENTAS_FONDOS CF INNER JOIN CUENTAS CC ON CC.COD_CUENTA = CF.COD_CUENTA_CONTABLE WHERE CF.COD_CUENTA = :cuenta)`. Así UI y SP coinciden exactamente: una cuenta con `COD_CUENTA_CONTABLE` que apunta a una cuenta contable borrada también se rechaza.
- En `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` va después de "La cuenta ya fue agregada": ese chequeo no depende de la configuración y su mensaje es más útil.
- En `PROC_UPD_SEMI_PAGOS_PASI_JK3` encabeza el bloque de reglas del haber, que queda después del período cerrado, como en la D3 del change anterior.
- Con la regla 0 adelante, las reglas 1 y 2 ya no necesitan cambiar: su `INNER JOIN` siempre encuentra la cuenta contable. La excepción de la D2 anterior desaparece sin tocar esos `IF`.

**D2: La revalidación del debe en `PROC_UPD` se hace con `FOR SELECT` por renglón, con mensaje "`<descripción de la cuenta>`: `<mensaje de la regla>`".**
- La alternativa set-based (un `EXISTS` por regla sobre todo el semi) es la preferida por firebird-conventions, pero:
  - no permite reportar la primera regla que falla de un renglón concreto respetando el orden 0 a 5;
  - obligaría a un `SELECT FIRST 1` por regla para obtener la cuenta.
- El semi tiene pocos renglones por `FILTRO`, así que el costo del cursor es despreciable, y la tarea pide `FOR SELECT` explícitamente.
- Para cada renglón se leen `COD_CUENTA`, `COD_CENTRO_COSTO`, `COD_CLIENTE`, `COD_PROVEEDOR` y `COD_EMPLEADO`, y la descripción de `CUENTAS_FONDOS.DESCRIPCION` (`VARCHAR(50)`). El mensaje combinado (≤ 50 + 2 + 45 caracteres) entra en `VARCHAR(400)`.
- Se usa `CUENTAS_FONDOS.DESCRIPCION` y no `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE.CUENTA_FONDO`, para mostrar el nombre vigente.
- Orden en el SP: reglas del haber → revalidación del debe → sucursal de la imputación del haber → `GEN_ID`. El haber va primero porque es lo que el usuario tiene a la vista en el bloque de pago.

**D3: Las reglas siguen duplicadas inline y no se extraen a un `PRV_`.**
- Con la revalidación del debe quedan tres lugares que aplican las mismas 6 reglas: el ADD, el haber del UPD y el loop del UPD.
- La tarea pone fuera de alcance crear objetos o cambiar firmas, y la D1 del change anterior ya descartó el `PRV_` con excepciones `EX_*` porque cambia el estilo de error.
- Para no tener una tercera copia literal dentro del mismo SP, el loop del debe y el haber se escriben con la misma estructura de `IF` sobre variables locales (`V_CUENTA`, `V_CC`, `V_CLIENTE`, `V_PROVEEDOR`, `V_EMPLEADO`). Las firmas no cambian.
- Riesgo de divergencia: ver Riesgos.

**D4: Contrato de retorno sin cambios.**
- `PROC_ADD` sigue con `MENSAJE_ERROR VARCHAR(100)`, aunque firebird-conventions pide 500: cambiar un campo de salida es riesgo ALTO y la tarea lo excluye. El mensaje nuevo (45 caracteres) entra.
- Se actualiza la cabecera de comentario (`Última modificación: 2026-10-08 - Tarea JKmate #6256`).

**D5: UI: una función de `FORM_SCRIPTS` por panel, con un único helper para aplicar la configuración.**
- `aplicarConfiguracionCuenta(codCuenta, controles, alNoTenerContable)` llama a `PROC_GET_CUENTA_FONDO_X_CODIGO` con `{ COD_CUENTA_ENTRA: codCuenta }`. Luego:
  - si no hay filas, hace `BSAlert("La cuenta no tiene cuenta contable asociada")` y ejecuta el callback de limpieza;
  - si hay fila, hace `toggle(fila.ASIGNA_CUENTA_X == 1)` por tercero y `toggle(fila.ASIGNA_CENTRO_COSTO == 1)` para sucursal y centro de costo, y si es 0 los limpia.
- `== 1` cubre `"1"` y `1`, y deja nulo/`"0"` como oculto. Es lo que pide la tarea.
- **Debe:** `mostrarConfiguracionCuentaDebe(codCuenta)`. `SELCUENTASFONDOS_ONSELECTITEM` queda como una llamada. El código anterior se comenta con fecha y tarea, según jk3-javascript-conventions ("no borrar código"), sin firma personal.
- **Haber:** `mostrarTercerosHaber(codCuenta)` se reemplaza por `mostrarConfiguracionCuentaHaber(codCuenta)` y se actualiza `selCuenta_ONSELECTITEM`. La versión vieja se comenta.
- Para ocultar se usa `.closest(".form-group")`, como ya hace el haber (D7 anterior). El `.parent()` del debe dejaba visible la etiqueta de los INPUT SEARCH, así que se unifica.
- Limpieza de la cuenta:
  - Debe: `JKSelectInstances["selCuentasFondos"].clean()` y la rama sin valor (sucursal, centro de costo, `IMPORTE`, mostrar todo).
  - Haber: `JKSelectInstances["selCuenta"].clean()` + `limpiarHaberTerceroCentroCosto()` + mostrar todo.
- No se asume que `clean()` dispare `ONSELECTITEM`: la limpieza dependiente se llama explícitamente.
- Se usan `let`, jQuery y `BSAlert`, y el `alert(error)` del callback de error del debe pasa a `BSAlert`.

**D6: Linkear `PROC_GET_CUENTA_FONDO_X_CODIGO` con `linkear_webservice_formulario` y no con `crear_webservice_desde_procedure`.**
El webservice ya existe (111121275) con el parámetro registrado `COD_CUENTA_ENTRA`, que coincide con la firma. Solo falta declararlo en las dependencias del formulario.

## Risks / Trade-offs

- **Pagos que hoy pasan empiezan a rechazarse.** Renglones del debe cargados antes de #6181, o cuyas cuentas cambiaron de configuración, y las 12 cuentas sin cuenta contable. → Es el comportamiento pedido. El mensaje nombra la cuenta, así que el usuario puede quitar el renglón y volver a agregarlo. Se deja advertido en el resumen para soporte.
- **Seis reglas en tres lugares** (ADD, haber del UPD y loop del UPD) pueden divergir. → Mismos mensajes y orden documentados en la spec. Los casos Playwright de rechazo cubren debe al agregar, haber al pagar y debe al pagar.
- **Renglón del debe con centro de costo sin sucursal** (ni en el centro de costo ni en el renglón): el `INSERT` en `IMPUTACIONES_DET_FONDOS` (`COD_SUCURSAL NOT NULL`) falla con una excepción de la base y no con `MENSAJE_ERROR`. → Ya pasa hoy y la tarea deja la obligatoriedad de sucursal fuera de alcance. Se anota para un change futuro.
- **Mostrar un tercero solo si su flag es 1 oculta los terceros en las cuentas con flags nulos** (493). Hoy se mostraban. → Es lo pedido (un nulo cuenta como 0) y es consistente con el SP: la regla 4 rechazaría un tercero de una cuenta con flag nulo.
- **El DDL vivo puede cambiar entre la propuesta y el apply.** → La primera tarea re-extrae el DDL y guarda el rollback.

## Migration Plan

1. Re-extraer el DDL de los dos SPs y guardarlo en `rollback/` del change.
2. Escribir los scripts en `db-scripts/pagos_pasivos_financieros/pendientes/`. Se ejecutan solo con confirmación explícita y después se mueven a `aplicados/` con prefijo `AAAAMMDD-`.
3. Linkear el webservice, editar los eventos y compilar.

**Rollback:**
- Reaplicar los `*_original.sql` de `rollback/`, con la misma confirmación.
- Descomentar el código anterior de los eventos y compilar.
- El webservice linkeado queda inerte.
