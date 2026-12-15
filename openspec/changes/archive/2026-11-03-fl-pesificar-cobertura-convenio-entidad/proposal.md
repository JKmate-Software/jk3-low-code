## Why

Al dar de alta una cobertura con entidad (convenio/COD_ENTIDAD) en `abm/funeraria_cob_paq` o
`abm/llamada_cob_paq`, el monto que esa cobertura cubre se calcula sumando
`COBERTURAS_ARTICULOS_FACTURAR.MONTO` y se inserta tal cual en `MONTO_CUBRE`
(`SERVICIO_SEPELIO_ENTIDADES`/`CALL_CENTER_COBERTURAS`), sin pesificar. Hoy no existe ningún campo de
moneda en la configuración de la cobertura, así que si ese monto está cargado en una moneda distinta
de la local (por ejemplo UF), el valor queda facturado sin convertir. El problema se detectó al
instalar en producción el change `fl-redondeo-montos-pesificados-uf`, que resolvió un mecanismo de
pesificación paralelo (artículos de llamada y servicio de sepelio) pero no cubre este caso: el monto
que cubre una cobertura por convenio/entidad.

## What Changes

- `COBERTURA` gana un campo `COD_MONEDA` (nullable, FK a `MONEDAS`): `NULL` significa moneda corriente
  del sistema, igual que el resto de los puntos de pesificación ya resueltos. Por política de uso,
  todos los artículos de `COBERTURAS_ARTICULOS_FACTURAR` de una misma cobertura comparten esa moneda
  (no se admite mezclar monedas distintas dentro de la misma configuración), así que alcanza con
  pesificar el total sumado, no cada fila.
- `abm/coberturas_servicio` (ABM maestro de `COBERTURA`) agrega un SELECT de moneda para cargar
  `COD_MONEDA` al configurar la cobertura.
- `PROC_INSERT_COBERTURA_X_CODIGO` y `PROC_INS_COB_LLAMADA_COMPL`: tras sumar
  `COBERTURAS_ARTICULOS_FACTURAR.MONTO`, si `COBERTURA.COD_MONEDA` no es `NULL` ni es la moneda
  corriente, pesifican ese total con `PROC_COTIZAR_MONEDA` antes de guardarlo en `MONTO_CUBRE`, con el
  mismo `ROUND` condicionado por `TABLA_PRECOMPILADORES` (`PRJ_VALLE_UNIDOS`, `PRJ_IVAN_MARTINEZ`) que
  usa `fl-redondeo-montos-pesificados-uf`. Sin cambios de firma en ninguno de los dos procedures.
- `DESCUENTO` no se pesifica: siempre queda en moneda local.
- `SERVICIO_SEPELIO_ENTIDADES` y `CALL_CENTER_COBERTURAS` ganan `COD_MONEDA`/`COTIZACION` propios
  (ninguna de las dos los tenía), para trazar con qué moneda y cotización se pesificó cada
  `MONTO_CUBRE` — mismo patrón que `SERVICIO_SEPELIO_ARTICULOS`/`CALL_CENTER_LLAMADAS_ARTICULOS`.
- Fuera de alcance: la edición manual posterior de `MONTO_CUBRE` (campo de texto en la grilla de
  `funeraria_cob_paq`/`llamada_cob_paq`, evento `actualizarCob`) — si el operador edita el monto a
  mano después del alta, es su responsabilidad; no se pesifica ni se valida ahí.
- Fuera de alcance: `PROC_RECOTIZAR_ART_COBERTURA` y los 9 puntos ya resueltos por
  `fl-pesificar-articulos-sepelio-uf`/`fl-redondeo-montos-pesificados-uf`. `PROC_COTIZAR_MONEDA` no se
  modifica (se invoca tal cual).

## Capabilities

### New Capabilities
- `coberturas_servicio/configuracion-moneda-cobertura`: alta de la moneda de una cobertura en su ABM
  maestro.

### Modified Capabilities
- `funeraria_cob_paq/alta-cobertura-descuento-configurado`: el alta de cobertura con entidad pesifica
  `MONTO_CUBRE` cuando la cobertura tiene moneda configurada distinta de la local.
- `llamada_cob_paq/alta-cobertura-descuento-configurado`: mismo comportamiento para el alta de
  cobertura con entidad en llamadas.

## Impact

**Código/formularios afectados** (rutas completas, checkout por desarrollador — confirmar si ya están
tomados en esta instancia antes de editar):
- `JK3-ADA/Forms/1002011557-coberturas_servicio/` — agrega el control SELECT de moneda (cambio de
  estructura, vía tools MCP).
- `JK3-ADA/Forms/100384963-funeraria_cob_paq/` — consumidor de `PROC_INSERT_COBERTURA_X_CODIGO` (sin
  cambios de JS).
- `JK3-ADA/Forms/100384995-llamada_cob_paq/` — consumidor de `PROC_INS_COB_LLAMADA_COMPL` (sin cambios
  de JS).

**Tools MCP para el cambio estructural**: `crear_control` sobre `coberturas_servicio` para el SELECT de
moneda (y su evento si corresponde), seguido de `compilar_y_previsualizar`.

**Cambios de BD** (vía script en `db-scripts/`, requieren confirmación explícita del desarrollador
antes de aplicarse):
- `ALTER TABLE COBERTURA ADD COD_MONEDA` + FK a `MONEDAS`.
- `ALTER TABLE SERVICIO_SEPELIO_ENTIDADES ADD COD_MONEDA, COTIZACION` + FK a `MONEDAS`.
- `ALTER TABLE CALL_CENTER_COBERTURAS ADD COD_MONEDA, COTIZACION` + FK a `MONEDAS`.
- Modificación puntual de `PROC_INSERT_COBERTURA_X_CODIGO` y `PROC_INS_COB_LLAMADA_COMPL` (agrega la
  pesificación condicionada, sin tocar el resto de la lógica ni la firma).
- Scripts en `db-scripts/funeraria_art/pendientes/` (agrupa `COBERTURA`, compartida entre formularios —
  ver tasks.md) y `db-scripts/llamada_art/pendientes/` y `db-scripts/funeraria_art/pendientes/` para
  las tablas de entidades de cada módulo.

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna (se reutilizan
procedures/webservices ya linkeados).

**Impacto de modificar procedures existentes** (relevado con `JKMT_DONDE_SE_USA`, riesgo según el tipo
de cambio — en ambos casos se modifica solo lógica interna, sin tocar parámetros de entrada ni campos
de salida, por lo que el riesgo es MEDIO):
- `PROC_INSERT_COBERTURA_X_CODIGO` (webservice `Insertar_Cob_Sep`): consumido por
  `abm/funeraria_cob_paq` (alcance original de este change), y también por
  `abm/facturacion_serv_sepelio` y `abm/funeraria_art` — dos formularios no contemplados originalmente
  en la exploración, que quedan igualmente afectados porque comparten el mismo webservice. Riesgo
  MEDIO para los tres.
- `PROC_INS_COB_LLAMADA_COMPL`: consumido únicamente por `abm/llamada_cob_paq`. Riesgo MEDIO.

**Impacto de agregar columnas** (`COD_MONEDA`/`COTIZACION` nuevas, nullable, sin tocar columnas
existentes): riesgo BAJO — aditivo, no rompe lecturas existentes por nombre de columna.
