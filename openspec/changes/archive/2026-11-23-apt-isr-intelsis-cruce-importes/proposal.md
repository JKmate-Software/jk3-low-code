# Proposal

Ticket: 72215 (Reportes Fiscales, DESARROLLO URBANO DE TEPIC). Mensaje de avance al cliente de la
segunda sesión: mensaje 23857 (2026-11-21).

## Why

El change `apt-isr-intelsis-cruce-cobros-act` dejó iguales los contratos del archivo de Intelisis
"ISR INTELSIS AL 31 DIC 2025.xlsx" y del reporte `PROC_COBROS_ACT('2025-12-31', '2024-12-31')` en
tepic-prod: la corrida 4 tiene 14.585 contratos en ambos y ninguna diferencia. Falta lo que importa
para el ISR, que es que coincidan los **importes**. En un muestreo ya aparecen diferencias por renglón:
abonos repartidos distinto entre los artículos de un mismo contrato, y el mismo CFDI en todos los
renglones de JakeMate. Hace falta un cruce de importes reproducible, con el mismo ciclo iterativo del
change anterior, hasta que no queden diferencias o queden aceptadas.

## What Changes

- Se **heredan** en tepic-prod los objetos `TMP_` de `apt-isr-intelsis-cruce-cobros-act` (su design
  D10): el Excel cargado, el resultado materializado, la copia `TMP_PROC_COBROS_ACT` v3, el cruce de
  cantidades y el historial de corridas. No se vuelven a crear ni a cargar.
- Se agregan objetos `TMP_` nuevos:
  - `TMP_ISR_PAR`: empareja cada fila del Excel (una por artículo) con un contrato de JakeMate.
  - `TMP_EMPAREJAR_ISR`: arma ese emparejamiento por contrato de Intelisis, familia de artículo y
    total más cercano.
  - `TMP_CRUCE_IMPORTES`: devuelve una fila por cada importe que difiere más que una tolerancia, a
    nivel contrato de Intelisis (sumas) y a nivel renglón. Compara 16 columnas de importe y suma datos
    de diagnóstico.
  - `TMP_CRUCE_IMP_HIST` y 5 columnas nuevas en `TMP_CRUCE_ISR_CORRIDAS`: la foto de las diferencias
    de importes de cada corrida.
- `TMP_REGENERAR_COBROS_ACT` pasa a v2: además del cruce de cantidades, empareja, calcula el cruce de
  importes y lo guarda en el historial. Suma un parámetro `P_TOLERANCIA`.
- Se sigue el mismo ciclo: regenerar → cruzar → analizar → corregir datos en producción (con rollback)
  o la copia `TMP_PROC_COBROS_ACT` → regenerar. El cruce de cantidades tiene que seguir en 0.
- Al cerrar, `DROP` de **todos** los `TMP_` del cruce ISR, los heredados y los nuevos.
- **Fuera de alcance**:
  - Comparar columnas que no son importes (fechas, estatus, plazo, sucursal...). Se muestran como
    diagnóstico pero no se cruzan.
  - El arreglo definitivo de `PROC_COBROS_ACT`: va en un change posterior, por DESARROLLO +
    `db-scripts/` + migración, con los ajustes de los dos changes.

## Capabilities

### New Capabilities

- `proc_cobros_act/cruce-isr-importes`: conciliación de importes, por contrato y por renglón, entre el
  archivo ISR de Intelisis y el resultado de `PROC_COBROS_ACT` en tepic-prod. Incluye el emparejamiento
  de renglones, la tolerancia, el historial por corrida y la limpieza final de los objetos del cruce ISR.

### Modified Capabilities

Ninguna. `proc_cobros_act/cruce-isr-intelsis` (de `apt-isr-intelsis-cruce-cobros-act`, todavía sin
archivar) ya prevé que sus objetos se transfieran a otro change.

## Impact

- **Código/formulario afectado**: ninguno. No se toca ningún formulario de `JK3-ADA/Forms/`, ni
  `PROC_COBROS_ACT`.
- **Tools MCP para el cambio estructural**: ninguna tool `jk3-*` de estructura. Todo pasa por
  `firebird-clientes` con `base: "tepic-prod"` (`execute-query`). El desarrollador corre las
  regeneraciones en IBExpert.
- **Cambios de BD**: solo en **tepic-prod**:
  - Objetos `TMP_` nuevos: 2 tablas y 2 procedures. Además, `ALTER` de la tabla heredada
    `TMP_CRUCE_ISR_CORRIDAS` y `CREATE OR ALTER` del procedure heredado `TMP_REGENERAR_COBROS_ACT`.
  - Las correcciones de datos que surjan del análisis, cada una con su rollback y su ok.
  - El SQL va en `openspec/changes/apt-isr-intelsis-cruce-importes/sql-prod/`, fuera de
    `db-scripts/`, igual que en el change anterior. No hay cambios en DESARROLLO ni migraciones.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna.
- **Consumidores de `PROC_COBROS_ACT`**: no aplica. Este change no lo modifica: trabaja sobre la copia
  `TMP_PROC_COBROS_ACT`, que no usa nada fuera del cruce.
- **Riesgos**: la regeneración agrega el emparejamiento y el cruce de importes a una corrida que ya
  tarda 1m22s; tepic-prod no está protegida como solo lectura; el Excel contiene datos de clientes.
  Detalle en design.
