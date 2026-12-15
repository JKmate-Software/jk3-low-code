# Spec Delta

## Purpose

Permite importar en `abm/ImportarCartola` la cartola que el banco entrega como planilla Excel
(`.xls` o `.xlsx`), sin convertirla a mano, interpretándola con los mismos formatos de cartola que un
CSV.

## ADDED Requirements

### Requirement: Excel detectado al elegir el archivo
Al elegir un archivo en el control `archivo` de `abm/ImportarCartola`, la pantalla SHALL reconocer
un Excel `.xls` (97-2003) o `.xlsx` por su contenido, sin que el usuario indique el tipo, y SHALL
tratar cualquier otro archivo como texto separado, igual que antes.

#### Scenario: Excel del banco
- **WHEN** el usuario elige `LIBRO BCO CONTI AL 15-11.xls` en el control `archivo`
- **THEN** `lblNombreArchivo` muestra el nombre del archivo y la vista previa y la importación leen
  la planilla convertida, sin pedir otro dato

#### Scenario: CSV sin cambios
- **WHEN** el usuario elige un `.csv`
- **THEN** se lee como texto con su codificación (UTF-8 o Windows-1252), como hasta ahora

### Requirement: Conversión de la planilla a texto con el formato
La Función Externa `LEER_EXCEL_CARTOLA` SHALL convertir la primera hoja visible en una línea por fila,
con las celdas en el orden de las columnas de Excel (A = columna 1 del formato) separadas por el
`CARACTER_SEPARADOR` del formato elegido, y cada fila con la misma cantidad de columnas aunque sus
últimas celdas estén vacías.

#### Scenario: Columnas por posición
- **WHEN** se convierte `LIBRO BCO CONTI AL 15-11.xls` con separador `;`
- **THEN** cada línea de movimiento tiene 24 columnas, la columna 1 es la fecha y la 7 el importe
  de la columna G de la planilla

#### Scenario: Separador dentro de un texto
- **WHEN** una celda de texto contiene el separador del formato
- **THEN** el separador de esa celda se reemplaza por una coma y las columnas no se corren

### Requirement: Fechas e importes normalizados
La conversión SHALL entregar las celdas con formato de fecha como `dd/mm/aaaa` y los números con
punto decimal, sin separador de miles ni símbolos, sin importar cómo los muestre la planilla.

#### Scenario: Fecha e importe de la planilla
- **WHEN** la planilla muestra la fecha `02/11/2026` y el importe `2.750` con formato de miles
- **THEN** la línea convertida trae `02/11/2026` y `2750`

#### Scenario: Importe con decimales
- **WHEN** una celda numérica vale 1234,5
- **THEN** la línea convertida trae `1234.5`

### Requirement: Archivo que no se puede leer
Si el archivo no es un Excel válido, `LEER_EXCEL_CARTOLA` SHALL devolver `RESULTADO = 0` con un
`MENSAJE_ERROR` que diga por qué, y la pantalla SHALL mostrarlo con `BSAlert` sin leer ni grabar
nada.

#### Scenario: Excel dañado
- **WHEN** el usuario elige un `.xls` incompleto y pide la vista previa
- **THEN** se muestra "No se pudo leer el Excel: ..." y la grilla `GRILLA_VISTA_PREVIA` queda vacía

### Requirement: El formato elegido se aplica al Excel
La vista previa (`PROC_LIST_VISTA_PREVIA_CARTOLA`) y la importación (`PROC_IMPORT_CARTOLA`) de un
Excel SHALL usar el texto convertido con el separador del formato seleccionado en `ddlFormatoBanco`
en ese momento, con los mismos avisos, totales y mensajes que un CSV.

#### Scenario: Cambio de formato después de elegir el Excel
- **WHEN** el usuario elige el Excel, después cambia `ddlFormatoBanco` a un formato con otro
  separador y pide la vista previa
- **THEN** la planilla se convierte con el separador del formato nuevo

#### Scenario: Importación del Libro Banco de prueba
- **WHEN** con el formato "PRUEBA EXCEL - LIBRO BANCO CONTINENTAL" y el período 01/11/2026–16/11/2026
  de la cuenta 1073742464 se importa `LIBRO BCO CONTI AL 15-11.xls`
- **THEN** `PROC_IMPORT_CARTOLA` graba 61 movimientos en `CARTOLAS_BANCOS` y el mensaje informa 2
  líneas sin fecha ignoradas

### Requirement: Excel sin formato
Con un Excel elegido y sin formato en `ddlFormatoBanco`, "Importar" SHALL pedir elegir el formato del
banco, también en los clientes que usan los lectores antiguos por banco.

#### Scenario: Excel con el lector antiguo
- **WHEN** en un cliente PROMED o AMSA se elige un `.xlsx` sin formato y se presiona Importar
- **THEN** se muestra "Para importar un Excel eleg&iacute; el formato del banco." y no se llama a
  `GrabarImportacion`
