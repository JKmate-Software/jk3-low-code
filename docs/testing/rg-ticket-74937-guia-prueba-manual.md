# Guía de prueba manual — búsqueda de cuentas de fondos (ticket #74937)

Change: `rg-ticket-74937-buscar-cuentas-fondos-jk3`. Reemplaza las pruebas con Claude in Chrome de
las tasks 1.4, 4.2 y 4.3. Todo contra **DESARROLLO**.

## Qué cambió

Al hacer clic en la lupa de la cuenta, el formulario manda lo que tipeaste en ese campo al browser
nuevo `PROC_BUSCAR_CUENTAS_FONDOS_JK3` (11174116):

- **Solo dígitos** (`176`): trae la cuenta con ese código exacto o con esos dígitos en la
  descripción.
- **Con letras** (`itau`): trae las cuentas cuya descripción lo contiene, sin distinguir mayúsculas.
- **Vacío**: trae la misma lista que antes.

Formularios tocados: `abm/movimientosfondos` (1002011621), `abm/movimientosfondosV2` (1126613965) y
`abm/ModificarMovimientoFondo` (1111210266).

## Datos de prueba (empresa 23)

Tipo de comprobante **Cobro** (1073741833). Las tres cuentas son imputables al debe y al haber con
ese tipo:

| Tipear | Debe aparecer | No debe aparecer |
|---|---|---|
| `176` | BANCO FAMILIAR CTA 01371895-LUQUE (código 176) | CAJA CHICA SERVICIOS (código 17) |
| `01371895` | BANCO FAMILIAR CTA 01371895-LUQUE | — |
| `itau` | 12 cuentas con "ITAU" en la descripción, entre ellas BANCO ITAU CTA CTE (código 5) | cualquier cuenta sin "ITAU" |
| `ZZXXQQ9` | lista vacía | — |
| (nada) | la lista de siempre (primeras 100 por código) | — |

Antes de empezar: refrescá el navegador con **Ctrl+F5** para que tome el JS nuevo. Dejá abiertas
las herramientas de desarrollador (**F12**), en la pestaña **Consola**, para ver si aparece algún
error en rojo.

## Paso 0 — ¿llega lo tipeado al browser? (reemplaza la task 1.4)

Este paso decide si la implementación sirve tal como está. Hacelo primero.

1. Abrí `abm/movimientosfondos` y elegí el tipo de comprobante **Cobro** y un talonario.
2. En la grilla del **debe**, agregá una fila nueva, tipeá `176` en la columna **Cuenta** y, **sin
   apretar Tab ni Enter**, hacé clic en la lupa.
3. Mirá el browser:
   - **Muestra solo BANCO FAMILIAR…** → la lectura funciona. Seguí con el paso 1.
   - **Muestra la lista completa** → el texto todavía no llegó a los datos de la fila. Repetí con
     otra fila: tipeá `176`, apretá **Tab** y recién entonces hacé clic en la lupa.
     - Si con Tab filtra y sin Tab no, anotalo: hay que leer el input de la celda en vez de la fila.
       Avisame y ajusto el JS.
     - Si no filtra en ningún caso, avisame antes de seguir.
4. Repetí el punto 2 en la grilla del **haber**.

## Paso 1 — `abm/movimientosfondos` (grillas del debe y del haber)

Con Cobro y un talonario elegidos, en una fila nueva de cada grilla:

| # | Acción | Resultado esperado | Debe | Haber |
|---|---|---|---|---|
| 1.1 | Tipear `176` → lupa | Solo BANCO FAMILIAR CTA 01371895-LUQUE; no aparece CAJA CHICA SERVICIOS | ☐ | ☐ |
| 1.2 | Elegir esa cuenta | Se carga en la fila igual que antes (descripción y lo que dependa de la cuenta) | ☐ | ☐ |
| 1.3 | Tipear `01371895` → lupa | BANCO FAMILIAR CTA 01371895-LUQUE | ☐ | ☐ |
| 1.4 | Tipear `itau` (en minúscula) → lupa | 12 cuentas, todas con "ITAU" | ☐ | ☐ |
| 1.5 | Tipear `ZZXXQQ9` → lupa | Browser sin resultados, sin error | ☐ | ☐ |
| 1.6 | Dejar la celda vacía → lupa | La misma lista que antes del cambio | ☐ | ☐ |
| 1.7 | Pegar un texto de más de 50 caracteres → lupa | Abre sin error (busca con los primeros 50) | ☐ | ☐ |
| 1.8 | Fila con una cuenta ya elegida → lupa | Igual que antes: recarga la cuenta, sin abrir el browser | ☐ | ☐ |
| 1.9 | Grabar el movimiento | Graba igual que antes | ☐ | |

En todos los casos: la consola sin errores nuevos.

## Paso 2 — `abm/movimientosfondosV2`

Mismo armado que en el paso 1 (Cobro y talonario):

| # | Acción | Resultado esperado | OK |
|---|---|---|---|
| 2.1 | Debe: tipear `01371895` → lupa | BANCO FAMILIAR CTA 01371895-LUQUE | ☐ |
| 2.2 | Elegirla | Se carga en la fila igual que antes | ☐ |
| 2.3 | Haber: tipear `176` → lupa | Solo BANCO FAMILIAR…, sin CAJA CHICA SERVICIOS | ☐ |
| 2.4 | Haber: celda vacía → lupa | La lista de siempre | ☐ |

## Paso 3 — `abm/ModificarMovimientoFondo`

1. Abrí un movimiento de fondos existente de la empresa 23.
2. En el control **Cuenta** (el de la lupa) borrá el contenido y tipeá `itau`.

| # | Acción | Resultado esperado | OK |
|---|---|---|---|
| 3.1 | `itau` → lupa | Solo cuentas con "ITAU" en la descripción (las permitidas para ese movimiento) | ☐ |
| 3.2 | Elegir una | Se completan la cuenta nueva y el campo **Cuenta**, y se muestran u ocultan Cliente/Proveedor/Empleado igual que antes | ☐ |
| 3.3 | Control vacío → lupa | La lista de siempre | ☐ |
| 3.4 | Con la descripción de una cuenta ya elegida → lupa | Aparece esa misma cuenta (comportamiento aceptado en el design) | ☐ |

## Paso 4 — Modal desde Pago a Proveedores

1. Abrí `abm/pagoaproveedores` y abrí el modal de **Movimiento de Fondos**.
2. En la columna **Cuenta** del crédito, tipeá `176` → lupa.

| # | Resultado esperado | OK |
|---|---|---|
| 4.1 | Filtra igual que en `abm/movimientosfondos` | ☐ |

## Paso 5 — Regresión: los formularios que siguen usando el SP viejo

Estos formularios no se tocaron, pero `PROC_BUSCAR_CUENTAS_FONDOS` ahora llama internamente al SP
nuevo. Tienen que funcionar exactamente igual:

| # | Formulario | Qué probar | OK |
|---|---|---|---|
| 5.1 | `abm/pagos_pasivos_financieros` | Las listas de cuentas (`selCuenta`, `selCuentasFondos`) cargan las mismas opciones que antes | ☐ |
| 5.2 | `abm/agregar_saldos_clientes_administrativos` | Las listas de cuenta de fondos debe y haber cargan igual | ☐ |

En los dos casos: sin errores en consola.

## Si algo falla

Anotá el paso, lo que tipeaste, lo que esperabas y lo que viste (captura del browser y de la
consola). Rollback rápido de los formularios: volver `BrowsersJKMT.Iniciar` a
`'PROC_BUSCAR_CUENTAS_FONDOS'` y quitar la línea `params.CRITERIO_BUSQUEDA`. El rollback del SP está
en `db-scripts/movimientosfondos/rollback/20261022-proc_buscar_cuentas_fondos-rollback.sql`.
