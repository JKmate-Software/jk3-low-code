## 1. Respaldo y SP en DESARROLLO

- [ ] 1.1 Extraer el estado actual de `PROC_GET_DET_CRE_X_COD` (DESARROLLO) con `extract_ddl` de `jk3-DESARROLLO` a `db-scripts/consultageneralcliente/rollback/rg-73852-proc-get-det-cre-x-cod-rollback.sql`; verificar que el archivo contiene `FIRST 1  DESCRIPCION FROM LUGAR_COBROS_CLIENTES(CR.COD_CLIENTE)` y la firma completa (13 columnas de salida).
- [ ] 1.2 Aplicar `db-scripts/consultageneralcliente/pendientes/rg-73852-proc-get-det-cre-x-cod.sql` en DESARROLLO (flujo de `jkmate-apply`, con confirmación explícita); verificar releyendo `RDB$PROCEDURE_SOURCE` que `DIRECCION_MEDIO_COBRO` sale de `LUGAR_COBRO_SEGUN_MEDIO(CR.COD_MEDIO_COBRO) L` con `CASE WHEN L.TIPO = 'DOMICILIO'` y que los parámetros de salida no cambiaron.

## 2. Pruebas del SP en DESARROLLO (datos reales)

- [ ] 2.1 `SELECT DIRECCION_MEDIO_COBRO FROM PROC_GET_DET_CRE_X_COD(146772)` devuelve el domicilio de Flores Magón 458, Ojo de Agua (igual a `LUGAR_COBRO_SEGUN_MEDIO(2133431).DETALLE`).
- [ ] 2.2 Buscar en DESARROLLO un cliente con 2+ créditos cuyos `COD_MEDIO_COBRO` sean distintos y de tipo DOMICILIO con dirección diferente; verificar que cada crédito devuelve el `DETALLE` de su propio medio (antes devolvía el del último medio del cliente).
- [ ] 2.3 Buscar un crédito cuyo medio de cobro tenga `MEDIOS_COBROS.COD_CLIENTE` nulo (equivalente a 148944/148945 de Tepic); verificar que `DIRECCION_MEDIO_COBRO` no queda vacío.
- [ ] 2.4 Buscar un crédito con medio de tipo BANCO, TARJETA o CONVENIO; verificar que `DIRECCION_MEDIO_COBRO` es `NULL`.
- [ ] 2.5 Verificar que el resto de las columnas (`COBRADOR`, `ZONA_COBRANZA`, `VENDEDOR`, `FECHA_CONTRATO`, `ESTADO_OTORGAMIENTO`…) devuelven lo mismo que con la versión de `rollback/` para los créditos de 2.1–2.4 (comparando contra los valores tomados antes de aplicar).

## 3. Reporte en DESARROLLO

- [ ] 3.1 Imprimir el estado de crédito (`ReporteCuotasCredito`) del crédito 146772 desde Consulta General de Cliente en DESARROLLO; verificar "Domicilio" = particular (Flores Magón 822) y "Domicilio Medio de Cobro" = Flores Magón 458, y que con el crédito de 2.4 el campo sale en blanco sin romper el layout.

## 4. Migración y validación en Tepic

- [ ] 4.1 Confirmar con el desarrollador el circuito para llevar a Tepic el SP (repositorio central ClienteFlutterMigraciones, al archivar) y la versión vigente de `ReporteCuotasCredito` (1008414); registrar en este archivo cuál se usó. Nunca escribir directo en la base del cliente desde el agente.
- [ ] 4.2 Tras la migración, verificar en `tepic-remote-test` (solo lectura): `ReporteCuotasCredito` tiene una versión posterior a la v7 que contiene `getDetalleCreditoXCod.DIRECCION_MEDIO_COBRO`, y `PROC_GET_DET_CRE_X_COD` contiene `CASE WHEN L.TIPO = 'DOMICILIO'`.
- [ ] 4.3 En `tepic-remote-test`, `PROC_GET_DET_CRE_X_COD` devuelve el domicilio correcto para 146772 (Ojo de Agua) y para 148944/148945 (antes `NULL`).

## 5. Testing automatizado (Playwright)

- [ ] 5.1 Correr el smoke de los formularios que abren el reporte y ya están en `playwright/formularios.json`: `npm test -- -g "consultageneralcliente"` y `npm test -- -g "lista_creditos"`; no hay spec nuevo que escribir (el cambio no toca formularios). Un verde solo confirma que abren.

## 6. Verificación manual

- [ ] 6.1 Captura del estado de crédito impreso en Tepic (`tepic-remote-test`) para el crédito 146772 mostrando ambos domicilios, confirmada por el desarrollador (visual/layout de Stimulsoft y base remota del cliente: no automatizable desde la suite).
