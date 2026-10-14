# consulta_renovacion_empresas/renovaciones-empresas-datos-encargado Specification

## Purpose

Permite que quien gestiona las renovaciones de contratos empresariales vea en la consulta de
renovaciones, y en su exportación a Excel, el gestor de cartera de cada empresa y sus teléfonos y
correos (cada uno en su propio campo), la fecha de la última renovación del contrato y el jefe del
vendedor asignado.

## Requirements

### Requirement: El SP de renovaciones devuelve gestor de cartera, contacto, última renovación y jefe del vendedor
`PROC_GET_VENC_RENOV_CONT_SS(FECHA_DESDE, FECHA_HASTA)` SHALL devolver, además de sus 17 columnas
actuales, estas columnas, en este orden y al final del resultado:
- `GESTOR_DE_CARTERA`: `EMPLEADOS.APELLIDO_NOMBRE` del `ENTIDADES.COD_EMPLEADO_RESPONSABLE` de la
  empresa.
- `TELEFONO_ENCARGADO`: `ENTIDADES.TELEFONO`.
- `FAX_ENCARGADO`: `ENTIDADES.FAX`.
- `EMAIL_ENCARGADO`: `ENTIDADES.EMAIL`.
- `EMAIL2_ENCARGADO`: `ENTIDADES.EMAIL2`.
- `EMAIL3_ENCARGADO`: `ENTIDADES.EMAIL3`.
- `FECHA_ULT_RENOVACION`: el máximo de `CONFIG_CUOTA_PER_RENOVA.FECHA_HORA_REALIZO` entre las
  solicitudes activas del contrato (`CONFIG_CUOTAS_PERIODICAS` con ese `COD_CONTRATO_SS` y
  `FECHA_BAJA IS NULL`).
- `JEFE_VENDEDOR`: `VENDEDOR.NOMBRE` del `EQUIPO_VENDEDORES.COD_JEFE_EQUIPO` del equipo al que
  pertenece el vendedor por defecto del contrato (`CONTRATOS_SS.COD_VENDEDOR_X_DEFECTO`).

Los teléfonos y correos MUST devolverse cada uno en su propia columna, sin concatenar. Un valor
vacío en el origen MUST devolverse como `NULL`.

Los parámetros de entrada, las columnas actuales (nombre, tipo y orden) y la cantidad de filas
(una por contrato y plan) MUST seguir iguales.

#### Scenario: Empresa con gestor de cartera y datos de contacto completos
- **WHEN** se ejecuta `PROC_GET_VENC_RENOV_CONT_SS` con un rango que incluye un contrato cuya
  entidad tiene `COD_EMPLEADO_RESPONSABLE`, `TELEFONO`, `FAX`, `EMAIL`, `EMAIL2` y `EMAIL3` cargados
- **THEN** cada fila de ese contrato trae en `GESTOR_DE_CARTERA` el `APELLIDO_NOMBRE` del empleado,
  y en `TELEFONO_ENCARGADO`, `FAX_ENCARGADO`, `EMAIL_ENCARGADO`, `EMAIL2_ENCARGADO` y
  `EMAIL3_ENCARGADO` el valor de su campo de origen, sin concatenar ni separadores

#### Scenario: Datos de contacto parciales
- **WHEN** la entidad del contrato tiene `TELEFONO` cargado y `FAX` vacío, y solo `EMAIL` cargado
- **THEN** `TELEFONO_ENCARGADO` y `EMAIL_ENCARGADO` traen su valor, y `FAX_ENCARGADO`,
  `EMAIL2_ENCARGADO` y `EMAIL3_ENCARGADO` vienen en `NULL`

#### Scenario: Contrato con varias renovaciones registradas
- **WHEN** las solicitudes activas del contrato tienen varias filas en `CONFIG_CUOTA_PER_RENOVA`
- **THEN** `FECHA_ULT_RENOVACION` es la `FECHA_HORA_REALIZO` más reciente, y es la misma en todas
  las filas (planes) de ese contrato

#### Scenario: Jefe del vendedor
- **WHEN** el vendedor por defecto del contrato pertenece a un `EQUIPO_VENDEDORES` con
  `COD_JEFE_EQUIPO` cargado
- **THEN** `JEFE_VENDEDOR` trae el `VENDEDOR.NOMBRE` de ese jefe

#### Scenario: Datos faltantes
- **WHEN** la empresa no tiene empleado responsable, ni teléfonos, ni correos, el contrato no tiene
  renovaciones registradas, o el vendedor no tiene equipo o su equipo no tiene jefe
- **THEN** la fila del contrato se devuelve igual, con la columna correspondiente en `NULL`. Ninguna
  fila arrastra datos del contrato anterior del resultado.

#### Scenario: Compatibilidad del resultado actual
- **WHEN** se ejecuta el SP modificado con los mismos parámetros que la versión anterior
- **THEN** devuelve la misma cantidad de filas y los mismos valores en las 17 columnas existentes

### Requirement: La grilla de renovaciones muestra las columnas nuevas
La grilla `GRILLA_RENOVACIONES_EMPRESAS` del formulario `abm/consulta_renovacion_empresas` SHALL
mostrar ocho columnas visibles nuevas **entre "Cantidad solicitudes" (`CANTIDAD_SOLICITUDES`) y
"Total plan" (`TOTAL_PLAN`)**, en este orden:
- "Gestor de cartera" (`GESTOR_DE_CARTERA`)
- "Teléfono" (`TELEFONO_ENCARGADO`)
- "Fax" (`FAX_ENCARGADO`)
- "Email" (`EMAIL_ENCARGADO`)
- "Email 2" (`EMAIL2_ENCARGADO`)
- "Email 3" (`EMAIL3_ENCARGADO`)
- "Última renovación" (`FECHA_ULT_RENOVACION`)
- "Jefe vendedor" (`JEFE_VENDEDOR`)

Las columnas que hoy van antes de "Cantidad solicitudes" MUST mantener su orden. "Total plan" MUST
quedar como la última columna.

`BTNBUSCAR_CLICK` SHALL mostrar `FECHA_ULT_RENOVACION` como `DD/MM/YYYY`, sin hora, o vacía si es
`NULL`.

#### Scenario: Orden de las columnas de la grilla
- **WHEN** el usuario abre `abm/consulta_renovacion_empresas` y mira los encabezados de
  `GRILLA_RENOVACIONES_EMPRESAS`
- **THEN** las primeras columnas aparecen igual que antes, de "Abreviatura plan" a "Cantidad
  solicitudes"; después vienen "Gestor de cartera", "Teléfono", "Fax", "Email", "Email 2",
  "Email 3", "Última renovación" y "Jefe vendedor"; y al final "Total plan"

#### Scenario: Buscar renovaciones en un rango de fechas
- **WHEN** el usuario carga `fecha_desde` y `fecha_hasta` y presiona `btnBuscar`
- **THEN** cada fila de `GRILLA_RENOVACIONES_EMPRESAS` muestra el gestor de cartera, el teléfono, el
  fax y los tres correos en columnas separadas,
  la última renovación en formato `DD/MM/YYYY` y el jefe del vendedor

#### Scenario: Última renovación vacía
- **WHEN** una fila trae `FECHA_ULT_RENOVACION` en `NULL`
- **THEN** la celda "Última renovación" queda vacía: no muestra "Invalid date" ni la fecha actual

#### Scenario: Buscador de la grilla
- **WHEN** el usuario escribe en el buscador de `GRILLA_RENOVACIONES_EMPRESAS` parte de un correo
  de la empresa o del nombre del jefe del vendedor
- **THEN** la grilla filtra las filas que contienen ese texto

### Requirement: La exportación a Excel incluye las columnas nuevas
`btnExportar` (`BTNEXPORTAR_CLICK`) SHALL exportar a "Datos renovaciones.xlsx" las ocho columnas
nuevas, junto con las columnas visibles actuales de `GRILLA_RENOVACIONES_EMPRESAS`.

#### Scenario: Exportar con los datos nuevos
- **WHEN** el usuario hace una búsqueda con resultados y presiona `btnExportar`
- **THEN** el Excel descargado tiene las columnas `GESTOR_DE_CARTERA`, `TELEFONO_ENCARGADO`,
  `FAX_ENCARGADO`, `EMAIL_ENCARGADO`, `EMAIL2_ENCARGADO`, `EMAIL3_ENCARGADO`,
  `FECHA_ULT_RENOVACION` y `JEFE_VENDEDOR`, con los mismos valores que muestra
  la grilla
