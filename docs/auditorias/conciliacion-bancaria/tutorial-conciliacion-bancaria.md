# Tutorial — Conciliación bancaria en JK3 (foco: formatos de cartola)

> **Para quién:** usuarios de tesorería y soporte que configuran formatos de cartola, importan
> cartolas y concilian. Describe cómo funciona el sistema **hoy** (relevado en DESARROLLO el
> 2026-11-18), incluidos los rodeos necesarios mientras no se corrijan los errores listados en
> [auditoria-conciliacion-bancaria.md](auditoria-conciliacion-bancaria.md).

---

## 0. El circuito en una mirada

| Paso | Formulario (menú) | Frecuencia | Qué se hace |
|---|---|---|---|
| 1 | **Formatos Cartolas Bancos** (`abm/formatos_cartolas_bancos`) | Una vez por banco / tipo de archivo | Se le "enseña" al sistema cómo leer el archivo que entrega el banco. |
| 2 | **Períodos de Conciliaciones Bancarias** (`abm/PeriodosConciliacionesBancarias`) | Una vez por cuenta y por mes | Se abre el período (fechas del extracto y saldo inicial). |
| 3 | **Importar Cartola** (`abm/ImportarCartola`) | Cada período | Se sube el archivo del banco y queda grabado como "movimientos de la cartola". |
| 4 | **Pre Conciliaciones** (`abm/PreConciliaciones`) | Cada período | Se cruzan los movimientos de la cartola contra los movimientos de fondos del sistema y se confirma la conciliación. |

El 90 % de los problemas aparece en el paso 3, pero la causa casi siempre está en el paso 1: un
formato mal configurado no da error al guardarse, da error (o datos incorrectos) recién al importar.

---

## 1. Antes de empezar

1. **El banco y la cuenta de fondos tienen que existir** y la cuenta tiene que estar asociada a ese banco.
2. **Requisito oculto (versiones anteriores al 2026-11-18):** en *Importar Cartola* el combo
   **"Formato Importa"** solo se carga si en la ficha del banco está informado el dato **"Formato de
   importación"** (`BANCOS.FORMATO_IMPORTACION`). Ya está corregido en DESARROLLO; en una base que
   todavía no tenga la corrección, si el combo queda vacío, pedirle a soporte que complete ese dato del
   banco con cualquier valor (por ejemplo, el nombre del banco). Ver hallazgo **I-01** de la auditoría.
3. Tener **una cartola real de ejemplo** del banco, en texto delimitado (CSV o TXT con separador).
   Los archivos Excel (`.xls`/`.xlsx`) **no se pueden importar** aunque el formato permita elegir
   "Xls": hay que guardarlos antes como CSV.
4. Los archivos de **ancho fijo** (cada dato en posiciones fijas, sin separador; típico de TXT de
   BCI, Banco de Chile o Santander) **no se pueden leer con un formato configurable**. Esos bancos
   usan los lectores programados a medida (ver §4.3).

---

## 2. Paso 1 — Configurar el formato de cartola

### 2.1 Mirar el archivo antes de configurar

Abrir el archivo con el **Bloc de notas** (no con Excel: Excel oculta el separador real, los ceros a
la izquierda y el formato original de fechas e importes) y anotar:

| Pregunta | Ejemplo |
|---|---|
| ¿Qué carácter separa las columnas? | `;` |
| ¿Cuántas líneas hay antes del primer movimiento (títulos, datos de la cuenta, encabezado)? | 1 |
| ¿El texto viene entre comillas? | `"Pago proveedor"` |
| ¿En qué orden están las columnas? | Fecha, Descripción, Documento, Cargo, Abono, Saldo |
| ¿Cómo vienen las fechas? | `05/01/2026` |
| ¿Cómo vienen los importes? | `1.234.567,50` (miles con punto, decimal con coma) |
| ¿Cómo se distingue un débito de un crédito? | Dos columnas (Cargo / Abono) |
| ¿Hay celdas vacías? | Sí: en cada fila, Cargo **o** Abono viene vacío |

Los totales, notas o resúmenes que el banco pone **al final** del archivo no hace falta quitarlos: el
sistema ignora lo que viene después de la última línea con fecha (ver §4.1).

Ejemplo de archivo (se usa en todo el tutorial):

```text
Fecha;Descripcion;Documento;Cargo;Abono;Saldo
05/01/2026;Transferencia recibida;123;;150000;1150000
06/01/2026;Pago proveedor;124;50000;;1100000
```

### 2.2 Cabecera del formato

| Campo en pantalla | Qué poner | ¿El sistema lo usa al importar? |
|---|---|---|
| **Formato** | Nombre descriptivo: `ITAU - CSV movimientos web`. | Solo como nombre. |
| **Tipo de archivo (informativo)** | Csv / Txt. | **No.** Es informativo. "Xls" no funciona (ver §1). |
| **Banco** (obligatorio) | El banco de la cuenta. | Sí: el combo de Importar Cartola muestra solo los formatos del banco de la cuenta. |
| **Líneas de encabezado a saltar** | Cantidad de líneas **no vacías** antes del primer movimiento (títulos + encabezado). | Sí. Las líneas en blanco no cuentan. |
| **Separador de columnas** (obligatorio) | El separador de columnas (`;`, `,`, `|`, tabulador no soportado). Un solo carácter. | Sí. |
| **Caracteres a quitar al inicio de cada línea** | Normalmente 0. | Sí. |
| **Caracteres a quitar al final de cada línea** | Por ejemplo `1` si cada línea termina con un `;` sobrante. | Sí. |
| **Comillas que encierran los textos** | Normalmente `"`. | Sí, pero solo **quita** las comillas de los extremos. Si un texto entre comillas contiene el separador (`"Pago; cuota 3"`), la celda se parte igual y las columnas se corren. |

Desde el 2026-11-18 (change `dreg-formatos-cartola-abm-entendible`), al guardar el sistema valida el
formato completo y muestra **todos los problemas juntos**, indicando la fila de cada uno. Las reglas
están en §2.3 y §2.5.

### 2.3 Detalle del formato (grilla): una fila por cada columna del archivo que se quiere importar

| Columna de la grilla | Qué poner | ¿Se usa? |
|---|---|---|
| **Fila** | Se completa sola (1, 2, 3…). | Solo para ordenar la grilla. |
| **Columna del archivo (1 = primera)** | **Posición de la columna en el archivo.** Al agregar una fila se propone igual al número de fila; corregirla si el archivo tiene columnas que no se importan. | **Sí (clave).** Obligatoria y sin repetir: si no, no deja guardar. |
| **Dato que contiene** | A qué dato va la columna, elegido de la lista con su descripción (§2.4). Se puede buscar por código o por palabra ("operación"). Si una columna del archivo no interesa, no se carga fila para ella. | **Sí.** Cada dato va una sola vez. |
| **Tipo de dato (automático)** | **Se completa solo** al elegir el dato: Fecha, Numérico, Entero o Caracter. | Sí. Habilita solo los campos que corresponden a ese tipo. |
| **Si el importe viene negativo, tratarlo como** | Desplegable Débito (`DEBE`) / Crédito (`HABER`). Solo en la columna de importe con signo (caso B). | Sí. |
| **Formato Fecha** | Orden de día, mes y año, con un ejemplo (`DMA · día/mes/año (05/01/2026)`), **tal como queda el archivo al importar** (ver §2.6). | Sí (solo con tipo Fecha). |
| **Separador Fecha** | El carácter entre día, mes y año (`/` o `-`). | Sí. **Obligatorio en la fila `FECHA`.** |
| **Separador decimal** | `,` o `.` (ver §2.7). | Sí. **Obligatorio en las filas de importe**, aunque el banco no use decimales. |
| **Separador Miles** | `.` o `,` (o vacío si no hay). | Sí. |
| **Guardar el importe sin signo** | Tildar si los importes vienen con signo (caso B). | Sí. |
| **Código de débito (cargo) / Código de crédito (abono)** | Solo para el caso C (columna de tipo de movimiento). | Sí, con reglas especiales (§2.5). |

Las columnas Desde / Hasta Caracter y Usa Multiplicador / Multiplicador ya no se muestran: el
sistema no las usa.

### 2.4 Campos de referencia que conviene usar

| Campo de referencia | Para qué | Notas |
|---|---|---|
| `FECHA` | Fecha del movimiento. | **Imprescindible.** Tipo `Fecha`. |
| `DEBE` | Columna de **débitos / cargos del banco** (plata que sale de la cuenta). | Tipo `Numérico`. Ver §2.5. |
| `HABER` | Columna de **créditos / abonos del banco** (plata que entra). | Tipo `Numérico`. Ver §2.5. |
| `CONCEPTO` | Descripción del movimiento. | **Hoy el texto no puede superar 20 caracteres**: si una sola fila supera ese largo, falla toda la importación (hallazgo **F-02**). Recortar la columna en el archivo (§2.8). |
| `COD_MOVIMIENTO_BANCO` | Número de operación / documento del banco. | **Es la única referencia que usa la conciliación automática** (ver §2.9). Se muestra como "Mov. Banco". |
| `SERIAL` | Otro número de documento, si el archivo trae dos. | Solo se muestra (columna "Nro. Cheque" de la Pre Conciliación); no se usa para cruzar. |
| `TIPO_MOVIMIENTO` | Columna que dice si es cargo o abono (caso C). | Ver §2.5. |
| `CUENTA_CORRIENTE`, `NUMERO_FOLIO`, `CODIGO_BANCO`, `CODIGO_SUCURSAL` | Datos informativos. | Se guardan. |

Desde el 2026-11-18 la lista ya no ofrece `COD_CARTOLA_BANCO`, `COD_CARTOLA_IMPORTADA`,
`COD_CONCILIACION_BANCARIA`, `ESTADO`, `COD_USUARIO`, `FECHA_CREACION`, `VALOR_DEBE`, `VALOR_HABER`
ni `NRO_CARTOLA`, que se pisaban o rompían la importación. Si un formato viejo tiene alguno, no deja
guardarlo hasta cambiarlo. Los datos marcados en su descripción como "no llega a la conciliación"
(`NRO_COMPROBANTE`, `NRO_CHEQUE`, `NRO_CUPON`, `NUMERO_DOCUMENTO`, `GLOSA`, `SALDO`, …) se guardan en la
tabla intermedia pero **no se copian a la cartola definitiva**. Para que un número de documento
llegue a la conciliación, hay que mapearlo como `COD_MOVIMIENTO_BANCO` (hallazgo **F-12**).

### 2.5 Cómo indicar débitos y créditos (lo que más confunde)

**Regla:** en el formato se habla **en el idioma de la cartola del banco**:
`DEBE` = débito/cargo del banco (sale plata), `HABER` = crédito/abono del banco (entra plata).
Internamente el sistema lo guarda en la óptica contable de la empresa (un abono del banco es un
**Debe** en la cuenta de fondos y un cargo es un **Haber**). En la grilla "Movimiento Banco" de la
Pre Conciliación, desde el 2026-11-18 cada línea se muestra otra vez en la óptica del banco: un
abono aparece como **"Haber"** (en rojo) y un cargo como **"Debe"**, igual que en la cartola. En el
modal "Ver conciliados" todavía se ve en óptica empresa. Esto es correcto; no hay que "corregirlo"
invirtiendo el formato.

#### Caso A — Dos columnas (Cargo y Abono)

| Nº Columna | Tipo de dato | Campo de referencia | Formato fecha | Sep. fecha | Sep. decimal | Sep. miles |
|---|---|---|---|---|---|---|
| 1 | Fecha | FECHA | DMA | `/` | | |
| 2 | Caracter | CONCEPTO | | | | |
| 3 | Caracter | COD_MOVIMIENTO_BANCO | | | | |
| 4 | Numérico | DEBE | | | `,` | `.` |
| 5 | Numérico | HABER | | | `,` | `.` |

> ⚠️ **Celdas vacías — rodeo obligatorio hoy.** Si una celda viene vacía, el sistema no la cuenta
> y **todas las columnas siguientes se corren una posición** (hallazgo **F-01**). Con el archivo de
> ejemplo, el abono de 150.000 de la primera fila se graba como **cargo**, y el saldo de la columna
> 6 se graba como un abono de 1.150.000. **Antes de importar, completar con `0` todas las celdas
> vacías** (en Excel: seleccionar el rango → *Buscar y seleccionar* → *Ir a especial* → *Celdas en
> blanco* → escribir `0` → Ctrl+Enter). Lo mismo para columnas de texto vacías (completar con `-`).

#### Caso B — Una sola columna de importe con signo (`-50000` cargo, `150000` abono)

| Columna del archivo | Dato que contiene | Si el importe viene negativo, tratarlo como | Guardar el importe sin signo |
|---|---|---|---|
| 4 | **HABER** (crédito) | **DEBE** (débito) | ✔ |

Se lee así: "el importe es un crédito; si viene negativo, tratarlo como débito". **Tildar "Guardar el
importe sin signo"**: sin eso el cargo se guarda con signo negativo y los totales de la conciliación
dan mal. Al guardar, el sistema rechaza un "negativo" igual a la propia columna o puesto en una
columna que no es de importe.
Los negativos entre paréntesis `(50.000)` **pierden el signo** y los negativos con el signo al
final `50.000-` **hacen fallar** la importación (hallazgo **F-06**): convertirlos a `-50000` antes.

#### Caso C — Una columna de importe + una columna de tipo (`C` = cargo, `A` = abono)

| Columna del archivo | Dato que contiene | Código de crédito (abono) | Código de débito (cargo) |
|---|---|---|---|
| 4 | **HABER** (crédito) | `A` | `C` |
| 5 | TIPO_MOVIMIENTO | `A` | `C` |

Se lee así: "todo importe es un crédito, salvo las filas cuyo tipo sea el código de débito".
Reglas (hallazgos **F-07** y **F-08**):

1. La columna de importe se configura como **`HABER`** (crédito) y no debe haber una fila `DEBE`. Si
   se configura como `DEBE`, los cargos quedan en cero; desde el 2026-11-18 el sistema no deja guardar
   ese caso.
2. Los códigos se cargan en la fila `TIPO_MOVIMIENTO`, ambos obligatorios y distintos.
3. **Rodeo hasta el paso 2 (importación):** repetir los mismos códigos en **todas** las filas del
   detalle, porque la importación todavía toma el valor de la última columna que procesa en cada
   línea.

La comparación es exacta (mayúsculas/minúsculas y espacios internos cuentan).

### 2.6 Fechas

1. Elegir **Tipo de dato = Fecha** y **siempre completar "Separador Fecha"**. Si se deja vacío, el
   sistema exige fechas con ceros (`05012026`) y, como la pantalla de importación les saca los
   ceros a las fechas de archivos con `;`, la importación falla con
   `Conversion error from string "20/51/26"` (hallazgos **F-04** y **F-05**).
2. **Archivos separados por `;`**: la pantalla de importación **reescribe las fechas antes de
   enviarlas**: `2026-01-05`, `2026-01-05 10:22:33` y `05/01/2026` pasan a `5/1/2026`. Por lo tanto,
   en archivos con `;` configurar **siempre `DMA` con separador `/`**, aunque el archivo muestre
   fechas con guiones o año primero.
3. **Archivos con otro separador** (`,`, `|`): la fecha llega tal cual; configurar el orden y el
   separador que se ven en el Bloc de notas (`2026-01-05` → `AMD` con `-`).
4. Fechas con hora (`05/01/2026 10:22`) **no se soportan**, salvo el caso ISO del punto 2: quitar la
   hora en el archivo.

### 2.7 Importes

- **Completar siempre el separador decimal** si los importes tienen decimales. Si queda vacío, el
  decimal se descarta y el importe se multiplica: `1.234,50` se graba como `123450` (hallazgo **F-06**).
- El separador de miles puede quedar vacío: el sistema descarta cualquier carácter que no sea dígito,
  signo o separador configurado (por eso `$ 1.234` funciona).
- El importe máximo por línea es **999.999.999,999**: un importe mayor hace fallar la importación
  (relevante en pesos colombianos; hallazgo **F-17**).

### 2.8 Preparar el archivo

- **Excel** (`.xls` o `.xlsx`): se sube tal cual, sin convertirlo (ver §2.10).
- **CSV o TXT**: se sube como lo da el banco; se lee bien en UTF-8 y en ANSI. Las celdas vacías y las
  descripciones largas ya no hace falta corregirlas (F-01 y F-02 resueltos en el paso 3).
- Sigue vigente: en un CSV, no dejar textos con el separador adentro (`"Pago; cuota 3"`) —
  **F-14**. En un Excel no pasa: el lector reemplaza el separador dentro de un texto por una coma.
- Las filas sin fecha (totales o notas al pie) no hace falta borrarlas: si el formato tiene columna
  de fecha, se ignoran y la vista previa dice cuántas son.

### 2.9 Qué datos del formato importan para conciliar

La conciliación automática (§5) solo mira estos datos de la cartola:

| Dato | Cómo lo usa | Si viene mal |
|---|---|---|
| **Importe y lado** (`DEBE`/`HABER`) | Tiene que ser **exactamente igual** al del movimiento del sistema y del mismo lado (abono del banco ↔ ingreso; cargo ↔ egreso). Sin tolerancia de centavos. | Con el lado invertido o con signo negativo guardado, **no concilia nada** y no avisa. |
| **Fecha** (`FECHA`) | Para la mayoría de los bancos, el cruce es por **fecha exacta + importe**. Sin tolerancia de días. | Una fecha leída al revés (día/mes) o un movimiento que el banco registra un día después queda pendiente y hay que conciliarlo a mano. |
| **Referencia** (`COD_MOVIMIENTO_BANCO`) | Para **ingresos**: se compara con los últimos 6 dígitos del cupón de tarjeta o con la serie del comprobante de fondos. Para **egresos**: solo en bancos con lector "Banco de Chile", contra el N° de cheque. | Vacía: los ingresos con cupón de tarjeta **no se concilian** (no hay plan B); el resto cae a fecha + importe. Con ceros o prefijos distintos no coincide. |

Los demás campos (`SERIAL`, `CONCEPTO`, sucursal, etc.) solo se muestran. Si la moneda de la cuenta
no es la local, el cruce automático no funciona (compara contra el importe en moneda local).

### 2.10 Formato para un Excel (`.xls` / `.xlsx`)

El Excel se convierte en el servidor (Función Externa `LEER_EXCEL_CARTOLA`) antes de aplicarle el
formato, así que se configura igual que un CSV con estas reglas:

| Dato del formato | Qué poner para un Excel |
|---|---|
| **Columna del archivo** | 1 = columna A, 2 = B, etc. Cuentan también las columnas vacías. |
| **Separador de columnas** | Cualquiera (por ejemplo `;`): el lector lo usa al convertir. |
| **Líneas de encabezado a saltar** | Las filas de títulos y datos de la cuenta de la planilla, sin contar filas vacías. |
| **Fecha** | Si la celda es una **fecha de Excel** (alineada a la derecha): formato `DMA` y separador `/`, el lector la entrega como `dd/mm/aaaa`. Si es **texto**: llega tal cual (por ejemplo `02/11/26`) y se configura como se ve. |
| **Importes** | Si la celda es un **número de Excel**: separador decimal `.` y sin miles, el lector entrega `1234.5` aunque la planilla muestre `1.234,50`. Si es **texto** (frecuente en extractos bancarios): llega tal cual (`-394.659`) y se configuran los separadores que se ven (decimal `,`, miles `.`). |
| **Tipo de archivo** | `Xls` (es informativo; la pantalla reconoce el Excel por su contenido). |

Se lee solo la **primera hoja visible**. Una fórmula se lee por su último valor calculado. Los
registros que la planilla trae después del detalle (totales, notas) se ignoran (ver §4.1).

---

## 3. Paso 2 — Abrir el período de conciliación

Formulario **Períodos de Conciliaciones Bancarias**. Arriba hay una **guía rápida** plegable con un
ejemplo de período mensual. La pantalla está dividida en cuatro secciones numeradas; en la primera se
ve el estado del período (**Nuevo**, **Abierto** o **Cerrado el dd/mm/aaaa · saldo final**).

| Sección | Campo | Qué poner |
|---|---|---|
| 1. Cuenta | **Cuenta bancaria** *(obligatorio)* | La cuenta de fondos. Al elegirla se muestra el **Banco**. |
| 2. Extracto del banco | **Desde / Hasta (fecha inicial / final del extracto)** *(obligatorios)* | Las fechas que cubre el extracto o cartola del banco (normalmente el mes). |
| 2. Extracto del banco | **Saldo inicial según el extracto** *(obligatorio)* | El saldo inicial del extracto. Si la cuenta está en sobregiro, con signo menos. |
| 3. Movimientos del sistema a conciliar | **Desde / Hasta (movimientos del sistema)** *(Hasta obligatorio)* | Rango de los **movimientos de fondos del sistema** que la Pre Conciliación trae para cruzar (normalmente desde el movimiento no conciliado más antiguo hasta el fin del extracto). El "Hasta" se completa solo con el fin del extracto si está vacío. Los ya conciliados en cualquier período no vuelven a aparecer. |
| 4. Opción avanzada | **Saldo final solo con la cartola importada** | Dejar sin marcar salvo indicación de soporte. Sin marcar, el saldo final de la cartola suma lo importado y los movimientos ya confirmados del período; marcada, solo lo importado. |

Al guardar, el sistema valida y muestra **todos los problemas juntos** (`PROC_VAL_PERIODO_CONCILIACION`):

- Fecha "desde" posterior a "hasta", en el extracto o en los movimientos del sistema.
- **Extracto superpuesto** con otro período de la misma cuenta (por ejemplo, uno anual y otro
  mensual): indica el número y las fechas del otro período. Los superpuestos que ya existían no se
  modifican, pero no se pueden volver a guardar sin corregir las fechas.
- **Período cerrado**: no se puede modificar.

Un período **cerrado** ya no aparece para importar.

---

## 4. Paso 3 — Importar la cartola

Formulario **Importar Cartola**. Arriba hay una **guía rápida** plegable. La pantalla tiene tres
secciones:

1. **Cuenta y período**: elegir la **Cuenta bancaria** y el **Período a conciliar** (solo aparecen
   los períodos abiertos de esa cuenta).
2. **Archivo del banco**: elegir el **Formato del banco** y el **Archivo de la cartola** (CSV o TXT en
   UTF-8 o ANSI, o Excel `.xls`/`.xlsx` tal cual; máximo 4 MB). El nombre aparece en "Archivo
   elegido". Un Excel se convierte al pedir la vista previa o importar, con el formato elegido en ese
   momento.
3. **Revisar e importar**:
   - **Vista previa** lee el archivo con el formato **sin grabar nada** y muestra las primeras 20
     líneas (fecha, descripción, débito/cargo, crédito/abono, Nº de operación, si está fuera del
     período) y los totales de movimientos, débitos y créditos. Compararlos con el extracto.
   - **Importar** graba la cartola. Si hay movimientos con fecha fuera del período, o el formato es de
     otro banco que la cuenta, avisa y pregunta antes de importar. Al terminar informa cuántos
     movimientos y los totales importados.

### 4.1 Qué hace el sistema al importar

- Si el período **ya tiene movimientos conciliados** o **está cerrado**, no importa y lo dice en un
  mensaje claro; no borra nada.
- Si no, **borra la cartola anterior del período y la reemplaza** por la nueva. Reimportar es seguro
  mientras no se haya conciliado nada.
- Toda la importación es "todo o nada": si una sola línea falla, no se graba ninguna. La vista previa
  muestra ese error antes de grabar.
- Una celda vacía (por ejemplo, el cargo de un abono) ocupa su columna: ya no corre el resto de la
  línea. Las descripciones largas se graban completas (la glosa corta queda con los primeros 20
  caracteres). Los códigos de débito y crédito alcanza con cargarlos en la fila del tipo de
  movimiento del formato.
- Si el formato tiene columna de fecha, las **líneas sin fecha** (totales, notas al pie) no se
  graban ni suman: la vista previa avisa cuántas se ignorarán y el mensaje final lo repite. Si
  ninguna línea tiene fecha, la vista previa pide revisar la columna de la fecha del formato.
- **Todo lo que viene después de la última línea con fecha válida se ignora**, tenga texto, importes
  o ambos (por ejemplo "Total de movimientos:" o una fila de totales): no hace falta borrarlo del
  archivo ni configurar nada en el formato, y se cuenta en el aviso de líneas ignoradas.
- Una **fecha con hora** (`02/11/2026 00:00:00`) se lee como la fecha.
- Una celda de fecha **no vacía e inválida entre líneas con fecha válida** corta la lectura con un
  mensaje que indica la línea y el valor (`Línea 57: la fecha "xx/yy" no tiene el formato del
  archivo`), y no se graba nada. Una celda de fecha vacía en medio se sigue ignorando.
- **Límite:** un formato sin columna de fecha no puede reconocer el pie: lee todas las líneas. Y un
  pie que traiga una fecha válida ("Saldo al 30/11/2021") se tomaría como un movimiento.

### 4.2 Qué conviene revisar a mano

- Que la cuenta del archivo sea la cuenta elegida: no se controla (**F-17**).
- Si se presiona **Importar sin elegir formato**, pide elegirlo (salvo los clientes con lector
  programado, ver §4.3). Con un Excel siempre pide el formato: el lector programado no lee Excel.

### 4.3 Bancos con lector programado (sin formato)

Para algunos clientes (precompiladores `PRJ_PROMED` y `PRJ_AMSA`) se ve además una grilla y el botón
**"Precarga Catola"**: es el lector antiguo, programado a medida para Banco BCI, Banco de Chile,
Santander, Banco Estado, Banco Bogotá, BBVA, Caja Social, Davivienda y Bancolombia según el dato
"Formato de importación" del banco. Flujo: elegir cuenta y período **sin elegir formato** →
"Precarga Catola" (muestra las líneas y los totales) → "Grabar". Reimportar el mismo archivo con
este camino **duplica** los movimientos (**I-03**).

---

## 5. Paso 4 — Pre Conciliación

Formulario **Pre Conciliaciones** (título en pantalla: "Conciliaciones Bancarias JK3"). Desde el
cambio `dreg-preconciliacion-entendible` (2026-11-20) tiene una guía propia arriba ("Ver guía") y
cuatro secciones numeradas. **Ya no hay paso "Guardar"**: todo lo que se concilia queda guardado al
instante y se corrige con **Desconciliar**.

### 5.1 Sección 1 — Cuenta y período

1. Elegir **Cuenta bancaria** y después **Período** (solo aparecen los abiertos).
2. Debajo aparece el estado del período: abierto o cerrado, fechas del extracto y de pendientes,
   cuántas líneas del banco están conciliadas y cuántos movimientos del sistema.
3. **Tolerancia en días (cruce por fecha)**: cuántos días de diferencia admite el cruce automático por
   importe entre la fecha del sistema y la del banco. Es **por cuenta** (por defecto 3; de 0 a 15) y se
   cambia con **Cambiar tolerancia**. Se usa en la próxima conciliación automática.
4. Si el período tiene conciliaciones de antes que quedaron "sin guardar" (el paso Guardar anterior),
   aparece un aviso y el botón **Confirmar conciliaciones anteriores**.
5. En un período cerrado los botones de conciliar quedan deshabilitados.

### 5.2 Sección 2 — Traer pendientes y conciliar

**Traer pendientes y conciliar** arma las listas de pendientes (sistema y banco) y concilia solo lo
inequívoco, en dos pasadas:

1. **Por número de operación**: el número de operación del banco (sin ceros a la izquierda) coincide
   con la serie del movimiento, el número de cheque o los últimos 6 dígitos del cupón, con el mismo
   importe y del mismo lado.
2. **Por importe y fecha**: mismo importe y mismo lado, con fecha dentro de la tolerancia, solo si la
   pareja es **única en los dos sentidos** (un movimiento del sistema y una línea del banco que se
   eligen mutuamente).

Una línea del banco se usa **una sola vez**. El resultado se resume en pantalla: cuántos se
conciliaron por cada vía, cuántos quedan sin conciliar de cada lado y cuántas sugerencias hay. No
depende del formato de importación del banco.

### 5.3 Sección 3 — Pendientes, sugerencias y conciliación manual

- **Sistema (sin conciliar)** a la izquierda y **Banco (sin conciliar)** a la derecha. El tipo se
  muestra como *Ingreso (Debe)* / *Egreso (Haber)* en el sistema y *Cargo (Debe)* / *Abono (Haber)*
  en el banco. Un ingreso del sistema se concilia con un abono del banco, y un egreso con un cargo.
- **Sugerencia (★)**: lo que el automático no se animó a conciliar solo (misma plata y lado, fecha
  cercana, pero con más de un candidato) aparece marcado con una estrella y los días de diferencia.
  **Marcar sugeridas** tilda los pares; revisarlos y confirmar con **Conciliar sugerencias marcadas**.
  Si una línea ya fue usada por otra sugerencia, se informa como omitida.
- **Manual**: tildar movimientos del sistema y del banco; debajo se ven los totales y la
  **Diferencia**, que debe ser **cero** (PRJ_AREVALO conserva su tolerancia histórica de 0,10).
  Se permite uno contra uno, uno contra varios o varios contra uno (no varios contra varios). Luego
  **Conciliar selección**.

### 5.4 Sección 4 — Conciliados, desconciliar e imprimir

1. Abajo se ven los conciliados del período (sistema y banco) en la misma pantalla.
2. El ícono de **papelera** desconcilia ese vínculo; el movimiento vuelve a la lista de pendientes.
   En un período cerrado no se puede desconciliar.
3. **Imprimir conciliación** emite el reporte *ConciliacionBancaria*; el check **Incluir conciliados
   en el reporte** agrega lo conciliado.
4. Se eliminó "Eliminar todo". Para rehacer, desconciliar los vínculos que sobren.

El cierre del período (usuario, fecha y saldo final exigiendo cuadre) y el reporte de conciliación
son un cambio posterior; hoy el cierre no está en estos cuatro formularios.

---

## 6. Diagnóstico rápido

| Síntoma | Causa probable | Qué hacer |
|---|---|---|
| El combo "Formato Importa" está vacío. | El banco no tiene "Formato de importación" (§1), o el formato no tiene banco, o es de otro banco. | Completar el dato del banco; revisar el banco del formato. |
| Grabar no hace nada, sin mensaje. | No se eligió formato. | Elegir formato. |
| `string right truncation, expected length 20` | Alguna descripción supera 20 caracteres (F-02). | Recortar la columna de descripción (§2.8). |
| `Conversion error from string "…/…/…"` | Separador de fecha vacío o formato de fecha que no coincide (§2.6). | Separador `/` y `DMA` en archivos con `;`. |
| `Conversion error` con un texto (por ejemplo, el título de una columna). | "Filas a excluir" no cubre el encabezado, o una columna de texto está mapeada como Numérico/Fecha, o las columnas se corrieron por una celda vacía. | Revisar filas a excluir, tipos de dato y celdas vacías. |
| `multiple rows in singleton select` | Dos filas del detalle con la misma columna del archivo (F-13). Desde el 2026-11-18 el formato ya no se puede guardar así. | Dejar un solo detalle por columna. |
| Al guardar el formato aparece una lista de "Fila n: …". | La validación del formato encontró problemas (§2.2). | Corregir cada fila indicada y volver a guardar. |
| Abonos que aparecen como cargos, saldos que aparecen como movimientos. | Celdas vacías que corren las columnas (F-01). | Completar vacíos con 0. |
| Importes 100 veces más grandes. | Separador decimal vacío (F-06). | Completar el separador decimal. |
| Todos los movimientos del mismo lado. | Caso C mal configurado (F-07/F-08). | Importe como `HABER`; "Código de débito" = código de cargo; mismos códigos en todas las filas hasta el paso 2. |
| `Arithmetic exception, numeric overflow` | Importe mayor a 999.999.999,999 (F-17). | Informar a soporte. |
| Acentos raros (`Ã©`). | Archivo guardado en UTF-8 (F-15). | Guardar como CSV ANSI. |
| `Conversion error from string "El período ya tiene…"` | El período ya tiene movimientos conciliados (F-09). | Desconciliar antes de reimportar, o usar otro período. |
| La conciliación automática no concilia nada. | Lado Debe/Haber invertido en el formato, importes con signo sin "valor absoluto", fechas mal leídas o cuenta en moneda extranjera (§2.9). | Comparar una línea de la grilla "Movimiento Banco" con el movimiento del sistema equivalente: importe, lado y fecha. |
| Concilia ingresos pero no egresos. | Los egresos se cruzan solo por fecha exacta (salvo Banco de Chile con cheque). | Conciliar a mano los que el banco registra otro día. |
| "Ocurrió un error al conciliar los datos" al conciliar a mano. | En bases sin la actualización del 2026-11-18, faltan procedimientos (PC-01). | Reportar a soporte. |
| "Los tipos de saldo no deben ser iguales." | Regla de la pantalla manual (PC-03). | Reportar a soporte con el ejemplo. |
| El modal "Ver conciliados" muestra solo el lado banco. | En bases sin la actualización del 2026-11-18, el webservice falla (PC-02). | Reportar a soporte. |

---

## 7. Checklist para dar de alta un formato nuevo

- [ ] Abrí el archivo con el Bloc de notas y anoté separador, líneas de encabezado, orden de columnas, formato de fechas e importes.
- [ ] Cabecera: banco, separador de columnas y líneas de encabezado a saltar completos.
- [ ] Una fila de detalle por columna a importar, con **Columna del archivo** correcta y sin repetir.
- [ ] `FECHA` con **separador de fecha** completo (`DMA` + `/` si el archivo usa `;`); el tipo se completa solo.
- [ ] Importes con **separador decimal** completo.
- [ ] Débitos/créditos configurados según el caso A, B o C (§2.5).
- [ ] Número de operación del banco mapeado a `COD_MOVIMIENTO_BANCO` (§2.9).
- [ ] El formato se guardó sin mensajes de validación.
- [ ] Probé la importación en un período de prueba y comparé cantidad de movimientos y totales contra la cartola del banco.
