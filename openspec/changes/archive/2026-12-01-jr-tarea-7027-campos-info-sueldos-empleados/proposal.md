**Tarea JKmate:** #7027 -- Agregar campos de Datos Secundarios, Gastos y Situación de Revista en sección Info para Sueldos de abm/empleados

# Proposal

## Why

En Santa Rosa (`PRJ_SANTA_ROSA`), el legajo del empleado del sistema de escritorio carga en "Información para Sueldos" -> "Datos Secundarios" gastos (Vivienda, Educación, Salud, Vestimenta, Alimentación, Turismo), la Situación de Revista (3 revistas con su día de inicio), Tipo Operación y Seguro Colectivo. El formulario JK3 `abm/empleados` muestra solo una parte: algunos gastos aparecen con su nombre genérico de aporte ("Asig. Familiares Pagadas", "Imp. Adicional OS"...), otros no aparecen, y los importes están en controles enteros que no aceptan decimales (ej. 890,68). Sin esto no se puede mantener desde JK3 la información que usa la liquidación de sueldos.

## What Changes

- Pestaña "Información para Sueldos" -> "Datos Secundarios" de `abm/empleados`:
  - Nuevos controles para `IMPORTE_APORTE_VOLUNTARIO` y `IMPORTE_EXCEDENTE_APOR_SS` (Gasto Educación / Gasto Vestimenta en Santa Rosa).
  - Nuevo panel "Situación Revista" con Revista 1/2/3 (`COD_SITUACION_REVISTA1..3`, combo sobre `SITUACIONES_EMPLEADOS`) y Día Inicio (`DIA_INICIO_REVISTA1..3`).
  - Nuevos controles Tipo Operación (`TIPO_OPERACION`, 1 carácter) y Seguro Colectivo (`SEGURO_COLECTIVO_VIDA_OBLI`, check).
  - Los importes y porcentajes existentes (`ASIG_FAMILIARES_PAGADAS`, `IMPORTE_ADICIONAL_OS`, `APORTE_ADICIONAL_OS`, `PORC_APORTE_ADIC_SS`, `IMPORTE_EXCEDENTE_APOR_OS`, `DETRACCCION`) pasan a INPUT TEXT con `jk_Moneda`/`jk_Numero` para aceptar decimales (convención CTRL-02/CTRL-03). Aplica a todos los clientes.
- Solo con `PRJ_SANTA_ROSA`, el `onLoad` cambia los títulos de las 6 columnas de aportes reutilizadas a "Gasto Vivienda", "Gasto Educación", "Gasto Salud", "Gasto Vestimenta", "Gasto Alimentación" y "Gasto Turismo". En el resto de los clientes se ven con su título genérico.

## Capabilities

### New Capabilities
- `empleados/datos-secundarios-sueldos`: campos de la pestaña "Datos Secundarios" del legajo (gastos, situación de revista, tipo operación, seguro colectivo), su formato numérico y los títulos por cliente.

### Modified Capabilities
- (ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100924739-empleados/` (`abm/empleados`, "Legajo de Empleados"). Formulario común a varios clientes: los cambios de tipo de control y los controles nuevos se ven en todos; el cambio de títulos solo en `PRJ_SANTA_ROSA`.
- **Tools MCP:** `crear_control` (5 controles + panel + 6 controles del panel), `modificar_control` (tipo y clase de 6 controles existentes), edición directa de `eventos/100924739-FORM_ONLOAD.js` y `eventos/100924739-FORM_SCRIPTS.js` (eventos existentes), `compilar_y_previsualizar`.
- **BD:** sin cambios de esquema. Todas las columnas ya existen en `EMPLEADOS`. El combo de revistas usa el catálogo existente `SITUACIONES_EMPLEADOS`.
- **Dependencias:** ninguna nueva (sin webservices, browsers ni reportes).
- **Estado VCS:** el formulario está montado en `Forms/` de esta instancia pero figura LIBRE en la central. Resolver el checkout antes de aplicar (`jkmate-form-checkout`).
