# Auditoría — Circuito de conciliación bancaria (JK3)

> **Alcance:** `abm/formatos_cartolas_bancos` (100841252), `abm/PeriodosConciliacionesBancarias`
> (1111210214), `abm/ImportarCartola` (1111210215) y `abm/PreConciliaciones` (1111210218), con sus
> eventos JS, webservices, stored procedures, triggers y tablas.
> **Foco:** formatos de cartola (configuración + importación con formato).
> **Base relevada:** DESARROLLO, 2026-11-18. Solo lectura: no se modificó ningún objeto.
> No había bases de clientes registradas en `firebird-clientes`, así que los datos de uso real son
> los de DESARROLLO (mayormente de prueba).
> **Guía de uso:** [tutorial-conciliacion-bancaria.md](tutorial-conciliacion-bancaria.md).

---

## 1. Resumen ejecutivo

La importación con **formato configurable** (`PROC_IMPORT_CARTOLA`, tarea D-6617) no funciona con
el layout de cartola más común (columnas Cargo/Abono separadas y descripciones de más de 20
caracteres) por dos errores del SP, y su configuración tiene trampas que la pantalla no advierte.
Eso explica que "los formatos" sean el principal problema del circuito. A eso se suma que, en
DESARROLLO, la Pre Conciliación tiene la conciliación manual y el modal de conciliados rotos, y que
su cruce automático solo usa importe exacto, fecha exacta y `COD_MOVIMIENTO_BANCO`, con reglas que
dependen del lector antiguo del banco.

| # | Hallazgo | Severidad | Efecto para el usuario |
|---|---|---|---|
| F-01 | Una celda vacía no avanza el contador de columna (`CONTINUE` antes de `IDX = IDX + 1`). | **Crítica** | Con Cargo/Abono separados, los abonos se graban como cargos y el saldo se graba como movimiento. Datos falsos sin error. |
| F-02 | `CONCEPTO` (hasta 100) se inserta en `CARTOLAS_BANCOS.GLOSA` `VARCHAR(20)`. | **Crítica** | Cualquier descripción de más de 20 caracteres aborta toda la importación (`string right truncation`). |
| I-01 | El combo de formatos solo se carga si `BANCOS.FORMATO_IMPORTACION` no es nulo (dato del lector antiguo). | **Alta** | El formato existe pero no aparece. En DESARROLLO, los 3 bancos con formatos tienen ese dato en NULL. |
| F-04/F-05 | El JS reescribe las fechas (`5/1/2026`) y asume `;`; un separador de fecha vacío activa un modo posicional que exige ceros. | **Alta** | `Conversion error from string "20/51/26"` o la necesidad de configurar `DMA` + `/` aunque el archivo diga `AAAA-MM-DD`. |
| F-06 | Separador decimal vacío descarta el decimal; signo entre paréntesis se pierde; signo final rompe. | **Alta** | Importes ×100 o con signo cambiado, sin error. |
| F-07/F-08 | Convención Debe/Haber invertida y no documentada; `VALOR_HABER` usa la convención opuesta; `VALOR_DEBE/HABER` se toman de la última columna procesada. | **Alta** | Formatos con columna de tipo (C/A) que cargan todo de un lado. |
| I-02 | "Grabar" sin formato no hace nada (salvo PROMED/AMSA). | **Alta** | Silencio total; el usuario cree que importó. |
| F-12 | Varios campos mapeables no llegan a `CARTOLAS_BANCOS` (`NRO_CHEQUE`, `NRO_COMPROBANTE`, `NUMERO_DOCUMENTO`…). | Media | Se configuran sin efecto en la conciliación. |
| F-16 | Sin vista previa, sin conteo ni totales en el camino con formato. | Media | Los errores se descubren recién en la Pre Conciliación. |
| P-01 | Sin control de superposición de períodos (17 pares superpuestos en DESARROLLO). | Media | Movimientos que entran en dos períodos. |
| PC-01 | 4 SP llamados por la Pre Conciliación no existen en DESARROLLO (`PROC_SET_SEMI_CONCILI_BANCARIA`, `PROC_SET_SEMI_CONCILI_CARTOLA`, `PROC_GRABAR_REL_CARTOLA`, `PROC_ELIMINAR_CONCILIADOS`). | **Crítica** | Conciliación manual y "Eliminar" no funcionan. |
| PC-02 | El webservice `PROC_CONCILIACION_CARTOLAS_CONC` pide `P.UNIDADES`, columna que el SP no devuelve. | **Crítica** | El modal "Ver conciliados" no carga el lado sistema. |
| PC-03 | La validación manual rechaza pares del mismo tipo de saldo (lo que el automático concilia) y suma sistema/banco con convenciones distintas. | **Alta** | No se pueden conciliar egresos a mano (a confirmar en pantalla). |
| PC-04 | 6 de 10 ramas del automático no filtran líneas de cartola ya usadas (`SEL_TEMPORAL`). | **Alta** | Dos movimientos ligados a la misma línea de cartola. |
| PC-06 | La estrategia de cruce de egresos depende de `BANCOS.FORMATO_IMPORTACION`; Estado/BCI usan `NUMERO_DOCUMENTO`, que la importación con formato no graba. | **Alta** | Formato y cruce desacoplados. |

> **Actualización 2026-11-18:** se sincronizaron 14 procedimientos desde FUTURO64 a DESARROLLO.
> Quedan resueltos en DESARROLLO I-01, PC-01 y PC-02, y cambia la etiqueta Debe/Haber de la cartola
> en la Pre Conciliación. Ver §9.

Recomendación principal: confirmar en un cliente si existen los SP de PC-01; después, un change de
OpenSpec corto para corregir F-01, F-02, F-09, I-01 e I-02 (SQL y JS acotados), seguido de uno de
"validación y vista previa del formato" (F-04…F-08, F-13, F-16, A-03) y otro de reglas de cruce de la
Pre Conciliación (PC-03…PC-06). Ver §8.

---

## 2. Mapa del circuito

```mermaid
flowchart TD
    subgraph CFG[Configuración]
        F[abm/formatos_cartolas_bancos<br/>FORMATOS_CARTOLAS_BANCOS<br/>DET_FORMATOS_CARTOLAS_BANCOS]
        B[(BANCOS.FORMATO_IMPORTACION<br/>lector antiguo por banco)]
    end
    P[abm/PeriodosConciliacionesBancarias<br/>CONCILIACIONES_BANCARIAS]
    subgraph IMP[abm/ImportarCartola]
        J[JS: FileReader + atob<br/>limpiarCsv]
        N[PROC_IMPORT_CARTOLA<br/>camino con formato]
        L1[PROC_IMP_CSV_CARTOLA<br/>CARTOLAS_IMPORTADAS]
        L2[PROC_GRABAR_SEMI_CARTOLAS<br/>PROC_GRABAR_CARTOLAS<br/>camino antiguo]
    end
    S[(SEMI_CARTOLAS_BANCOS)]
    C[(CARTOLAS_BANCOS)]
    PC[abm/PreConciliaciones<br/>SEMI_CONC_CARTOLAS_BANCOS<br/>CARTOLAS_BANCOS_DET_CONCILIA]
    F --> N
    B -->|habilita combo de formato| J
    B -->|elige parser| L2
    P --> J
    J -->|con formato| N
    J -->|sin formato, solo PROMED/AMSA| L1 --> L2
    N --> S
    N --> C
    L2 --> S
    L2 --> C
    C --> PC
    S --> PC
```

### 2.1 Dos caminos de importación conviven

| | Camino antiguo ("lector por banco") | Camino con formato (D-6617) |
|---|---|---|
| Disparador | `BANCOS.FORMATO_IMPORTACION` con el nombre exacto del banco (`'Banco BCI'`, `'Banco de Chile'`, `'Banco Santander'`, `'Banco Estado'`, `'Banco Bogotá'`, `'Banco BBVA'`, `'Banco Caja Social'`, `'Banco Davivienda'`, `'Bancolombia'`). | Formato elegido en el combo "Formato Importa". |
| Visible para | Solo `PRJ_PROMED` / `PRJ_AMSA` (grilla y botón "Precarga Catola"). | Todos, **si** el banco tiene `FORMATO_IMPORTACION` no nulo (I-01). |
| Lógica | Parsers hardcodeados por banco (ancho fijo o `|`), duplicados en `PROC_GRABAR_SEMI_CARTOLAS` y `PROC_GRABAR_CARTOLAS` (57 KB) más sub-SP `PROC_GRABA_SEMI_CART_*` / `PROC_GRABA_CART_*`. | Genérico, delimitado, guiado por `DET_FORMATOS_CARTOLAS_BANCOS`. |
| Pasos | `PROC_ELIMINA_CARTOLAS_IMPOR` → `PROC_IMP_CSV_CARTOLA` (líneas crudas en `CARTOLAS_IMPORTADAS`) → `PROC_GRABAR_SEMI_CARTOLAS` (+ totales) → "Grabar" → `PROC_GRABAR_CARTOLAS` (vuelve a correr SEMI y escribe `CARTOLAS_BANCOS`). | `PROC_IMPORT_CARTOLA` en un solo paso escribe `SEMI_CARTOLAS_BANCOS` y `CARTOLAS_BANCOS`. |
| Ancho fijo | Sí (BCI, Chile, Santander). | **No** (los campos `DESDE/HASTA_CARACTER` existen pero no se usan). |
| Reimportar | Sin borrado previo de `CARTOLAS_BANCOS` en `PROC_GRABAR_CARTOLAS` ni en el JS → duplica (I-03). | Borra SEMI y CARTOLAS del período, salvo que haya conciliados. |

---

## 3. Formularios

### 3.1 `abm/formatos_cartolas_bancos` (100841252)

ABM sobre `FORMATOS_CARTOLAS_BANCOS` con grilla inline `GRILLA_DETALLE` sobre
`DET_FORMATOS_CARTOLAS_BANCOS`. Módulo Fondos.

| Control | Campo | Tipo | Requerido | Dataset |
|---|---|---|---|---|
| Formato | `FORMATO` | TEXT | Sí | — |
| Tipo Archivo | `TIPO_ARCHIVO` | SELECTDATASET | No | `PROC_GET_DOMINIO('TIPO_ARCHIVO')` → Csv, Txt, Xls |
| Banco | `COD_BANCO` | SELECTDATASET | **No** | `PROC_GET_BANCOS` |
| Cantidad Filas a Excluir | `CANT_FILAS_EXCLUIR` | NUMBER | No | — |
| Carácter Separador | `CARACTER_SEPARADOR` | TEXT(1) | **No** | — |
| Cant. Izquierda / Derecha a Excluir | `CANT_IZQUIERDA_EXCLUIR` / `CANT_DERECHA_EXCLUIR` | NUMBER | No | — |
| Delimitador Cadena | `DELIMITADOR_CADENA` | TEXT(5) | No | — |
| HTMLBOX | — | estilo `.columna{width:250px}` | — | — |

Columnas de la grilla: `ORDEN`, `DESDE_CARACTER`, `HASTA_CARACTER`, `NUMERO_COLUMNA`,
`USA_MULTIPLICADOR`, `MULTIPLICADOR`, `TIPO_DATO` (dominio `TIPO_DATO`: Caracter, Entero, FecLetra,
Fecha, Hora, Lógico, Memo, Menu, MenuAjax, Numérico), `CAMPO_REFERENCIA_NEGATIVO` (texto libre),
`CAMPO_REFERENCIA` (`PROC_LIST_CAMPOS_REF_CARTOLA`, 35 valores, D-6617), `FORMATO_FECHA`
(DMA/DAM/MDA/MAD/ADM/AMD), `SEPARADOR_FECHA`, `SEPARADOR_DECIMAL`, `SEPARADOR_MILES`,
`USAR_VALOR_ABSOLUTO`, `VALOR_DEBE`, `VALOR_HABER`.

Eventos:

| Evento | Archivo | Qué hace |
|---|---|---|
| `FORM_SCRIPTS` | `eventos/100841252-FORM_SCRIPTS.js` | Cachea `PROC_LIST_CAMPOS_REF_CARTOLA` y filtra el combo `CAMPO_REFERENCIA` en cliente (evita el tope de 12 opciones). Correcto. |
| `FORM_ONBEFOREINSERTRECORD` / `UPDATERECORD` | `eventos/100841252-FORM_ONBEFORE*.js` | Valida largo del separador (`> 2`), inútil con `LONGITUD 1` (A-02). |
| `GRILLA_DETALLE_ANTESAGREGARFILAFORM` | `eventos/100841252-100845807-GRILLA_DETALLE_ANTESAGREGARFILAFORM.js` | Guarda la fila en edición y agrega una nueva con `ORDEN = n+1`. |
| `TIPO_DE_DATO_ONSELECTITEM` | `eventos/100841252-100845807-8-TIPO_DE_DATO_ONSELECTITEM.js` | Intenta deshabilitar campos según el tipo; no funciona (A-01). |
| `CAMPO_REFERENCIA_ONSEARCH` | `eventos/100841252-100845807-9-CAMPO_REFERENCIA_ONSEARCH.js` | Llama a `buscarCampoReferencia`. |

### 3.2 `abm/PeriodosConciliacionesBancarias` (1111210214)

ABM sobre `CONCILIACIONES_BANCARIAS`.

| Control | Campo | Requerido en form | NOT NULL en tabla |
|---|---|---|---|
| Cuenta (`ddlCuentasDeFondos`, `PROC_GET_CUENTAS_BANCOS`) | `COD_CUENTA_FONDO` | No | **Sí** |
| Banco (`lblNombreBanco`, vía `PROC_GET_BANCO_X_CONCILIACION`) | — | — | — |
| Acumula Saldo Cartola | `ACUMULA_SALDO_CARTOLA` | No | **Sí** |
| Extracto Desde / Hasta | `FECHA_EXTRACTO_DESDE` / `_HASTA` | No | **Sí** |
| Saldo Inicial (`saldoincial`) | `SALDO_INICIAL` | Sí | Sí |
| Pendientes Desde / Hasta | `FECHA_PENDIENTE_DESDE` / `_HASTA` | No | Hasta: **Sí** |

`NRO_CONCILIACION` y la PK los asignan los triggers `CRE_CONCILIACIONES_BANCARIAS2` /
`CRE_CONCILIACIONES_BANCARIAS`. Los campos de cierre (`FECHA_CIERRE`, `HORA_CIERRE`,
`COD_USUARIO_CIERRE`, `SALDO_FINAL`) no están en el form: los completa la Pre Conciliación al cerrar.
Eventos: `FORM_SCRIPTS` (`CargarBanco`, `carcarbancoselect`, `validardts`: saldo ≥ 0),
`FORM_ONLOADRECORD`, `ONBEFOREINSERT/UPDATE` (validan saldo y formatean), `KEYPRESS` numérico.

Datos en DESARROLLO: 674 períodos, 666 cerrados, rango 2012-01 a 2024-05, 1 con `ACUMULA_SALDO_CARTOLA = 1`.

### 3.3 `abm/ImportarCartola` (1111210215)

Formulario sin tabla. Controles: `ddlCuentasDeFondos` (`PROC_GET_CUENTAS_BANCOS`),
`ddlConciliaciones` (`PROC_GET_CONCILIA_X_CUENTA(@COD_CUENTA_ENTRA)`, solo períodos con
`COD_USUARIO_CIERRE IS NULL`), `archivo` (FILE), `lblNombreArchivo`, `ddlFormatoBanco`
(`PROC_GET_FOR_CART_BANC_X_BANCO(@COD_BANCO_ENTRA)`), botón **Grabar**; `divGrilla` (solo
PROMED/AMSA) con `GRILLACARTOLA`, totales y botón **Precarga Catola**; `claudesantarosa` (solo
`PRJ_SANTA_ROSA`) con botón **Formatear documentos**.

Secuencia del camino con formato:

1. `DDLCUENTASDEFONDOS_ONSELECTITEM` filtra `ddlConciliaciones` por cuenta.
2. `DDLCONCILIACIONES_ONSELECTITEM` llama `PROC_GET_BANCO_X_CONCILIAC`; si devuelve fila, guarda
   `vBanco = FORMATO_IMPORTACION` y filtra `ddlFormatoBanco` por `COD_BANCO`; si no, limpia el combo.
3. `archivo` CHANGE: `FileReader.readAsDataURL` → `Datos_Csv = atob(base64)` (cadena de bytes
   Latin-1), tope 4 MB.
4. **Grabar** (`CONTROL_FORM_111121437_CLICK`): con formato → `GrabarFormatoCartola()` →
   `WebserviceJKMT.Ejecutar("PROC_IMPORT_CARTOLA", {COD_FORMATO, TEXTO: limpiarCsv(Datos_Csv),
   COD_CONCILIACION_ENTRA})`; sin formato → `GrabarImportacion()` (camino antiguo).

`limpiarCsv` (`eventos/1111210215-FORM_SCRIPTS.js`): quita líneas vacías, intenta quitar BOM, y en
todas las líneas salvo la primera parte por `;` (hardcodeado) y reescribe fechas
`AAAA-MM-DD[ hh:mm:ss]` y `DD/MM/AAAA` a `D/M/AAAA`.

### 3.4 `abm/PreConciliaciones` (1111210218)

Formulario sin tabla (título "Conciliaciones Bancarias JK3"). Controles principales:
`ddlCuentasDeFondos` (`PROC_GET_CUENTAS_BANCOS`, solo `TIPO_CUENTA = 'Bancos'`, sin filtro de
permisos), `ddlConciliaciones` (`PROC_GET_CONCILIA_X_CUENTA`, solo abiertas), check
`Chek_IncluirConc`, fechas de extracto `txtFechaDesde/Hasta` (rotuladas "Cuentas de Fondos"; solo se
validan, no se envían a ningún SP) y de pendientes `txtFechaDesdePendientes/HastaPendientes`; grillas
manuales `GRILLAMOVIMIENTOSSISTEMAMANUAL` y `GRILLAMOVIMIENTOSCARTOLAMANUAL` (multiselección), totales
y botón **Conciliar filas seleccionadas**; modal `MODAL_CONCIL` con `GRILLAMOVIMIENTOSSISTEMA` /
`GRILLAMOVIMIENTOSCARTOLA` y botones Eliminar, Cancelar, Imprimir y Guardar; `MODAL_DETALLE` (iframe
a `/abm/ver_movimientos_fondos`); un TABCONTAINER con 8 botones ocultos (`ocultarboton`).

| Control | Título | Acción |
|---|---|---|
| 111121455 | Traer Datos | `TraerDatos()` → `TraerDatosPendientes()` (`FORM_SCRIPTS.js:169`) |
| 111123068 | Imprimir | Reporte `ConciliacionBancaria` (`VER_TODO = check ? 1 : 0`) |
| 111121474 | Ver conciliados | Abre `MODAL_CONCIL` y carga conciliados |
| 111121470 | Conciliar filas seleccionadas | Validaciones de `…111121470_CLICK.js` → `GenerarConciliaciones()` |
| 11239894 | Eliminar (modal) | `PROC_ELIMINAR_CONCILIADOS` — **SP inexistente** |
| 111122907 | Guardar (modal) | `PROC_GRABAR_PRECONCILIACION` + reporte `SR_Concilia_Asociadas` |
| 111123069 | Imprimir (modal) | Reporte `SR_Concilia_Asociadas` (`VER_TODO = check ? 0 : 1`, invertido) |
| 111121477…484 | (ocultos) | Marcar/desmarcar todo en cada grilla |

El JS principal (`eventos/1111210218-FORM_SCRIPTS.js`) tiene 1553 líneas; en §5 se cita como `FS:<línea>`.

---

## 4. Formatos de cartola a fondo

### 4.1 Qué campos del formato usa realmente `PROC_IMPORT_CARTOLA`

| Tabla.campo | Uso real |
|---|---|
| `FORMATOS_CARTOLAS_BANCOS.CARACTER_SEPARADOR` | Separador de `SPLIT_STRING_DELIMITADOR`. Si es NULL el split no funciona. |
| `.CANT_FILAS_EXCLUIR` | Salta las primeras N líneas **no vacías**. |
| `.CANT_IZQUIERDA_EXCLUIR` / `.CANT_DERECHA_EXCLUIR` | `SUBSTRING` de cada línea. |
| `.DELIMITADOR_CADENA` | Quita el delimitador si la celda empieza **y** termina con él. No protege separadores internos. Con delimitadores de más de un carácter deja un carácter de más (`FOR CHAR_LENGTH - TAMDELIM - 1`). |
| `.TIPO_ARCHIVO`, `.FORMATO` | No se usan (solo pantalla). |
| `.COD_BANCO` | Solo filtra el combo de la pantalla; el SP no valida banco vs cuenta. |
| `DET_….NUMERO_COLUMNA` | **Clave de búsqueda** (`WHERE NUMERO_COLUMNA = :IDX`). Nullable y sin unicidad. |
| `DET_….TIPO_DATO` | `'Fecha'` → parseo de fecha; `'Numérico'`/`'Entero'` → limpieza numérica; resto → texto crudo. |
| `DET_….CAMPO_REFERENCIA` | Destino (cadena de `IF` por nombre). Valores fuera de la lista se ignoran sin aviso. |
| `DET_….CAMPO_REFERENCIA_NEGATIVO` | Solo en las ramas `DEBE`/`HABER`. |
| `DET_….FORMATO_FECHA` / `SEPARADOR_FECHA` | `PROC_FECHA_STR_TO_DATE`. Vacío → `'DMA'` / `''` (en realidad `' '`, ver F-05). |
| `DET_….SEPARADOR_DECIMAL` / `SEPARADOR_MILES` | `PROC_LIMPIAR_NUMERO` + `REPLACE`. |
| `DET_….USAR_VALOR_ABSOLUTO` | Solo `DEBE`/`HABER`. |
| `DET_….VALOR_DEBE` / `VALOR_HABER` | Lógica de `TIPO_MOVIMIENTO`, leídos por columna (F-08). |
| `DET_….ORDEN`, `DESDE_CARACTER`, `HASTA_CARACTER`, `USA_MULTIPLICADOR`, `MULTIPLICADOR` | **No se usan.** |

### 4.2 Algoritmo de `PROC_IMPORT_CARTOLA(COD_FORMATO, TEXTO, COD_CONCILIACION_ENTRA, NRO_CUENTA_BANCO_ENTRA)`

1. Si existe `CARTOLAS_BANCOS_DET_CONCILIA` para alguna cartola del período → intenta devolver un
   mensaje en `RESULTADO` (SMALLINT) → **error de conversión** (F-09).
2. `DELETE` de `SEMI_CARTOLAS_BANCOS` y `CARTOLAS_BANCOS` del período.
3. Lee la cabecera del formato. `COD_CARTOLA_IMPORTADA = GEN_ID(GEN_CARTOLAS_IMPORTADAS, 1)` (un id
   por importación).
4. Por cada línea (`SPLIT_STRING3(TEXTO, LF)`), saltando vacías y las primeras `CANT_FILAS_EXCLUIR`:
   1. Resetea variables, recorta izquierda/derecha, `IDX = 1`.
   2. Por cada celda (`SPLIT_STRING_DELIMITADOR`): limpia CR/LF/TAB y `TRIM`; **si queda vacía,
      `CONTINUE` sin incrementar `IDX`** (F-01); busca el detalle por `NUMERO_COLUMNA = IDX`; según
      `TIPO_DATO` convierte; asigna a la variable de `CAMPO_REFERENCIA`; `IDX = IDX + 1`.
   3. Si `TIPO_MOVIMIENTO`, `VALOR_DEBE` y `VALOR_HABER` no son vacíos y
      `TIPO_MOVIMIENTO = VALOR_HABER` → mueve el importe de `DEBE` a `HABER`.
   4. `INSERT` en `SEMI_CARTOLAS_BANCOS` (con `COD_CARTOLA_BANCO = GEN_ID(GEN_CARTOLAS_BANCOS,1)`) y en
      `CARTOLAS_BANCOS` (id por trigger, `ESTADO = 'Vigente'`, `NRO_CARTOLA = COD_CARTOLA_IMPORTADA`,
      `GLOSA = CONCEPTO`).
5. `RESULTADO = 1`. No hay `WHEN ANY`: cualquier error aborta todo (atómico, sin número de línea).

`NRO_CUENTA_BANCO_ENTRA` está declarado (y el webservice lo publica) pero el SP no lo usa y el JS no
lo envía.

### 4.3 Convención Debe/Haber

Los lectores antiguos graban en óptica contable de la empresa: **`DEBE` = abono del banco
(ingreso)**, **`HABER` = cargo del banco (egreso)** (BCI: `MONTO_DEBE = MONTO_ABONO`,
`MONTO_HABER = MONTO_CARGO`; Santander/Chile: `'A'` → DEBE, `'C'` → HABER).
`PROC_IMPORT_CARTOLA` es coherente con eso si el formato se lee en óptica del banco:

| Formato dice | Se graba en | Significado |
|---|---|---|
| `CAMPO_REFERENCIA = 'DEBE'` | `HABER` | Débito/cargo del banco → egreso. |
| `CAMPO_REFERENCIA = 'HABER'` | `DEBE` | Crédito/abono del banco → ingreso. |
| `HABER` + `NEGATIVO = 'DEBE'` y valor < 0 | `HABER` | Importe con signo: negativo = cargo. |
| `TIPO_MOVIMIENTO = VALOR_HABER` | `HABER` | `VALOR_HABER` = **código de cargo** (óptica empresa: contradice la fila anterior). |

Nada de esto está explicado en pantalla ni en el código (el comentario "la misma debe ser DEBE"
se refiere a la variable, que se llena mapeando `HABER`).

### 4.4 Preprocesamiento en el navegador

| Paso | Efecto | Problema |
|---|---|---|
| `readAsDataURL` + `atob` | El texto llega como bytes Latin-1. | Archivos UTF-8 → acentos deformados (las tablas son `ISO8859_1`); el BOM UTF-8 llega como `ï»¿` y el chequeo `charCodeAt(0) === 0xFEFF` nunca se cumple (F-15). |
| `split(";")` hardcodeado | Solo en archivos con `;` se analizan celdas. | Ignora `CARACTER_SEPARADOR` del formato. |
| Reescritura de fechas | `AAAA-MM-DD`, `AAAA-MM-DD hh:mm:ss`, `DD/MM/AAAA` → `D/M/AAAA` (sin ceros). | El formato que hay que configurar no es el que el usuario ve en el archivo; rompe el modo posicional (F-04). |
| Primera línea intacta | — | Asume que siempre hay exactamente una línea de encabezado; con `CANT_FILAS_EXCLUIR` > 1 las líneas 2..N sí se tocan (inofensivo). |

### 4.5 Evidencia ejecutada contra DESARROLLO (solo SELECT sobre SP de lectura)

| Prueba | Resultado |
|---|---|
| `SPLIT_STRING_DELIMITADOR('05/01/2026;Deposito efectivo;123;;5000', ';', '')` | 5 partes; la 4.ª es `''` (largo 0) → con el `CONTINUE`, `5000` cae en la columna 4. |
| `PROC_LIMPIAR_NUMERO('5/1/2026', ' ', '', 0)` | `512026` (fecha post-JS con separador vacío). |
| `PROC_FECHA_STR_TO_DATE('512026', 'DDMMAAAA', ' ')` | `Conversion error from string "20/51/26"`. |
| `PROC_FECHA_STR_TO_DATE('05012026', 'DDMMAAAA', ' ')` | `2026-01-05` (funciona solo con ceros). |
| `PROC_LIMPIAR_NUMERO('1.234,50', '.', ' ', 1)` | `1.23450` → tras `REPLACE` de miles: `123450`. |
| `PROC_LIMPIAR_NUMERO('(1.234)', '.', ',', 1)` | `1.234` (signo perdido). |
| `PROC_LIMPIAR_NUMERO('1.234-', '.', ',', 1)` | `1.234-` → el `CAST` posterior falla. |
| `CAST(CAST('Transferencia recibida de cliente' AS VARCHAR(100)) AS VARCHAR(20))` | `string right truncation, expected length 20, actual 33` (mismo error que el `INSERT` de F-02). |

### 4.6 Formatos cargados en DESARROLLO

| Cód. | Formato | Banco | Sep. | Filas excl. | Detalle | Observación |
|---|---|---|---|---|---|---|
| 5 | PRUEBA | Banco de la Nación Argentina | `/` | 12 | 3 filas | Dos filas con `NUMERO_COLUMNA = 1` → `multiple rows in singleton select`; `CAMPO_REFERENCIA` nulo o `'prueba'`. |
| 6 | prueba | ABN AMRO | `A` | 12 | 1 | Separador y delimitador `A`/`AAAAA`; referencia `'AS'`. |
| 7 | prueba | ABN AMRO | `/` | 12 | 1 | Referencia `'prueba'`. |
| 9 | PRUEBA D-6617 | ITAU | `;` | 1 | 1 vacía | Detalle sin datos. |
| 10 | PRUEBA D-6617 | ITAU | `;` | 1 | 1 vacía | Ídem. |
| 11 | PRUEBA D-6617 | ITAU | `;` | 1 | 5 | FECHA(1), CONCEPTO(2), SERIAL(3), DEBE(4), HABER(5): exactamente el caso afectado por F-01 y F-02. Separadores guardados como espacio. |

Ninguno de los tres bancos tiene `BANCOS.FORMATO_IMPORTACION`, así que ninguno de estos formatos
aparece hoy en Importar Cartola (I-01). `SEMI_CARTOLAS_BANCOS` y `CARTOLAS_IMPORTADAS` están vacías y
`CARTOLAS_BANCOS` tiene 1 fila (fixture `990000005`).

---

## 5. Pre Conciliaciones

### 5.1 Flujo

1. **Elegir cuenta y período**: `PROC_GET_CONCILIACION_X_CODIGO` completa las fechas de extracto y
   de pendientes (`FS:29-48`).
2. **Traer Datos** (`FS:169-205`):
   1. `PROC_GEN_SEMI_CONCILIACION_BANC(usuario, conc, pendDesde, pendHasta)` inserta en
      `SEMI_CONCILIACIONES_BANCARIAS` una "foto" de los movimientos pendientes del sistema
      (vía `PROC_CONCILIACIONES_NUEVA` con `CON_IMPRESION = 1`: cheques propios `CH1_N`, movimientos
      `MOV_N`, cheques de terceros `CH3_N`, cupones `CUP_N`; excluye lo ya conciliado en cualquier
      período y filtra por `TIPOS_COMP_USUARIOS_ASIG(usuario)`) y devuelve `FILTRO`.
   2. `PROC_GEN_MOVIMIEN_CARTOL(cuenta, conc)` inserta en `SEMI_CONC_CARTOLAS_BANCOS` las líneas de
      `CARTOLAS_BANCOS` del período sin vínculo, con `IMPORTE = COALESCE(DEBE,0) + COALESCE(HABER,0)`
      y `TIPO_SALDO = CASE HABER WHEN 0 THEN 'Debe' ELSE 'Haber' END`, y devuelve `FILTRO`.
   3. Ofrece la conciliación automática (`PROC_CONCILIACION_CARTOLAS_JK3`).
   4. Llena las grillas manuales con `SEL_TEMPORAL = 0` (`PROC_GET_SEMI_CONCILIACION_BANC`,
      `PROC_GET_SEMI_CARTOL_NO_CONC`).
3. **Manual**: selección 1:N o N:1 → `GenerarConciliaciones()` (`FS:272`) → `PROC_SET_SEMI_CONCILI_*`
   por fila y `PROC_GRABAR_REL_CARTOLA` (**inexistentes**).
4. **Ver conciliados**: `PROC_CONCILIACION_CARTOLAS_CONC` (lado sistema, **webservice roto**) y
   `PROC_GET_MOVIMIENTOS_CARTOL_TMP` (lado banco). La papelera llama `PROC_ELIMINA_DET_CONCILIA_XCOD`
   por cada `ORDEN` de `CODIGO_INTERNO` (DELETE físico en `CARTOLAS_BANCOS_DET_CONCILIA` y
   `DET_CONCILIACIONES_BANCARIAS`).
5. **Guardar**: `PROC_GRABAR_PRECONCILIACION` pone `SEL_TEMPORAL = 0` en `DET_CONCILIACIONES_BANCARIAS`
   y `CARTOLAS_BANCOS_DET_CONCILIA` del período. No cierra el período; el cierre
   (`COD_USUARIO_CIERRE`, `FECHA_CIERRE`, `SALDO_FINAL`) no está en ninguno de los 4 formularios.

Ciclo de `SEL_TEMPORAL`: en `DET_*`/`CARTOLAS_BANCOS_DET_CONCILIA`, NULL = histórico (las 68.602 filas
de DESARROLLO), 1 = preconciliado sin grabar, 0 = grabado. En `SEMI_*`, 1 = consumido en la foto,
0 = pendiente.

### 5.2 Conciliación automática (`PROC_CONCILIACION_CARTOLAS_JK3`)

Recorre la foto del sistema (`ORDER BY NUMERO_CUPON DESC, NRO_CHEQUE DESC`), descarta revertidos y
busca `SELECT FIRST 1` (sin `ORDER BY`) en la foto de cartola. Condición común a todas las ramas:
importe exacto **del mismo lado** (`TIPO_SALDO CONTAINING 'DEBE'` → `C.DEBE = IMPORTE AND C.HABER = 0`).

| Lado sistema | Rama | Criterio adicional | Filtra `SEL_TEMPORAL = 0` |
|---|---|---|---|
| Debe | Cupón numérico | `C.COD_MOVIMIENTO_BANCO = RIGHT(TRIM(NUMERO_CUPON), 6)` | Sí |
| Debe | Cupón no numérico | No busca (sin plan B) | — |
| Debe | Sin cupón | `C.COD_MOVIMIENTO_BANCO = TRIM(PROC_LIMPIAR_NUMERO(SUBSTRING(COMPROBANTE FROM 16)))` (la SERIE del comprobante) | Sí |
| Debe | Sin match, `PRJ_PY_JDPAZ` | Fecha + `LEYENDA CONTAINING C.COD_MOVIMIENTO_BANCO` | **No** |
| Debe | Sin match (resto) | Fecha exacta | Sí |
| Haber | `FORMATO_IMPORTACION` 'Banco de Chile' con cheque | `C.COD_MOVIMIENTO_BANCO = NRO_CHEQUE` | Sí |
| Haber | Chile sin cheque, JDPAZ | Fecha + `LEYENDA CONTAINING` | **No** |
| Haber | Chile sin cheque (resto) | Fecha exacta | **No** |
| Haber | 'Banco Estado' / 'Banco BCI' | `CUENTA_CORRIENTE = NRO_CUENTA` + `CAST(NUMERO_DOCUMENTO AS INTEGER) = CAST(NRO_CHEQUE AS INTEGER)`, sin fecha | **No** |
| Haber | Cualquier otro (62 de 69 bancos en DESARROLLO) | Fecha exacta | **No** |

Con match: control de duplicado en `DET_CONCILIACIONES_BANCARIAS`, `ORDEN = MAX(ORDEN) + 1`, INSERT en
`DET_CONCILIACIONES_BANCARIAS` (`SEL_TEMPORAL = 1`, `FECHA_EXTRACTO` = fecha de cartola) y en
`CARTOLAS_BANCOS_DET_CONCILIA`, y marca `SEL_TEMPORAL = 1` en ambas `SEMI_*`. Sin tolerancia de
importe ni de días.

### 5.3 Qué campos del formato usa el cruce

El cruce lee la cartola solo vía `CARTOLAS_BANCOS` (copiada a `SEMI_CONC_CARTOLAS_BANCOS`).

| Campo del formato | Uso en el cruce | Criticidad |
|---|---|---|
| `DEBE` / `HABER` | Importe exacto y lado, en todas las ramas. Confirma la convención de §4.3: sistema "Debe" (ingreso) ↔ cartola `DEBE` (abono). | **Crítico** |
| `FECHA` | Igualdad exacta en las ramas sin referencia: todos los egresos de los bancos sin lector antiguo y los ingresos sin cupón ni serie. | **Crítico** |
| `COD_MOVIMIENTO_BANCO` | **Única referencia que llega al cruce**: cupón (últimos 6 dígitos), serie del comprobante, N° de cheque (Banco de Chile), `LEYENDA CONTAINING` (JDPAZ). | **Crítico** para ingresos con cupón |
| `CUENTA_CORRIENTE` | Solo Estado/BCI, texto exacto contra `CUENTAS_FONDOS.NRO_CUENTA`. | Media |
| `NUMERO_DOCUMENTO` | Solo Estado/BCI, pero la importación con formato no lo graba. | Hoy inútil con formato |
| `SERIAL`, `CONCEPTO`→`GLOSA`, `CODIGO_SUCURSAL` | Solo se muestran ("Nro. Cheque" = `COALESCE(SERIAL, NUMERO_DOCUMENTO)`, Glosa, Sucursal). | Visual |
| `NRO_COMPROBANTE`, `NRO_CHEQUE`, `NRO_CUPON`, `SALDO`… | No. | — |

Si el formato está mal: con el lado o el signo invertido el automático **no cruza nada y no avisa**
(y el manual, por PC-03, aceptaría justo el par invertido); con la fecha mal leída fallan las ramas
por fecha (la cartola no se filtra por período en `PROC_GEN_MOVIMIEN_CARTOL`, así que las líneas
igual aparecen); con referencia NULL los ingresos con cupón numérico quedan sin cruzar; con referencia
`''` en un cliente JDPAZ, `LEYENDA CONTAINING ''` es siempre verdadero y genera falsos positivos; con
`HABER` NULL la línea se clasifica 'Haber' aunque sea un abono (F-01 lo provoca); en cuentas en
moneda extranjera (`COD_MONEDA` 7, 8, 20) el automático compara contra moneda local y no cruza.

### 5.4 Conciliación manual: reglas de validación

`…111121470_CLICK.js`: (1) `Σ UNIDADES_S` del sistema **sin signo** debe igualar
`|Σ IMPORTE_S banco con signo (Debe +, Haber −)|` (`:13-33`, `:69`); (2) sin `PRJ_SANTA_ROSA`, rechaza
si algún par tiene **el mismo** `TIPO_SALDO` (`:38-57`, `:74-76`); (3) rechaza N:M (`:78-80`). Luego
`GenerarConciliaciones()` exige `0 ≤ totalSistema − totalCartola ≤ 0,1` con totales de convenciones
distintas (`FS:272-276`, `FS:765-773`). `PRJ_AREVALO` saltea (1)–(3). Con un par 1:1 de 100 sin
precompiladores, solo pasa sistema Debe ↔ cartola Haber (ingreso contra cargo); el par que concilia
el automático (Debe ↔ Debe) se rechaza, y los egresos del sistema no pasan la validación final
(supone que `formatearNumero*` conserva el signo; confirmar en pantalla).

---

## 6. Tablas implicadas

### 6.1 Configuración

| Tabla | PK | FK | Filas (DESARROLLO) | Rol |
|---|---|---|---|---|
| `FORMATOS_CARTOLAS_BANCOS` | `COD_FORMATO_CARTOLA_BANCO` (trigger `CRE_FORMATOS_CARTOLAS_BANCOS`, `GEN_FORMATOS_CARTOLAS_BANCOS`) | `COD_BANCO` → `BANCOS` | 6 | Cabecera del formato. Columnas: `FORMATO` V50, `TIPO_ARCHIVO` V15, `COD_BANCO`, `CARACTER_SEPARADOR` V1, `CANT_FILAS_EXCLUIR`, `CANT_DERECHA_EXCLUIR`, `CANT_IZQUIERDA_EXCLUIR`, `DELIMITADOR_CADENA` V5. |
| `DET_FORMATOS_CARTOLAS_BANCOS` | (`COD_FORMATO_CARTOLA_BANCO`, `ORDEN`) | → `FORMATOS_CARTOLAS_BANCOS` | 12 | Una fila por columna del archivo. `NUMERO_COLUMNA`, `DESDE/HASTA_CARACTER`, `USA_MULTIPLICADOR`, `MULTIPLICADOR` DOUBLE, `TIPO_DATO` V8, `CAMPO_REFERENCIA` V30, `CAMPO_REFERENCIA_NEGATIVO` V30, `FORMATO_FECHA` V3 (CHECK DMA…AMD), `SEPARADOR_FECHA/DECIMAL/MILES` CHAR(1), `USAR_VALOR_ABSOLUTO`, `VALOR_DEBE` V20, `VALOR_HABER` V20. Sin unicidad de `NUMERO_COLUMNA`. |
| `BANCOS` | `COD_BANCO` (= `ENTIDADES.COD_ENTIDAD`) | — | — | `FORMATO_IMPORTACION` V25: clave del lector antiguo **y** llave que habilita el combo de formatos (I-01). Nombre del banco en `ENTIDADES.NOMBRE`. |
| `CUENTAS_FONDOS` | `COD_CUENTA` | `COD_BANCO` | — | Cuenta bancaria; `NRO_CUENTA`, `CODIGO_DESCRIPCION`. |

### 6.2 Período e importación

| Tabla | PK | FK | Filas (DESARROLLO) | Rol |
|---|---|---|---|---|
| `CONCILIACIONES_BANCARIAS` | `COD_CONCILIACION_BANCARIA` (trigger + `GEN_CONCILIACIONES_BANCARIAS`) | `COD_CUENTA_FONDO` → `CUENTAS_FONDOS` | 674 | Período: `FECHA_EXTRACTO_DESDE/HASTA`, `SALDO_INICIAL` N(18,2), `FECHA_PENDIENTE_DESDE/HASTA`, `NRO_CONCILIACION` (trigger), `ACUMULA_SALDO_CARTOLA`, cierre (`FECHA_CIERRE`, `HORA_CIERRE`, `COD_USUARIO_CIERRE`, `SALDO_FINAL` N(18,3)), `COD_CUPON_TARJETA`. |
| `CARTOLAS_IMPORTADAS` | `COD_CARTOLA_IMPORTADA` (trigger) | — | 0 | Solo camino antiguo: líneas crudas (`BANCO` V25, `DATOS_LINEA` V1000, `NOMBRE_ARCHIVO` V255). En el camino con formato solo se usa su generador. |
| `SEMI_CARTOLAS_BANCOS` | `COD_CARTOLA_BANCO` (trigger con `GEN_SEMI_CARTOLAS_BANCOS`; `PROC_IMPORT_CARTOLA` lo saltea usando `GEN_CARTOLAS_BANCOS`) | `COD_CONCILIACION_BANCARIA`, `COD_USUARIO` | 0 | Staging de la cartola parseada: mismas columnas que `CARTOLAS_BANCOS`, con `GLOSA` V100. |
| `CARTOLAS_BANCOS` | `COD_CARTOLA_BANCO` (trigger `CRE_CARTOLAS_BANCOS_BI`, `GEN_CARTOLAS_BANCOS`) | `COD_CONCILIACION_BANCARIA` → `CONCILIACIONES_BANCARIAS`, `COD_USUARIO` → `USUARIOS` | 1 | Cartola definitiva: `FECHA`, `DEBE`/`HABER` N(18,3), `CONCEPTO` V100, `NRO_COMPROBANTE`, `NRO_CHEQUE`, `NRO_CUPON`, `COD_INTERNO`, `COD_MOVIMIENTO_BANCO`, `ESTADO` (`T_ESTADO_LINEA_CARTOLA`), `CUENTA_CORRIENTE`, `SERIAL`, `NUMERO_DOCUMENTO`, `GLOSA` **V20**, `SALDO_INICIAL`, `SALDO`, `NRO_CARTOLA` (NOT NULL), etc. Leída por ~30 SP. |
| `CARTOLAS_BANCOS_DET_CONCILIA` | (`COD_CONCILIACION_BANCARIA`, `COD_CARTOLA_BANCO`, `ORDEN`) | → `CARTOLAS_BANCOS`; (`COD_CONCILIACION_BANCARIA`, `ORDEN`) → `DET_CONCILIACIONES_BANCARIAS`; → `CONCILIACIONES_BANCARIAS` | 0 | Vínculo cartola ↔ detalle de conciliación. Su existencia bloquea reimportar. |

### 6.3 Conciliación

| Tabla | PK / claves | Filas (DESARROLLO) | Rol |
|---|---|---|---|
| `DET_CONCILIACIONES_BANCARIAS` | PK (`COD_CONCILIACION_BANCARIA`, `ORDEN`); FK conciliación, `COD_CHEQUE` → `CHEQUES`, `COD_CUPON_TARJETA` → `CUPONES_TARJETAS`; UNIQUE (cupón, tarjeta, fecha cobro, fecha mov., tipo saldo, importe, cuota, movimiento, cuenta, cheque). **Sin FK a `MOVIMIENTOS_FONDOS`**. | 68.602 (todas `SEL_TEMPORAL` NULL, 672 períodos, ninguna con vínculo a cartola) | Movimientos del sistema conciliados: `COD_MOVIMIENTO_FONDO`, `ITEM`, `COD_CUENTA`, `FECHA_MOV`, `FECHA_EXTRACTO`, `IMPORTE`, `TIPO_SALDO` V5, `COMPROBANTE` **CHAR(15)**, `LEYENDA`, `DETALLE`, `UNIDADES` (el automático no la llena), `SEL_TEMPORAL`. |
| `CARTOLAS_BANCOS_DET_CONCILIA` | ver §6.2 | 0 | Vínculo N:M cartola ↔ detalle; `SEL_TEMPORAL`, `COD_USUARIO_CONCILIO`, `FECHA_HORA_CONCILIO`. |
| `SEMI_CONCILIACIONES_BANCARIAS` | **Sin PK, FK ni índices** | 12 (2 `FILTRO`) | Foto de pendientes del sistema por ejecución: `FILTRO`, `IMPORTE`, `UNIDADES`, `TIPO_SALDO`, `COMPROBANTE`, `NUMERO_CUPON`, `NRO_CHEQUE`, `NRO_CUENTA`, `LEYENDA`, `FECHA`, `PASO`, `SEL_TEMPORAL`. **Nunca se borra.** |
| `SEMI_CONC_CARTOLAS_BANCOS` | **Sin PK, FK ni índices** | 0 | Foto de cartola no vinculada: `FILTRO`, `DEBE`/`HABER` **DOUBLE**, `IMPORTE`, `TIPO_SALDO`, `COD_MOVIMIENTO_BANCO`, `NUMERO_DOCUMENTO`, `CUENTA_CORRIENTE`, `FECHA`, `SERIAL`, `GLOSA`, `SEL_TEMPORAL`. Su PK lógica sale de `GEN_SEMI_CONCILIACIONES_BANC`, el mismo generador que la otra SEMI. **Nunca se borra.** |
| `MOVIMIENTOS_FONDOS` / `DET_MOVIMIENTOS_FONDOS` | — | 1.141.076 / 2.301.933 | Lado sistema: `FECHA`, `NRO_COMPROBANTE_FONDO`, `SERIE`, `COD_TIPO_COMPROBANTE`, `COD_MOVIMIENTO_REVERTIDO`; `DEBE`, `HABER`, `UNIDADES`, `LEYENDA`, `ITEM`. |
| `CHEQUES` / `CUPONES_TARJETAS` | — | 40.744 / 6.006 | Pasos de cheques y cupones (`NRO_CHEQUE`, `NUMERO_CUPON`). |
| `CUENTAS_FONDOS` | `COD_CUENTA` | 884 | `NRO_CUENTA` (Estado/BCI), `COD_BANCO`, `COD_MONEDA` (cuentas bancarias: 23 con 7, 4 con 8, 1 con 20). |
| `BANCOS` | `COD_BANCO` | 69 | `FORMATO_IMPORTACION`: NULL 62, 'Banco Estado' 3, 'Banco de Chile' 2, 'Banco BCI' 1, 'Banco Santander' 1. Decide la rama de cruce de egresos. |
| `TABLA_PRECOMPILADORES` | — | — | `PRJ_PY_JDPAZ`, `PRJ_SANTA_ROSA`, `PRJ_AREVALO` alteran reglas (ninguno activo en DESARROLLO). |

---

## 7. Hallazgos

Severidad: **Crítica** (datos falsos o bloqueo total del caso común), **Alta** (bloquea o engaña en
casos frecuentes), **Media** (robustez, validación, mantenimiento), **Baja** (prolijidad).

### 7.1 Importación con formato (`PROC_IMPORT_CARTOLA` y JS de Importar Cartola)

**F-01 · Crítica · Celda vacía corre todas las columnas.**
`PROC_IMPORT_CARTOLA`: `IF (:COLUMNA = '') THEN CONTINUE;` está antes de `IDX = :IDX + 1`.
Con el layout `Fecha;Desc;Doc;Cargo;Abono;Saldo`, la línea `05/01/2026;Transf.;123;;150000;1150000`
graba el abono 150.000 como cargo (columna 4 → `DEBE` → `HABER`) y el saldo 1.150.000 como abono.
Sin error. *Corrección:* incrementar `IDX` antes del `CONTINUE` (o al principio del cuerpo).
*Rodeo:* completar celdas vacías con `0`/`-`.

**F-02 · Crítica · `CONCEPTO` en `GLOSA VARCHAR(20)`.**
`INSERT INTO CARTOLAS_BANCOS (…, GLOSA) VALUES (…, :CONCEPTO)`; `CARTOLAS_BANCOS.GLOSA` es
`VARCHAR(20) ISO8859_1` y `CONCEPTO` llega hasta 100. Cualquier descripción > 20 aborta la
importación completa. *Corrección:* `LEFT(:CONCEPTO, 20)` o, mejor, insertar `:GLOSA` y ampliar
`CARTOLAS_BANCOS.GLOSA` a 100 como en `SEMI_CARTOLAS_BANCOS` (verificar impacto con
`JKMT_DONDE_SE_USA`; la leen ~30 SP). *Rodeo:* recortar la descripción en el archivo.

**F-04 · Alta · El navegador reescribe las fechas e ignora el separador del formato.**
`limpiarCsv` parte por `;` fijo y convierte fechas a `D/M/AAAA` sin ceros. El formato correcto para
un archivo `;` con `2026-01-05` es `DMA` + `/`, no `AMD` + `-`. *Corrección:* eliminar la
reescritura (el SP ya parsea con el formato) o usar el separador del formato y dejar las fechas
intactas.

**F-05 · Alta · Separador de fecha vacío = modo posicional.**
El ABM guarda `''` como `' '` en `CHAR(1)`; en Firebird `' ' = ''`, así que
`PROC_FECHA_STR_TO_DATE` entra en la rama sin separador, que exige `DDMMAAAA` con ceros. Junto con
F-04 falla con `Conversion error from string "20/51/26"`. *Corrección:* exigir separador si
`TIPO_DATO = 'Fecha'`, o detectar el separador.

**F-06 · Alta · Limpieza numérica destructiva.**
`PROC_LIMPIAR_NUMERO` descarta todo lo que no es dígito, signo o separador configurado: separador
decimal vacío → `1.234,50` = 123.450; `(1.234)` → +1.234; `1.234-` → error de conversión. Sin
advertencia. *Corrección:* exigir separador decimal en columnas numéricas; soportar paréntesis y
signo final.

**F-07 · Alta · Convención Debe/Haber invertida y no documentada** (§4.3). `VALOR_HABER` usa la
óptica contraria a `CAMPO_REFERENCIA`. *Corrección:* rotular en pantalla "Débito (cargo) del banco" /
"Crédito (abono) del banco" y redefinir `VALOR_DEBE/HABER` como "código de abono / código de cargo".

**F-08 · Alta · `VALOR_DEBE`/`VALOR_HABER` por columna.**
Se releen en cada celda con `COALESCE(…, '')`; vale el de la última columna con detalle de cada
línea. *Corrección:* moverlos a la cabecera del formato o leerlos solo de la fila `TIPO_MOVIMIENTO`.

**F-09 · Media · Mensaje de "período conciliado" rompe el SP.**
`RESULTADO = 'El período ya tiene…'` con `RESULTADO SMALLINT` → error de conversión. `MENSAJE_ERROR`
nunca se informa; el JS muestra `resultados[0].MENSAJE_ERROR` (vacío) o `alert(error)`.
*Corrección:* contrato `RESULTADO = 0` + `MENSAJE_ERROR` (convención firebird-conventions).

**F-10 · Media · Sin manejo de errores por línea.** Cualquier `CAST` fallido aborta todo sin indicar
línea ni columna. *Corrección:* `WHEN ANY` por línea devolviendo `MENSAJE_ERROR` con número de línea,
columna y valor.

**F-11 · Media · Campos del formato sin efecto.** `TIPO_ARCHIVO` (ofrece "Xls", que no se puede leer:
el archivo binario pasa por `atob`), `DESDE/HASTA_CARACTER`, `USA_MULTIPLICADOR`, `MULTIPLICADOR`.
Los archivos de ancho fijo no son configurables. *Corrección:* ocultarlos o implementar el modo
posicional.

**F-12 · Media · Destinos que no llegan a la conciliación.**
El `INSERT` en `CARTOLAS_BANCOS` omite `NRO_COMPROBANTE`, `NRO_CHEQUE`, `NRO_CUPON`, `COD_INTERNO`,
`NUMERO_DOCUMENTO`, `MARCA_DOCUMENTO`, `NOMBRE_SUCURSAL`, `CODIGO_GLOSA`, `CODIGO_OFICINA`,
`FOLIO_CARTOLA`, `FILLER`, `SALDO_INICIAL`, `SALDO`, `CIUDAD`; `NRO_CARTOLA` mapeado se ignora;
`COD_CARTOLA_BANCO` se pisa; `COD_CARTOLA_IMPORTADA` mapeado **reemplaza** el id de importación;
`COD_CONCILIACION_BANCARIA` se ignora; `VALOR_DEBE/VALOR_HABER` mapeados se mezclan con la
configuración. `PROC_GEN_MOVIMIEN_CARTOL` lee `NUMERO_DOCUMENTO`, `CODIGO_OFICINA` y `CODIGO_GLOSA`,
que con formato siempre quedan nulos, y la rama Estado/BCI de `PROC_CONCILIACION_CARTOLAS_JK3` cruza
por `NUMERO_DOCUMENTO`. La única referencia que llega al cruce es `COD_MOVIMIENTO_BANCO` (§5.3).
*Corrección:* copiar todos los campos a `CARTOLAS_BANCOS`, depurar `PROC_LIST_CAMPOS_REF_CARTOLA` y
explicar en pantalla qué campos usa la conciliación.

**F-13 · Media · `NUMERO_COLUMNA` repetido o nulo.** Sin unicidad → `multiple rows in singleton
select` (formato 5 de DESARROLLO). *Corrección:* `UNIQUE (COD_FORMATO_CARTOLA_BANCO, NUMERO_COLUMNA)`
o validación en el ABM.

**F-14 · Media · Delimitador de cadena solo recorta.** Un separador dentro de un texto entre
comillas parte la celda. Off-by-one con delimitadores de más de un carácter.

**F-15 · Media · Codificación.** `atob` entrega bytes; UTF-8 → mojibake en columnas `ISO8859_1`; el
BOM no se detecta. *Corrección:* `readAsText(file, 'windows-1252')` o `TextDecoder` según el formato.

**F-16 · Media · Sin vista previa ni resumen.** El camino con formato no muestra filas leídas ni
totales (los labels de totales solo se llenan en el camino antiguo). *Corrección:* modo "probar
formato" que devuelva las primeras N líneas parseadas y totales Debe/Haber sin grabar.

**F-17 · Media · Validaciones de consistencia ausentes.** No se valida banco del formato vs banco de
la cuenta, fechas dentro del período, `CUENTA_CORRIENTE` vs `CUENTAS_FONDOS.NRO_CUENTA`
(`NRO_CUENTA_BANCO_ENTRA` sin uso), ni período cerrado (solo lo filtra el combo). Variables
`DEBE/HABER NUMERIC(12,3)`: tope 999.999.999,999 aunque la tabla admite (18,3).

**F-18 · Baja · Staging y definitiva sin vínculo.** `SEMI_CARTOLAS_BANCOS.COD_CARTOLA_BANCO` usa
`GEN_CARTOLAS_BANCOS` (N) y la fila de `CARTOLAS_BANCOS` recibe N+1 por trigger: no hay forma de
relacionarlas; el generador propio de SEMI queda sin uso.

**F-19 · Baja · Sin auditoría de quién importó.** `COD_USUARIO` y `FECHA_CREACION` quedan nulos salvo
que se mapeen desde el archivo (el camino antiguo usa el usuario logueado).

**F-20 · Baja · Fechas sin tipo `Fecha` toman un valor viejo.** `FECHA = COLUMNA_FECHA`, variable que
no se resetea por línea: si `FECHA` se mapea con otro tipo de dato hereda la fecha de una línea
anterior o queda nula.

### 7.2 Pantalla Importar Cartola

**I-01 · Alta · Combo de formatos atado al lector antiguo.** `PROC_GET_BANCO_X_CONCILIAC` filtra
`B.FORMATO_IMPORTACION IS NOT NULL`; sin fila, `DDLCONCILIACIONES_ONSELECTITEM` limpia
`ddlFormatoBanco` y lo deja sin filtro de banco (sin opciones). *Corrección:* SP que devuelva
`COD_BANCO` de la cuenta sin esa condición.

**I-02 · Alta · "Grabar" sin formato es un no-op.** `GrabarImportacion()` solo hace algo si
`GRILLACARTOLA` tiene filas, y la grilla solo existe para PROMED/AMSA. *Corrección:* exigir formato
con mensaje cuando no hay grilla.

**I-03 · Media · Camino antiguo frágil.** `PROC_IMP_CSV_CARTOLA` no existe en DESARROLLO (el
webservice sí: `SELECT * FROM PROC_IMP_CSV_CARTOLA(@BANCO, @NOMBRE_ARCHIVO, @CSV)`), así que "Precarga
Catola" no puede probarse acá. `PROC_GRABAR_CARTOLAS` no borra la cartola previa del período (no se
revisaron los sub-SP por banco). Santander, Banco Estado y Bogotá completan el año con
`CURRENT_DATE`: una cartola de diciembre importada en enero queda con el año siguiente. Los parsers
están duplicados en `PROC_GRABAR_SEMI_CARTOLAS` y `PROC_GRABAR_CARTOLAS`.

**I-04 · Media · Dependencia externa.** Botón "Formatear documentos" (`PRJ_SANTA_ROSA`) abre un
artifact de claude.ai con clave de acceso en la URL: herramienta fuera de JK3, sin versionar, accesible
por cualquiera que tenga el link. Indica además que los formatos no cubren el archivo de ese cliente.

**I-05 · Baja.** `alert()` en callbacks de error (convención: `BSAlert`); llamadas síncronas
`CallWebService` en el camino antiguo; variables globales implícitas (`BANCO`, `CSV`, …) en
`validador()`; input de archivo sin `accept`. Webservices usados por el JS y no declarados en
`dependencias/dependencias.json`: `PROC_IMPORT_CARTOLA`, `PROC_IMP_CSV_CARTOLA`,
`PROC_GRABAR_SEMI_CARTOLAS`, `PROC_GRABAR_CARTOLAS`, `PROC_ELIMINA_CARTOLAS_IMPOR`,
`PROC_GET_CARTOLAS_IMPOR_X_BANCO`, `PROC_GET_CUENTAS_BANCOS_X_COD`, `PROC_GET_TOTAL_SEMI_CARTOLA_BA`
(no se linkeó nada: requiere confirmación).

### 7.3 ABM de formatos

**A-01 · Media · `TIPO_DE_DATO_ONSELECTITEM` no funciona.** Usa `$("#SEPARADOR_DECIMAL")` en vez del
id de fila (`SEPARADOR_DECIMAL_ROW_<i>`, ver `api/cFuncionesGrillas.js:638`); `i` se declara con `let`
dentro del `if` y se usa en el `else` → `ReferenceError` al limpiar el tipo; asume que se edita la
última fila.

**A-02 · Baja.** `ONBEFOREINSERT/UPDATERECORD` valida `length > 2` con mensaje "solo un carácter" y
control de longitud 1: código muerto; `return;` y variable global `tamano`.

**A-03 · Media · Sin validaciones de coherencia.** Banco y separador no obligatorios; detalle sin
exigir `NUMERO_COLUMNA`, `CAMPO_REFERENCIA`, separador de fecha (tipo Fecha) o decimal (Numérico);
`CAMPO_REFERENCIA_NEGATIVO` es texto libre; no se impide `FECHA` con tipo distinto de `Fecha`.

**A-04 · Baja.** Formatos de prueba en DESARROLLO con referencias inválidas (`'prueba'`, `'AS'`) que el
SP ignora sin aviso (anteriores a D-6617). HTMLBOX con ancho fijo `250px` (convención: `RESPONSIVE`).

### 7.4 Períodos

**P-01 · Media · Períodos superpuestos.** Sin validación por cuenta: 17 pares en DESARROLLO (p. ej.
cuenta 1073742133: período 57 `2012-01-01..2013-07-31` contra los mensuales 23…50).

**P-02 · Media · Obligatorios solo en la base.** Cuenta, fechas de extracto, pendiente hasta y
acumula saldo son NOT NULL pero no `REQUERIDO`; no se valida desde ≤ hasta.

**P-03 · Media (regla a confirmar) · Saldo inicial ≥ 0.** `validardts()` rechaza saldos negativos;
una cuenta con sobregiro no puede registrar su saldo real.

**P-04 · Baja.** Sin bloqueo de edición de un período cerrado en los eventos del form; código muerto
(`#ucHoraCierre` no existe, `CalcularHoraDesdeEntero` sin uso y con aritmética entera incorrecta);
`CallWebService` síncrono.

### 7.5 Pre Conciliaciones

`FS` = `eventos/1111210218-FORM_SCRIPTS.js`; `.md` = `dependencias/webservices/<SP>.md` del formulario.

**PC-01 · Crítica · SP inexistentes.** `PROC_SET_SEMI_CONCILI_BANCARIA` (ws 111121232),
`PROC_SET_SEMI_CONCILI_CARTOLA` (ws 111121234), `PROC_GRABAR_REL_CARTOLA` (ws 111121235) y
`PROC_ELIMINAR_CONCILIADOS` (ws 112391104) no están en `RDB$PROCEDURES` de DESARROLLO (verificado).
Conciliación manual (`FS:285, 295, 302`) y "Eliminar" (`…11239894_CLICK.js:3`) fallan. Revisar si
existen en bases de clientes. No declarados en `dependencias.json` (tampoco
`PROC_ELIMINA_DET_CONCILIA_XCOD`, `PROC_GRABAR_PRECONCILIACION` ni los 2 reportes).

**PC-02 · Crítica · Webservice `PROC_CONCILIACION_CARTOLAS_CONC` roto.** Su SQL es
`SELECT P.*, P.IMPORTE IMPORTE_S, P.UNIDADES UNIDADES_S FROM PROC_CONCILIACION_CARTOLAS_CONC(…)`
y el SP no devuelve `UNIDADES` → `Column unknown, P.UNIDADES`. El modal no muestra el lado sistema.

**PC-03 · Alta · Signos contradictorios entre manual y automático** (§5.4). Además `PRJ_AREVALO`
desactiva todas las validaciones del clic y quedan `console.log` (`…111121470_CLICK.js:64-68`).

**PC-04 · Alta · Doble uso de una línea de cartola.** 6 ramas del automático no filtran
`COALESCE(C.SEL_TEMPORAL,0) = 0` (`PROC_CONCILIACION_CARTOLAS_JK3.md` ramas de las líneas 160-171,
208-231, 243-281; verificado) y `FIRST 1` no tiene `ORDER BY`. Dos egresos de igual importe y fecha
quedan ligados a la misma línea; como `PROC_GEN_MOVIMIEN_CARTOL` excluye toda línea con algún
vínculo, nadie lo detecta.

**PC-05 · Alta · `IMPORTE` (automático) contra `UNIDADES` (manual).** `MOV_N`/`CUP_N` devuelven
`UNIDADES = DM.UNIDADES` (bruto de la línea) e `IMPORTE` neto de cheques y cupones: el mismo
movimiento da totales distintos en cada modo (`FS:643, 748, 757, 765`).

**PC-06 · Alta · Cruce de egresos atado al lector antiguo.** La rama se elige por
`BANCOS.FORMATO_IMPORTACION` (`.md:189-195`); Estado/BCI comparan `NUMERO_DOCUMENTO` (que el formato
no graba) y su `CAST(… AS INTEGER)` aborta todo el SP con cualquier valor no numérico; esa rama corre
para todos los egresos, no solo cheques.

**PC-07 · Alta · Sin transacción ni resultados.** `ConciliacionAutomatica` no informa cuántos
concilió (`FS:63`, global implícita `dsdatos`); `PROC_CONCILIACION_CARTOLAS_JK3` es seleccionable con
DML y `SUSPEND` intermedios; `GenerarConciliaciones` y `Desconciliar` hacen N llamadas sueltas
(estado parcial si una falla); `Desconciliar` usa `resultado[0]` sin chequear (`FS:472`).

**PC-08 · Media · Tablas SEMI sin límite.** Sin PK/índices ni limpieza; cada "Traer Datos" y cada
clic en la pestaña "Mov. Pendientes" (`FS:81-84`) inserta otra foto completa; `WHERE FILTRO = :x`
recorre toda la tabla.

**PC-09 · Media · No se desconcilian filas sin vínculo con cartola.** Con `CODIGO_INTERNO` NULL se
envía `'null'` y el SP devuelve -1 (`FS:144, 160`): afecta a las 68.602 filas históricas.

**PC-10 · Media · Borrado físico sin control.** Desconciliar y Eliminar no miran `SEL_TEMPORAL`
(deshacen lo grabado), no dejan auditoría; "Eliminar" usa `alert`.

**PC-11 · Media · "Guardar" no cierra ni valida lo correcto.** Solo cambia `SEL_TEMPORAL`; valida los
totales de la grilla manual (`FS:502`); `replace(/[^\d,]/g, "")` elimina `-` y `.`, la rama "importe
cero" nunca corre y `parseFloat("1234,50")` da 1234.

**PC-12 · Media · Validación de fechas inefectiva (probable).** `DatosValidos` parsea `AAAA-MM-DD`
con `'DD/MM/YYYY'` (`FS:103-118`); el control desde > hasta nunca salta. Las fechas de extracto no se
envían a ningún SP.

**PC-13 · Media · Filtro por importe frágil.** `DataTable().search(total)` por subcadena (1500
encuentra 15000) y con `"0.00"` (string verdadero) al desmarcar todo (`FS:647, 719, 748, 817`).

**PC-14 · Media · Tipo de saldo y pintado.** `pintardebe` usa el índice de datos sobre filas del DOM
(falla con orden/filtro/paginado y con `TIPO_SALDO` NULL, `FS:454-463`); `CASE CB.HABER WHEN 0`
clasifica 'Haber' una línea con `HABER` NULL; `IMPORTE = CB.DEBE + CB.HABER` sin `COALESCE` en
`PROC_GET_MOVIMIENTOS_CARTOL_TMP`.

**PC-15 · Media · Eventos duplicados.** Cada grilla tiene `ONPINTARCELDA` (y la manual de sistema
`SELECCIONFILA`) registrado a nivel grilla **y** a nivel columna con cuerpos distintos
(`eventos.json`; archivos `…456-10-…`, `…457-1-…`, `…458-3-…`, `…459-5-…`, `…458-11-…`). El de
`…458-3-…` formatea `DEBE/HABER`, columnas que la grilla no tiene. No se pudo determinar cuál
prevalece: dejar uno por grilla.

**PC-16 · Baja · ONPINTARCELDA.** `else` colgante, `toFixed()` sin decimales, `<th>` dentro de la
celda y formateo por código (contra EVT-01 de `docs/convenciones/preferencias-formularios.md`).

**PC-17 · Baja · APIs prohibidas o desaconsejadas.** `fetch(link)` (`FS:1192`, copia de imagen;
prohibido por `CLAUDE.md`), `alert` (`FS:983, 1280`), `setTimeout` con string (`FS:873`), CDN externo
de font-awesome y `<!DOCTYPE><html>` dentro del HTMLBOX 111121462, 13 `CallWebService` síncronos,
globales implícitas, dos variables de usuario (`_cod_usuario` y `User_Data.COD_USUARIO`).

**PC-18 · Baja · Errores no manejados.** `CallWebServiceLocal` muestra `alert` y devuelve `[]`, y las
grillas quedan con el `FILTRO` anterior (`FS:974-988, 179-194`); `generarReporte` devuelve `""` y se
lee `"".errorpdf`; código inalcanzable (`FS:897-947`); handlers de `document` que nunca se quitan;
mezcla de API Bootstrap 5 (`new bootstrap.Modal`) y 4 (`.modal()`).

**PC-19 · Baja · Código muerto.** `CargarDatosSistemaActual`, `ConciliarFilasSeleccionadas` (con bug
en `FS:348`), `RecargarDatosDeConciliaciones`, `EliminaFilaSelc`, `getrow`/`getrow2`,
`LimpiarSelecc`, `ControlSeleccMovManualSismabk`, los 8 botones ocultos y escrituras a `lblCant*`
comentados; SP del camino anterior `PROC_INSERTA_DET_CONCILIA_TMP` / `PROC_INSER_CART_BAN_DET_CON_TMP`.

**PC-20 · Baja · `VER_TODO` invertido** entre los dos reportes con el mismo check (`FS:559` vs `FS:577`).
Los reportes no están montados en `JK3-ADA/Reportes`; no se revisó su lógica.

**PC-21 · Baja · Pendientes por usuario.** El lado sistema depende de
`TIPOS_COMP_USUARIOS_ASIG(usuario)`; el automático graba el `COD_USUARIO` del movimiento, no el de
quien concilia.

**PC-22 · Baja · Concurrencia.** `ORDEN = MAX(ORDEN) + 1` sin generador: dos usuarios sobre el mismo
período pueden chocar en la PK.

**PC-23 · Baja · SQL frágil.** `SUBSTRING(COMPROBANTE FROM 16)` asume `NRO_COMPROBANTE_FONDO` de 15
caracteres (ejemplo real `0-0014-20150727 / 112` → `112`); `RIGHT(cupón, 6)` sin normalizar ceros;
igualdad `DOUBLE` = `NUMERIC`; `COMPROBANTE` truncado a 15; `MOV_N` excluye un movimiento entero si
cualquier ítem ya está conciliado.

**No verificado:** comportamiento de `formatearNumero*`/`CallWebService`, qué evento duplicado
prevalece, existencia de los SP de PC-01 en clientes, lógica de los reportes, dónde se cierra el
período, detalle de `PROC_CONCILIACIONES_CH3_N`, y la convención de signos con datos reales (DESARROLLO
tiene 1 línea de cartola y 0 vínculos). Consulta sugerida en una base de cliente: cruzar
`CARTOLAS_BANCOS_DET_CONCILIA` con `DET_CONCILIACIONES_BANCARIAS.TIPO_SALDO` y
`CARTOLAS_BANCOS.DEBE/HABER`.

---

## 8. Plan sugerido

| Orden | Change | Contenido | Esfuerzo |
|---|---|---|---|
| 0 | Pre Conciliación operativa | Antes que nada: confirmar en bases de clientes si existen los SP de PC-01; crear/recuperar los faltantes y corregir el webservice de PC-02. | Bajo |
| 1 | Corrección crítica de importación con formato | F-01, F-02, F-09, F-18, F-19 en `PROC_IMPORT_CARTOLA` (+ ampliar `GLOSA` si se acepta el impacto); I-01, I-02 en Importar Cartola. | Bajo |
| 2 | Fechas y números | Quitar reescritura de fechas del JS (F-04), separador de fecha obligatorio (F-05), separador decimal obligatorio y signos (F-06), codificación (F-15). | Bajo-medio |
| 3 | Validación y vista previa del formato | F-08, F-10, F-13, F-16, F-17, A-01, A-03; rotulado Debe/Haber (F-07); depurar lista de campos (F-12). | Medio |
| 4 | Pre Conciliación: reglas de cruce | PC-03, PC-04, PC-05, PC-06 (estrategia de cruce desacoplada de `FORMATO_IMPORTACION` y alineada con los campos del formato), tolerancia de días configurable, PC-07, PC-09, PC-10. | Medio-alto |
| 5 | Pre Conciliación: higiene | PC-08 (limpieza de SEMI + índices), PC-11…PC-19. | Medio |
| 6 | Períodos | P-01, P-02, P-03 (confirmar regla con el cliente). | Bajo |
| 7 | Unificación | Migrar los lectores antiguos por banco a formatos (requiere F-11 si hay ancho fijo) y retirar `FORMATO_IMPORTACION`. | Alto |

Cada script de BD de estos changes va por `db-scripts/<Formulario>/pendientes/` con confirmación
explícita, según el flujo de `CLAUDE.md`.

---

## 9. Sincronización con FUTURO64 (2026-11-18)

Se compararon los procedimientos del circuito entre DESARROLLO y FUTURO64
(`192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB`) y, a pedido del desarrollador, se aplicaron en
DESARROLLO 14 procedimientos y un `ALTER TABLE`. Scripts, respaldos y consolidado en
`db-scripts/PreConciliaciones/aplicados/` y `rollback/` (ISO-8859-1).

| Aplicado | Efecto |
|---|---|
| `ALTER TABLE DET_CONCILIACIONES_BANCARIAS ADD FECHA_CONCILIACION, FECHA_CONCILICIACION, FECHA_CONSIGNACION` (T_FECHA) | Columnas que usa `PROC_GRABAR_REL_CARTOLA` (el nombre con errata viene de FUTURO64). |
| `PROC_SET_SEMI_CONCILI_BANCARIA`, `PROC_SET_SEMI_CONCILI_CARTOLA`, `PROC_GRABAR_REL_CARTOLA`, `PROC_ELIMINAR_CONCILIADOS` (nuevos) | **PC-01 resuelto en DESARROLLO**: conciliación manual y "Eliminar" tienen sus SP. `PROC_ELIMINAR_CONCILIADOS` borra todo `DET_CONCILIACIONES_BANCARIAS` del período (PC-10 sigue vigente). La conciliación manual graba con `SEL_TEMPORAL = 0` y el primer `ORDEN` de un período vacío es 2. |
| `PROC_CONCILIACION_CARTOLAS_CONC` (+ `UNIDADES`), `PROC_GET_DET_CONCILIACION` | **PC-02 resuelto**: el modal "Ver conciliados" puede cargar el lado sistema. |
| `PROC_GET_BANCO_X_CONCILIAC` | **I-01 resuelto**: el combo de formatos ya no depende de `BANCOS.FORMATO_IMPORTACION`. |
| `PROC_GEN_MOVIMIEN_CARTOL` | La grilla "Movimiento Banco" etiqueta cada línea en óptica del banco: abono → "Haber" (en rojo), cargo → "Debe". Con eso la regla manual "tipos distintos" (PC-03) pasa a tener sentido. **Nueva inconsistencia:** `PROC_GET_MOVIMIENTOS_CARTOL_TMP` (modal) sigue con `CASE CB.HABER` (óptica empresa), así que la misma línea se etiqueta distinto en la grilla y en el modal. |
| `PROC_GET_MOVIMIENTOS_CARTOL_TMP` | `COALESCE` en el importe y salida `COD_MOVIMIENTO_BANCO` (parte de PC-14). |
| `PROC_CONCILIACIONES_MOV`, `PROC_CONCILIACION_CARTOLAS_JK3`, `PROC_GET_BANCOS`, `PROC_CONCILIAC_CARTOL_NO_TEMP`, `PROC_CONCILIACION_PENDIENTES` | Cupones por `ITEM`; comprobante con signo; bancos dados de baja excluidos (afecta a todos los formularios que usan `PROC_GET_BANCOS`); usuario del detalle; SP nuevo de pendientes (ningún formulario del circuito lo llama). |

**No se aplicaron**, porque DESARROLLO tiene la versión más nueva o la de FUTURO64 tiene errores:
`PROC_IMPORT_CARTOLA` (D-6617), `PROC_ELIMINAR_CARTOLA_BANCO(S)` y `PROC_GET_CARTOLAS_X_CONCILIA`
(#6616), `PROC_GET_SEMI_CARTOL_NO_CONC` y `PROC_GET_SEMI_CONCILIACION_BANC` (en FUTURO64 filtran por la
variable de salida `:SEL_TEMPORAL` en el `WHERE` en vez de la columna), `PROC_CONCILIACION_CARTOLAS_TEMP`,
y la cadena `PROC_CONCILIACIONES_NUEVA`/`_CH1_N`/`_CH3_N`/`_MOV_N`/`_CUP_N`/`PROC_GEN_SEMI_CONCILIACION_BANC`
(requiere `SEMI_CONCILIACIONES_BANCARIAS.CODIGO_TRANSACCION_WEB` y `CUENTAS_FONDOS.CONCILIACION_AGRUP`;
queda pendiente de revisión).

**Hallazgos sobre FUTURO64** (para corregir allá):
- Literales con acento dañados en el fuente compilado: `'Dep?sito'` en
  `PROC_CONCILIACIONES_CUP_N` y `'Reversi n de fondos'` en `PROC_CONCILIACION_CARTOLAS_TEMP` y
  `PROC_CONCILIAC_CARTOL_NO_TEMP`. Esas comparaciones nunca coinciden: no se excluyen las reversiones y
  no se detectan los depósitos.
- Copias de respaldo en la base: `PROC_IMPORT_CARTOLAX` y `PROC_GET_DET_CONCILIACIONX`.
- `PROC_IMP_CSV_CARTOLA` (camino antiguo de Importar Cartola) no existe en ninguna de las dos bases.

---

## 10. Paso 1: ABM de formatos entendible (change `dreg-formatos-cartola-abm-entendible`, 2026-11-18)

Primer paso del plan de §8 para ordenar el circuito en DESARROLLO. El formato habla en el idioma del
banco (`DEBE` = débito/cargo, `HABER` = crédito/abono) y lo dice en pantalla. `PROC_IMPORT_CARTOLA`
no cambia.

| Hallazgo | Estado en DESARROLLO | Cómo |
|---|---|---|
| F-05 | Resuelto en la configuración | `PROC_VAL_FORMATO_CARTOLA` exige separador de fecha en la fila `FECHA`. El modo posicional del SP de importación sigue existiendo (paso 2). |
| F-06 | Mitigado | Separador decimal obligatorio en las filas de importe. Los paréntesis y el signo final siguen pendientes (paso 2). |
| F-07 | Resuelto en pantalla | Destinos con descripción en el idioma del banco; `VALOR_HABER` se rotula "Código de débito (cargo)" y `VALOR_DEBE` "Código de crédito (abono)"; la validación rechaza el caso C con el importe como `DEBE`. |
| F-08 | Pendiente (paso 2) | La validación exige los códigos en la fila `TIPO_MOVIMIENTO`; la ayuda indica repetirlos en todas las filas hasta corregir el SP. |
| F-11 | Resuelto | `DESDE_CARACTER`, `HASTA_CARACTER`, `USA_MULTIPLICADOR` y `MULTIPLICADOR` ocultas. |
| F-12 (lista) | Resuelto en la lista | `PROC_LIST_CAMPOS_REF_CARTOLA` ya no ofrece los 9 destinos técnicos y marca "no llega a la conciliación". La copia a `CARTOLAS_BANCOS` sigue pendiente (paso 2). |
| F-13 | Resuelto | Columna del archivo obligatoria y sin repetir. |
| A-01 | Resuelto | `TIPO_DE_DATO_ONSELECTITEM` trabaja sobre la fila del evento (`_ROW_<i>`). |
| A-02 | Resuelto | Los `ONBEFORE*` llaman a `validarFormatoCartola()`. |
| A-03 | Resuelto | Banco y separador obligatorios; validaciones de detalle en `PROC_VAL_FORMATO_CARTOLA`; tipo de dato automático según el destino. |

Objetos nuevos: `PROC_LIST_FMT_FECHA_CARTOLA` (combo de formato de fecha con ejemplo) y
`PROC_VAL_FORMATO_CARTOLA` con su webservice. Scripts en `db-scripts/formatos_cartolas_bancos/aplicados/`
y respaldo en `rollback/` (ISO-8859-1).

---

## 11. Paso 2: ABM de períodos entendible (change `dreg-periodos-conciliacion-abm-entendible`, 2026-11-18)

Pantalla de `abm/PeriodosConciliacionesBancarias` en cuatro secciones (Cuenta, Extracto del banco,
Movimientos del sistema a conciliar, Opción avanzada), guía plegable con un ejemplo mensual y estado
del período visible. `ACUMULA_SALDO_CARTOLA` mantiene su comportamiento (solo lo lee
`PROC_GET_TOTAL_SEMI_CARTOLA_BA`); cambió el rótulo.

| Hallazgo | Estado en DESARROLLO | Cómo |
|---|---|---|
| P-01 | Resuelto para altas y ediciones | `PROC_VAL_PERIODO_CONCILIACION` rechaza un extracto que se pise con otro período de la misma cuenta e indica cuál. Los 17 pares existentes no se modifican: no se pueden volver a guardar sin corregir fechas. |
| P-02 | Resuelto | `REQUERIDO` en cuenta, extracto desde/hasta y pendientes hasta; el SP valida además los obligatorios y desde ≤ hasta en ambos rangos. |
| P-03 | Resuelto (regla confirmada por el desarrollador) | Se admite el saldo inicial negativo: se quitó `validardts()` y el KEYPRESS admite un `-` inicial. |
| P-04 | Resuelto, salvo EVT-01 | Período cerrado: el SP rechaza guardarlo modificado. Código muerto comentado; `CallWebService` reemplazado por `WebserviceJKMT.Ejecutar` con aviso de errores. Sigue el `formatearNumero` del saldo en los `ONBEFORE*` (EVT-01), fuera de alcance. |

Objeto nuevo: `PROC_VAL_PERIODO_CONCILIACION` con su webservice. Script en
`db-scripts/PeriodosConciliacionesBancarias/aplicados/` (ISO-8859-1, sin respaldo: es nuevo).

---

## 12. Paso 3: Importar Cartola entendible (change `dreg-importar-cartola-entendible`, 2026-11-18)

La lectura del archivo con formato pasa a `PRV_LEER_LINEAS_CARTOLA`, que comparten
`PROC_IMPORT_CARTOLA` (misma firma de entrada, salidas `LINEAS`, `TOTAL_DEBE`, `TOTAL_HABER`) y la
vista previa nueva `PROC_LIST_VISTA_PREVIA_CARTOLA`. Pantalla en tres secciones con guía, vista
previa y avisos antes de importar. La convención Debe/Haber no cambia.

| Hallazgo | Estado en DESARROLLO | Cómo |
|---|---|---|
| F-01 | Resuelto | La celda vacía incrementa la columna antes del `CONTINUE`. |
| F-02 | Resuelto | `CARTOLAS_BANCOS.GLOSA = LEFT(COALESCE(GLOSA, CONCEPTO), 20)`; `CONCEPTO` completo. Sin cambio de esquema. |
| F-04 | Parcial | La reescritura de fechas se mantiene (decisión del desarrollador), pero usa el separador del formato en vez de `;` fijo. |
| F-08 | Resuelto | Códigos de tipo leídos de la fila `TIPO_MOVIMIENTO` (o de cualquier fila, para formatos anteriores). |
| F-09 | Resuelto | Período conciliado o cerrado → `RESULTADO = 0` con `MENSAJE_ERROR`, sin borrar nada. |
| F-12 | Resuelto | Los destinos técnicos se ignoran y `CARTOLAS_BANCOS` recibe todos los datos leídos. |
| F-15 | Resuelto | `TextDecoder` UTF-8 con respaldo Windows-1252, sin BOM. |
| F-16 | Resuelto | Vista previa con primeras 20 líneas y totales; resumen al importar. |
| F-17 | Parcial | Aviso (con confirmación) de fechas fuera del período y de formato de otro banco. Cuenta del archivo sin control. |
| F-20 | Resuelto | La fecha se limpia en cada línea. |
| F-22 | Resuelto | Pie del extracto y fechas con hora: ver §12.2. |
| I-01 | Resuelto antes | El sync con FUTURO64 dejó `PROC_GET_BANCO_X_CONCILIAC` sin el filtro de `FORMATO_IMPORTACION`. |
| I-02 | Resuelto | "Importar" sin formato pide elegirlo (salvo lectores antiguos PROMED/AMSA). |
| I-05 | Parcial | `alert` → `BSAlert` en el camino con formato; el camino antiguo no se tocó. |

Siguen abiertos F-06, F-10, F-14, F-18, F-19, I-03 e I-04. Pendiente pedido por el desarrollador:
importar Excel con formato (próximo change). Scripts en `db-scripts/ImportarCartola/aplicados/` y
respaldo en `rollback/` (ISO-8859-1).

### 12.1 Excel y líneas sin fecha (change `dreg-importar-cartola-excel`, 2026-11-19)

- **Excel (`.xls` / `.xlsx`)**: el webservice solo trae ClosedXML, que no lee `.xls` BIFF8. Se creó la
  Función Externa `LEER_EXCEL_CARTOLA` (1117429, C# sin librerías: OLE2 + BIFF8 y xlsx con
  `System.IO.Compression`/`System.Xml.Linq`), que convierte la primera hoja visible a texto con el
  separador del formato: fechas `dd/mm/aaaa`, números con punto decimal sin miles. La pantalla
  reconoce el Excel por sus primeros bytes, lo guarda en base64 y lo convierte antes de la vista
  previa o de importar (`prepararTextoCartola`); formato, vista previa e importación no cambian.
  Probado contra el Libro Banco de Banco Continental (`.xls` y copia `.xlsx`): mismo texto que la
  referencia `xlrd`. Requiere reiniciar el webservice para cargar la función.
- **Líneas sin fecha**: `PRV_LEER_LINEAS_CARTOLA` marca `SIN_FECHA = 1` cuando el formato tiene
  columna `FECHA` y la línea no la trae (totales, notas al pie). `PROC_IMPORT_CARTOLA` no las graba y
  `PROC_LIST_VISTA_PREVIA_CARTOLA` no las muestra ni suma; ambos las cuentan en `LINEAS_SIN_FECHA`.
  Formatos sin columna de fecha: sin cambios.
- **Hallazgo nuevo (F-21)**: la reescritura de fechas del navegador (`dd/mm/aaaa` → `d/m/aaaa`, F-04)
  rompe los formatos legados que tienen fecha **sin separador** (lectura por posición `DDMMAAAA`): un
  día o mes de un dígito se lee mal o falla (verificado con el formato 11 de DESARROLLO). Desde el
  paso 1 un formato nuevo no puede guardarse sin separador de fecha; los existentes hay que
  corregirlos en el ABM.
- **Riesgo**: el lector normaliza solo las celdas **numéricas y de fecha** de Excel; las celdas de
  texto (frecuentes en extractos, p. ej. Sudameris: `02/11/26`, `-394.659`) llegan tal cual. Un
  formato con separadores que no corresponden al tipo de celda lee mal los importes; la guía del ABM
  de formatos y el tutorial (§2.10) lo explican y la vista previa lo muestra antes de grabar.

### 12.2 Registros al pie del extracto y fechas con hora (F-22, change `dreg-importar-cartola-lineas-al-pie`, 2026-12-04)

- **F-22 · Media · La importación se rompía con registros después del detalle o con fechas con hora.**
  `PRV_LEER_LINEAS_CARTOLA` pasaba la celda de fecha a `PROC_FECHA_STR_TO_DATE`, cuyo parámetro admite 10
  caracteres: un pie con texto en la fecha o una fecha con hora daba "string right truncation expected
  length 10, actual 21". Solo se ignoraban las líneas con la fecha vacía, y una celda de importe con
  texto ("Total") también rompía el `CAST`.
- **Resuelto, sin campo nuevo en el formato**: el lector valida la fecha antes de convertirla
  (`PRV_VALIDAR_FECHA_LINEA`), toma solo lo anterior al primer espacio (fecha con hora), ignora todo lo
  posterior a la última línea con fecha válida sin leer sus demás celdas (se cuenta en
  `LINEAS_SIN_FECHA`) y, ante una fecha no vacía e inválida entre datos válidos, corta con
  `EX_CARTOLA_FECHA_INVALIDA` indicando línea y valor.
- **Verificado** el 2026-12-04 en DESARROLLO (pie con texto en fecha y en importe, fecha con hora,
  fecha inválida y vacía en medio, sin fecha válida, formato sin columna de fecha) y en producción de un
  cliente con el Excel que había fallado.
- **Límites**: formato sin columna de fecha (no reconoce el pie); un pie con fecha válida se tomaría como
  dato (ahí correspondería un campo explícito de líneas finales a saltar, change aparte); una fecha mal
  escrita en la última línea de datos se ignora como pie y solo se nota en el aviso de líneas ignoradas.
- Scripts en `db-scripts/ImportarCartola/aplicados/` (20261204-05 a 07) y respaldo en `rollback/`;
  despliegue para otras bases en `docs/despliegues/ImportarCartola-lineas-al-pie.sql`.

## 13. Paso 4: Pre Conciliación entendible (change `dreg-preconciliacion-entendible`, 2026-11-20)

Motor de cruce nuevo (`PROC_CONCILIAR_AUTOMATICO`, `PRV_CONCILIAR_PAR`, `PROC_LIST_SUGERENCIAS_CONCILIA`,
`PROC_CONCILIAR_PARES`, `PROC_GET_RESUMEN_CONCILIACION`, `PROC_SET_TOLERANCIA_CUENTA`) y pantalla
reestructurada en cuatro secciones. `PROC_CONCILIACION_CARTOLAS_JK3` queda sin consumidores (se retira en
un change aparte). Tolerancia por cuenta en `CUENTAS_FONDOS.DIAS_TOLERANCIA_CONCILIACION` (NULL = 3).

| Hallazgo | Estado en DESARROLLO | Cómo |
|---|---|---|
| PC-03 | Resuelto | Manual y automático comparten convención: sistema Debe (ingreso) ↔ banco Haber (abono); la pantalla valida lados opuestos y no mezcla tipos en un lado. |
| PC-04 | Resuelto | Una línea del banco se usa una sola vez (en las dos pasadas, el manual y las sugerencias revalidan el par). |
| PC-05 | Resuelto | Manual y automático usan el mismo importe (`IMPORTE`); diferencia cero (0,10 solo en `PRJ_AREVALO`). |
| PC-06 | Resuelto | Cruce desacoplado de `BANCOS.FORMATO_IMPORTACION` y de los precompiladores: referencia normalizada, luego importe+lado+fecha. |
| PC-07 | Resuelto | El automático devuelve resumen (por referencia, por importe, pendientes de cada lado, sugerencias, tolerancia). |
| PC-11 | Resuelto | Se quitó "Guardar": todo se graba al conciliar (`SEL_TEMPORAL = 0`); botón solo para confirmar las viejas sin guardar. |
| PC-12 | Resuelto | Se quitó `DatosValidos`: las fechas ya no se tipean, salen del período. |
| PC-13 | Resuelto | Se eliminó el filtro por subcadena de importe; lo reemplaza la columna Sugerencia. |
| PC-14 | Resuelto | Tipo de saldo con chips (Ingreso/Egreso, Cargo/Abono) en vez de pintar filas por índice. |
| PC-15 | Resuelto | Un `ONPINTARCELDA` y un `SELECCIONFILA` por grilla (y por columna donde existía), todos con la misma lógica. |
| PC-16 | Resuelto | Formato de importes por `jk_Numero`; sin `<th>` ni `toFixed()` en las celdas. |
| PC-17 | Resuelto | Sin `fetch`, `alert`, `setTimeout` con texto ni CDN (HTMLBOX 111121462 eliminado). |
| PC-18 | Resuelto | Todo error de webservice se avisa con `BSAlert` (`ejecutarWS` + `conSpinner`). |
| PC-19 | Resuelto | Se quitó el visor de imágenes, las funciones sin uso, los 8 botones ocultos y las solapas vacías. |
| PC-20 | Resuelto | Un solo **Imprimir** (`ConciliacionBancaria`) con `VER_TODO` coherente con el check. |
| N-1 | Resuelto | `PROC_IMPORT_CARTOLA` graba 0 en vez de NULL y `PROC_GEN_MOVIMIEN_CARTOL` etiqueta con `COALESCE`. |

Siguen abiertos PC-08 (limpieza e índices de las tablas SEMI), PC-09, PC-10 (sin "Eliminar todo" el riesgo
baja, pero Desconciliar no mira `SEL_TEMPORAL`), PC-12, PC-21, PC-22 y PC-23. El cierre del período
exigiendo cuadre y el reporte de conciliación quedan para el change C.

**Verificación del motor (período de prueba 724, BANCO SUDAMERIS CTA CTE, 2021, 24 líneas armadas a
partir de movimientos reales con fechas corridas)**: 5 conciliados por referencia, 17 por importe y
fecha, 2 pendientes del sistema (omitidos a propósito) y 2 del banco (solo del banco); ninguna línea del
banco con más de un vínculo; una segunda corrida concilia 0; un período cerrado devuelve el mensaje y no
toca nada; un par inventado se informa como omitido. Datos de prueba y su limpieza en
`db-scripts/PreConciliaciones/datos-prueba/`.

**Pruebas pendientes en pantalla** (task 5.2): usuario `JK3DEV1` (con los tipos de comprobante del usuario 44
asignados por `alta-tipos-comprobante-jk3dev1.sql`) sobre el período 724.
