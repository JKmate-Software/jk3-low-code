## Purpose

Define qué totales muestra el PDF del Libro IVA Compras del formulario `abm/LibroIVACompras` y qué
libro (IVA u honorarios) baja la exportación a Excel según la opción elegida por el operador.

## ADDED Requirements

### Requirement: El Total General del PDF incluye el total de Exento

El SP `LIST_LIBRO_IVA_COMPRA_ARG_FMT`, que alimenta el reporte `SR_Libro_IVA_Compra_ARG`, SHALL
devolver en la fila de `TIPO_BANDA` = 4 ("Total General:") la columna `EXENTO` con la suma de
`EXENTO` de todos los comprobantes del detalle, formateada con `FORMATO_IMPORTES_CON_SEP` igual que
`NETO_IVA`, `NO_GRAVADO` y `TOTAL` de esa misma fila.

El valor SHALL coincidir con el que muestra la fila "Transporte anterior:" de la última página más
el exento de los comprobantes de esa página. La firma del SP (parámetros de entrada y columnas de
salida) SHALL mantenerse sin cambios.

#### Scenario: Período con comprobantes exentos

- **WHEN** el operador imprime el libro (botón `CONTROL_FORM_10080841`, "Imprimir") para un período
  y empresa con comprobantes de `EXENTO` distinto de cero
- **THEN** la fila "Total General:" del PDF muestra en la columna Exento la suma del exento del
  período, con separador de miles y decimales

#### Scenario: Período sin comprobantes exentos

- **WHEN** el operador imprime el libro para un período en el que ningún comprobante tiene exento
- **THEN** la fila "Total General:" muestra `0,00` en la columna Exento, no la celda vacía

### Requirement: La exportación a Excel respeta el libro elegido

El evento `click` de `BTN_EXPORTAR` (función `BTN_EXPORTAR_CLICK`) SHALL enviar
`ES_LIBRO_HONORARIOS = 1` al webservice de consulta cuando está tildado el radio
`#rbLibroHonorario` ("Libro de Honorario"), con el mismo criterio que ya aplican "Imprimir" y la
carga de la grilla. Con "Libro de IVA" tildado, o sin ninguno, SHALL omitir el parámetro (el SP lo
toma como 0).

El parámetro SHALL enviarse solo a los webservices que lo declaran: `PROC_GET_LIBRO_IVA_COMPRAS`
(rama por defecto, p. ej. `PRJ_CHILE`) y `PROC_GET_IVA_COMPRAS_GRAL` (`PRJ_ARGENTINA`). Bajo
`PRJ_FUTURO` (`PROC_GET_LIBRO_IVA_COMPRAS_FUT`, que no lo declara) la llamada SHALL quedar igual que
hoy.

Las columnas, el orden y el nombre del archivo exportado (`libro_iva_compras.xlsx`) SHALL quedar
sin cambios.

#### Scenario: Exportar el libro de honorarios

- **WHEN** el operador tilda "Libro de Honorario", elige período y empresa y presiona Exportar
- **THEN** el Excel trae solo comprobantes de tipos con `TIPOS_COMPROBANTES.LIBRO_HONORARIOS = 1`
  (en VU y PF, el tipo `BH`), los mismos que muestra el PDF de honorarios del mismo período

#### Scenario: Exportar el libro de IVA

- **WHEN** el operador tilda "Libro de IVA" (o no tilda ninguno) y presiona Exportar
- **THEN** el Excel trae los comprobantes de tipos con `IVA_COMPRAS = 1`, igual que hoy

#### Scenario: Instalación Futuro

- **WHEN** existe el precompilador `PRJ_FUTURO` y el operador presiona Exportar
- **THEN** la llamada a `PROC_GET_LIBRO_IVA_COMPRAS_FUT` no incluye `ES_LIBRO_HONORARIOS` y el Excel
  sale igual que antes del cambio
