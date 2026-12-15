# Ticket 75132 — Instructivo de pruebas: Emisión de Comprobante V2

Change `rg-emision-v2-recibo-caja-destino-impresion`. Cubre las tasks 3.1 a 3.4 del `tasks.md`.

**Qué se prueba:** al guardar un comprobante, el formulario **Emisión de Comprobante V2** ahora
muestra la factura y, si la venta es de contado, **también el Recibo de Caja**. Cada comprobante se
entrega según el destino de impresión de su talonario:

| Destino del talonario | Qué tiene que pasar |
|---|---|
| `Pantalla` (o vacío) | Se abre en el visor de reportes |
| `Impresora` | No se abre el visor: aparece el diálogo de impresión de Chrome con el PDF |
| `Archivo` | Se genera el PDF y se abre en una ventana nueva |
| Impresora fiscal (Epson/Hasar) | No se muestra y no avisa nada (no hay en DESARROLLO, ver al final) |

> Cada prueba **graba comprobantes reales en DESARROLLO** (ok del desarrollador del 2026-11-03).
> Datos verificados en la base el **2026-11-27**: el evento `FORM_SCRIPTS` sigue en la versión
> 172593 (con el cambio), el cliente y el artículo existen y los talonarios tienen el destino
> indicado.

---

## 1. Datos a utilizar

### Acceso

| Dato | Valor |
|---|---|
| Base | **DESARROLLO** |
| URL | `http://telemedicina.jakemate.net:7950` |
| Usuario | `jakemate` (COD_USUARIO 370, caja 370). La clave está en `playwright/local/DESARROLLO.json` |
| Navegador | Chrome, con la configuración por defecto: **no** habilites antes las ventanas emergentes del sitio |

### Formularios

| Formulario | Código | Para qué |
|---|---|---|
| **Emisión de Comprobante V2** (`abm/emisioncomprobantev2`) | 1126613961 | Emitir (pruebas 1 a 3) |
| **Ver Comprobantes** | 1002011702 | Reimprimir la factura (prueba 4) |
| **Ver Movimientos de Fondos** (`ver_movimientos_fondos`) | — | Reimprimir el recibo (prueba 4) |

### Datos comunes a todas las pruebas

| Campo | Valor |
|---|---|
| Tipo de comprobante | **Factura** |
| Cliente | **470590** — Gutierrez Gonzalez Jonnathan |
| Artículo | **DKM** — DIFERENCIA DE KILOMETRAJE |
| Cantidad | **1** |
| Precio | **10.000** (si el artículo no lo trae, escribilo a mano) |

### Datos que cambian según la prueba

| Prueba | Perfil | Talonario de factura (destino) | Lista de precios | Condición de venta | Talonario del recibo |
|---|---|---|---|---|---|
| 1 | **FAC FUTURA** (1073741825) | **1073741831** — LIQ CONTRATOS LOTES (`Pantalla`) | **FUNERARIA** | **CONTADO** (1073741825) | **1073742085** — RECIBO DE COBRO AUT (`Pantalla`) |
| 2 | **FAC FUTURA** (1073741825) | **1073741831** — LIQ CONTRATOS LOTES (`Pantalla`) | **FUNERARIA** | **CUENTA CORRIENTE** (309), 6 cuotas | — (no hay recibo) |
| 3 | **FACTURA ADM SERVICIOS** (1073741847) | **1073742657** — FAC VTAS ADM 001-014(2) (`Impresora`) | la del perfil (precio a mano) | **CUENTA CORRIENTE** (309), 6 cuotas | — |
| 3 (alternativa) | **FACTURA PF** (1073741842) | **1073742064** — FACT VTAS 001-010(3) (`Impresora`) | **FUNERARIA** | **CUENTA CORRIENTE** (309), 6 cuotas | — |

### Números que deberían salir

Último número emitido al 2026-11-27; el tuyo será el siguiente libre (si alguien emitió en el medio,
puede ser otro):

| Talonario | Último emitido | Próximo esperado |
|---|---|---|
| 1073741831 (factura, Pantalla) | `L-0001-00022547` | `L-0001-00022548` |
| 1073742085 (recibo) | `R-0003-00027432` | `R-0003-00027433` |
| 1073742657 (factura, Impresora) | `B-0114-00004709` | `B-0114-00004710` |
| 1073742064 (factura, Impresora, alternativa) | `B-0110-00003416` | `B-0110-00003417` |

---

## 2. Pasos comunes: cargar la factura

Se repiten al inicio de las pruebas 1, 2 y 3.

1. Abrí Chrome y entrá a `http://telemedicina.jakemate.net:7950` con el usuario `jakemate`.
2. Abrí el formulario **Emisión de Comprobante V2** (`abm/emisioncomprobantev2`).
3. En el modal de tipo de comprobante elegí **Factura** y hacé clic en **Aceptar**.
4. En el encabezado del comprobante completá:
   1. **Perfil:** el de la tabla para esa prueba.
   2. **Talonario:** el de la tabla. Anotá el **Nro comprobante** que propone.
   3. **Cliente:** `470590`. Verificá que aparezca *Gutierrez Gonzalez Jonnathan*.
   4. **Lista precios:** si aparece el desplegable, elegí la de la tabla (en FAC FUTURA la lista por
      defecto, UNICA, no tiene precios).
   5. **Cond. Venta:** la de la tabla para esa prueba.
5. En el detalle agregá el artículo **DKM**, cantidad **1**. Si el **Precio Unit.** queda en 0,
   escribí **10000**.
6. Controlá que el **IMPORTE TOTAL** (panel de la derecha) sea 10.000 (más impuestos, si aplican).

---

## 3. Prueba 1 — Contado: factura y Recibo de Caja en Pantalla (task 3.1)

**Es la prueba principal del ticket.**

1. Hacé los **pasos comunes** con: perfil **FAC FUTURA**, talonario **1073741831**, lista
   **FUNERARIA**, condición **CONTADO**.
2. En **Mov. Fondos Modelos** (panel derecho) dejá **sin modelo** (vacío).
3. Hacé clic en **Guardar Comprobante**.
4. Se abre el modal **Movimiento de Fondo**. Completá:
   1. Talonario: **1073742085** — RECIBO DE COBRO AUT.
   2. Forma de pago: **efectivo**, importe igual al total de la factura (10.000).
5. Guardá el movimiento de fondos.
6. **Resultado esperado, en este orden:**
   1. Se abre la **factura** (`L-0001-00022548` o la siguiente) en el visor de reportes.
   2. Se abre el **Recibo de Caja** (`R-0003-00027433` o el siguiente) en **otra pestaña**.
   3. Aparece el mensaje **"El proceso fue realizado con éxito"**.
   4. Al cerrar el mensaje, la pantalla de emisión se recarga vacía.
7. **Revisá la barra de direcciones de Chrome:** si aparece el ícono de *ventana emergente
   bloqueada* y el recibo no se abrió, **anotalo** (es el riesgo previsto en el `design.md`) y no
   habilites las emergentes: con ese dato se aplica la mitigación.

**Falla si:** sale solo la factura sin el recibo, el mensaje de éxito aparece antes que los
comprobantes, o aparece un error.

### Prueba 1b (opcional) — Contado con modelo de movimiento de fondos

1. Igual que la prueba 1, pero en el paso 2 elegí en **Mov. Fondos Modelos** el modelo
   **MODELO PRUEBA**. El cobro se graba solo, sin abrir el modal.
2. **Lo más probable:** sale solo la factura, sin el recibo. En ese camino
   (`continuarMovimientoFondoInterno`) el código no le pasa a la impresión el cobro recién grabado;
   el error ya existía antes del change. Anotá qué pasa: si se confirma, se decide si entra en este
   change o va aparte.

---

## 4. Prueba 2 — Cuenta corriente: solo la factura (task 3.2)

1. Hacé los **pasos comunes** con: perfil **FAC FUTURA**, talonario **1073741831**, lista
   **FUNERARIA**, condición **CUENTA CORRIENTE**.
2. Se abre el **diálogo de planes de cuotas**: elegí **6 cuotas** (permite de 6 a 12) y aceptá.
3. Hacé clic en **Guardar Comprobante**.
4. **Resultado esperado:**
   1. Se abre **solo la factura** en el visor (no hay recibo porque no hubo cobro).
   2. Aparece **"El proceso fue realizado con éxito"** y, al cerrarlo, la pantalla se recarga.

**Falla si:** intenta abrir un recibo, muestra un error de formato del recibo o no abre la factura.

---

## 5. Prueba 3 — Talonario con destino Impresora (task 3.3)

1. Hacé los **pasos comunes** con: perfil **FACTURA ADM SERVICIOS**, talonario **1073742657**,
   condición **CUENTA CORRIENTE** (6 cuotas, así sale solo la factura). Precio de DKM a mano:
   **10000** (la lista del perfil no tiene precios).
2. Hacé clic en **Guardar Comprobante**.
3. **Resultado esperado:**
   1. **No** se abre el visor de reportes.
   2. Aparece el **diálogo de impresión de Chrome** con el PDF de la factura (`B-0114-00004710` o la
      siguiente). **Cancelalo sin imprimir.**
   3. Aparece **"El proceso fue realizado con éxito"**.
4. **Si V2 no te deja escribir el precio a mano:** repetí con la alternativa: perfil
   **FACTURA PF** (1073741842), talonario **1073742064** — FACT VTAS 001-010(3) (`Impresora`),
   lista **FUNERARIA**. Esperado: diálogo de impresión con `B-0110-00003417` o la siguiente.

**Falla si:** la factura se abre en el visor (comportamiento viejo), no aparece nada o aparece un
error.

---

## 6. Prueba 4 — Reimpresión sin cambios (task 3.4)

Usá la factura y el recibo que emitiste en la prueba 1. Estos formularios no se tocaron: tienen que
comportarse como siempre.

1. Abrí **Ver Comprobantes**:
   1. Buscá la factura por talonario **1073741831** y el número que te salió en la prueba 1.
   2. Reimprimila (**Ver reporte**).
   3. **Esperado:** se abre en el visor, como siempre.
2. Abrí **Ver Movimientos de Fondos**:
   1. Buscá el recibo por talonario **1073742085** y el número que te salió en la prueba 1.
   2. Reimprimilo (**Imprimir**).
   3. **Esperado:** se abre en el visor, como siempre.

---

## 7. Planilla de resultados (completar y pasarle a Claude)

| Prueba | Nro factura | Nro recibo | ¿Qué se abrió y en qué orden? | ¿Chrome bloqueó algo? | Resultado (OK / Falla) | Observaciones / error textual |
|---|---|---|---|---|---|---|
| 1 | | | | | | |
| 1b | | | | | | |
| 2 | | — | | | | |
| 3 | | — | | | | |
| 4 | | | | — | | |

Con los números, Claude controla en la base que quedaron grabados con el talonario, la condición de
venta y el cobro esperados, y completa la task 4.2.

---

## 8. Fuera de este instructivo (verificación del desarrollador)

- **4.3 — Talonario de impresora fiscal:** al emitir con un talonario `Impresora Fiscal(Epson)` o
  `Impresora Fiscal(Hasar)`, la factura **no** se abre y **no** avisa nada. En DESARROLLO no hay
  ninguno: probarlo en una base de testing que tenga uno.
- **4.4 — Antes de publicar en Campos de Paz:** comparar `FORM_SCRIPTS` de `1126613961` y
  `PROC_GET_FORMATO_COMPROBANTE` con DESARROLLO, y revisar que el talonario del Recibo de Caja tenga
  destino `Pantalla`, `Impresora`, `Archivo` o vacío (si es fiscal, el recibo no va a salir).
