# Proposal

## Why

En tepic-prod, la DIOT (`PROC_EXPORTAR_DIOT`) informa los renglones de IEPS (`COMB-0003` COMBUSTIBLES
IEPS e `IMP-0009` IEPS VARIOS) como actos exentos (columna 50), y no corresponde informarlos. El
borrador (`PROC_EXPORTAR_DIOT_BORRADOR`) tiene que seguir mostrándolos para control. En octubre de 2026
son 132 renglones (115 + 17) de 7 proveedores, con una base de 4.713,88.

## What Changes

- Nuevo flag `ARTICULOS.OMITIR_EN_DIOT` (`T_BOOLEAN_NULL`): con 1, el artículo no se informa en la
  DIOT; con NULL o 0, se informa como hasta ahora.
- `COMB-0003` e `IMP-0009` quedan marcados con `OMITIR_EN_DIOT = 1`.
- `PROC_EXPORTAR_DIOT` excluye los renglones del borrador cuyo artículo tiene `OMITIR_EN_DIOT = 1`
  antes de agrupar por proveedor. Mantiene la firma. Un proveedor que solo tenga renglones omitidos
  no sale en la DIOT.
- `PROC_EXPORTAR_DIOT_BORRADOR` no cambia: sigue devolviendo todos los renglones.
- **Excepción de entorno**: los scripts se aplican directo en tepic-prod, no en DESARROLLO. El
  desarrollador los sube al repositorio de migraciones cuando termine con los cambios de DIOT
  (design.md D1).

## Capabilities

### New Capabilities
- `exportar_diot/articulos-omitidos-diot`: qué artículos se excluyen de la DIOT y cómo se marcan,
  sin sacarlos del borrador.

### Modified Capabilities
<!-- Ninguna: las specs vigentes de exportar_diot (desglose-iva-acreditable-diot,
     iva-comisiones-bancarias-diot, tasa-cero-no-objeto-diot) no cambian sus requisitos. La exclusión
     se aplica antes del cálculo que describen. -->

## Impact

- **Código/formulario**: ningún formulario cambia. El formulario que exporta la DIOT
  (`exportar_diot`) consume `PROC_EXPORTAR_DIOT` y recibe menos importe en las columnas 50/52.
- **Tools MCP**: ninguna. No hay cambios estructurales de formulario.
- **Base de datos** (tepic-prod, scripts en `db-scripts/exportar_diot/pendientes/`):
  - `01-articulos_omitir_en_diot.sql`: `ALTER TABLE ARTICULOS ADD OMITIR_EN_DIOT T_BOOLEAN_NULL`.
  - `02-articulos_omitir_en_diot_datos.sql`: `UPDATE` de 2 artículos.
  - `03-proc_exportar_diot_omitir_articulos.sql`: `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT`, con
    la misma firma (3 entradas, 54 salidas) y solo cambios de lógica interna.
- **Consumidores de objetos modificados**:
  - `JKMT_DONDE_SE_USA` no existe ni en tepic-prod ni en DESARROLLO, así que no se pudo correr.
  - Según `RDB$DEPENDENCIES` en tepic-prod, el único objeto de base que depende de
    `PROC_EXPORTAR_DIOT_BORRADOR` es `PROC_EXPORTAR_DIOT`, y nada depende de `PROC_EXPORTAR_DIOT`.
  - Formulario `exportar_diot` (riesgo MEDIO): llama a `PROC_EXPORTAR_DIOT`, cuya firma no cambia; solo
    cambian los importes.
- **Dependencias nuevas**: ninguna en `dependencias.json`.
- **Fuera de alcance**: el checkbox en el ABM de Artículos para que el operador marque el flag (va en
  otro change) y una columna `OMITIR_EN_DIOT` en la salida del borrador.
