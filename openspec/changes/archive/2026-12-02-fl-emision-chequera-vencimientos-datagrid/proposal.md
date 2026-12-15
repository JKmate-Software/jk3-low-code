**Tarea JKmate:** #7087 -- Emisión de Chequeras: convertir grilla de vencimientos a DATAGRID y corregir armado del filtro
**Ticket JKmate:** #75602 -- Configuración de fecha de vencimiento cupones (Zunda)

# Proposal

## Why

En Emisión de Chequeras (`abm/EmisionChequera`, 1111210210) el usuario no puede cargar los vencimientos de los cupones: `grillaVencimientos` es una SELGRID de solo lectura que nadie llena, y `generarFiltro("grillaVencimientos", "GENERADOR")` recorre filas *seleccionadas* y manda solo claves a `PROC_LLENAR_TABLA_TEMP_FILTRO` (otro generador, `GEN_TABLA_FILTRO`). La emisión lee los vencimientos de `SEMI_FILTRO_COMPROBANTES_VENC` por `GENERADOR`, así que hoy nunca recibe fecha, punitorio ni descuento, y los cupones salen sin vencimientos. Zunda (cliente de la tarea) lo necesita, y su rama de emisión (`PRJ_ZUNDA`) no existe en DESARROLLO.

## What Changes

- `grillaVencimientos` (111121317) sigue siendo SELGRID pero pasa a ser **editable en línea**: botón "Agregar vencimiento", ícono para eliminar cada fila y columnas `FECHA_HASTA`, `PUNITORIO`, `TIPO_MONTO_PUNITORIO`, `DESCUENTO`, `TIPO_MONTO_DESCUENTO` editables. `GENERADOR` y `ORDEN` se ocultan. No se usa DATAGRID (la tarea lo pedía): la regla GRID-01 de `docs/convenciones/preferencias-formularios.md` la limita a formularios ABM con `NOMBRE_TABLA`, y este no lo tiene (decisión confirmada con el desarrollador).
- **Al menos un vencimiento es obligatorio para emitir**, con mensajes claros por fila (sin fecha, montos negativos, descuento porcentual mayor a 100, fechas no crecientes).
- SP nuevo `PROC_INS_SEMI_FILTRO_COMP_VENC`: recibe todas las filas en un BLOB, valida, inserta el lote en `SEMI_FILTRO_COMPROBANTES_VENC` con un `GEN_ID(GEN_SEMI_FILTRO_COMP_VENC)` y lo devuelve. Ese valor va como `FILTRO_TABLA_VENC` a `PROC_GENCUPONES_EMITIRFECHA`.
- SP nuevo `PROC_DEL_SEMI_FILTRO_COMP_VENC`: descarta el lote después de emitir.
- SP nuevo `PROC_GET_TIPOS_MONTO`: opciones `Importe`/`Porcentaje` (dominio `T_TIPO_MONTO`) para las columnas de tipo.
- `generarFiltro()` no cambia: lo siguen usando `grillaEstadoDeudas`, `GrillaComprobantes` y `Grilla_Categoria`.
- DESARROLLO queda igual a Zunda en la emisión: se crean `EMITIR_COMP_FECHAS_CONF_FDD_FHH` y `A_EMITIR_COMPROBANTES_FECH_GRUP`, y se modifican `PROC_GENCUPONES_EMITIRFECHA` (rama `PRJ_ZUNDA` y corrección del typo "Selccionar") y `PROC_EXISTE_PRECOMPILADOR2` (en DESARROLLO falla siempre con "Conversion error from string """).

## Capabilities

### New Capabilities
- `EmisionChequera/vencimientos-chequera`: carga, validación y envío a la emisión de los vencimientos (fecha, punitorio y descuento) que llevan los cupones de una emisión de chequeras.

### Modified Capabilities
_(ninguna)_

## Impact

**Formulario afectado:** `JK3-ADA/Forms/1111210210-EmisionChequera/`
- `form.json`/`form.html` (se regeneran al compilar): `grillaVencimientos` (111121317) y su tab `tab_Vencimiento` (111121314).
- `eventos/1111210210-FORM_SCRIPTS.js`: `getrowNoGenera()`, `generarCupones()` y funciones nuevas para la grilla de vencimientos.

**Tools MCP para el cambio estructural:** `modificar_columna_grilla`, `agregar_columna_grilla`, `crear_control` (botón), `crear_evento_control` (click del botón), `crear_webservice_desde_procedure` (webservices nuevos) y `compilar_y_previsualizar`.

**Cambios de BD (DESARROLLO, scripts en `db-scripts/EmisionChequera/pendientes/`):**
- Nuevos: `PROC_INS_SEMI_FILTRO_COMP_VENC`, `PROC_DEL_SEMI_FILTRO_COMP_VENC`, `PROC_GET_TIPOS_MONTO`, `EMITIR_COMP_FECHAS_CONF_FDD_FHH`, `A_EMITIR_COMPROBANTES_FECH_GRUP`.
- Modificados (con rollback): `PROC_GENCUPONES_EMITIRFECHA`, `PROC_EXISTE_PRECOMPILADOR2`.
- Sin cambios de esquema: `SEMI_FILTRO_COMPROBANTES_VENC`, `PRE_VENCIMIENTOS_COMPROBANTES` y `GEN_SEMI_FILTRO_COMP_VENC` ya existen e iguales a Zunda.

**Consumidores de objetos modificados (`JKMT_DONDE_SE_USA`):**
- `PROC_GENCUPONES_EMITIRFECHA` -> `abm/EmisionChequera` (este formulario) y `abm/emisiondechequeras` (1000010136), ambos por el webservice del mismo nombre en `FORM_SCRIPTS`. **Riesgo MEDIO**: misma firma, cambia la lógica interna (rama `PRJ_ZUNDA`). `abm/emisiondechequeras` no manda `FILTRO_TABLA_VENC`: por eso la obligatoriedad de vencimientos **no** va en este SP.
- `PROC_EXISTE_PRECOMPILADOR2`: sin consumidores en DESARROLLO (`RDB$DEPENDENCIES` vacío). Riesgo MEDIO (misma firma, cambia la lógica).

**Dependencias nuevas a declarar en `dependencias/dependencias.json`:** webservices `PROC_INS_SEMI_FILTRO_COMP_VENC`, `PROC_DEL_SEMI_FILTRO_COMP_VENC` (los linkea `crear_webservice_desde_procedure`). `PROC_GET_TIPOS_MONTO` va como `DATASET` de columna, no como webservice.
