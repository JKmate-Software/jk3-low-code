# Instructivo de prueba — ticket #75424 en Flores

Proveedor en el **Generador de asientos de compras** (1002011603) y en **Asientos Modulos** (1111111530).
Datos de prueba tomados de `flores-test` (copia de producción) el 2026-11-24.

## 0. Antes de empezar

- [ ] Corrido `db-scripts/generadorAsientosCompras/otras-bases/flores-75424-publicacion.sql` en la base de prueba.
- [ ] Verificación del script, desde un cliente SQL:
  - `SELECT * FROM PROC_GET_TERCERO_X_ASIENTO_MOD(900842);` → `Proveedor` / `CJ ELECTRICIDAD S.H.` / `RESULTADO = 1`.
- [ ] Webservice `PROC_GET_TERCERO_X_ASIENTO_MOD` creado o sincronizado en JK3.
- [ ] Sincronizados los formularios 1002011603 y 1111111530.
- [ ] Navegador con caché limpia (Ctrl+F5) y la consola de desarrollador (F12) abierta para ver errores.

| Dato de prueba | Valor |
|---|---|
| Factura del ticket | FACTURA A `A-0009-00017730`, fecha 16/11/2026, proveedor **CJ ELECTRICIDAD S.H.** |
| Su asiento de módulo | **900842** (sin contabilizar) |
| Asiento de venta (cliente) | **900824**, comprobante `A-0008-00000977`, cliente **ANTICIPAR COMPANIA DE SEGUROS S.A.** (contabilizado) |

## 1. Generador de asientos de compras (`abm/generadorAsientosCompras`)

| # | Paso | Resultado esperado | OK |
|---|---|---|---|
| 1.1 | Abrir el formulario. | Abre sin errores en la consola. | ☐ |
| 1.2 | Fechas 16/11/2026 a 16/11/2026, tipo de fecha "Comprobante", tildar FACTURA A, opción "Todos". Buscar. | Aparece `A-0009-00017730`. | ☐ |
| 1.3 | Mirar las columnas de la grilla. | Las columnas de estado (con asiento, balanceado, contabilizado, etc.) están al principio. Hay columnas **NIT** y **Proveedor**. | ☐ |
| 1.4 | Fila de `A-0009-00017730`. | Proveedor = **CJ ELECTRICIDAD S.H.**, NIT con el CUIT del proveedor. | ☐ |
| 1.5 | Ampliar el rango a todo noviembre y buscar. | **Todas** las filas tienen Proveedor y NIT cargados. | ☐ |
| 1.6 | Opción "Sin asiento" y buscar (si hay resultados). | Esas filas no muestran asiento (el ojo verde avisa "no posee un asiento contable"). Antes podían heredar el asiento de la fila de arriba. | ☐ |
| 1.7 | Clic en el ojo verde ("Ver Asiento") de `A-0009-00017730`. | Se abre Asientos Modulos con el asiento 900842 y muestra **Proveedor: CJ ELECTRICIDAD S.H.** (ver punto 2). | ☐ |
| 1.8 | Clic en el ojo azul ("Ver Comprobante"). | Se abre la impresión de la factura del proveedor. Si da error o sale vacío, anotar el mensaje. | ☐ |
| 1.9 | Seleccionar la fila y clic en "Imprimir Asiento". | **Conocido: sale vacío o falla en Flores** (los SPs del reporte de Flores no reciben `P_FILTRO`). Solo registrar qué pasa; no bloquea la prueba. | ☐ |
| 1.10 | Generar y eliminar asientos como siempre, con un comprobante sin asiento. | Funciona igual que antes. | ☐ |

## 2. Asientos Modulos (`abm/asientos_modulos`)

### 2.1 Proveedor / cliente del asiento

| # | Paso | Resultado esperado | OK |
|---|---|---|---|
| 2.1.1 | Abrir el asiento **900842** (desde el browser o desde el paso 1.7). | Se ven los campos de solo lectura **Proveedor: CJ ELECTRICIDAD S.H.** y su CUIT. | ☐ |
| 2.1.2 | Abrir el asiento **900824**. | Se ve **Cliente: ANTICIPAR COMPANIA DE SEGUROS S.A.** y su documento. | ☐ |
| 2.1.3 | Abrir un asiento de liquidación o manual, si existe. | Los campos aparecen vacíos, sin mensaje de error. | ☐ |
| 2.1.4 | Pulsar "Nuevo" (alta). | Los campos de proveedor y cliente **no** se muestran. | ☐ |
| 2.1.5 | Cargar una factura de gasto nueva desde `abm/facturaproveedor` y abrir "Asientos Modulos" desde ahí (el caso de la captura de Rosita). | Anotar si se ve el proveedor. **Punto sin verificar**: si no se ve, se abre un caso aparte y no bloquea la prueba. | ☐ |

### 2.2 Importes (cambio que viaja con esta versión)

Flores usa **coma decimal y no tiene separador de miles**. Hacer esta prueba sobre un **asiento nuevo de prueba** y borrarlo al final; no tocar el 900842.

| # | Paso | Resultado esperado | OK |
|---|---|---|---|
| 2.2.1 | Abrir un asiento existente con importes con decimales. | DEBE, HABER y los totales se ven con coma decimal (ej. `1234,50`). Diferencia = 0 si está balanceado. | ☐ |
| 2.2.2 | Alta: una línea DEBE `1234,50` y otra HABER `1234,50`. Guardar. | Guarda. Al reabrir, los importes son 1234,50. | ☐ |
| 2.2.3 | Modificar el DEBE a `1234.50` (con punto). Guardar. | Guarda como 1234,50. | ☐ |
| 2.2.4 | Modificar el DEBE a `1.500`. Guardar. | **No guarda**. Muestra "Importe inválido en el ítem N (DEBE)…" con el formato esperado. | ☐ |
| 2.2.5 | Modificar el DEBE a `1.234,50`. Guardar. | **No guarda**, con el mismo mensaje. | ☐ |
| 2.2.6 | Eliminar una línea y ver los totales. | Los totales no suman la línea eliminada y nunca muestran `NaN`. | ☐ |
| 2.2.7 | Abrir un asiento contabilizado (900824) e intentar modificarlo. | "El asiento está contabilizado y no puede ser modificado" (igual que antes). | ☐ |
| 2.2.8 | Centro de costos de una línea e impresión del asiento (botón imprimir del formulario). | Funcionan igual que antes. | ☐ |
| 2.2.9 | Eliminar el asiento de prueba. | Se elimina. | ☐ |

## 3. Cierre

- Si todo da OK (salvo 1.9, ya conocido): coordinar la publicación en producción. Antes, avisar a los usuarios del cambio en la carga de importes: decimales con coma y sin punto de miles.
- Si algo falla: anotar el paso, el mensaje y una captura de la consola (F12). Para volver atrás, usar `flores-75424-rollback.sql`, **después** de devolver los formularios a su versión anterior.
- Validar con Rosita los pasos 1.2–1.5 y 2.1.1/2.1.5, que son lo que pidió en el ticket.
