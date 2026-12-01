# datos-secundarios-sueldos Specification

## Purpose

Define qué campos muestra y graba la pestaña "Información para Sueldos" -> "Datos Secundarios" del legajo de empleados (`abm/empleados`), su formato numérico y los títulos que cambian según el cliente.

## Requirements

### Requirement: Campos de gastos editables
La pestaña "Datos Secundarios" SHALL mostrar y grabar en `EMPLEADOS` las columnas `ASIG_FAMILIARES_PAGADAS`, `IMPORTE_APORTE_VOLUNTARIO`, `IMPORTE_ADICIONAL_OS`, `IMPORTE_EXCEDENTE_APOR_SS`, `IMPORTE_EXCEDENTE_APOR_OS` y `APORTE_ADICIONAL_OS`, cada una en un control propio.

#### Scenario: Grabar y recuperar gastos
- **WHEN** el usuario edita un empleado, carga 890,68 en cada uno de los seis controles y graba
- **THEN** las seis columnas quedan con 890.68 en `EMPLEADOS` y al volver a abrir el empleado los controles muestran 890,68

### Requirement: Importes y porcentajes aceptan decimales
Los controles de `ASIG_FAMILIARES_PAGADAS`, `IMPORTE_APORTE_VOLUNTARIO`, `IMPORTE_ADICIONAL_OS`, `IMPORTE_EXCEDENTE_APOR_SS`, `IMPORTE_EXCEDENTE_APOR_OS`, `APORTE_ADICIONAL_OS` y `DETRACCCION` SHALL ser INPUT TEXT con clase `jk_Moneda`; el de `PORC_APORTE_ADIC_SS` SHALL ser INPUT TEXT con clase `jk_Numero`. Aplica a todos los clientes.

#### Scenario: Importe con decimales
- **WHEN** el usuario carga 890,68 en el control de `ASIG_FAMILIARES_PAGADAS` (`CONTROL_FORM_10092968`) y graba
- **THEN** el formulario no rechaza el valor y la columna queda en 890.68

#### Scenario: Porcentaje con decimales
- **WHEN** el usuario carga 2,5 en el control de `PORC_APORTE_ADIC_SS` (`CONTROL_FORM_10092970`) y graba
- **THEN** la columna queda en 2.50

### Requirement: Títulos de gastos en Santa Rosa
Con el precompilador `PRJ_SANTA_ROSA`, el `onLoad` SHALL mostrar como títulos: `ASIG_FAMILIARES_PAGADAS` "Gasto Vivienda", `IMPORTE_APORTE_VOLUNTARIO` "Gasto Educación", `IMPORTE_ADICIONAL_OS` "Gasto Salud", `IMPORTE_EXCEDENTE_APOR_SS` "Gasto Vestimenta", `IMPORTE_EXCEDENTE_APOR_OS` "Gasto Alimentación" y `APORTE_ADICIONAL_OS` "Gasto Turismo".

#### Scenario: Instalación de Santa Rosa
- **WHEN** se abre `abm/empleados` en una base con `PRJ_SANTA_ROSA`
- **THEN** los seis controles se rotulan "Gasto Vivienda", "Gasto Educación", "Gasto Salud", "Gasto Vestimenta", "Gasto Alimentación" y "Gasto Turismo"

#### Scenario: Otro cliente
- **WHEN** se abre `abm/empleados` en una base sin `PRJ_SANTA_ROSA`
- **THEN** los controles conservan su título genérico ("Asig. Familiares Pagadas", "Imp. Aporte Voluntario", "Imp. Adicional OS", "Imp. Excedente Aporte SS", "Imp. Excedente Aporte OS", "Aporte Adicional OS")

### Requirement: Situación de revista
La pestaña "Datos Secundarios" SHALL tener un panel "Situación Revista" con tres pares Revista N / Día Inicio que graban `COD_SITUACION_REVISTA1..3` y `DIA_INICIO_REVISTA1..3`. Cada Revista es un combo sobre `SITUACIONES_EMPLEADOS` (clave `COD_SITUACION_EMPLEADO`, descripción `DESCRIPCION`) y cada Día Inicio es una fecha.

#### Scenario: Grabar revistas
- **WHEN** el usuario elige "Activo" en Revista 1 con Día Inicio 01/05/2024 y "Activo" en Revista 2 con Día Inicio 30/04/2025, y graba
- **THEN** `COD_SITUACION_REVISTA1` y `COD_SITUACION_REVISTA2` quedan en el código de "Activo", `DIA_INICIO_REVISTA1` = 2024-05-01, `DIA_INICIO_REVISTA2` = 2025-04-30, y la revista 3 queda vacía

#### Scenario: Opciones del combo
- **WHEN** el usuario despliega Revista 1, 2 o 3
- **THEN** ve las mismas opciones que el combo "Situación Empleado" (hoy, solo "Activo")

### Requirement: Tipo de operación y seguro colectivo
La pestaña "Datos Secundarios" SHALL mostrar y grabar `TIPO_OPERACION` en un INPUT TEXT de 1 carácter y `SEGURO_COLECTIVO_VIDA_OBLI` en un check.

#### Scenario: Grabar tipo de operación y seguro
- **WHEN** el usuario carga "A" en Tipo Operación, marca Seguro Colectivo y graba
- **THEN** `TIPO_OPERACION` = 'A' y `SEGURO_COLECTIVO_VIDA_OBLI` = 1 en `EMPLEADOS`, y al reabrir se muestran igual

#### Scenario: Largo máximo
- **WHEN** el usuario intenta escribir más de un carácter en Tipo Operación
- **THEN** el control no admite más de un carácter
