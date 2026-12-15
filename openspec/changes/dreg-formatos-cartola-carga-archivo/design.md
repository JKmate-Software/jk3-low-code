# Design

## Context

Motivación y alcance: ver `proposal.md`. Estado actual de `abm/formatos_cartolas_bancos` (100841252):

- Cabecera: `FORMATO`, `TIPO_ARCHIVO` (`CONTROL_FORM_100843621`, informativo), `COD_BANCO`
  (`CONTROL_FORM_100843622`), `CARACTER_SEPARADOR` (`CARACTER_SEPARADORID`), `CANT_FILAS_EXCLUIR`
  (`CONTROL_FORM_100843624`), `CANT_DERECHA_EXCLUIR`, `CANT_IZQUIERDA_EXCLUIR`, `DELIMITADOR_CADENA`
  (`CONTROL_FORM_111746316`).
- `GRILLA_DETALLE` (100845807, tabla `DET_FORMATOS_CARTOLAS_BANCOS`): `NUMERO_COLUMNA`,
  `CAMPO_REFERENCIA`, `TIPO_DATO` (`TIPO_DE_DATO`), `FORMATO_FECHA`, `SEPARADOR_FECHA/DECIMAL/MILES`,
  `USAR_VALOR_ABSOLUTO` (`USA_VALOR_ABSOLUTO`), `CAMPO_REFERENCIA_NEGATIVO`, `VALOR_DEBE`, `VALOR_HABER`.
  Los combos guardan `valor;texto` (helper `valorCombo`) y se completan con
  `JKSelectInstances["<ID>_ROW_<fila>"].selectItem(valor, texto)`. Las filas se agregan con
  `FuncionesGrillas.agregarFilaInline` (patrón de `GRILLA_DETALLE_ANTESAGREGARFILAFORM`).
- Validación al guardar: `validarFormatoCartola()` en `FORM_SCRIPTS` → `PROC_VAL_FORMATO_CARTOLA`.
- Destinos vigentes: `PROC_LIST_CAMPOS_REF_CARTOLA` (25 códigos, ya cacheados en
  `camposReferenciaCartola`); órdenes de fecha: `PROC_LIST_FMT_FECHA_CARTOLA`.
- Convención del idioma del banco: `DEBE` = débito/cargo, `HABER` = crédito/abono
  (`PRV_LEER_LINEAS_CARTOLA`, spec `configuracion-formato-cartola`).
- Excel: el webservice JK3 no lee `.xls` BIFF8; el change `dreg-importar-cartola-excel` resolvió la
  lectura con una Función Externa C# sin librerías (`LEER_EXCEL_CARTOLA`: OLE2/BIFF8 y OpenXML,
  fechas `dd/mm/aaaa`, números con punto sin miles). Funciones Externas: clase `FuncionesCSharp :
  BaseFuncionesCSharp`, `Ejecutar()`, parámetro JSON en `base.Parametro`; en JS
  `WebserviceJKMT.FuncionExterna(nombre, params, ok, error)`.

## Goals / Non-Goals

**Goals:**
- Que subir una muestra del banco deje la cabecera y la grilla casi listas, con el motivo de cada
  propuesta visible para revisar.
- Que el análisis no proponga configuraciones que `PROC_VAL_FORMATO_CARTOLA` rechazaría por un error
  evitable (falta de fecha, importe sin separador decimal, etc.).

**Non-Goals:**
- Guardar el formato o elegir banco/nombre automáticamente.
- Aprender de formatos guardados (por banco) o usar IA externa: la detección es determinística.
- Elegir la hoja de un Excel (se lee la primera visible), celdas combinadas, Excel con contraseña,
  `.xlsb`, `.ods`.
- Cambiar `PROC_IMPORT_CARTOLA`, `PRV_LEER_LINEAS_CARTOLA` o el formulario `abm/ImportarCartola`.

## Decisions

**D1 — El análisis corre en una Función Externa C# `ANALIZAR_ARCHIVO_CARTOLA`.** Entrada
`{CONTENIDO (base64), NOMBRE_ARCHIVO}`. Detecta el tipo por contenido (`D0 CF 11 E0` = `.xls`,
`50 4B` = `.xlsx`; el resto, texto, decodificado como UTF-8 con retroceso a ISO-8859-1). El Excel se
convierte a una matriz de celdas con la lógica del lector de `LEER_EXCEL_CARTOLA` (copiada como clase
anidada en `FuncionesCSharp`; las Funciones Externas no comparten código). Salida (diccionario con
claves en mayúsculas, como `LEER_EXCEL_CARTOLA`): `RESULTADO`, `MENSAJE_ERROR`, `TIPO_ARCHIVO`
(`Xls`/`Xlsx`/`Csv`/`Txt`), `CARACTER_SEPARADOR`, `DELIMITADOR_CADENA`, `CANT_FILAS_EXCLUIR`,
`FILAS_DATOS`, `AVISOS` (lista de textos), `MUESTRA` (primeras ~8 filas de datos, valores ya como
texto) y `COLUMNAS` (por columna: `NUMERO_COLUMNA`, `ENCABEZADO`, `CAMPO_REFERENCIA`, `TIPO_DATO`,
`FORMATO_FECHA`, `SEPARADOR_FECHA`, `SEPARADOR_DECIMAL`, `SEPARADOR_MILES`, `USAR_VALOR_ABSOLUTO`,
`CAMPO_REFERENCIA_NEGATIVO`, `VALOR_DEBE`, `VALOR_HABER`, `CONFIANZA` 1-3, `MOTIVO`).
- *Alternativas*: heurística en JS (no puede leer `.xls`; mezcla lógica pesada con la pantalla);
  un SP/webservice (Firebird no parsea archivos); lector de Excel compartido con
  `LEER_EXCEL_CARTOLA` (no hay librería común y esa función aún no está archivada).

**D2 — Las columnas de un Excel y las de un CSV son lo mismo.** Excel: la función arma la matriz de
celdas directo (fechas con formato de fecha → `dd/mm/aaaa`, números → punto decimal sin miles, igual
que `LEER_EXCEL_CARTOLA`) y propone separador `;`, `SEPARADOR_DECIMAL = .`, fecha `DMA` con `/`, para
que coincida con lo que luego lee `abm/ImportarCartola` (que convierte el Excel con esos mismos
criterios). Texto: se parte por el separador detectado respetando comillas y se analizan los textos
tal cual (el usuario configura los separadores como se ven).

**D3 — Detección por capas, siempre con motivo y confianza.**
1. *Separador (texto)*: para `; , tab |` contar columnas por línea (fuera de comillas) sobre las
   primeras ~50 líneas no vacías; elegir el que tiene la cantidad más frecuente ≥ 2 y la mayor
   constancia. Sin candidato: error claro.
2. *Encabezado*: `CANT_FILAS_EXCLUIR` = cantidad de filas no vacías antes de la primera fila a partir de
   la cual la mayoría de las filas siguientes comparten patrón (columna de fecha con fecha válida). Si
   la fila inmediatamente anterior tiene solo texto donde las de datos tienen fecha/número, es la fila
   de nombres de columna: se salta y se usa como `ENCABEZADO`. Las filas sin fecha al final (totales)
   no cuentan: `PRV_LEER_LINEAS_CARTOLA` ya las ignora.
3. *Tipo por columna* (sobre las filas de datos, ignorando vacías): fecha si ≥ 80 % de los valores
   encajan en `d/m/a` con `/ - .` (orden por un valor con un componente > 12 y año de 4 o 2 dígitos;
   ambiguo → `DMA` con aviso); número si ≥ 80 % encajan en un patrón numérico (decimal y miles por la
   posición del último separador: un único separador con 3 dígitos a la derecha y más de un grupo es
   miles; con 1-2 dígitos es decimal; con ambos, el último es el decimal); entero si todos son enteros;
   si no, texto.
4. *Destino (`CAMPO_REFERENCIA`)*: puntaje por columna entre el encabezado (normalizado sin acentos ni
   mayúsculas; sinónimos: fecha/data; concepto/descripcion/detalle/glosa/historico; debito/cargo/
   egreso/debe/saque; credito/abono/ingreso/haber/deposito; saldo; operacion/referencia/comprobante/
   nro/secuencia/documento) y el contenido (ver spec). Se asigna solo si el puntaje supera un umbral y
   cada destino va a una sola columna (la de mayor puntaje); el empate o una confianza baja deja la
   columna sin destino. Regla de pares: dos columnas numéricas excluyentes → `DEBE`/`HABER` (cuál es
   cuál por encabezado; sin encabezado útil, se avisa y se ordena izquierda = `DEBE`); una numérica con
   negativos → `HABER` + `CAMPO_REFERENCIA_NEGATIVO = DEBE` + `USAR_VALOR_ABSOLUTO`; texto con 2
   valores distintos de ≤ 3 caracteres junto a un importe → `TIPO_MOVIMIENTO` con D/DB/CARGO/- como
   código de débito (`VALOR_HABER`) y C/CR/ABONO/+ como código de crédito (`VALOR_DEBE`); si no se
   puede decidir cuál código es cuál, ambos se dejan vacíos y se avisa.
5. *Salida segura*: la propuesta final se revisa con las mismas reglas de `PROC_VAL_FORMATO_CARTOLA`
   (extraer su DDL con `extract_ddl` antes de codificar). Si algo obligatorio falta (fecha, importe,
   separadores), se agrega un aviso explícito; no se inventan columnas.

**D4 — Pantalla.** Controles nuevos en la cabecera, creados con `crear_control`: control de archivo
(mismo tipo, límite y manejo base64 que el de `abm/ImportarCartola`; se confirma el
`COD_TIPO_CONTROL` con `listar_tipos_control`), botón "Analizar archivo" y un HTMLBOX con la vista
previa. Los controles de archivo y botón no pertenecen a la tabla (`CAMPO` vacío). Eventos con
`crear_evento_control` (tipo según `skills/esquema-eventos.json`). La lógica va en funciones de
`FORM_SCRIPTS` (camelCase): `analizarArchivoCartola`, `mostrarVistaPreviaFormato`,
`aplicarPropuestaFormato`. La llamada es `WebserviceJKMT.FuncionExterna` con `callbackError` visible
(`BSAlert`); la vista previa se arma con una plantilla `[MARCADOR]` + `.replace()` y se escapa el texto
del archivo para no inyectar HTML. Aplicar: `BSConfirm` si hay filas; limpia la grilla con
`FuncionesGrillas` y agrega cada fila con `agregarFilaInline`, completa los combos con
`selectItem`. Código en español sin tildes en identificadores; textos con acentos como entidades HTML.
Sin `fetch`/`$.ajax`; sin librerías por CDN.
- *Alternativa*: un modal propio con el asistente completo. Se descarta por tamaño; la vista previa en
  la misma pantalla alcanza.

**D4b — Ajustes de implementación (2026-11-23).** El análisis corre al elegir el archivo (evento `change` de `archivoMuestraFormato`, tipo INPUT FILE 7), sin botón "Analizar"; "Aplicar al formato" es un botón dentro del HTMLBOX `previaArchivoFormato`. `TIPO_ARCHIVO` solo admite `Csv`, `Txt` y `Xls` (dominio `TIPO_ARCHIVO`): un `.xlsx` se informa como `Xls`. Las columnas cuyo encabezado es un identificador (cédula, factura, cuenta...) no se toman como importe.

**D5 — Se aplica a la pantalla, no a la base.** Nada se guarda hasta el guardado normal, que valida con
`PROC_VAL_FORMATO_CARTOLA`. Si el usuario edita la propuesta, manda lo que edita.

## Risks / Trade-offs

- [Un banco con un formato muy distinto engaña a la heurística] → Cada propuesta lleva nivel de
  seguridad y motivo; las dudosas quedan sin destino; la validación al guardar y la vista previa de
  Importar Cartola son la red de seguridad.
- [Fechas ambiguas (todas con día ≤ 12)] → Se propone `DMA` y se avisa.
- [Importe con una sola columna y sin negativos: no se sabe si es débito o crédito] → Se propone como
  `HABER` sin `CAMPO_REFERENCIA_NEGATIVO` y se avisa que falta distinguir débitos de créditos.
- [Hay que reiniciar el webservice para cargar la función] → Lo hace el desarrollador; la task no se
  marca hasta probarla.
- [Archivos grandes en base64] → Se mantiene el límite de 4 MB del control de archivo; solo se analizan
  las primeras filas.
- [El compilador de Funciones Externas puede no referenciar `System.IO.Compression`/`System.Xml.Linq`]
  → Ya se resolvió igual en `LEER_EXCEL_CARTOLA`; si falla `.xlsx`, se avisa y se prueba con ClosedXML.

## Migration Plan

1. Crear la Función Externa en DESARROLLO, reiniciar el webservice y probarla con archivos de muestra.
2. Controles, eventos y guía; `compilar_y_previsualizar`.
3. Prueba en pantalla con Excel y CSV reales.
Rollback: desactivar la Función Externa (`ACTIVO`) y volver a la versión anterior de `FORM_SCRIPTS`
(`COD_MODIFICACION`); los controles nuevos se eliminan con `eliminar_control`.

## Open Questions

- Enviar `ANALIZAR_ARCHIVO_CARTOLA` al VCS central y desplegar en otras bases queda para después de
  probarla en DESARROLLO.
