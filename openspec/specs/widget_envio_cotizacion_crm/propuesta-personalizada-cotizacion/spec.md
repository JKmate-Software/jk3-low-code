# propuesta-personalizada-cotizacion Specification

## Purpose

Define el PDF de cotización con formato de "Propuesta personalizada" que `abm/widget_envio_cotizacion_crm`
muestra y envía al prospecto: cómo se elige el reporte por configuración y qué datos calcula
(número, validez del precio, monto diario, vencimientos de cuotas y contacto del asesor).

## Requirements

### Requirement: Reporte de cotización elegido por configuración
`verPDF()` (evento `FORM_SCRIPTS` de `abm/widget_envio_cotizacion_crm`) SHALL abrir, para una cotización
de producto (`cod_cotizacion_mov` informado y sin `filtro`), el reporte cuyo nombre está en la macro
`CRMREPCOTZ` de `CONFIGURACION_GENERAL`, con el parámetro `COD_COTIZACION_MOV_IN`. Si la macro no existe
o está vacía, MUST abrir `crm_cotizacion_valle_angeles` como hasta ahora. Las ramas de multicotización
(`crm_multicotiz_ss`) y de configuración (`cod_configuracion`) MUST seguir igual.

#### Scenario: Cliente con la macro cargada
- **WHEN** `CRMREPCOTZ` vale `crm_cotizacion_propuesta` y el usuario pulsa ver PDF en
  `abm/widget_envio_cotizacion_crm?cod_cotizacion_mov=7707`
- **THEN** se abre `crm_cotizacion_propuesta` con `COD_COTIZACION_MOV_IN` = 7707

#### Scenario: Cliente sin la macro
- **WHEN** `CRMREPCOTZ` está vacía o no existe y el usuario pulsa ver PDF con `cod_cotizacion_mov` = 7707
- **THEN** se abre `crm_cotizacion_valle_angeles` con `COD_COTIZACION_MOV_IN` = 7707, igual que antes del
  cambio

### Requirement: Encabezado con número y validez del precio
`crm_cotizacion_propuesta` SHALL mostrar "PROPUESTA PERSONALIZADA", el número `NRO_COTIZACION` de
`PROC_GET_COTIZ_PROPUESTA` con el formato `COT-<año de FECHA_CREACION>-<COD_COTIZACION_MOV con 6
dígitos>`, el nombre del prospecto, la fecha de emisión (`FECHA_CREACION`) y "Precio garantizado hasta"
con `FECHA_VALIDEZ` = fecha de la cotización + 14 días, que es el último día válido.

#### Scenario: Cotización emitida el 24/11/2026
- **WHEN** la cotización 4817 tiene `FECHA_CREACION` 24/11/2026 15:10
- **THEN** el reporte muestra "N.º COT-2026-004817", "Emitida el 24/11/2026" y
  "Precio garantizado hasta el 08/12/2026"

### Requirement: Cuota mensual y monto diario
El recuadro "SU CUOTA MENSUAL" SHALL mostrar el monto de la cuota, la cantidad de cuotas fijas y el
texto "Menos de Gs. X por día", con X = `MONTO_DIARIO` de `PROC_GET_COTIZ_PROPUESTA`: la cuota dividida
30, redondeada hacia arriba a la centena. En contado (una sola cuota) MUST omitirse el texto de cuotas
fijas.

#### Scenario: Cuota de 375.000
- **WHEN** `MONTO_CUOTA` es 375.000 en 24 cuotas
- **THEN** el recuadro muestra "Gs. 375.000", "Menos de Gs. 12.500 por día" y "24 cuotas fijas"

#### Scenario: Cuota con resto
- **WHEN** `MONTO_CUOTA` es 289.472,97
- **THEN** el monto diario es 9.700 (289.472,97 / 30 = 9.649,10, redondeado hacia arriba a la centena)

### Requirement: Características del plan tal como están cargadas
La sección "Todo lo que incluye su plan" SHALL mostrar, en una sola columna, el HTML de
`PLANES_MOV.CARACTERISTICAS` del plan cotizado, con sus subtítulos, negritas y viñetas, sin cortar texto
en el margen derecho.

#### Scenario: Plan con subtítulos por rubro
- **WHEN** `PLANES_MOV.CARACTERISTICAS` tiene los subtítulos VELATORIO y TRASLADOS, cada uno con su lista
- **THEN** el reporte muestra los dos subtítulos en negrita, cada uno con sus viñetas, en una columna

#### Scenario: Viñeta larga
- **WHEN** una viñeta supera el ancho de la página
- **THEN** el texto pasa al renglón siguiente y se lee completo en el PDF

### Requirement: Inversión con reconocimiento y anticipo condicionales
La sección "Su inversión" SHALL mostrar el precio del producto, el descuento, el precio de venta y la
forma de pago. Las filas de reconocimiento y de anticipo MUST mostrarse solo cuando su importe es mayor
a 0.

#### Scenario: Sin reconocimiento ni anticipo
- **WHEN** la cotización tiene `RECONOCIMIENTO` 0 y `ANTICIPO` 0
- **THEN** "Su inversión" no muestra las filas de reconocimiento ni de anticipo

#### Scenario: Con anticipo
- **WHEN** la cotización 7707 tiene `ANTICIPO` 289.500
- **THEN** "Su inversión" muestra la fila de anticipo con Gs. 289.500

### Requirement: Vencimientos de la 1.a y 2.a cuota
`PROC_GET_COTIZ_PROPUESTA` SHALL devolver `FECHA_PRIMERA_CUOTA` =
`COTIZACIONES_MOV_PLANES_MOV.FECHA_PRIMER_PAGO` y `FECHA_SEGUNDA_CUOTA` = `FECHA_PRIMER_PAGO` más
`DET_CONDICIONES_VENTAS.PRIMER_VENCIMIENTO` en la unidad `TIEMPO_PRIMER_VENCIMIENTO` (Día, Mes o Año) de
la condición de venta de la cotización. `FECHA_SEGUNDA_CUOTA` MUST ser nula, y el reporte MUST omitir su
línea, cuando la cotización tiene una sola cuota (`CANT_MESES` <= 1), cuando `PRIMER_VENCIMIENTO` es 0
(condición mal configurada) o cuando la condición no tiene detalle.

#### Scenario: Crédito mensual
- **WHEN** la cotización 7707 tiene `FECHA_PRIMER_PAGO` 30/11/2026, `CANT_MESES` 37 y su condición
  CRÉDITO 37 MESES tiene `PRIMER_VENCIMIENTO` 1 y `TIEMPO_PRIMER_VENCIMIENTO` 'Mes'
- **THEN** `FECHA_PRIMERA_CUOTA` es 30/11/2026, `FECHA_SEGUNDA_CUOTA` es 30/12/2026 y el reporte muestra
  las dos fechas

#### Scenario: Unidad en días
- **WHEN** la condición tiene `PRIMER_VENCIMIENTO` 30 y `TIEMPO_PRIMER_VENCIMIENTO` 'Día', con
  `FECHA_PRIMER_PAGO` 10/01/2027
- **THEN** `FECHA_SEGUNDA_CUOTA` es 09/02/2027

#### Scenario: Contado
- **WHEN** la cotización tiene `CANT_MESES` 1
- **THEN** `FECHA_SEGUNDA_CUOTA` es nula y el reporte no muestra la línea de la 2.a cuota

#### Scenario: Condición mal configurada
- **WHEN** la condición tiene `PRIMER_VENCIMIENTO` 0
- **THEN** `FECHA_SEGUNDA_CUOTA` es nula y el reporte no muestra la línea de la 2.a cuota

### Requirement: Datos de contacto del asesor
El pie SHALL mostrar el nombre y el email del vendedor de la cotización (`COTIZACIONES_MOV.COD_VENDEDOR`
o, si es nulo, el `USUARIOS.COD_VENDEDOR_POR_DEFECTO` del usuario que la creó), su foto y su WhatsApp
con un QR a `URL_WHATSAPP`. Junto al nombre MUST ir el texto fijo "Asesor Previsor · Casa Central
Asunción". La foto sale de la ruta que guarda `abm/usuarios` en `USUARIOS.FOTO_USUARIO` del usuario con
`COD_VENDEDOR_POR_DEFECTO` igual a ese vendedor: el SP devuelve `FOTO_URL`, la ruta con delante la URL
del webservice que manda el formulario en `URL_BASE_IN` (o la ruta tal cual si ya es `http(s)`). Si el
vendedor tiene varios usuarios, MUST usarse el que creó la cotización si es uno de ellos; si no, el de
menor `COD_USUARIO` con foto. Sin foto MUST mostrarse el logo. El teléfono y el QR MUST salir solo de
`VENDEDOR.TELEFONO_MOVIL`: si está vacío, se omiten los dos. El móvil se carga completo, con código
de país: el link usa sus dígitos tal cual, sin `+`, espacios ni guiones, y sin agregar ni reemplazar
nada.

#### Scenario: Vendedor con móvil y foto
- **WHEN** el vendedor 1836 tiene `TELEFONO_MOVIL` '+595 981 308 915' y su usuario tiene `FOTO_USUARIO`
- **THEN** el pie muestra la foto, el nombre, el email, "WhatsApp +595 981 308 915" y un QR que abre
  `https://wa.me/595981308915`

#### Scenario: Móvil cargado sin código de país
- **WHEN** el vendedor tiene `TELEFONO_MOVIL` '0981308915'
- **THEN** el QR abre `https://wa.me/0981308915`, sin agregar el código de país

#### Scenario: Vendedor sin móvil
- **WHEN** el vendedor tiene `TELEFONO_MOVIL` nulo o vacío, aunque tenga `TELEFONO`
- **THEN** el pie no muestra WhatsApp ni QR

#### Scenario: Usuario sin foto
- **WHEN** ningún usuario del vendedor tiene `FOTO_USUARIO`
- **THEN** el pie muestra el logo en el lugar de la foto
