# descarga-prospecciones-vendedor Specification

## Purpose

Permite que cualquier vendedor descargue en CSV, desde `abm/crm_cotizaciones`, sus prospecciones de un
rango de fechas y, si es jefe de equipo, también las de los vendedores de sus equipos, sin depender
del listado de supervisores.

## Requirements

### Requirement: Sección plegable "Prospecciones" arriba de las cotizaciones
El formulario `abm/crm_cotizaciones` SHALL mostrar, antes de `BUSCARCOTIZACION`, un panel plegable
`PANEL_PROSPECCIONES` con título "Prospecciones" que contiene `FECHA_DESDE_PROSP`, `FECHA_HASTA_PROSP`
y el botón `BTN_DESCARGAR_PROSP` ("Descargar CSV"). Al abrir el formulario el panel MUST estar
desplegado, con `FECHA_DESDE_PROSP` en la fecha de hoy menos un mes y `FECHA_HASTA_PROSP` en la fecha
de hoy. El listado de cotizaciones MUST seguir funcionando igual.

#### Scenario: Estado inicial
- **WHEN** el usuario abre `abm/crm_cotizaciones` el 25/11/2026
- **THEN** ve `PANEL_PROSPECCIONES` desplegado arriba de `BUSCARCOTIZACION`, con `FECHA_DESDE_PROSP` en
  25/10/2026, `FECHA_HASTA_PROSP` en 25/11/2026 y el botón `BTN_DESCARGAR_PROSP`
- **AND** el listado de cotizaciones carga como antes

### Requirement: El encabezado indica que la sección se pliega
Un clic en cualquier parte del encabezado de `PANEL_PROSPECCIONES` SHALL plegar el panel si está
desplegado y desplegarlo si está plegado. El encabezado MUST mostrar una flecha que apunta hacia abajo
cuando el panel está desplegado y hacia la derecha cuando está plegado, sin texto de ayuda (el
desarrollador lo descartó porque no se veía bien). Al pasar el mouse, el cursor MUST cambiar a mano.

#### Scenario: Plegar y desplegar
- **WHEN** el panel está desplegado y el usuario hace clic sobre el título "Prospecciones"
- **THEN** el contenido se oculta y la flecha apunta a la derecha
- **AND** un nuevo clic lo despliega, con la flecha hacia abajo

### Requirement: Prospecciones del vendedor y de los equipos que encabeza
Al pulsar `BTN_DESCARGAR_PROSP`, el formulario SHALL invocar el webservice
`PROC_LIST_PROSPECCIONES_VEND` con `_usuario.COD_VENDEDOR_POR_DEFECTO` y las fechas de
`FECHA_DESDE_PROSP` y `FECHA_HASTA_PROSP`. `PROC_LIST_PROSPECCIONES_VEND` MUST leer solo de
`V_PROSPECTACION_MOVIL` y devolver las filas cuyo `COD_VENDEDOR` sea el vendedor indicado o cuyo
`COD_JEFE_EQUIPO` sea ese vendedor, con `FECHA_HORA` desde las 00:00 de la fecha desde hasta el final
del día de la fecha hasta.

#### Scenario: Vendedor que no es jefe
- **WHEN** el vendedor 1583 (equipo 24, no es `COD_JEFE_EQUIPO` de ningún equipo) descarga con un rango
  que contiene prospecciones suyas
- **THEN** el CSV trae solo las prospecciones con `COD_VENDEDOR` 1583

#### Scenario: Vendedor jefe de equipo
- **WHEN** el vendedor 2234, `COD_JEFE_EQUIPO` de uno o más equipos, descarga del 22/09/2026 al
  22/10/2026 en jardines-paraguay-test
- **THEN** el CSV trae sus prospecciones propias más las de todos los vendedores de los equipos que
  encabeza

#### Scenario: Prospección del último día del rango
- **WHEN** hay una prospección con `FECHA_HORA` 22/10/2026 15:57 y el rango termina el 22/10/2026
- **THEN** esa prospección aparece en el CSV

### Requirement: Contenido y formato del CSV
El archivo SHALL llamarse `Prospecciones_<AAAAMMDD desde>-<AAAAMMDD hasta>.csv`, con una fila de
encabezados y una fila por prospección, con las columnas que devuelve `PROC_LIST_PROSPECCIONES_VEND`.
MUST usar `;` como separador, encerrar cada valor entre comillas dobles duplicando las comillas
internas, y abrirse en Excel con configuración regional en español sin columnas corridas ni
caracteres corruptos. Las fechas MUST salir como DD/MM/YYYY (con HH:mm cuando tienen hora) y los
valores nulos como celda vacía. Descargar varias veces seguidas MUST producir el mismo contenido.

#### Scenario: Valor con comillas y punto y coma
- **WHEN** el `MENSAJE` de una prospección es `Llamar "mañana"; sin falta`
- **THEN** la celda del CSV muestra ese texto completo, en una sola columna

#### Scenario: Descargas repetidas
- **WHEN** el usuario descarga dos veces con el mismo rango
- **THEN** los dos archivos son iguales y ninguna celda dice "undefined" ni "null"

### Requirement: Contacto de prospecciones de clientes existentes
Cuando una prospección no tiene `COD_PROSPECTO` (es de un cliente existente),
`V_PROSPECTACION_MOVIL` SHALL devolver `NOMBRE_PROSPECTO` y `EMAIL` desde `CLIENTES` (por
`PROSPECTACION_MOVIL.COD_CLIENTE_FIREBIRD`) y, si la prospección no tiene `DOMICILIO` cargado, el
`DOMICILIO` desde `DOMICILIOS`. Para las prospecciones con `COD_PROSPECTO`, esas columnas MUST seguir
saliendo igual que antes del cambio.

#### Scenario: Prospección de cliente existente
- **WHEN** una prospección tiene `COD_PROSPECTO` nulo y `COD_CLIENTE_FIREBIRD` de un cliente con
  nombre y email cargados
- **THEN** su fila del CSV trae el nombre y el email del cliente

#### Scenario: Prospección sin prospecto ni cliente
- **WHEN** una prospección no tiene `COD_PROSPECTO` ni un `COD_CLIENTE_FIREBIRD` existente
- **THEN** su fila sale igual, con nombre, email y domicilio vacíos

### Requirement: Compatibilidad de V_PROSPECTACION_MOVIL
`V_PROSPECTACION_MOVIL` SHALL conservar el nombre y el orden de sus 19 columnas actuales
(`COD_PROSPECTACION_MOVIL` a `SUCURSAL`) y agregar al final `FECHA_HORA`, `COD_VENDEDOR`,
`COD_EQUIPO`, `COD_JEFE_EQUIPO` y `COD_CLIENTE`. MUST devolver una fila por registro de
`PROSPECTACION_MOVIL`, como hoy. Donde no existía (DESARROLLO y los demás clientes) MUST crearse con
esa misma definición.

#### Scenario: Jardines Paraguay después del cambio
- **WHEN** se consulta `V_PROSPECTACION_MOVIL` en jardines-paraguay-test tras aplicar el script
- **THEN** la cantidad de filas es la misma que antes (26.670 en la copia de test) y las 19 columnas
  originales aparecen primero, con el mismo nombre y orden

### Requirement: Validaciones antes de descargar
El formulario SHALL validar antes de invocar el webservice y, si algo falla, MUST avisar con `BSAlert`
sin descargar archivo.

#### Scenario: Sin vendedor por defecto
- **WHEN** el usuario no tiene `COD_VENDEDOR_POR_DEFECTO`
- **THEN** aparece "El usuario no tiene vendedor asignado" y no se invoca `PROC_LIST_PROSPECCIONES_VEND`

#### Scenario: Fechas vacías o invertidas
- **WHEN** falta alguna de las dos fechas, o `FECHA_DESDE_PROSP` es posterior a `FECHA_HASTA_PROSP`
- **THEN** aparece un aviso que lo indica y no se invoca el webservice

#### Scenario: Sin prospecciones en el período
- **WHEN** `PROC_LIST_PROSPECCIONES_VEND` devuelve cero filas
- **THEN** aparece "No hay prospecciones en el período" y no se descarga archivo
