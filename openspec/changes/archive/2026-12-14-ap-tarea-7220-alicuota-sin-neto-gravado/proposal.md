**Tarea JKmate:** #7220 -- Revisar falla en la edicion de alicuotas del formulario de ordenes de compra (Bonacorsi)

# Proposal

## Why

En el modal "Alícuotas" del comprobante de proveedor (`ordenescompra`, en Bonacorsi `abm/facturaproveedor`),
al agregar una alícuota nueva sobre un artículo sin neto gravado (todo el importe va a no gravado/exento)
la Base queda vacía y al presionar Agregar el servidor responde *"The input string '' was not in a
correct format."*: no se puede cargar la alícuota. Reproducido en Bonacorsi el 2026-12-14 con el
artículo SER SOCIALES (Neto 0, No gravado 1.000) e IVA 21 (análisis en el comentario #1069 de la tarea).

## What Changes

- Cuando la línea elegida no tiene neto gravado, la Base propuesta para la alícuota nueva pasa a ser el
  **total de la línea**, sigue siendo editable (recalcula el Monto IVA) y el modal muestra un aviso de
  que el neto gravado del artículo es 0.
- Agregar una alícuota nueva valida que la Base sea un número antes de grabar, y si la grabación falla
  no refresca la grilla ni limpia los campos.
- Cambiar el Tipo Alícuota con un artículo ya elegido recalcula Tipo importe, Base, porcentaje y Monto
  IVA (hoy solo se recalcula al elegir el artículo).
- Limpiar los campos de la alícuota nueva (al abrir el modal y después de agregar) limpia de verdad
  Tipo importe, Base, Importe/Porcentaje, Monto IVA y el aviso (hoy los selectores no tienen `#`).

## Capabilities

### New Capabilities
- `ordenescompra/alicuota-nueva-modal`: alta manual de una alícuota nueva desde el modal "Alícuotas"
  del comprobante de proveedor: valores propuestos según artículo y tipo de alícuota, artículo sin neto
  gravado, validación y limpieza.

### Modified Capabilities
<!-- ninguna: alicuotas-factura-proveedor cubre el cálculo al cerrar la carga, no el alta manual -->

## Impact

- **Formulario**: `JK3-ADA/Forms/1002011537-ordenescompra/` (ordenescompra, 1002011537; tomado).
  - Eventos existentes editados: `eventos/1002011537-FORM_SCRIPTS.js` (`agregarNuevaAlicuota`,
    `limpiarNuevaAlicuota`, nueva función compartida de carga de la alícuota nueva) y
    `eventos/1002011537-100201095-SELARTICULOS_ONSELECTITEM.js`.
- **Tools MCP**: `crear_control` (STATIC `lblSinNetoGravado` en el modal), `crear_evento_control`
  (`onSelectItem` de `tipoAlicuota`, 100201094), `compilar_y_previsualizar`.
- **BD**: `CREATE OR ALTER PROCEDURE PROC_GET_SEMI_COMP_PROV_NUEVA_A` (lógica de la base + campo de
  salida nuevo `SIN_NETO_GRAVADO` al final). Script en
  `db-scripts/ordenescompra/pendientes/PROC_GET_SEMI_COMP_PROV_NUEVA_A.sql`, rollback previo en
  `db-scripts/ordenescompra/rollback/`. Sin cambios de esquema de tablas.
  Agregado en apply (2026-12-14): `CREATE OR ALTER PROCEDURE PROC_SET_SEMI_COMP_PROV_NUEVA_A` para que
  "YA EXISTE" devuelva `RESULTADO` = 0 (misma firma; consumidor único `insSemiComprteNuevaAlic` de
  abm/ordenescompra, riesgo BAJO; sin uso en Delphi), y validación de Importe numérico en
  `agregarNuevaAlicuota()`.
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `abm/ordenescompra` / `SELARTICULOS_ONSELECTITEM` vía webservice `getSemiComprteNuevaAlicuota`
    (riesgo MEDIO): cambia la base devuelta cuando el neto es 0 y suma el campo `SIN_NETO_GRAVADO`
    (agregar campo es BAJO). Es el propio formulario del change.
  - Delphi: sin consumidores (búsqueda directa sobre `.pas`/`.dfm`).
- **Dependencias**: sin dependencias nuevas (`getSemiComprteNuevaAlicuota` e
  `insSemiComprteNuevaAlic` ya se usan; no se modifican sus SQL).
- **Bonacorsi**: en DESARROLLO `SEMI_DET_COMPROBANTES_PROV.NETO` es `NOT NULL`, pero en Bonacorsi el SP
  devolvió `NETO` null; la versión del SP o del esquema puede diferir. El script se aplica solo en
  DESARROLLO; el pase a Bonacorsi va por migraciones.
