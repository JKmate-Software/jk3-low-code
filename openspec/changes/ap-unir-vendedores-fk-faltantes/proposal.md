**Tarea JKmate:** #7296 -- Unir vendedores repetidos: error de FK por llamadas de call center (UNIR_VENDEDORES, Tepic)

# Proposal

## Why

En Tepic (producción), unir desde `abm/unir_vendedores_repetidos` el vendedor 1380 (se elimina) con el 1000255
(queda) da error. `UNIR_VENDEDORES` no reasigna `CALL_CENTER_LLAMADAS_ARTICULOS`, donde 1380 tiene 47 filas, y
`FK_CALL_CENTER_VENDEDOR` (RESTRICT) impide el `DELETE FROM VENDEDOR` final. La causa se dedujo de los datos y las
FK: no se vio el texto del error ni se reprodujo la unión.

Además, el SP de DESARROLLO es distinto al de Tepic y cubre menos tablas: corregirlo sin igualarlo antes haría
perder en Tepic reasignaciones que hoy funcionan.

## What Changes

- Crear en DESARROLLO las tablas `OCR_VENDEDORES`, `HIST_UNION_VEND` y `HIST_TEMP_VENDEDOR`, que usa el SP de Tepic,
  con las PK, FK e índices que tienen allá (no tienen triggers ni generadores).
- Llevar `UNIR_VENDEDORES` de DESARROLLO a la versión de Tepic. Pasa a reasignar también
  `OBJ_CAMPANIAS_VENDEDORES`, `USUARIOS`, `OCR_VENDEDORES`, `CONTRATOS_SS` y `PRE_CONTRATOS`, y a guardar historial
  de la unión.
- Agregar sobre esa versión la reasignación de `CALL_CENTER_LLAMADAS_ARTICULOS.COD_VENDEDOR`.

Fuera de alcance:

- Las otras 34 columnas con FK a `VENDEDOR` que el SP no reasigna (1380 no tiene filas en ellas).
- `HIST_NOVEDADES_VENDEDORES` y `PARTICIPANTES_PUNTOS`, que se borran en cascada.
- Crear `FK_CALL_CENTER_VENDEDOR` en DESARROLLO.

## Capabilities

### New Capabilities

- `unir_vendedores_repetidos/integridad-referencial-al-unir-vendedores`: reasignación de los datos del vendedor
  eliminado al que queda, e historial de la unión, para que el borrado no falle por claves foráneas.

### Modified Capabilities

(ninguna)

## Impact

- **Código / formulario afectado**: ninguno. `abm/unir_vendedores_repetidos` (1002011729) no se modifica.
- **Tools MCP para cambio estructural**: ninguna.
- **Cambios de BD** (`db-scripts/unir_vendedores_repetidos/pendientes/`):
  - `01-tablas-vendedores.sql`: 3 tablas nuevas.
  - `02-unir_vendedores-version-tepic.sql`: `UNIR_VENDEDORES` igual al de Tepic.
  - `03-unir_vendedores-call-center.sql`: la corrección.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Consumidores de `UNIR_VENDEDORES`** (misma firma, cambia la lógica interna):
  - `abm/unir_vendedores_repetidos`, `FORM_SCRIPTS`, vía webservice `UNIR_VENDEDORES` (riesgo MEDIO).
  - Delphi `moduloventas\FormUnirVendedores.pas`, `BtnAceptarClick` (riesgo MEDIO). No hay que recompilar ni
    redistribuir: los parámetros no cambian.
- **Otros clientes**: al publicarse por migraciones, reciben la versión de Tepic del SP (ver `design.md`, Risks).
