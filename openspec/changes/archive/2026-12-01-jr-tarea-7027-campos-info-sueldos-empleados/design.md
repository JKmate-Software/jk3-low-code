# Design

## Context

Estado actual de la pestaña "Datos Secundarios" (`10092370`) de `abm/empleados` (`100924739`), según `form.json`:

| Contenedor | Control | Campo | Tipo actual | Título actual |
|---|---|---|---|---|
| DIV `10092371` | `10092372` | `COD_SITUACION_EMPLEADO` | 17 SELECTDATASET (`SITUACIONES_EMPLEADOS`) | Situacion Empleado |
| | `10092375` | `COD_MODALID_CONTRATAC` | 17 | Modalidad Contratacion |
| | `10092965` | `COD_CONDICION_EMPLEADO` | 17 | Condicion Empleado |
| | `10092376` | `COD_SINIESTRADO` | 17 | Siniestrado |
| | `10092377` | `FECHA_INGRESO_LEGAL` | 27 | Fecha de Ingreso Legal |
| | `10092966` | `DETRACCCION` | 1 sin clase | Detracción |
| DIV `10092967` | `10092970` | `PORC_APORTE_ADIC_SS` | 24 INPUT INT | Porcentaje Aporte Adicional SS |
| | `10092971` | `APORTE_ADICIONAL_OS` | 24 | Aporte Adicional OS |
| | `10092968` | `ASIG_FAMILIARES_PAGADAS` | 24 | Asig. Familiares Pagadas |
| | `10092969` | `IMPORTE_ADICIONAL_OS` | 24 | Imp. Adicional OS |
| | `10092973` | `IMPORTE_EXCEDENTE_APOR_OS` | 1 sin clase | Imp. Excedente Aporte OS |

Los datos secundarios que pide la tarea (Situación, Modalidad, Condición, Siniestrado, Fecha ingreso legal, Detracción, % Aporte SS) ya están: no se tocan salvo el tipo/clase de los numéricos. Faltan `IMPORTE_APORTE_VOLUNTARIO`, `IMPORTE_EXCEDENTE_APOR_SS`, revistas, `TIPO_OPERACION` y `SEGURO_COLECTIVO_VIDA_OBLI`.

Tipos de columna en `EMPLEADOS`: importes `NUMERIC(18,3)` (`ASIG_FAMILIARES_PAGADAS` y `PORC_APORTE_ADIC_SS` `NUMERIC(9,2)`), `DETRACCCION` `NUMERIC(18,3)`, `COD_SITUACION_REVISTAn` `T_CLAVE_UNICA` sin FK, `DIA_INICIO_REVISTAn` `T_FECHA`, `TIPO_OPERACION` `CHAR(1)`, `SEGURO_COLECTIVO_VIDA_OBLI` `T_BOOLEAN_NULL`.

`FORM_ONLOAD.js` ya tiene una rama `if (existePrecompilador("PRJ_SANTA_ROSA")) { }` vacía.

## Goals / Non-Goals

**Goals:**
- Un solo formulario para todos los clientes; lo específico de Santa Rosa (los títulos) queda en el JS bajo precompilador.

**Non-Goals:**
- Renombrar los títulos en la definición del control (lo verían todos los clientes).
- Validaciones de negocio sobre revistas (orden de fechas, revista 2 sin revista 1, etc.): el sistema de escritorio no las tiene según lo relevado.

## Decisions

1. **Títulos por cliente en `onLoad` con `existePrecompilador("PRJ_SANTA_ROSA")`.** Se agrega en `FORM_SCRIPTS.js` una función `aplicarTitulosGastosSantaRosa()` que cambia el texto del `<label>` hermano de cada input (`$("#CONTROL_FORM_<id>").siblings("label").text(...)`), y `FORM_ONLOAD.js` la llama dentro de la rama `PRJ_SANTA_ROSA` existente. Alternativas descartadas: renombrar el `TITULO` (afecta a todos los clientes) o duplicar controles por cliente (dos controles sobre la misma columna).
2. **Tipo de los numéricos: INPUT TEXT (1) + `jk_Moneda` / `jk_Numero` (CTRL-02/CTRL-03).** Importes y `DETRACCCION` con `jk_Moneda`; `PORC_APORTE_ADIC_SS` con `jk_Numero`. Primero se intenta `modificar_control` con `COD_TIPO_CONTROL: 1` y `CLASE`. Si la tool no permite cambiar el tipo, se crea un INPUT TEXT nuevo sobre el mismo `CAMPO` en el mismo DIV y `ORDEN`, y se elimina el INPUT INT con `eliminar_control`, revisando antes que ningún evento use su ID (`grep CONTROL_FORM_<id>` en `eventos/`). Si el ID cambia, se usa el nuevo en `aplicarTitulosGastosSantaRosa()`.
3. **Controles nuevos de gastos en el DIV `10092967`**, con títulos genéricos "Imp. Aporte Voluntario" (`IMPORTE_APORTE_VOLUNTARIO`) e "Imp. Excedente Aporte SS" (`IMPORTE_EXCEDENTE_APOR_SS`), `col-md-3`, ya como INPUT TEXT + `jk_Moneda`.
4. **Catálogo de revistas: `SITUACIONES_EMPLEADOS`.** En el sistema de escritorio el combo solo ofrece "Activo", que es el único registro de esa tabla y el mismo catálogo del combo "Situación Empleado". Se reusa el mismo `DATASET` del control `10092372` (`SELECT * FROM SITUACIONES_EMPLEADOS`, clave `COD_SITUACION_EMPLEADO`, descripción `DESCRIPCION`). Tipo 17 (SELECTDATASET), igual que los combos de la pestaña.
5. **Panel "Situación Revista"**: un PANEL (11) nuevo en la pestaña `10092370`, debajo del DIV `10092967`, con tres filas: Revista N (`col-md-6`) + Día Inicio (`col-md-3`, mismo tipo que `FECHA_INGRESO_LEGAL`, 27).
6. **Tipo Operación y Seguro Colectivo** en el DIV `10092371` (datos secundarios): `TIPO_OPERACION` INPUT TEXT `col-md-2` con `LONGITUD` 1; `SEGURO_COLECTIVO_VIDA_OBLI` INPUT CHECK (2) `col-md-3`.

## Risks / Trade-offs

- [Cambiar el tipo de 6 controles afecta a todos los clientes] -> Es una corrección: hoy no aceptan decimales en columnas decimales. Verificar al grabar que un valor existente (ej. 1500) se muestra y vuelve a grabar igual.
- [`modificar_control` puede no cambiar `COD_TIPO_CONTROL`] -> Plan B de la decisión 2 (crear y eliminar), revisando referencias en eventos.
- [`crear_control` puede devolver "No se obtuvo ID" aunque cree el control, sin sus propiedades] -> Buscar el control por `CAMPO` en `form.json` tras compilar y completar las propiedades con `modificar_control`.
- [El label se cambia por JS: un `onLoadRecord` u otra lógica podría volver a pintar el título] -> Verificar en la previsualización con `PRJ_SANTA_ROSA` después de cargar un registro.
- [Si `SITUACIONES_EMPLEADOS` suma registros, los combos de revista también los muestran] -> Es el comportamiento esperado (mismo catálogo que en escritorio).

## Migration Plan

Sin migración de datos ni cambios de esquema. Rollback: revertir los controles con `modificar_control` / `eliminar_control` y quitar la llamada en `FORM_ONLOAD.js`.
