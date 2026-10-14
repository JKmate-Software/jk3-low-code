## 1. Relevamiento previo

- [x] 1.1 Re-extraer con `extract_ddl` el DDL vivo de `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` y `PROC_UPD_SEMI_PAGOS_PASI_JK3` y guardarlo como respaldo de rollback en `openspec/changes/amo-pagos-pasivos-validacion-cuenta-contable/rollback/`, fuera de `pendientes/` (verificar: hay dos archivos `*_original.sql` y su contenido coincide con el DDL descrito en `design.md` > Context; cualquier diferencia queda anotada). Hecho el 2026-10-08: el DDL vivo coincide con `db-scripts/pagos_pasivos_financieros/aplicados/20260928-*`; la única diferencia es un comentario `-- FIX` en la línea VALUES del `INSERT INTO MOVIMIENTOS_FONDOS` de `PROC_UPD`, que la base tiene y el script aplicado no. El rollback lo incluye
- [x] 1.2 Elegir con `query_database` las cuentas de prueba para los casos de testing (una sin cuenta contable, una con `ASIGNA_CENTRO_COSTO = 1`, una con flags `ASIGNA_CUENTA_*` nulos, una de fondos sin caja abierta para el usuario de prueba) y anotarlas en el spec de Playwright (verificar: cada cuenta cumple la condición según una consulta a `CUENTAS_FONDOS`/`CUENTAS`/`MOVIMIENTOS_CAJAS`). Hecho: `sinCuentaContable` 1073742911, `flagsNulos` 1095, `fondosSinCaja` 1073742930. `sinExigencias` pasa de 1073742119 (sin cuenta contable, ahora rechazada por la regla 0) a 1073742490

## 2. Base de datos (scripts, sin ejecución directa)

- [x] 2.1 Escribir el script en `db-scripts/pagos_pasivos_financieros/pendientes/PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE.sql` (`CREATE OR ALTER`, misma firma y mismo `RETURNS`): agregar la regla 0 ("La cuenta no tiene cuenta contable asociada") después de "La cuenta ya fue agregada" y antes de la regla 1, según `design.md` D1, y actualizar la cabecera (`Última modificación: 2026-10-08 - Tarea JKmate #6256`) (verificar por revisión: el script solo difiere del original de 1.1 en el `IF` nuevo y la cabecera)
- [x] 2.2 Escribir el script en `db-scripts/pagos_pasivos_financieros/pendientes/PROC_UPD_SEMI_PAGOS_PASI_JK3.sql` (`CREATE OR ALTER`, misma firma de 14 parámetros y mismo `RETURNS`). Contenido, en este orden:
  - la regla 0 sobre `COD_CUENTA_HABER`, al principio del bloque de reglas del haber;
  - después de las reglas del haber, un `FOR SELECT` sobre `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE WHERE FILTRO = :FILTRO` que aplica las reglas 0 a 5 a cada renglón, con mensaje `'<CUENTAS_FONDOS.DESCRIPCION>: <mensaje>'` (`design.md` D2 y D3);
  - todo antes del cálculo de la sucursal de la imputación del haber y de `GEN_ID(GEN_MOVIMIENTOS_FONDOS, 1)`;
  - la cabecera actualizada.

  (verificar por revisión: ninguna validación quedó después de `GEN_ID`, y las variables locales nuevas están declaradas con nombres de 31 caracteres o menos)
- [x] 2.3 Presentar ambos scripts al desarrollador y esperar su confirmación explícita antes de ejecutarlos. Una vez aplicados (por el agente, con el flujo de `db-scripts/README.md`, o por el desarrollador a mano), moverlos a `db-scripts/pagos_pasivos_financieros/aplicados/` con prefijo `AAAAMMDD-` (verificar: `extract_ddl` devuelve la versión nueva de ambos SPs)

## 3. Dependencias

- [x] 3.1 Linkear el webservice `PROC_GET_CUENTA_FONDO_X_CODIGO` (`COD_METODO_WEBSERVICE` 111121275) al formulario 111741393 con `linkear_webservice_formulario` (verificar: aparece en `dependencias/dependencias.json` y en `listar_webservices_del_formulario`)

## 4. Eventos

- [x] 4.1 Agregar en `eventos/111741393-FORM_SCRIPTS.js` el helper `aplicarConfiguracionCuenta(...)` y las funciones `mostrarConfiguracionCuentaDebe(codCuenta)` y `mostrarConfiguracionCuentaHaber(codCuenta)`, según `design.md` D5:
  - llaman a `PROC_GET_CUENTA_FONDO_X_CODIGO` con `COD_CUENTA_ENTRA`;
  - si no hay filas, muestran `BSAlert` y limpian la cuenta;
  - si hay fila, hacen `toggle` de los terceros con `== 1` y de sucursal y centro de costo con `ASIGNA_CENTRO_COSTO == 1`, limpiándolos cuando se ocultan;
  - ocultan con `.closest(".form-group")`, usan `let`, jQuery y `BSAlert`.

  Comentar `mostrarTercerosHaber()` con fecha y tarea #6256 (verificar: `eventos/eventos.json` registra la nueva modificación de `FORM_SCRIPTS`)
- [x] 4.2 Editar `eventos/111741393-1117410315-SELCUENTASFONDOS_ONSELECTITEM.js`:
  - con valor, llama `mostrarConfiguracionCuentaDebe(value)`;
  - sin valor, limpia sucursal, centro de costo e `IMPORTE` y muestra terceros, sucursal y centro de costo;
  - el código anterior queda comentado con fecha y tarea.

  (verificar: el evento ya no referencia `PROC_GET_CTA_FONDOS_XUSUCTA_JK3`)
- [x] 4.3 Editar `eventos/111741393-111749721-selCuenta_ONSELECTITEM.js` para llamar a `limpiarHaberTerceroCentroCosto()` y luego a `mostrarConfiguracionCuentaHaber(value)`. Sin valor, se muestran terceros, sucursal y centro de costo del haber (verificar: `grep PROC_GET_CTA_FONDOS_XUSUCTA_JK3 eventos/` solo encuentra código comentado)
- [x] 4.4 Ejecutar `compilar_y_previsualizar(111741393)`, esperar `exitoso: true` y releer en fresco `form.json`/`form.html` buscando `selCuentasFondos` y `selCuenta` (verificar: compilación exitosa y eventos enlazados)

## 5. Testing automatizado (Playwright)

Formulario cubierto: `pagos_pasivos_financieros`. El ritual smoke genérico ya lo cubre porque está en `playwright/formularios.json`. Estos casos amplían el spec puntual existente `playwright/specs/pagos_pasivos_financieros.spec.js`, que se justifica por los pasos previos de carga de debe y haber. Comando: `npm test -- -g "pagos_pasivos_financieros"`. Al 2026-10-08 ese filtro no carga la suite porque `visualizacion_datos_contratos_ss2.spec.js` falla al importarse (`loadConfig is not a function`), ajeno a este change; se corrió con `npm test -- specs/pagos_pasivos_financieros.spec.js --project=DESARROLLO`.

- [x] 5.1 Agregar casos de UI del debe y del haber:
  - cuenta sin cuenta contable → `BSAlert` y cuenta vacía (`selCuentasFondos` y `selCuenta`);
  - cuenta con `ASIGNA_CENTRO_COSTO = 0` → sucursal y centro de costo ocultos y vacíos;
  - cuenta con flags nulos → terceros ocultos;
  - cuenta de fondos sin caja abierta → se aplica la configuración igual.

  (verificar: casos en verde)
- [x] 5.2 Agregar casos de SP:
  - `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` invocado directo con una cuenta sin cuenta contable ("por cualquier vía") es rechazado;
  - `PROC_UPD_SEMI_PAGOS_PASI_JK3` invocado directo con un `COD_CUENTA_HABER` sin cuenta contable es rechazado con "La cuenta no tiene cuenta contable asociada" sin crear `MOVIMIENTOS_FONDOS` (comprobado por `query_database`).

  (verificar: casos en verde)
- [x] 5.3 Volver a correr los casos existentes del spec: rechazos del debe y del haber, pago válido con proveedor y centro de costo en el haber, y UI del haber (verificar: todo en verde, sin regresión del pago válido)

- [x] 5.4 Revalidación del debe al pagar (antes 6.1 manual, automatizada a pedido del desarrollador, que no tenía acceso para la prueba manual): casos que llaman a `PROC_UPD_SEMI_PAGOS_PASI_JK3` con FILTRO de `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE` que quedaron cargados en DESARROLLO antes de las reglas, con haber válido 1073742641:
  - FILTRO 2786785: renglón 2 válido y renglón 3 CHEQUES DE TERCEROS sin el centro de costo requerido → "CHEQUES DE TERCEROS: La cuenta requiere centro de costo";
  - FILTRO 2795254: RETENCIONES IVA sin cuenta contable → "RETENCIONES IVA: La cuenta no tiene cuenta contable asociada".

  (verificar: casos en verde y `GEN_MOVIMIENTOS_FONDOS` sin cambios). Hecho el 2026-10-08: 2/2 en verde; el generador quedó en 1075051875 antes y después, y los 3 renglones de esos FILTRO quedaron intactos

## 6. Verificación manual

Sin ítems: la única verificación manual prevista (revalidación del debe al pagar) quedó automatizada en 5.4.
