## Context

Estado actual relevado en `JK3-ADA/Forms/1111111731-articulos/eventos/` (motivación en proposal.md):

- `verificarCampos` (`FORM_SCRIPTS.js`, rama `agrupacion_validacion == 'Bienes de uso'`, salvo
  `PRJ_SANTA_ROSA`) fuerza `#valor_original`/`#valor_original_nif` a 0 y exige siempre
  `vida_util_nif` y `periodo_amort_nif`. `FORM_ONLOADRECORD` también los fuerza a 0 en el alta
  (`ABMForm.estado == "2"`).
- `FORM_ONAFTERINSERTRECORD`/`FORM_ONAFTERUPDATERECORD` arman `parametros` para
  `grabarBienesUsoWeb` sin `COD_EMPLEADO_RESPONSABLE`, aunque el webservice (COD 10001471) y
  `PROC_GRABAR_BIENES_DE_USO_WEB` ya lo reciben.
- `13262-PRECIO_COMPRA_CHANGE.js` ya copia `precio_compra` a `valor_original`; `PRECIO_COMPRA_KEYUP`
  formatea el precio con `SeparadordeMiles`, y `FORM_ONBEFOREINSERTRECORD`/`UPDATERECORD` lo
  normalizan con `formatearNumero` antes de grabar.
- `valor_residual` (13322, tipo 22) está ligado a `ARTICULOS.VALOR_RESIDUAL` (NUMERIC(18,3)) y lo
  graba el ABM con el registro principal. `valor_original` (100012923, tipo 6) no tiene campo.
- La agrupación se resuelve en `SUBGRUPO_ONSELECTITEM` (`GetSubgrupo` → `ocultarContenedorAgrupacion`
  + `agrupacion_validacion` + `#agrupacion`). Al abrir un registro, `obtenerAgrupacion` hace
  `selectItem` del subgrupo.
- `CONFIGURACION_GENERAL` es la tabla de macros por base (una base por cliente). No hay ninguna
  macro de NIF ni de valor residual. `MACRO` es VARCHAR(10); `VALOR_NUMERICO` NUMERIC(13,3).

## Goals / Non-Goals

**Goals:**
- Que todo el cálculo y la lectura de configuración salgan de un único SP de solo lectura
  (`PROC_GET_CONFIG_BIENES_USO`), sin lógica de negocio en el JS (BD-01).
- Que una base sin las macros nuevas se comporte exactamente como hoy.

**Non-Goals:**
- `valor_original_nif` y `valor_res_nif`: no se cambia su comportamiento (si la base no usa NIF
  quedan ocultos con el panel).
- No se tocan las clases numéricas de `precio_compra`/`valor_original`/`valor_residual` ni el
  formateo por código existente de `precio_compra` (ver Riesgos, CTRL-02/EVT-01).
- No se cambia la rama `PRJ_SANTA_ROSA` de `verificarCampos`.
- No se corrige que `FORM_ONAFTERUPDATERECORD` no envíe `COD_TIPO_COMPROBANTE_DEP*` /
  `COD_REGLA_DISTRIBUCION*` (lo pisa con NULL el SP): es parte de D-6396.

## Decisions

### 1. Configuración en dos macros de `CONFIGURACION_GENERAL`
`BUUSANIF` (Lógico, `VALOR_BOOLEANO`) y `BUPORCRES` (Numérico, `VALOR_NUMERICO`, porcentaje), módulo
`MOD_CENTRA`. En DESARROLLO se dan de alta con `BUUSANIF = 1` y `BUPORCRES = NULL` (comportamiento
actual); en la base del cliente se setean 0 y 1.
Alternativa descartada: una columna nueva en `EMPRESAS` — es DDL sobre una tabla central para dos
flags que el sistema ya modela como macros.

### 2. Un SP de solo lectura que devuelve configuración y cálculo
`PROC_GET_CONFIG_BIENES_USO (P_PRECIO_COMPRA DECIMAL(18,3))` devuelve una fila con `USA_NIF`
(SMALLINT, 1 si la macro no existe), `PORC_VALOR_RESIDUAL` (NULL si no configurado o 0) y
`VALOR_RESIDUAL` (`P_PRECIO_COMPRA * PORC / 100`, redondeado a 2 decimales; NULL sin porcentaje o
sin precio). Lee las macros con `PROC_GET_CONFIG_GENERAL_X_MACRO`. Se expone con
`crear_webservice_desde_procedure` (webservice homónimo, linkeado al formulario).
Es un SP de consulta: no lleva el contrato `RESULTADO`/`MENSAJE_ERROR` (no graba ni valida).
Alternativas descartadas:
- Leer las macros con `ws_crm_varibles_moneda` (ya linkeado) y calcular el residual en JS: deja
  lógica de negocio en el JS (BD-01) y consulta `CONFIGURACION_GENERAL` directo desde el cliente,
  que `jk3-javascript-conventions` desaconseja.
- Mecanismo `REQUISITOS` para precargar macros: no hay en el repo un ejemplo verificado de cómo se
  consume en JS (mismo hallazgo que el change archivado
  `2026-09-02-precargar-comercializadora-default-crm-facturacion`).

### 3. Puntos de enganche en el JS
- `FORM_SCRIPTS`: variable global `configBienesUso` y función `obtenerConfigBienesUso(precio)`
  (llamada síncrona a `PROC_GET_CONFIG_BIENES_USO`). `aplicarConfigNif()` muestra/oculta
  `#CONTROL_FORM_100012921`; se invoca desde `ocultarContenedorAgrupacion('Bienes de uso')`, que
  corre tanto en el alta como al abrir un registro (vía `SUBGRUPO_ONSELECTITEM`).
  `actualizarValorResidual()` pide el cálculo con el precio normalizado por `formatearNumero` y
  escribe `#valor_residual`; solo actúa si `ABMForm.estado == "2"`, `agrupacion_validacion ==
  'Bienes de uso'` y hay porcentaje.
- `verificarCampos`: deja de poner `valor_original`/`valor_original_nif` en 0 (se comenta con fecha
  y tarea) y condiciona las dos validaciones NIF a `configBienesUso.USA_NIF != 0`.
- `13262-PRECIO_COMPRA_CHANGE`: además de copiar a `valor_original`, llama a
  `actualizarValorResidual()`.
- `FORM_ONLOADRECORD`: en el alta deja de forzar `valor_original` a 0; al abrir un registro copia
  el precio ya formateado a `valor_original` (mismo valor que hoy copia `PRECIO_COMPRA_CHANGE`).
- `FORM_ONBEFOREINSERTRECORD`: recalcula una vez más el residual antes de grabar (por si el
  `change` no llegó a dispararse) — dentro de la rama de Bienes de uso, antes de normalizar el
  precio.
- `FORM_ONAFTERINSERTRECORD`/`FORM_ONAFTERUPDATERECORD`: agregan
  `parametros.COD_EMPLEADO_RESPONSABLE` si `#empleado` tiene valor (omitido si no, nunca `null`).
  Además, si `configBienesUso.USA_NIF == 0` y el panel NIF (oculto) quedó vacío, envían
  `VIDA_UTIL_NIF = 0` y `PERIODO_AMORTIZACION_NIF = 'Mes'`: ambas columnas de `BIENES_USO` son
  NOT NULL y `PROC_GRABAR_BIENES_DE_USO_WEB` fallaba con `validation error ... VIDA_UTIL_NIF` (hallado
  en la prueba manual de 5.2, 2026-10-27). Es el mismo valor que ya tienen 844 de los 880 bienes de
  uso de DESARROLLO; con vida útil 0 `PROC_CALCULO_AMORTIZACION_NIF` no genera amortización NIF. Se
  descartó quitar el NOT NULL o agregar `COALESCE` en el SP (cambio de BD sobre objetos compartidos,
  innecesario).

### 4. Bloqueo de `valor_residual` con `readonly`, no `disabled`
El ABM no envía controles deshabilitados (por eso el formulario re-habilita `COD_ARTICULO` antes de
grabar). Con `readonly` el valor viaja con el registro. Si en la implementación se comprueba que el
control tipo 22 no respeta `readonly`, se usa `disabled` y se re-habilita en
`FORM_ONBEFOREINSERTRECORD` antes del `return true`, con el mismo patrón que `COD_ARTICULO`.

## Risks / Trade-offs

- [Llamada síncrona extra por cada cambio de precio en el alta] → solo ocurre en Bienes de uso con
  porcentaje configurado; es una consulta de una fila.
- [El precio se parsea con `formatearNumero` (EVT-01 desaconseja parsear por código)] → se reutiliza
  la misma normalización que ya hace `FORM_ONBEFOREINSERTRECORD`; pasar `precio_compra` a
  `jk_Moneda` y quitar `SeparadordeMiles` es una mejora a proponer aparte (CTRL-02), fuera de este
  change.
- [Base del cliente sin las macros] → el SP devuelve `USA_NIF = 1` y sin porcentaje: comportamiento
  actual. Hay que dar de alta y setear las macros al desplegar en el cliente.
- [Conflicto con D-6396 en los mismos eventos] → D-6396 se propone recién después de implementar
  este change.

## Migration Plan

1. Aplicar en DESARROLLO (con confirmación, `jkmate-apply`) `alta-macros-bienes-uso.sql` y
   `PROC_GET_CONFIG_BIENES_USO.sql`.
2. Crear y linkear el webservice, editar eventos, compilar.
3. En la base del cliente: mismo SP, mismas macros con `BUUSANIF = 0` y `BUPORCRES = 1`.
Rollback: `DROP PROCEDURE PROC_GET_CONFIG_BIENES_USO;` y
`DELETE FROM CONFIGURACION_GENERAL WHERE MACRO IN ('BUUSANIF','BUPORCRES');` (en los encabezados de
los scripts); los eventos se revierten desde el historial de `PROCESOS_SISTEMAS_EVENTOS`.
