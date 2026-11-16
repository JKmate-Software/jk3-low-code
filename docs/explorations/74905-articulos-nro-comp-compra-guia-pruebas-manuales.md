# Ticket #74905 / Tarea D-6396 — Guía de pruebas manuales paso a paso

| | |
|---|---|
| Change | `openspec/changes/rg-articulos-bienes-uso-comprobantes-compra/` |
| Formulario | Artículos — `abm/articulos` (proceso 1111111731) |
| Base / instancia | **DESARROLLO** (nunca en una base de cliente) |
| Cierra | tasks 5.1, 5.2, 5.3, 5.4 y 7.3 (la 7.2, Claude in Chrome, quedó descartada el 2026-11-13) |
| Datos consultados | 2026-11-13 |
| Duración estimada | 40–60 minutos |

---

## 0. Antes de empezar

### 0.1 Cómo trabajar con esta guía

1. Hacé las pruebas **en el orden en que están**: cada una parte del estado que deja la anterior.
2. En cada paso, la columna **"Tenés que ver"** dice el resultado esperado. Si ves otra cosa,
   **pará**, sacá una captura (o copiá el texto del mensaje) y pasámela antes de seguir.
3. Al final de cada prueba marcá el casillero **Resultado** (✅ / ❌) y anotá lo que se pida.
4. Cuando termines una prueba (o todas), avisame "terminé la prueba N": yo corro las consultas de
   **"Verifico en la base"** contra DESARROLLO, te confirmo y tildo las tasks.
5. No hace falta borrar nada a mano: la limpieza la hago yo al final, con tu ok (sección 10).

### 0.2 Preparación

1. Abrí la instancia **DESARROLLO** en el navegador e iniciá sesión.
2. Abrí el formulario **Artículos** (`/abm/articulos`).
3. Recomendado: abrí la consola del navegador (**F12 → pestaña Console**) y dejala abierta. Si
   aparece un error en rojo durante una prueba, copialo y pasámelo junto con el resultado.
4. Si el navegador tenía el formulario abierto de antes, recargalo con **Ctrl + F5** para tomar la
   última versión compilada.

### 0.3 Mapa del formulario (lo que vas a usar)

El formulario tiene pestañas. Las que aparecen dependen de la **agrupación** del artículo:

| Pestaña | Qué vas a usar ahí | Visible en |
|---|---|---|
| **Información General** | Código, Descripción, Agrupación, Subgrupo, Precio venta sugerido, Días Habilitados, Fuente Margen / Margen | todas |
| **Información Contable** | Sector Apropiación, Condición Venta | todas |
| **Información de Venta** | Fuente de Descuento | Bienes de cambio, Insumos |
| **Información para Amortización** | todo lo de este ticket (abajo) | **solo Bienes de uso** |

Dentro de **Información para Amortización**:

| Control | Para qué sirve | Cómo se usa |
|---|---|---|
| **Fecha Alta**, **Estado** | datos obligatorios del bien de uso | fecha / lista |
| **Nro Comp Compra** | la **factura de compra** del bien | escribís parte del número **o** del proveedor → clic en la **lupa** → se abre "Facturas de compra" → doble clic (o seleccionar y aceptar) en una fila. La **X** del mismo control lo vacía. |
| **Garantía hasta** | fecha de vencimiento de la garantía | selector de fecha o escribir `DD/MM/AAAA` |
| **Marca** | marca del bien | texto |
| **Normas Nacionales** → **Vida Útil**, **Per de Amort.**, **Tipo comprobante** | datos de amortización | número / listas |
| **Normas Internacionales** → Vida Útil, Per de Amort. | idem NIF (puede estar oculto si la base no usa NIF) | número / listas |
| **Buscar comprobante a asociar** | **otros comprobantes** de la compra (flete, instalación…) | escribís número o proveedor → **lupa** → se abre "Comprobantes y líneas de compra", que permite **marcar varias filas**. Por cada factura hay una fila **"Comprobante completo"** y debajo una fila por cada **línea** (artículo/concepto). |
| **Quitar comprobante** | saca de la grilla la fila seleccionada | clic en una fila de la grilla → botón |
| **Otros comprobantes de la compra** (grilla) | lo asociado al bien | columnas: Nro comprobante, Proveedor, Fecha, Detalle, Total, **Monto asociado** (editable), **Observaciones** (editable) |

Reglas que conviene tener presentes:

- Lo que cambies en la grilla **se graba recién al tocar Guardar** el artículo.
- Al agregar una fila, **Monto asociado** arranca igual al total (de la línea o del comprobante).
- Si elegís una fila que **ya está** en la grilla, no se agrega y aparece un aviso
  *"Ya estaban en la grilla y no se agregaron: …"*.
- Si la grilla es inválida (monto 0, o comprobante completo + una línea del mismo comprobante), al
  Guardar aparece un mensaje y **no se guarda nada**; el formulario sigue en edición.
- El buscador de factura **solo** lista comprobantes de tipo *Factura* no anulados: ni órdenes de
  compra, ni notas de pedido, ni facturas anuladas.

### 0.4 Estado de partida (consultado el 2026-11-13)

| Bien | Factura de compra | Garantía | Comprobantes asociados | Otros datos |
|---|---|---|---|---|
| **E.S001** — DESCENSOR-IMPORT (subgrupo EQUIPOS USO SEPELIO) | g-0001-00000002 — MEGA OFFICE S.R.L. | 31/12/2027 | D-0001-00000001 (DATA MODE SA), **completo**, monto **30.000** | Póliza `POL-PRUEBA-6396` / `TODO RIESGO` / factura texto `FC-PRUEBA-6396` (cargadas a propósito para la prueba 3); empleado responsable cargado; Tipo comprobante **vacío** |
| **E.S002** — FLETE | — | — | — | — |

Si al abrir E.S001 ves algo distinto a esto, avisame antes de empezar.

### 0.5 Datos de prueba (comprobantes reales de DESARROLLO)

| Uso en la guía | Escribí en el buscador | Comprobante | Proveedor | Fecha | Total |
|---|---|---|---|---|---|
| Comprobante compartido (prueba 5) | `DATA MODE` | D-0001-00000001 — 1 línea: *Alcohol de quemar bidón x 5 ltrs.* | DATA MODE SA | 02/07/2026 | 60.500 |
| Factura de compra del alta (prueba 6) | `T74481-USD-A` | T74481-USD-A — 3 líneas de 2.331,79 | OMNI S.A. | 04/11/2026 | 6.995,37 |
| Asociado **completo** del alta (prueba 6) | `T74481-GS` | T74481-GS-B | OMNI S.A. | 04/11/2026 | 1.100 |
| Asociado **línea** del alta (prueba 6) | `0-0000-00011111` | 0-0000-00011111, línea 1: *BOVEDA DOBLE CUERPO CEDRO 1.7* | OMNI S.A. | 04/11/2026 | 75.130 |
| Factura de un solo proveedor (prueba 2) | `MEGA` | g-0001-00000002 | MEGA OFFICE S.R.L. | 02/07/2026 | 550.000 |
| **No** debe aparecer: orden de compra | `O-0001-00008883` | Orden de compra | — | — | — |
| **No** debe aparecer: factura anulada | `001-001-0000257` | Factura anulada | — | — | — |

Códigos libres para las altas (verificado que no existen): **`P6396-BU`**, **`P6396-BC`**,
**`P6396-SV`**.

---

## Prueba 1 — Reabrir un bien con datos cargados

**Cubre:** 5.1 (reabrir y ver factura y garantía), 5.2 (abrir un bien con comprobantes asociados).
**No guarda nada.**

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 1.1 | En **Código Artículo** escribí `E.S001` y buscá (lupa o Enter). | Se carga *DESCENSOR-IMPORT*. |
| 1.2 | Andá a la pestaña **Información para Amortización**. | La pestaña existe (es un bien de uso). |
| 1.3 | Mirá **Nro Comp Compra**. | `g-0001-00000002` |
| 1.4 | Mirá **Garantía hasta**. | `31/12/2027` |
| 1.5 | Mirá la grilla **Otros comprobantes de la compra**. | **Una** fila: D-0001-00000001 · DATA MODE SA · 02/07/2026 · *Comprobante completo* · Total 60.500 · Monto asociado 30.000 · Observaciones vacía |
| 1.6 | Bajá a **Normas Nacionales → Tipo comprobante**. | Vacío (lo vas a cambiar en la prueba 4). |

**Resultado:** ☐ ✅ ☐ ❌ — Notas: ______________________

---

## Prueba 2 — Qué lista el buscador de la factura de compra

**Cubre:** 5.1 (búsqueda por proveedor; órdenes de compra y facturas anuladas excluidas).
**No guarda nada: al final se cancela.**

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 2.1 | Con E.S001 abierto, tocá **Editar**. | El formulario pasa a modo edición. |
| 2.2 | Pestaña **Información para Amortización**. Borrá el texto de **Nro Comp Compra**, escribí `MEGA` y clic en la **lupa**. | Se abre **"Facturas de compra"** y **todas** las filas son de *MEGA OFFICE S.R.L.* (al menos g-0001-00000002). Solo comprobantes, **sin** filas de líneas. |
| 2.3 | Cerrá el browser **sin elegir** nada. | Vuelve al formulario. |
| 2.4 | En **Nro Comp Compra** escribí `O-0001-00008883` (es una **orden de compra**) y lupa. | El browser abre **vacío** (o sin esa fila). |
| 2.5 | Cerrá. Escribí `001-001-0000257` (es una **factura anulada**) y lupa. | **Vacío** (no aparece). |
| 2.6 | Cerrá. Vaciá el campo y clic en la lupa sin texto. | Lista **todas** las facturas, la más reciente primero (arriba las de OMNI S.A. del 04/11/2026). |
| 2.7 | Cerrá el browser y tocá **Cancelar** en el formulario (no guardes). | E.S001 vuelve a mostrar `g-0001-00000002` en Nro Comp Compra. |

**Resultado:** ☐ ✅ ☐ ❌ — Notas: ______________________

---

## Prueba 3 — Modificar solo la marca (no se pierde nada)

**Cubre:** 5.2 (modificar sin tocar la grilla) y 5.3 (póliza, factura texto y empleado responsable
se conservan).

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 3.1 | Con E.S001 abierto, tocá **Editar**. | Modo edición. |
| 3.2 | Pestaña **Información para Amortización** → **Marca**: escribí `PRUEBA 6396`. | — |
| 3.3 | **No toques** Nro Comp Compra, Garantía hasta, la grilla ni ningún otro campo. | — |
| 3.4 | Tocá **Guardar**. | Guarda **sin mensajes de error**. |
| 3.5 | Volvé a abrir E.S001 (buscalo de nuevo por código). | Marca = `PRUEBA 6396`; Nro Comp Compra = `g-0001-00000002`; Garantía = `31/12/2027`; la grilla sigue con la fila D-0001 y monto **30.000**. |

**Verifico en la base:** `BIENES_USO` de E.S001 con `POLIZA = POL-PRUEBA-6396`,
`TIPO_POLIZA = TODO RIESGO`, `FACTURA = FC-PRUEBA-6396`, `COD_COMPROBANTE_PROVEEDOR = 129245`,
`GARANTIA_HASTA = 2027-12-31` y `COD_EMPLEADO_RESPONSABLE` igual que antes (1073741826);
`BIENES_USO_COMP_ASOCIADOS` con la misma fila (129244, monto 30.000).

**Verificado en la base 2026-11-13:** OK. `MARCA = PRUEBA 6396`; póliza, tipo de póliza, factura
texto, factura de compra (129245), garantía (2027-12-31) y empleado responsable (1073741826)
conservados; D-0001 completo con monto 30.000 (el guardado reinsertó la fila: id 5 → 6, mismos
datos); `CONCEPTOS_COMPRAS_BIENES_USO` en 0.

**Resultado:** ☐ ✅ ☐ ❌ — Notas: ______________________

---

## Prueba 4 — Cambiar tipo de comprobante y quitar factura y garantía

**Cubre:** 5.1 (limpiar factura y garantía → NULL) y 5.3 (el tipo de comprobante se graba al
modificar).

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 4.1 | E.S001 → **Editar** → pestaña **Información para Amortización**. | — |
| 4.2 | En **Normas Nacionales → Tipo comprobante** elegí **`ACRED.RED DE PAGOS`**. | Queda seleccionado. |
| 4.3 | En **Nro Comp Compra** clic en la **X** (limpiar). | El campo queda vacío. |
| 4.4 | Borrá la fecha de **Garantía hasta** (seleccionar el texto y Suprimir). | El campo queda vacío. |
| 4.5 | **No toques** la grilla. Tocá **Guardar**. | Guarda sin errores. |
| 4.6 | Volvé a abrir E.S001 → **Información para Amortización**. | Nro Comp Compra **vacío**; Garantía hasta **vacía**; Tipo comprobante = `ACRED.RED DE PAGOS`; Marca `PRUEBA 6396`; la grilla **sigue** con D-0001 (30.000). |

**Verifico en la base:** `COD_COMPROBANTE_PROVEEDOR` y `GARANTIA_HASTA` en NULL,
`COD_TIPO_COMPROBANTE_DEP = 1073742123`, póliza de prueba y empleado responsable conservados, fila
D-0001 igual.

**Primera corrida 2026-11-13:** en la base quedó todo bien (incluido el tipo 1073742123), pero al
reabrir `sel_tipo_comprobante` se veía vacío. Corregido el mismo día (tasks 1.11 y 4.7:
`PROC_GET_BIEN_USO` devuelve el tipo y la regla, y `cargarDatosArticuloBienDeUso` los carga).
**Para repetir:** recargá con Ctrl + F5, abrí E.S001 y verificá solo el paso 4.6: Tipo comprobante
tiene que mostrar `ACRED.RED DE PAGOS` (Regla de distribución y los de Normas Internacionales,
vacíos). No hace falta volver a guardar.

**Resultado:** ☐ ✅ ☐ ❌ — Notas: ______________________

---

## Prueba 5 — El mismo comprobante en dos bienes

**Cubre:** 5.2 (un comprobante puede repartirse entre bienes; no es un error).

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 5.1 | Buscá el artículo `E.S002` (FLETE) → **Editar** → pestaña **Información para Amortización**. | La grilla está **vacía**. |
| 5.2 | En **Buscar comprobante a asociar** escribí `DATA MODE` y clic en la **lupa**. | Se abre **"Comprobantes y líneas de compra"** con D-0001-00000001 en dos filas: *Comprobante completo* (60.500) y la línea *Alcohol de quemar bidón…* (60.500). |
| 5.3 | Marcá **solo** la fila **Comprobante completo** y aceptá. | La grilla suma una fila: D-0001-00000001 · *Comprobante completo* · Total 60.500 · Monto 60.500. El buscador queda vacío. |
| 5.4 | Clic en la celda **Monto asociado** de esa fila, cambiá a `30500` y salí de la celda (Tab o clic afuera). | Monto asociado = 30.500. |
| 5.5 | (Opcional) En **Observaciones** escribí `Mitad del flete`. | Se ve el texto. |
| 5.6 | Tocá **Guardar**. | Guarda **sin ningún aviso** (que D-0001 ya esté en E.S001 está permitido). |
| 5.7 | Reabrí E.S002. | La grilla muestra D-0001 con monto 30.500 (y la observación, si la cargaste). |

**Verifico en la base:** D-0001 (129244) asociado a E.S001 con 30.000 **y** a E.S002 con 30.500.

**Resultado:** ☐ ✅ ☐ ❌ — Notas: ______________________

---

## Prueba 6 — Alta de un bien de uso nuevo con todo cargado

**Cubre:** 5.1 (alta con factura y garantía) y 5.2 (alta con comprobante completo y línea, sin
error de FK).

> **Nota 2026-11-13:** en la primera corrida se guardó solo la parte 6A con el código `P6396-BU`
> (quedó sin factura, garantía ni comprobantes; se borra en la limpieza). Lo que se prueba es que
> **todo se grabe en el mismo alta**, así que se repite completa (6A + 6B, **un solo Guardar** al
> final, en el paso 6.13) con el código **`P6396-BU2`** y la descripción
> `PRUEBA 6396 ALTA BIEN DE USO 2`. No completes 6B sobre `P6396-BU`: eso sería una modificación,
> no un alta.

### 6A. Datos del artículo

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 6.1 | Tocá **Nuevo**. | Formulario vacío en modo alta. |
| 6.2 | **Código Artículo**: `P6396-BU`. **Descripción**: `PRUEBA 6396 ALTA BIEN DE USO`. | — |
| 6.3 | **Agrupación**: `EQUIPOS DE SERVICIOS`. **Subgrupo**: `EQUIPOS USO SEPELIO`. | Aparece la pestaña **Información para Amortización** (es bien de uso). |
| 6.4 | Pestaña **Información para Amortización**, **antes de cargar nada** mirá Nro Comp Compra, Garantía hasta, la grilla y **Normas Nacionales → Tipo comprobante**. Para que sirva, abrí **E.S002** justo antes de tocar Nuevo (tiene D-0001 y Tipo comprobante ACRED.RED DE PAGOS). | Los cuatro **vacíos** (no arrastran datos de E.S002). Si Tipo comprobante aparece con ACRED.RED DE PAGOS, **pará y avisame**. |
| 6.5 | **Fecha Alta**: la de hoy. **Estado**: cualquier opción (p. ej. la primera). | — |
| 6.6 | **Normas Nacionales**: **Vida Útil** `5`, **Per de Amort.** cualquier opción. Si se ve **Normas Internacionales**, lo mismo ahí. | — |
| 6.7 | Si al guardar el formulario te pide algún otro campo obligatorio (Sector Apropiación, Condición Venta en **Información Contable**, etc.), completalo con cualquier valor válido y anotá cuál fue: ______ | — |

### 6B. Factura, garantía y comprobantes asociados

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 6.8 | **Nro Comp Compra**: escribí `T74481-USD-A` → lupa → elegí la fila. | El campo muestra `T74481-USD-A`. |
| 6.9 | **Garantía hasta**: `30/06/2028`. | — |
| 6.10 | **Buscar comprobante a asociar**: `T74481-GS` → lupa → marcá **Comprobante completo** de **T74481-GS-B** → aceptá. | Fila nueva: T74481-GS-B · *Comprobante completo* · Total 1.100 · Monto **1.100**. |
| 6.11 | **Buscar comprobante a asociar**: `0-0000-00011111` → lupa → marcá **la línea** *BOVEDA DOBLE CUERPO CEDRO 1.7* (**no** el completo) → aceptá. | Segunda fila: 0-0000-00011111 · *BOVEDA DOBLE CUERPO CEDRO 1.7* · Total 75.130 · Monto **75.130**. |
| 6.12 | Repetí el paso 6.10 (volvé a elegir el completo de T74481-GS-B). | Aviso **"Ya estaban en la grilla y no se agregaron: T74481-GS-B (completo)"** y la grilla sigue con **2** filas. |
| 6.13 | Tocá **Guardar**. | Guarda sin errores (ni de FK ni de comprobantes). |
| 6.14 | Buscá `P6396-BU` y abrilo → **Información para Amortización**. | Nro Comp Compra `T74481-USD-A`; Garantía `30/06/2028`; grilla con las **2** filas y sus montos. |

Código con que quedó grabado (puede tener prefijo): __________

**Verifico en la base:** fila en `BIENES_USO` con `COD_COMPROBANTE_PROVEEDOR = 129251` y
`GARANTIA_HASTA = 2028-06-30`; dos filas en `BIENES_USO_COMP_ASOCIADOS`: 129252 con `ORDEN` NULL
(1.100) y 129256 con `ORDEN` 1 (75.130); `CONCEPTOS_COMPRAS_BIENES_USO` sigue en 0 filas.

**Resultado:** ☐ ✅ ☐ ❌ — Notas: ______________________

---

## Prueba 7 — Las otras agrupaciones no cambian

**Cubre:** 5.4 (Bienes de cambio y Servicios sin los controles nuevos y guardando como antes).

### 7A. Bien de cambio

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 7.1 | **Nuevo**. Código `P6396-BC`, Descripción `PRUEBA 6396 BIEN DE CAMBIO`. | — |
| 7.2 | **Agrupación** `BIENES DE CAMBIO`, **Subgrupo** `BIENES DE CAMBIO`. | **No** aparece la pestaña *Información para Amortización* (ni Garantía, ni buscador de comprobantes, ni la grilla nueva). |
| 7.3 | Completá los obligatorios: **Precio venta sugerido** `1000`, **Días Habilitados** `30`, **Fuente Margen** + **Margen** (Información General), **Sector Apropiación** y **Condición Venta** (Información Contable), **Fuente de Descuento** (Información de Venta). Cualquier opción válida. | — |
| 7.4 | **Guardar**. | Guarda igual que siempre, sin mensajes nuevos. |

### 7B. Servicio

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 7.5 | **Nuevo**. Código `P6396-SV`, Descripción `PRUEBA 6396 SERVICIO`. | — |
| 7.6 | **Agrupación** `SERVICIOS FUNERARIOS`, **Subgrupo** `OTROS SERVICIOS EN SALAS`. | **No** aparece *Información para Amortización*. |
| 7.7 | Completá: **Precio venta sugerido** `1000`, **Días Habilitados** `30`, **Fuente Margen** (Información General), **Sector Apropiación** y **Condición Venta** (Información Contable). | — |
| 7.8 | **Guardar**. | Guarda igual que siempre. |

Códigos grabados: BC __________ / SV __________

**Resultado:** ☐ ✅ ☐ ❌ — Notas: ______________________

---

## Prueba 8 — Revisión visual

**Cubre:** 7.3. Abrí `P6396-BU` (tiene factura, garantía y dos filas) en **Información para
Amortización**.

### 8A. Pantalla normal

| # | Revisá | Tenés que ver |
|---|---|---|
| 8.1 | Fila de Nro Comp Compra / Garantía hasta | Alineados, mismo ancho, con su título. |
| 8.2 | Buscar comprobante a asociar + botón Quitar comprobante | En la misma fila, el botón no se superpone al buscador. |
| 8.3 | Grilla | Ocupa todo el ancho; títulos legibles; *Detalle* se lee completo o con puntos suspensivos prolijos; **Monto asociado** angosta y **Observaciones** ancha; números con separador de miles. |
| 8.4 | Editar una celda de Monto y otra de Observaciones (sin guardar) | Se puede escribir; no queda bloqueada. Después **Cancelar**. |
| 8.5 | Seleccionar una fila y **Quitar comprobante** (sin guardar) | La fila desaparece. **Cancelar** para no guardar. |
| 8.6 | **Quitar comprobante** sin fila seleccionada | Aviso *"Por favor seleccione una fila de la grilla"*. |

### 8B. Pantalla chica

| # | Hacé esto | Tenés que ver |
|---|---|---|
| 8.7 | **F12** → ícono de dispositivo (**Ctrl + Shift + M**) → elegí un celular o ancho **~400 px**. | — |
| 8.8 | Recorré la pestaña. | Los controles se apilan uno debajo del otro; nada se corta ni se sale de la pantalla; la grilla se puede leer o desplazar horizontalmente sin romper la página. |
| 8.9 | Cerrá el modo dispositivo. | — |

Pasame **una captura de 8A y otra de 8B** (o describí lo que viste).

**Resultado:** ☐ ✅ ☐ ❌ — Notas: ______________________

---

## 9. Ya probado el 2026-10-30 (no se repite)

Con E.S001: elegir factura y garantía en un bien existente, editar monto (parcial) y observaciones,
quitar una fila y guardar, y el freno **sin grabar nada** con *completo + línea del mismo
comprobante* y con *monto 0* (el formulario quedó en edición con la grilla cargada). Detalle en
`74905-articulos-nro-comp-compra-avance-2026-10-30.md`.

## 10. Limpieza (la hago yo, con tu ok)

| Qué | Cómo queda |
|---|---|
| E.S001 — `POLIZA`, `TIPO_POLIZA`, `FACTURA` | NULL (limpieza de `db-scripts/articulos/datos-prueba/poliza-bien-uso.sql`) |
| E.S001 — Marca, Tipo comprobante | como estaban antes (vacíos) |
| E.S001 — factura de compra y garantía | NULL (ya quedan así tras la prueba 4) |
| E.S001 y E.S002 — comprobantes asociados | sin filas |
| E.S002 — Tipo comprobante (`COD_TIPO_COMPROBANTE_DEP`) | lo cargó el desarrollador en la prueba 5: dejarlo o volverlo a NULL — **decidís vos** |
| `P6396-BU`, `P6396-BU2`, `P6396-BC`, `P6396-SV` | borrarlos o dejarlos anotados en `tasks.md` — **decidís vos** |

## 11. Fuera de esta guía

- **6.1**: chequeo en la base de Inmobiliaria de Cortes antes de desplegar (necesita la base
  registrada en `firebird-clientes`).
- Avisos a Andrés Pelaez, actualizar la validación y la tarea #6396, commit y archivo: ver
  "Después de las pruebas" en `74905-articulos-nro-comp-compra-avance-2026-10-30.md`.

## Resumen de resultados

| Prueba | Tasks | Resultado |
|---|---|---|
| 1. Reabrir con datos | 5.1, 5.2 | ☐ |
| 2. Buscador de factura | 5.1 | ☐ |
| 3. Modificar solo la marca | 5.2, 5.3 | ☐ |
| 4. Tipo comprobante, quitar factura y garantía | 5.1, 5.3 | ☐ |
| 5. Comprobante en dos bienes | 5.2 | ☐ |
| 6. Alta de bien de uso | 5.1, 5.2 | ☐ |
| 7. Otras agrupaciones | 5.4 | ☐ |
| 8. Revisión visual | 7.3 | ☐ |
