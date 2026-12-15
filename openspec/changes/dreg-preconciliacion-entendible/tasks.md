# Tasks

Formulario: `JK3-ADA/Forms/1111210218-PreConciliaciones/` (`abm/PreConciliaciones`); leer su
`AGENTS.md` antes de tocarlo. Scripts: `db-scripts/PreConciliaciones/` y
`db-scripts/ImportarCartola/` (ISO-8859-1). Se archiva después de `dreg-importar-cartola-entendible`
y `dreg-importar-cartola-excel`.

## 1. Base de datos

- [x] 1.1 Extraer el DDL vigente de `PROC_GEN_MOVIMIEN_CARTOL` y `PROC_IMPORT_CARTOLA`
  (`RDB$PROCEDURE_SOURCE` + parámetros por `firebird-desarrollo`, o `extract_ddl`), con `SET TERM`, a
  `db-scripts/PreConciliaciones/rollback/02-PROC_GEN_MOVIMIEN_CARTOL-rollback.sql` y
  `db-scripts/ImportarCartola/rollback/04-PROC_IMPORT_CARTOLA-rollback.sql`. Verificar 1 sentencia
  con `partir-sql.ps1` y que coincidan con `aplicados/20261118-12-*` y `aplicados/20261119-02-*`.
- [x] 1.2 Aplicar `db-scripts/PreConciliaciones/pendientes/01-ALTER_CUENTAS_FONDOS_TOLERANCIA.sql`.
  Verificar la columna en `RDB$RELATION_FIELDS` y que `abm/cuentas_fondos` y las vistas
  (`CUENTAS_FONDOS_IMPUTABLES`, `VMOVIMIENTO_FONDO`) siguen respondiendo a un `SELECT FIRST 1`.
- [x] 1.3 Aplicar `pendientes/02-PROC_GEN_MOVIMIEN_CARTOL.sql`. Verificar que una línea con `DEBE`
  NULL y `HABER` > 0 queda con `TIPO_SALDO = 'Debe'` en `SEMI_CONC_CARTOLAS_BANCOS`.
- [x] 1.4 Aplicar `pendientes/03-PRV_CONCILIAR_PAR.sql`.
- [x] 1.5 Aplicar `pendientes/04-PROC_LIST_SUGERENCIAS_CONCILIA.sql`.
- [x] 1.6 Aplicar `pendientes/05-PROC_CONCILIAR_AUTOMATICO.sql`.
- [x] 1.7 Aplicar `pendientes/06-PROC_CONCILIAR_PARES.sql`.
- [x] 1.8 Aplicar `pendientes/07-PROC_GET_RESUMEN_CONCILIACION.sql`.
- [x] 1.9 Aplicar `pendientes/08-PROC_SET_TOLERANCIA_CUENTA.sql`. Verificar rango (20 → mensaje,
  `RESULTADO = 0`; 3 → `RESULTADO = 1`).
- [x] 1.10 Aplicar `db-scripts/ImportarCartola/pendientes/04-PROC_IMPORT_CARTOLA.sql` (mismo grupo
  de confirmación que 1.2–1.9). Verificar con un texto de dos columnas que el cargo queda con
  `DEBE = 0` y el abono con `HABER = 0`; limpiar con un script de `datos-prueba/`.
- [x] 1.11 Datos de prueba (con confirmación, fuera del grupo):
  `db-scripts/PreConciliaciones/datos-prueba/alta-prueba-sudameris-2021.sql`. Verificar el motor
  por SQL sobre ese período: generar las fotos (`PROC_GEN_SEMI_CONCILIACION_BANC`,
  `PROC_GEN_MOVIMIEN_CARTOL`), `PROC_CONCILIAR_AUTOMATICO` devuelve `RESULTADO = 1`,
  `POR_REFERENCIA` > 0, `POR_IMPORTE` > 0, `PENDIENTES_BANCO` ≥ 2 (las dos líneas solo del banco),
  `PENDIENTES_SISTEMA` ≥ 2 (las omitidas); ninguna línea del banco con más de un vínculo; correr dos
  veces no duplica; un período cerrado devuelve el mensaje. Dejar documentados los números.
- [x] 1.12 Webservices con `crear_webservice_desde_procedure` (formulario 1111210218):
  `PROC_CONCILIAR_AUTOMATICO`, `PROC_LIST_SUGERENCIAS_CONCILIA`, `PROC_CONCILIAR_PARES`,
  `PROC_GET_RESUMEN_CONCILIACION`, `PROC_SET_TOLERANCIA_CUENTA`; vincular con
  `linkear_webservice_formulario` los existentes usados y no declarados
  (`PROC_SET_SEMI_CONCILI_BANCARIA`, `PROC_SET_SEMI_CONCILI_CARTOLA`, `PROC_GRABAR_REL_CARTOLA`,
  `PROC_ELIMINA_DET_CONCILIA_XCOD`, `PROC_GRABAR_PRECONCILIACION`) y el reporte
  `ConciliacionBancaria` con `linkear_reporte_formulario`. Verificar parámetros con
  `consultar_parametros_webservice` y la lista con `listar_webservices_del_formulario`.

## 2. Estructura del formulario

- [x] 2.1 Foto de controles (`PROCESOS_SISTEMAS_CONTROLES`, última `COD_MODIFICACION`) y de eventos
  (`eventos.json` + archivos) del formulario a `docs/explorations/` (respaldo para comparar en 2.7).
- [x] 2.2 Rótulos y anchos con `modificar_control` (design D7): `ddlCuentasDeFondos` "Cuenta
  bancaria", `ddlConciliaciones` "Período", `Chek_IncluirConc` "Incluir conciliados en el reporte",
  grillas y totales en el idioma del banco; `RESPONSIVE`; `jk_Numero` en totales.
- [x] 2.3 Con `crear_control`: HTMLBOX de estilos, guía `ayudaPreConciliacion`, encabezados de
  sección 1–4, HTMLBOX `estadoPeriodo`, tolerancia (INPUT INT `txtToleranciaDias` + botón
  `btnCambiarTolerancia`), aviso + botón `btnConfirmarSinGuardar`, botón `btnTraerConciliar`,
  HTMLBOX `resumenConciliacion`, botones `btnConciliarSeleccion`, `btnMarcarSugeridas`,
  `btnConciliarSugerencias`, `btnImprimir`. Acentos como entidades.
- [x] 2.4 Columnas de grilla con `agregar_columna_grilla`/`modificar_columna_grilla`/
  `eliminar_columna_grilla`: pendientes del sistema y del banco con Fecha, Descripción, Débito
  (cargo), Crédito (abono) (`jk_Numero`), Nº operación/comprobante y Sugerencia (★ + días);
  ocultar las técnicas; conciliados con la columna de Desconciliar.
- [x] 2.5 Mover las grillas de conciliados a la pantalla (`modificar_control` con
  `COD_PROCESO_SIST_CONTROL_PADRE`/`ORDEN`) y eliminar con `eliminar_control` `MODAL_CONCIL`,
  `TABCONTAINER` 111121451 y sus 8 botones, el DIV de fechas del extracto, el HTMLBOX 111121462 y
  los botones reemplazados ("Traer Datos", "Ver conciliados", "Eliminar", "Guardar", los dos
  "Imprimir" anteriores).
- [x] 2.6 Ordenar con `ORDEN` (`modificar_control`, no `mover_control`) según D7.
- [x] 2.7 Comparar con la foto de 2.1 lo que se conserva (`INT_VAR*`, `DATASET`, `CLASE`,
  `SELECCION`, `MULTISELECCION`) y restaurar lo perdido.
- [x] 2.8 `compilar_y_previsualizar` (`exitoso: true`) y verificación en frío de `form.json`/
  `form.html` (secciones en orden, controles eliminados ausentes, columnas).

## 3. Eventos

- [x] 3.1 `eventos/1111210218-FORM_SCRIPTS.js` completo (design D8), con relectura en frío contra el
  original y `node --check`; código reemplazado comentado con fecha.
- [x] 3.2 Eventos de controles nuevos con `crear_evento_control` (tipo confirmado en
  `relaciones_controles` de `skills/esquema-eventos.json`): clicks de los botones nuevos;
  reescribir `DDLCUENTASDEFONDOS_ONSELECTITEM` y `DDLCONCILIACIONES_ONSELECTITEM` (cargan el
  período y limpian las grillas).
- [x] 3.3 Grillas: dejar un `ONPINTARCELDA` y un `SELECCIONFILA` por grilla (reescribir el vigente;
  los duplicados de `eventos.json` quedan vacíos o neutralizados, no existe tool para borrarlos) y
  el evento de columna de Desconciliar.
- [x] 3.4 Reescribir `FORM_ONLOAD` (multiselección de las grillas de pendientes; sin ocultar
  controles eliminados).
- [x] 3.5 `compilar_y_previsualizar` y verificación en frío de los eventos.

## 4. Ayuda y documentación

- [x] 4.1 Guía `ayudaPreConciliacion`: pasos (elegir período, conciliar, revisar sugerencias,
  conciliar a mano, desconciliar), tolerancia, "ya no hay Guardar". Compilar y verificar.
- [x] 4.2 `tutorial-conciliacion-bancaria.md` §5 (Pre Conciliación nueva) y
  `auditoria-conciliacion-bancaria.md` §13 "Paso 4" (PC-03, PC-04, PC-05, PC-06, PC-07, PC-11,
  PC-13 a PC-19, N-1; lo que queda para C y PC-08/09/10/22).

## 5. Testing

- [ ] 5.1 **Testing automatizado (Playwright):** 1111210218 está en `playwright/formularios.json`: lo
  cubre el smoke genérico. Correr `npm test -- -g "PreConciliaciones"` desde el toolchain de
  Playwright (ver `playwright/README.md`; nunca `npm install` sobre `Z:`). Si el toolchain no está
  instalado, dejarlo indicado.
- [ ] 5.2 **Verificación manual** con el período de prueba de 1.11 (confirmación del desarrollador):
  - "Traer pendientes y conciliar" muestra el resumen con los números de 1.11;
  - las sugerencias se marcan y se concilian con un clic; una ya usada se informa como omitida;
  - manual 1:N con diferencia 0 concilia; lados distintos o diferencia con decimales no;
  - conciliados en pantalla y Desconciliar devuelve el par a pendientes;
  - cambio de tolerancia (2 y 5) cambia el resultado del automático;
  - período cerrado: botones deshabilitados y mensaje.

## Workflow follow-up

- Limpiar con `datos-prueba/limpiar-prueba-sudameris-2021.sql` cuando el desarrollador lo indique.
- Despliegue en FUTURO testing: columna, 6 SP nuevos, 2 modificados y formulario.
- Change C: cerrar el período exigiendo cuadre y reporte de conciliación.
- Archivar después de los dos changes de Importar Cartola.
