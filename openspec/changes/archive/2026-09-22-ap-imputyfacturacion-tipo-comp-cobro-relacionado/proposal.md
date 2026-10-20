## Why

En el formulario Low-Code `1111111704-imputyfacturacion` (instancia HONDURAS), al imputar cuotas ya
facturadas el combo de tipo de comprobante no ofrece los tipos **relacionados** con el tipo de
comprobante de la factura: ofrece únicamente ese mismo tipo, o —si ese tipo no está habilitado para
el usuario/perfil— todos los tipos de Factura del perfil, sin filtrar.

Su predecesor Delphi (`UFacturacionMostrador.pas`, `FiltrarTiposComprobantes`, línea 3198) sí filtra
por la relación configurada, bajo `{$IFDEF PRJ_HONDURAS}`:

```sql
INNER JOIN TIPOS_COMPROBANTES_RELACIONADOS TCR
  ON TCR.COD_TIPO_COMPROBANTE_ASOCIADO = TC.COD_TIPO_COMPROBANTE
 AND tcr.cod_tipo_comprobante = :COD_TIPO_ASOC
```

JK3 tradujo esa condición en `XPROC_GET_TC_TAL` —el procedure que alimenta el combo en el flujo
semi-mostrador— como una **igualdad**:

```sql
AND TM.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_SEMI
```

Es decir: "relacionado con el tipo de la factura" quedó convertido en "igual al tipo de la factura".
`XPROC_GET_TC_TAL` no menciona `TIPOS_COMPROBANTES_RELACIONADOS` en ninguna de sus tres ramas, y la
tabla tiene 2.300 pares cargados en esta instancia.

## What Changes

- `XPROC_GET_TC_TAL` resuelve el conjunto de tipos de comprobante ofrecibles tomando los que están
  **relacionados** con el `COD_TIPOCOMP_FACT_ASOCIADA` de las cuotas seleccionadas, vía
  `TIPOS_COMPROBANTES_RELACIONADOS`, manteniendo los filtros que ya aplica (usuario, perfil de
  imputación, módulo, talonarios activos, categoría de IVA) y sumando la coincidencia de
  `COD_EMPRESA` contra el tipo **origen**, como hace el Delphi.
- El procedure admite que el resultado sea **más de un tipo**. Hoy, `TMPINT > 1` devuelve
  `SALIDA = 1` / `'HAY MAS DE UN RESULTADO'`, y como `XPROC_GET_TIPOS_COMP_YF` filtra por
  `SALIDA = 0`, el combo queda vacío. Con relaciones configuradas lo esperable es que haya varios
  candidatos y que el operador elija, así que sin este ajuste el change no tendría efecto visible.
- **Todo el comportamiento nuevo queda detrás del precompilador `PRJ_HONDURAS`**, siguiendo el patrón
  ya usado en la base (`CONSULTA_CAJA`, entre otros):
  `IF (EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES T WHERE T.PRECOMPILADOR = 'PRJ_HONDURAS'))`.
  En una instalación sin esa fila, `XPROC_GET_TC_TAL` se comporta exactamente como hoy, sentencia por
  sentencia. El change es estrictamente aditivo para el resto de los entornos.
- Fallback dentro de Honduras: si el tipo de la factura no tiene filas en
  `TIPOS_COMPROBANTES_RELACIONADOS`, se conserva el comportamiento actual (la rama que hoy lista los
  tipos del perfil sin filtrar por tipo de la cuota).
- La firma del procedure no cambia: mismos 8 parámetros de entrada y mismos 4 campos de salida
  (`COD_TIPO_COMPROBANTE`, `COD_TALONARIO`, `SALIDA`, `MOTIVO_SALIDA`).
- No se modifica ningún control, evento ni webservice de ningún formulario.

## Capabilities

### New Capabilities

- `imputyfacturacion/tipo-comprobante-cobro-relacionado`: resolución del conjunto de tipos de
  comprobante ofrecibles al imputar cuotas ya facturadas, a partir del tipo de comprobante de la
  factura de la cuota y de las relaciones configuradas en `TIPOS_COMPROBANTES_RELACIONADOS`, con
  fallback al comportamiento actual cuando no hay relación configurada, y activa solo bajo el
  precompilador `PRJ_HONDURAS`.

### Modified Capabilities

<!-- Ninguna: `imputyfacturacion/observacion-comprobante-factura` (la única capability existente del
     formulario) no cambia sus requerimientos. -->

## Impact

**Código / formulario afectado**

- `JK3-ADA/Forms/1111111704-imputyfacturacion/` — **sin cambios**. El formulario ya dispara la
  cadena correcta: `FORM_SCRIPTS.js:1908` llama a
  `Talonario_SinJS.CargarTiposComprobantes_X_SemiMostrador(..., 'Factura', SES_COD_TRANSACCION)`.
- `JK3-ADA/Forms/1008010210-FrameTalonario_SinJS/` — **sin cambios**.
  `CargarTiposComprobantes_X_SemiMostrador` (`FORM_SCRIPTS.js:201`) invoca
  `XPROC_GET_TIPOS_COMP_YF` pasando `IN_FILTRO = COD_TRANSACCION`, y `CargarTalonariosImpFact`
  invoca `XPROC_GET_TALONARIOS_YF` cuando `PorSemiCuotasMostrador` está activo. Toda la corrección es
  en BD.

**Tools MCP para el cambio estructural**

- Ninguna. No hay altas ni modificaciones de controles, columnas de grilla ni eventos, así que no
  intervienen `crear_control` / `modificar_control` / `crear_evento_*` ni el protocolo de
  `compilar_y_previsualizar`.

**Cambios de BD**

- `ALTER PROCEDURE XPROC_GET_TC_TAL` — cambio de lógica interna, sin cambio de firma.
- **Sin cambios de esquema**: `TIPOS_COMPROBANTES_RELACIONADOS`, `TIPOS_COMPRO_USU_ASIG`,
  `TIPOS_COMPROBANTES`, `SEMI_PAGOS_MOSTRADOR` y `TABLA_PRECOMPILADORES` ya existen con las columnas
  necesarias. No se crean ni alteran tablas, vistas, triggers, índices ni generadores, ni se insertan
  filas (la fila `PRJ_HONDURAS` ya está cargada en esta instancia).
- El script va a `db-scripts/imputyfacturacion/pendientes/` y **no** se ejecuta sin confirmación
  explícita del desarrollador.

**Consumidores del objeto modificado**

`XPROC_GET_TC_TAL` es consumido por dos procedures (medido con `RDB$DEPENDENCIES`):

| Consumidor | Vía | Riesgo |
|---|---|---|
| `XPROC_GET_TIPOS_COMP_YF` | `FROM XPROC_GET_TC_TAL(...) WHERE SALIDA = 0` — puebla el combo de tipos | **MEDIO** — es el objetivo del change |
| `XPROC_GET_TALONARIOS_YF` | `FROM XPROC_GET_TC_TAL(...) WHERE SALIDA = 0 AND COD_TIPO_COMPROBANTE = :IN_COD_TIPO_COMPROBANTE` — puebla el combo de talonarios | **BAJO** — se corrige en el mismo sentido |

Esos dos webservices están linkeados en 24 procesos (medido con
`JKMT_DONDE_SE_USA`), pero el único punto de invocación en código es
`abm/FrameTalonario_SinJS` (`FORM_SCRIPTS`), y la única función que los usa en modo semi-mostrador
—`CargarTiposComprobantes_X_SemiMostrador`— la llama **solo `abm/imputyfacturacion`**. Los otros 23
formularios usan las variantes sin `X` (`getTiposCompYf` / `getTalonariosYF`), que resuelven por
`PROC_GET_TC_TAL` y no pasan por este procedure. El blast radius funcional es un solo formulario, y
además queda acotado por el precompilador.

A favor del enfoque: hoy `XPROC_GET_TALONARIOS_YF` filtra por `COD_TIPO_COMPROBANTE` sobre la salida
de `XPROC_GET_TC_TAL`, así que si el operador llegara a elegir un tipo relacionado el combo de
talonarios quedaría vacío. Corregir `XPROC_GET_TC_TAL` arregla los dos combos de forma coherente.

**Dependencias nuevas a declarar en `dependencias.json`**

- Ninguna. Los webservices involucrados ya están linkeados en los formularios que los usan.

**Fuera de alcance**

- **`PROC_VALIDAR_PROCESAR_PAGOS_YF`** (objetivo de la versión anterior de este change). Su rama
  `ELSE` —"no hace falta facturar"— resuelve `COD_TIPO_COMPROBANTE_FC` desde
  `MAX(COD_TIPOCOMP_FACT_ASOCIADA)`, pero al final del mismo procedure ese valor queda pisado:

  ```sql
  IF((:COD_TIPO_COMPROBANTE_FC_ENT IS NOT NULL) OR (:COD_TIPO_COMPROBANTE_FC_ENT > 0)) THEN
    COD_TIPO_COMPROBANTE_FC = :COD_TIPO_COMPROBANTE_FC_ENT;
  ```

  Y el formulario manda ese parámetro siempre que el combo tenga algo seleccionado
  (`FORM_SCRIPTS.js:2508` y `2547`, vía `Talonario_SinJS.getCodTipoDeComprobante()`). La rama solo
  sobrevive cuando el combo no mandó nada, así que traducir ahí no corrige el flujo normal. Quien
  decide es el combo, y el combo lo llena `XPROC_GET_TC_TAL`.

- `PROC_GET_TC_TAL` / `PROC_GET_TIPOS_COMP_YF` / el webservice `getTiposCompYf` (las variantes sin
  `X`, consumidas por ~28 formularios). No intervienen en el flujo semi-mostrador de imputación.

- El aviso al operador cuando las empresas de los tipos relacionados difieren entre cuotas
  (`MiMsgBox` del Delphi). Ver `design.md` — Open Questions.
