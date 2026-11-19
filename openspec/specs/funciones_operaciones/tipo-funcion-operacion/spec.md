# funciones_operaciones/tipo-funcion-operacion Specification

## Purpose

Permite clasificar cada función de operación del ABM `abm/funcionesOperaciones` por tipo
(`TIPO_FUNCION`), usando el dominio ya cargado en la base para no admitir valores libres.

## Requirements

### Requirement: Selección de tipo de función en el ABM de Funciones Operaciones
El formulario `abm/funcionesOperaciones` (formId `1118515012`) SHALL exponer un control de
selección para la columna `TIPO_FUNCION` de `FUNCIONES_OPERACIONES_SERV_SEP`, cargado desde el
dominio `TIPO_FUNCION` mediante `PROC_GET_DOMINIO('TIPO_FUNCION')`.

#### Scenario: Cargar las opciones del select de tipo de función
- **WHEN** se abre el formulario `abm/funcionesOperaciones` (nuevo registro o edición)
- **THEN** el control `TIPO_FUNCION` muestra como opciones los valores de `CADENA` devueltos por
  `SELECT * FROM PROC_GET_DOMINIO('TIPO_FUNCION')` (ACOMPAÑANTE, CONDUCTOR, CONDUCTOR MINIBUS,
  CONDUCTOR PORTA CORONA, SOLDADOR)

#### Scenario: Guardar el tipo de función elegido
- **WHEN** el usuario selecciona un valor en el control `TIPO_FUNCION` y guarda el registro
- **THEN** el valor de `CADENA` seleccionado se persiste en la columna `TIPO_FUNCION` de
  `FUNCIONES_OPERACIONES_SERV_SEP`
