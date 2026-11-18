**Tarea JKmate:** #6834 -- Agregar marca ES_CONSTRUCCION_DIOT en tipos de comprobantes (solo TEPIC)
**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

La exportación DIOT de Desarrollo Urbano de Tepic tiene que dar un tratamiento especial a las facturas de
construcción: el neto va a la columna 16 y el IVA a la 38. El change `apt-tarea-6831-diot-comprobante-construccion`
usaba `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE` = 1 como marca. Ese campo tiene su propio significado contable y lo
usa también el traslado de IVA. Hace falta una marca dedicada que se pueda configurar desde el ABM.

## What Changes

- Nueva columna `TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT` (dominio `T_BOOLEAN_NULL`) en DESARROLLO. NULL o 0:
  tratamiento normal; 1: tipo de construcción para la DIOT.
- Nuevo checkbox "Construcción (DIOT)" en el ABM `tipos_de_comprobantes` (proceso 100841006), ligado a la
  columna. Solo se ve con el precompilador `PRJ_TEPIC`.
- Fuera de alcance: usar la marca en `PROC_EXPORTAR_DIOT` / `PROC_EXPORTAR_DIOT_BORRADOR` y en el alta del tipo
  FCON. Eso lo resuelve una actualización del change `apt-tarea-6831-diot-comprobante-construccion`, que pasa a
  usar `ES_CONSTRUCCION_DIOT` en lugar de `IVA_NO_COMPUTABLE`.

## Capabilities

### New Capabilities
- `tipos_de_comprobantes/construccion-diot`: ver y editar desde el ABM de tipos de comprobantes la marca
  `ES_CONSTRUCCION_DIOT`, visible solo en instalaciones con `PRJ_TEPIC`.

### Modified Capabilities
<!-- Ninguna: `tipos_de_comprobantes/iva-no-computable` no cambia. -->

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/100841006-tipos_de_comprobantes/`.
  - Control nuevo con `crear_control` (checkbox, `COD_TIPO_CONTROL` 2) en el panel `CONTROL_FORM_10084112`.
  - Evento existente `eventos/100841006-FORM_SCRIPTS.js`: se suma el ocultamiento del control al bloque
    `if(!existePrecompilador("PRJ_TEPIC"))` que ya existe.
- **Base de datos (solo DESARROLLO)**: `ALTER TABLE TIPOS_COMPROBANTES ADD ES_CONSTRUCCION_DIOT T_BOOLEAN_NULL`
  (`db-scripts/tipos_de_comprobantes/pendientes/01-tipos_comprobantes_es_construccion_diot.sql`). Es una columna
  nueva y nullable: no es destructivo. A tepic-prod llega por migraciones.
- **Objetos existentes modificados**: ningún SP, webservice, browser ni reporte. No aplica `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
