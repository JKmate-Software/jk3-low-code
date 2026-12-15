**Tarea JKmate:** #7087 -- Emisión de Chequeras: convertir grilla de vencimientos a DATAGRID y corregir armado del filtro
**Ticket JKmate:** #75602 -- Configuración de fecha de vencimiento cupones (Zunda)

# Proposal

## Why

El change `2026-12-02-fl-emision-chequera-vencimientos-datagrid` creó `PROC_GET_TIPOS_MONTO`, un SP que devuelve `'Importe'`/`'Porcentaje'` fijos, para cargar los combos de tipo de monto de `grillaVencimientos`. Esos valores ya existen como dominio `TIPO_MONTO` en la tabla `DOMINIOS` (en DESARROLLO y en Zunda), y el patrón del sistema es leerlos con `PROC_GET_DOMINIO`. Lo mismo pasa con la validación de tipos en `PROC_INS_SEMI_FILTRO_COMP_VENC` (`IN ('Importe', 'Porcentaje')` fijo). Hay que corregirlo antes de subir la migración de ese change, que quedó frenada.

## What Changes

- Columnas `TIPO_MONTO_PUNITORIO` y `TIPO_MONTO_DESCUENTO` de `grillaVencimientos` (111121317): `DATASET = SELECT * FROM PROC_GET_DOMINIO('TIPO_MONTO')`, con `CAMPO_CLAVE_DATASET` y `CAMPO_DESC_DATASET` = `CADENA` (mismo patrón que el resto de los formularios que usan `TIPO_MONTO`).
- **BREAKING** (solo para este change sin publicar): se borra `PROC_GET_TIPOS_MONTO` (`DROP PROCEDURE`).
- `PROC_INS_SEMI_FILTRO_COMP_VENC` valida los tipos contra `PROC_GET_DOMINIO('TIPO_MONTO')`. Misma firma; el mensaje de tipo inválido deja de enumerar los valores.
- La migración del change anterior (filas 53-59 de `DB_AUDITORIA_CAMBIOS`, adoptadas y sin subir) se sube junto con la de este, al archivarlo: el `CREATE` y el `DROP` de `PROC_GET_TIPOS_MONTO` se consolidan y no llega a los clientes.

## Capabilities

### New Capabilities
_(ninguna)_

### Modified Capabilities
- `EmisionChequera/vencimientos-chequera`: las opciones de tipo de monto y su validación salen del dominio `TIPO_MONTO` de `DOMINIOS`.

## Impact

**Formulario afectado:** `JK3-ADA/Forms/1111210210-EmisionChequera/`
- `form.json`/`form.html` (se regeneran al compilar): columnas `TIPO_MONTO_PUNITORIO` y `TIPO_MONTO_DESCUENTO` de `grillaVencimientos` (111121317).
- `eventos/1111210210-FORM_SCRIPTS.js`: sin cambios. `agregarVencimiento()` sigue iniciando las filas en `"Importe;Importe"` (formato `CADENA;CADENA`), que es el default del dominio Firebird `T_TIPO_MONTO`.

**Tools MCP para el cambio estructural:** `modificar_columna_grilla` (los 4 campos de dataset juntos) y `compilar_y_previsualizar`.

**Cambios de BD (DESARROLLO, `db-scripts/EmisionChequera/pendientes/`):**
- `01-drop-proc-get-tipos-monto.sql`: `DROP PROCEDURE PROC_GET_TIPOS_MONTO` (rollback en `rollback/`).
- `02-proc-ins-semi-filtro-comp-venc.sql`: `CREATE OR ALTER` de `PROC_INS_SEMI_FILTRO_COMP_VENC` (rollback en `rollback/`).
- Sin cambios de esquema: `DOMINIOS` ya tiene `TIPO_MONTO` (`Importe`, `Porcentaje`) en DESARROLLO y en Zunda, y `PROC_GET_DOMINIO` existe en ambas.

**Consumidores de objetos modificados (`JKMT_DONDE_SE_USA`):**
- `PROC_INS_SEMI_FILTRO_COMP_VENC` -> `abm/EmisionChequera` (`FORM_SCRIPTS`, webservice del mismo nombre). Riesgo MEDIO: misma firma, cambia la lógica interna de validación.
- `PROC_GET_TIPOS_MONTO`: sin consumidores (ni `RDB$DEPENDENCIES` ni webservices); solo lo usaban las dos columnas de `grillaVencimientos` como `DATASET`.

**Copia local de Zunda** (`firebird-zunda`, `ZUNDA_or.fdb`): tiene `PROC_GET_TIPOS_MONTO` y la versión vieja de `PROC_INS_SEMI_FILTRO_COMP_VENC` por la prueba del change anterior. Los corrige el desarrollador a mano si la sigue usando (el agente no aplica scripts en bases de cliente).

**Dependencias nuevas a declarar en `dependencias/dependencias.json`:** ninguna (`PROC_GET_DOMINIO` va como `DATASET` de columna, no como webservice).
