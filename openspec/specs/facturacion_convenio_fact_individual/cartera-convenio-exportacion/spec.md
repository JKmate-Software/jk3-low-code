# facturacion_convenio_fact_individual/cartera-convenio-exportacion Specification

## Purpose

Permitir exportar a Excel la cartera de deuda de un convenio con el mismo layout que usa la importación de pagos de la
entidad, y volver a importar ese Excel para conciliar lo pagado contra la deuda, en Facturación de convenios.

## Requirements

### Requirement: Exportar la cartera del convenio a Excel
El formulario SHALL ofrecer un botón "Exportar cartera" (`BTN_EXPORTAR_CARTERA`). El botón SHALL estar deshabilitado
hasta que se ejecute Actualizar y SHALL volver a deshabilitarse al limpiar el formulario. Al presionarlo, el sistema
SHALL descargar un archivo `.xlsx` con todas las cuotas de la cartera generada por el último Actualizar (las filas del
`GENERADOR` actual), tildadas o no.

#### Scenario: Exportación tras Actualizar
- **WHEN** el usuario elige la entidad y las fechas, presiona Actualizar y después "Exportar cartera"
- **THEN** se descarga un `.xlsx` con una fila por cuota de la cartera generada

#### Scenario: Botón deshabilitado sin cartera
- **WHEN** el formulario recién se abre o se limpió
- **THEN** "Exportar cartera" está deshabilitado

#### Scenario: Cartera vacía
- **WHEN** el usuario presiona "Exportar cartera" y la cartera generada no tiene cuotas
- **THEN** no se descarga ningún archivo y se muestra un mensaje que lo informa

### Requirement: Layout del archivo exportado
El archivo exportado SHALL tener una fila de encabezado y SHALL incluir, en este orden y en las columnas A a I:
`COD_CONFIGURACION`, `CLIENTE`, `FECHA`, `NRO_DOCUMENTO`, `IMPORTE`, `COD_CREDITO`, `SALDO_CLIENTE`, `ORDEN_INTERNO`,
`CODIGO_EXTERNO_2`. Cada fila SHALL corresponder a una cuota, con:
- `FECHA` = fecha de vencimiento de la cuota, como texto `YYYY-MM-DD`.
- `IMPORTE` = monto de la cuota (`MONTO`), numérico.
- `COD_CREDITO` = crédito de la cuota, si tiene.
- `SALDO_CLIENTE` y `ORDEN_INTERNO` vacíos.
- Las tres claves de cruce (`COD_CONFIGURACION`, `NRO_DOCUMENTO`, `CODIGO_EXTERNO_2`) con su valor cuando la cuota lo
  tiene.

#### Scenario: Columnas y claves
- **WHEN** se abre el archivo exportado
- **THEN** la primera fila es el encabezado con las 9 columnas en orden, y cada fila siguiente trae certificado,
  cliente, vencimiento, documento, monto, crédito, dos columnas vacías y código externo 2

#### Scenario: Monto sin bonificación
- **WHEN** el convenio tiene un porcentaje de bonificación (`DESCUENTO`)
- **THEN** `IMPORTE` igual muestra el monto bruto de la cuota (supuesto a confirmar con el cliente)

### Requirement: Importar el archivo de pagos en Excel o CSV
El control de archivo de importación (`ARCHIVO_CSV`) SHALL aceptar archivos `.xlsx` además de `.csv`. Un `.xlsx`
SHALL interpretarse con el mismo layout de 9 columnas por posición, descartando la fila de encabezado, y SHALL cargarse
igual que un CSV. Las fechas SHALL aceptarse como fecha de Excel o como texto `YYYY-MM-DD` o `DD/MM/YYYY`. Los
importes SHALL aceptarse como número de Excel o como texto con coma o punto decimal. Las filas sin ningún dato SHALL
ignorarse. El CSV SHALL seguir funcionando como hasta ahora, y se mantienen las validaciones actuales: criterio de
búsqueda tildado, Actualizar previo y tamaño máximo de 4 MB. En un `.xlsx`, una celda vacía de `COD_CONFIGURACION`,
`COD_CREDITO`, `SALDO_CLIENTE`, `ORDEN_INTERNO` o `IMPORTE` SHALL aceptarse. `FECHA` SHALL ser obligatoria en toda
fila con datos.

#### Scenario: Ida y vuelta sin cambios
- **WHEN** el usuario exporta la cartera y vuelve a importar ese mismo `.xlsx` sin modificarlo, con cualquiera de los
  tres criterios de búsqueda
- **THEN** la importación termina sin errores y, después de Preparar y Tildar, todas las cuotas exportadas quedan
  tildadas y la grilla "No encontrados" queda vacía

#### Scenario: Excel editado por la entidad
- **WHEN** la entidad abre el `.xlsx`, cambia importes (por ejemplo `1.234,50`) y lo guarda, y Excel convierte la
  columna `FECHA` a fecha
- **THEN** la importación interpreta correctamente fechas e importes, sin invertir día y mes

#### Scenario: Columnas vacías en el Excel
- **WHEN** el `.xlsx` trae vacíos `COD_CONFIGURACION`, `COD_CREDITO`, `SALDO_CLIENTE`, `ORDEN_INTERNO` o `IMPORTE`
- **THEN** la importación no falla por conversión de datos y las filas se procesan igual que un archivo completo

#### Scenario: Fila sin fecha
- **WHEN** alguna fila del `.xlsx` con datos no tiene `FECHA` o tiene una fecha inválida
- **THEN** no se importa ninguna fila y se informa qué filas tienen la fecha con problema

#### Scenario: CSV existente
- **WHEN** el usuario importa un `.csv` con el formato actual
- **THEN** se procesa igual que antes del cambio

#### Scenario: Formato no soportado
- **WHEN** el usuario elige un archivo que no es `.csv` ni `.xlsx`
- **THEN** se muestra un mensaje de formato no soportado, se limpia el control y no se importa nada

### Requirement: Conciliación entre lo informado y lo pagado
Después de importar el archivo de pagos, Preparar y Tildar, el formulario SHALL permitir ver las diferencias con lo que
ya existe: la grilla "No encontrados" (pagos no identificados o con diferencia de importe) y las cuotas no tildadas de
la grilla de cuotas (deuda sin pagar). La comparación SHALL hacerse contra la cartera actual del convenio (supuesto a
confirmar con el cliente).

#### Scenario: Pago parcial
- **WHEN** la entidad devuelve el archivo con el importe de una cuota menor al exportado
- **THEN** después de Tildar esa cuota queda con monto parcial y la diferencia se ve en la conciliación

#### Scenario: Cuota no pagada
- **WHEN** la entidad borra del archivo la fila de una cuota
- **THEN** después de Tildar esa cuota queda sin tildar en la grilla de cuotas
