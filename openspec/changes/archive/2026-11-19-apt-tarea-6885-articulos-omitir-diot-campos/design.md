# Design

## Context

- El formulario `1111111731-articulos` es un ABM sobre `ARTICULOS` (`NOMBRE_TABLA`): los controles
  con `CAMPO` se cargan y graban solos por el binding estándar. Ningún evento
  (`FORM_ONLOADRECORD`, `FORM_ONBEFOREINSERTRECORD`, `FORM_ONBEFOREUPDATERECORD`) toca las tres
  columnas, así que no hace falta JS.
- *Información Contable* es el TABCONTAINER `container_info_contable` (100012841). Ya tiene los
  checkboxes *Usa Configuración propia para Compras/Ventas* (13264/13266), *Clave Producto Servicio*
  (`CLAVE_PROD`), *Centro Costo* (1117411426) y *Centro Costo Interno* (1117411456), estos dos
  SELECTDATASET (17) con `DATASET` `SELECT COD_CENTRO_COSTO, DESCRIPCION FROM PROC_GET_CENTROS_COSTOS`.
- *Cuentas Ventas* (100012715) tiene *Cuenta Venta 1..4* y *Cuenta IVA*, SELECTDATASET con
  `DATASET` `SELECT * FROM PROC_GET_CUENTAS` (clave `COD_CUENTA`, descripción
  `JERARQUIA_DESCRIPCION`).
- **Estado de BD (19/11/2026):** en DESARROLLO no existe `ARTICULOS.OMITIR_EN_DIOT`; sí existen
  `COD_CENTRO_COSTO_EXTERNO` (FK a `CENTROS_COSTOS`) y `COD_CUENTA_DESCUENTO` (FK a `CUENTAS`). En
  tepic-prod: 5 artículos con `OMITIR_EN_DIOT = 1`, 69 con centro de costo externo (códigos 140-148),
  2 con cuenta de descuento (`CMTO-0001`, `SERVADD-0030`, cuenta 4794).

## Goals / Non-Goals

**Goals:**
- Tres controles nuevos con el patrón de sus vecinos, sin JS ni cambios de BD.
- Dejar el checkbox DIOT listo para crear en cuanto la columna llegue a DESARROLLO.

**Non-Goals:**
- Aplicar `ALTER TABLE ARTICULOS ADD OMITIR_EN_DIOT` en DESARROLLO: llega con la migración DIOT.
- Revisar los controles que ya apuntan a columnas inexistentes en DESARROLLO (`ddlCodSustento` →
  `CODIGO_SUSTENTO`, `ES_CONSULTA_URGENCIA`): hallazgo lateral, fuera de alcance.

## Decisions

**D1 — La columna DIOT llega por migraciones, no por script de este change.** Decisión del
desarrollador: el trabajo DIOT se hace en tepic-prod hasta ~01/12/2026 y se propaga a DESARROLLO
con una sola subida al repositorio de migraciones. Un `ALTER` acá duplicaría la columna y haría
fallar esa migración. Consecuencia: el grupo 2 de tasks queda bloqueado hasta que la columna exista;
la primera task del grupo lo verifica contra `RDB$RELATION_FIELDS`.
*Alternativa descartada:* script en `db-scripts/articulos/pendientes/`.

**D2 — Ubicación.** *Omitir en DIOT* va en *Información Contable*, que es la zona impositiva
(condición de venta, clave SAT de producto, código de sustento). *Centro Costo Externo* va a
continuación de *Centro Costo Interno*. *Cuenta Descuento* va en *Cuentas Ventas*, después de
*Cuenta IVA*, porque se usa al contabilizar descuentos de venta.

**D3 — Tipos y propiedades de control.**
- *Omitir en DIOT*: CHECKBOX (`COD_TIPO_CONTROL` 2), `CAMPO` `OMITIR_EN_DIOT`, `ID`
  `chkOmitirEnDiot`, `RESPONSIVE` `col-md-3`, no requerido.
- *Centro Costo Externo*: SELECTDATASET (17) — CTRL-01 de `preferencias-formularios.md` —, `CAMPO`
  `COD_CENTRO_COSTO_EXTERNO`, `ID` `ddlCentroCostoExterno`, mismo `DATASET`/`CAMPO_CLAVE_DATASET`/
  `CAMPO_DESC_DATASET` que 1117411456, `RESPONSIVE` `col-md-3`.
- *Cuenta Descuento*: SELECTDATASET (17), `CAMPO` `COD_CUENTA_DESCUENTO`, `ID` `ddlCuentaDescuento`,
  mismo `DATASET` que *Cuenta Venta 3* (13314), `RESPONSIVE` `col-md-4`.
- Reusar los `DATASET` existentes evita SPs ni webservices nuevos y mantiene la misma lista que ya
  ven los usuarios en los controles hermanos.

**D4 — Columnas descartadas.** Del resto de columnas sin control, ninguna tiene datos en tepic-prod
(salvo `COD_CAT_RECARGO_VENTA` = 1 en 30.908 artículos y `DESCRIPCION_GENERICO`, que son valores de
carga masiva, no configuración del usuario). El detalle queda en el comentario de la tarea.

## Risks / Trade-offs

- [La migración DIOT se demora] → los grupos 1 y 3 no dependen de ella y se pueden implementar y
  verificar antes; el change no se archiva hasta cerrar el grupo 2.
- [Crear el checkbox antes de que exista la columna] → el formulario falla al cargar/grabar. La
  task 2.1 verifica la columna antes de `crear_control`.
- [El formulario es el mismo para todos los clientes de la instancia] → los tres controles son
  opcionales y sin lógica: en un cliente que no use DIOT el checkbox simplemente queda destildado.
  `OMITIR_EN_DIOT` tiene que existir en cada base donde corra este formulario: llega con la misma
  migración DIOT.

## Migration Plan

Sin scripts propios. Orden: grupo 1 (centro de costo externo y cuenta de descuento) cuando se
quiera; grupo 2 después de aplicar en DESARROLLO la migración DIOT desde ClienteFlutterMigraciones.
Rollback: `eliminar_control` de los controles creados.
