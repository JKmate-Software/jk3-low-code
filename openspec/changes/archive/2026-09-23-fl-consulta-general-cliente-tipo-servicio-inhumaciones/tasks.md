## 1. Servicios Contratos: tipo de servicio otorgado

- [x] 1.1 Escribir el script SQL de modificación de `LIST_SERVSEP_CONTRATO_X_CLI` en
      `db-scripts/consultageneralcliente/pendientes/<fecha>-agregar-tipo-servicio-servicios-contratos.sql`
      (sumar `SERVICIO_SEPELIO.COD_TIPO_SERVICIO` -> `TIPO_SERVICIO.DESCRIPCION` en el cursor interno
      que ya recorre `SERVICIOS_SEPELIOS_CONTRATOS -> SERVICIO_SEPELIO`, ver `design.md`), a la espera
      de confirmación explícita del desarrollador antes de ejecutarlo contra la base.
- [x] 1.2 Agregar la columna nueva de tipo de servicio otorgado a `GrillaServiciosContratos` (ID grid
      `10020303`) con `agregar_columna_grilla`, mapeada al campo nuevo que devuelve el procedure.
- [x] 1.3 `compilar_y_previsualizar` y verificar en frío (releer `form.json`/`form.html`, no confiar en
      el estado previo) que la columna nueva aparece en `GrillaServiciosContratos`.

## 2. Inhumaciones: cobertura completa

- [x] 2.1 Relevar en la base real del cliente (la propuesta 39746 del ticket no existe en esta
      instancia PLENITEST) el camino exacto de vinculación cliente-propuesta que hoy
      `PROC_INHUMADOS_X_CLI` no cubre.
      **Resuelto 2026-09-23 (descartada la hipótesis de camino alternativo):** el join
      `CONTRATOS_CLIENTES -> CONTRATOS -> PROPUESTA -> INHUMACION` **sí** cubre la propuesta 39746 (el
      cliente está vinculado por 2 `CONTRATOS` distintos a esa propuesta, verificado por el
      desarrollador con `SELECT` directo). El problema real no era de cobertura de join: la versión de
      `PROC_INHUMADOS_X_CLI` desplegada en la base del cliente tenía un `SELECT FIRST 1 DISTINCT` en el
      cursor principal de la rama `ELSE` (capando el resultado completo a 1 fila total), mientras que
      la versión de PLENITEST no lo tiene (`SELECT DISTINCT` sin `FIRST 1`) -- quedó desactualizada
      respecto al script correcto. `CONTRATOS.CLIENTE` (la hipótesis original) queda descartado como
      camino relevante.
- [x] 2.2 Sincronizar `PROC_INHUMADOS_X_CLI` en la base del cliente a la versión sin el `FIRST 1`
      espurio (idéntica a la ya vigente en PLENITEST -- no hizo falta modificar el join).
      Script en `db-scripts/consultageneralcliente/aplicados/20260923-sincronizar-proc-inhumados-x-cli.sql`,
      aplicado y confirmado por el desarrollador: la propuesta 39746 ya devuelve las 9 filas reales de
      `INHUMACION`.

## 3. Serv. sepelio: tipo de servicio otorgado

- [x] 3.1 Confirmar con el cliente/soporte si la columna `CODIGO` (ya visible en
      `GRILLA_SERV_SEPELIO`) alcanza como "Numero de Servicio de Sepelio", o si hace falta destapar
      `COD_SERVICIO_SEPELIO` (pregunta abierta, ver `design.md`) -- antes de tocar esa columna puntual.
      **Resuelto 2026-09-22 (confirmado por el desarrollador): `CODIGO` ya alcanza.**
- [x] 3.2 Modificar el SSQL del webservice `ObtenerSerSepXCliente` con `modificar_webservice` para
      sumar un `LEFT JOIN` a `TIPO_SERVICIO` por `SERVICIO_SEPELIO.COD_TIPO_SERVICIO` y devolver
      `TIPO_SERVICIO.DESCRIPCION` como `TIPO_SERVICIO` (SQL embebido del propio webservice, no es
      DDL -- no pasa por `db-scripts/`).
- [x] 3.3 ~~Si la tarea 3.1 confirma que hace falta destapar `COD_SERVICIO_SEPELIO`...~~ **Omitida:**
      3.1 confirmó que `CODIGO` ya alcanza.
- [x] 3.4 `compilar_y_previsualizar` y verificar en frío que la columna `TIPO_SERVICIO` de
      `GRILLA_SERV_SEPELIO` ya no aparece vacía.
      Verificado en frío: `form.json` mapea `CONTROL_GRID_11250503_7` (`CAMPO: TIPO_SERVICIO`) y el
      SSQL de `ObtenerSerSepXCliente` ya devuelve `TS.DESCRIPCION AS TIPO_SERVICIO`; falta la
      verificación runtime con datos reales (secciones 5/6).

## 4. Validación de impacto cruzado

- [x] 4.1 Verificar manualmente en `abm/consultageneralxcliente` (consumidor existente de
      `LIST_SERVSEP_CONTRATO_X_CLI` vía `listServSep_ContratoXCli` y de `PROC_INHUMADOS_X_CLI` vía
      `InhumadosXCli`) que ambas pantallas siguen funcionando correctamente tras los cambios de
      procedure de las tareas 1 y 2 (riesgo BAJO/MEDIO documentado en `proposal.md` - Impact).
      **Parcial 2026-09-22:** `LIST_SERVSEP_CONTRATO_X_CLI` (ya aplicado) smoke-testeado vía
      `query_database` con `COD_CLIENTE=6627231` -- devuelve fila completa incluyendo
      `TIPO_SERVICIO_OTORGADO:"ANCLAS"`, sin romper columnas existentes; `listServSep_ContratoXCli`
      (usado por `abm/consultageneralxcliente`) es `SELECT * FROM LIST_SERVSEP_CONTRATO_X_CLI(...)`,
      compatible sin cambios.
      **Cerrado 2026-09-23:** confirmado por el desarrollador que `abm/consultageneralxcliente` no se
      usa -- el riesgo BAJO/MEDIO documentado en `proposal.md` sobre ese formulario queda sin efecto
      práctico, no hace falta verificación manual ahí.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/consultageneralcliente.spec.js` con casos: la pestaña Servicios
      Contratos muestra la columna de tipo de servicio otorgado con dato no vacío cuando el contrato
      tiene servicio de sepelio asociado; la pestaña Serv. sepelio muestra la columna `TIPO_SERVICIO`
      poblada en vez de vacía.
      Corridos contra PLENITEST (toolchain externo, `jk3-low-code` real path) con
      `npm test -- specs/consultageneralcliente.spec.js`: los 2 tests nuevos pasan (5.6s y 6.5s);
      los 4 fallos son preexistentes/no relacionados (falta `local/DESARROLLO.json` para los tests de
      "Ver Parcela", que apuntan a esa instancia).

## 6. Testing con Claude in Chrome / Verificación manual

- [x] 6.1 Testing con Claude in Chrome: ejercitar la pestaña Inhumaciones contra una instancia con
      datos reales del caso reportado (o el más cercano disponible) para validar el caso de cobertura
      completa antes de fijarlo en un spec de Playwright versionado, dado que la propuesta 39746 del
      ticket no existe en PLENITEST.
      **Resuelto 2026-09-23:** validado manualmente por el desarrollador directo en producción del
      cliente (propuesta 39746 muestra las 9 filas esperadas).
- [x] 6.2 Verificación manual: confirmar con captura (o descripción explícita) que, tras el fix de
      `PROC_INHUMADOS_X_CLI`, 2-3 clientes de control que ya mostraban sus inhumaciones/exhumaciones
      correctamente antes del cambio siguen mostrándolas sin duplicados.
      **Resuelto 2026-09-23:** confirmado por el desarrollador en la misma validación manual en
      producción -- sin duplicados en los clientes de control.
