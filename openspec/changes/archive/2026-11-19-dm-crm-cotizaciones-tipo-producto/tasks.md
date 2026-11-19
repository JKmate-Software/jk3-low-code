## 1. Preparación

- [x] 1.1 Avisar a Jonnathan Gutierrez que cambia qué plantilla recibe cada fila en
  `cargarCotizaciones()` (comentario "NO MODIFICAR SIN CONSULTAR") y registrar su respuesta acá.
  Verificación: ok o comentarios recibidos; si pide cambios de alcance, se actualiza el change.
  _2026-11-19: el desarrollador (DM) decidió seguir sin la consulta._
- [x] 1.2 Extraer con `extract_ddl` (`jk3-DESARROLLO`) el DDL vigente de
  `PROC_GET_COTIZACIONES_VEND_CRM` a
  `db-scripts/crm_cotizaciones/rollback/PROC_GET_COTIZACIONES_VEND_CRM-rollback.sql`, envuelto en
  `SET TERM`. Verificación: el archivo existe, compila como `CREATE OR ALTER` y no tiene
  `COD_VENDEDOR_COTIZACION`.
- [x] 1.3 Confirmar que `abm/crm_cotizaciones` (111741610) sigue montado y que
  `eventos/111741610-FORM_SCRIPTS.js` coincide con la versión vigente del evento 1030 en BD (mayor
  `COD_PROCESO_SISTEMA_EVENTO`, hoy 172936). Guardar copia en
  `openspec/changes/dm-crm-cotizaciones-tipo-producto/respaldo/111741610-FORM_SCRIPTS.js`.
  Verificación: hash igual al original.

## 2. Vendedor de la cotización en el SP

- [x] 2.1 Aplicar `db-scripts/crm_cotizaciones/pendientes/PROC_GET_COTIZACIONES_VEND_CRM.sql`
  (salida `COD_VENDEDOR_COTIZACION`, design.md decisión 2). Verificación:
  `SELECT COUNT(*), MIN(COD_VENDEDOR_COTIZACION) FROM PROC_GET_COTIZACIONES_VEND_CRM(1000000, NULL, NULL)`
  corre sin error, y `RDB$PROCEDURE_PARAMETERS` lista `COD_VENDEDOR_COTIZACION` como salida.

## 3. JS del formulario (`FORM_SCRIPTS.js`)

- [x] 3.1 En `cargarCotizaciones()`, cambiar la condición para que solo `TIPO_COTIZACION` 'ss' vaya a
  la tarjeta SS y todo lo demás a la de pre contrato (decisión 1). Verificación: no queda
  `== 'pre contrato'` como condición de plantilla.
  _Implementado como `if (TIPO_COTIZACION != 'ss')` sin mover los bloques (mismo comportamiento que
  `== 'ss'` con los bloques invertidos, diff más chico); la condición vieja queda comentada._
- [x] 3.2 En `plantillaCotizacion`, usar `[NRO_COTIZACION]` y `[NRO_PRE_CONTRATO]` en las líneas
  visibles "N° Cotización:" y "N° Pre contrato:", dejando `[COD_COTIZACION_MOV]` y `[COD_CONTRATO]`
  solo en el `onclick`; agregar sus `.replaceAll` con `?? ""`, y `|| ""` en `[CLIENTE]` y
  `[TELEFONO]` de las dos plantillas (decisión 4). Verificación: en la plantilla de pre contrato
  `[COD_CONTRATO]` y `[COD_COTIZACION_MOV]` aparecen solo dentro del `onclick`; `cerrarVentaSS([COD_CONTRATO])`
  sin cambios.
- [x] 3.3 En `cerrarVenta()`, enviar
  `COD_VENDEDOR: (cotizacion.COD_VENDEDOR_COTIZACION || _usuario.COD_VENDEDOR_POR_DEFECTO)` a
  `ws_crm_crear_precontrato_2` (decisión 3), comentando la línea anterior con fecha y motivo.
  Verificación: no queda otro cambio en `cerrarVenta()`.
- [x] 3.4 Escribir el `.js` completo (copia en scratchpad + `Copy-Item`, CRLF), `node --check` sobre una
  copia, y releerlo en frío contra el respaldo (1.3). Verificación: el diff se limita a 3.1-3.3; lo de
  los changes del spinner y del vendedor en tarjeta queda idéntico.
- [x] 3.5 Compilar con `compilar_y_previsualizar` y esperar `exitoso: true`. Confirmar en BD que la
  versión vigente del evento 1030 contiene `TIPO_COTIZACION != 'ss'`, `[NRO_PRE_CONTRATO]` y
  `COD_VENDEDOR_COTIZACION`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `abm/crm_cotizaciones` ya está en `playwright/formularios.json`: lo cubre el ritual smoke
  genérico, no hay spec que escribir. Correr `npm test -- -g "crm_cotizaciones" --project=DESARROLLO`
  (toolchain según `playwright/README.md`, nunca `npm install` en `playwright/`). Verificación: verde.
  Es solo smoke: no ejercita el cierre de venta.

## 5. Verificación manual

- [x] 5.1 En la base de test del cliente (SANTAROSA64_IA, usuario VENTASCRM, con el JS y el SP del
  change): las cotizaciones 77, 78 y 80 se ven como tarjeta de pre contrato con "Cerrar venta" y sin
  "null"; al pulsar una, se crea el precontrato con el vendedor 628, queda vinculado a la cotización
  (`COTIZACIONES_MOV.COD_CONTRATO`) y se abre `abm/crm_carga_titular`. Requiere confirmación del
  desarrollador con captura o descripción.
  _2026-11-19: probado por DM en SANTAROSA64_IA solo con el JS (sin el SP). Cotización 78 → precontrato
  391094 y 80 → 391093, ambos vinculados y con COD_VENDEDOR 628 (consultado); abrió la carga del titular._
- [x] 5.2 Con un jefe de equipo que tenga una cotización 'producto' de un vendedor de su equipo: el
  precontrato creado tiene `COD_VENDEDOR` del vendedor del equipo. Requiere confirmación del
  desarrollador (o consulta de `PRE_CONTRATOS.COD_VENDEDOR` del precontrato creado).
  _2026-11-19: NO VERIFICADA en cliente, por decisión de DM para cerrar el change. SANTAROSA64_IA no
  tiene el SP con `COD_VENDEDOR_COTIZACION` (usa el fallback al vendedor del usuario). Verificar al
  instalar el SP en un cliente con jefes de equipo._
- [x] 5.3 Las tarjetas 'ss' y las 'pre contrato' con precontrato se ven y navegan igual que antes.
  Requiere confirmación del desarrollador.
  _2026-11-19: confirmado por DM en SANTAROSA64_IA._
