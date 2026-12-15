# Tasks

## 1. Preparación

- [ ] 1.1 Aplicar en DESARROLLO el script de migración #51 (`apt-pagos-pasivos-revertidos-neteo-debitos`) desde la GUI
  de ClienteFlutterMigraciones ("Aplicar a esta base") y confirmar con `firebird-desarrollo` que existe
  `PRV_GET_NETEO_PASIVO_MOV`.
- [ ] 1.2 Tomar `abm/control_informes_contable` (111741629, en SOLICITUD APROBADA) con `jkmate-form-checkout`, liberar
  la inspección (`liberar_inspeccion_formulario`) y leer el `AGENTS.md` del formulario en
  `JK3-ADA/Forms/111741629-control_informes_contable/`.

## 2. Base del formulario en DESARROLLO (versión plenitud-prod)

- [ ] 2.1 Crear las tablas de staging: `db-scripts/control_informes_contable/pendientes/00-base-semi-control-informes.sql`
  (no se sube a migraciones: ver design.md, Risks).
- [ ] 2.2 Crear `PRV_AJUSTAR_FECHA_PAGO_CU_PROV` y `PRV_CTA_CTE_PROVEEDOR_FECHA`:
  `db-scripts/control_informes_contable/pendientes/01-base-prv-control-informes.sql`.
- [ ] 2.3 Crear los cuatro SP del formulario en su versión de Plenitud:
  `db-scripts/control_informes_contable/pendientes/02-base-proc-control-informes.sql`.
- [ ] 2.4 Extraer el rollback de los cuatro SP con un `SELECT` sobre `RDB$PROCEDURE_SOURCE`/`RDB$PROCEDURE_PARAMETERS`
  por `firebird-desarrollo` (o `extract_ddl`) a
  `db-scripts/control_informes_contable/rollback/proc-control-informes-rollback.sql`, y confirmar que coincide con
  el script 02.
- [ ] 2.5 Smoke de la base: correr `PROC_GEN_CONTROL_INFORMES` con `P_ES_CLIENTE = 0` para una cuenta de proveedores y
  verificar `RESULTADO = 1` y filas en `PROC_GET_CONTROL_INFORMES`.

## 3. Base de datos: control de pasivos

- [ ] 3.1 Columnas nuevas en las tablas de staging:
  `db-scripts/control_informes_contable/pendientes/03-alter-semi-control-informes.sql`.
- [ ] 3.2 Privados nuevos `PRV_GET_TERCERO_DOC`, `PRV_GET_FONDOS_CONTROL_CORTE` y `PRV_GET_PASIVOS_CONTROL_CORTE`:
  `db-scripts/control_informes_contable/pendientes/04-prv-control-pasivos.sql`.
- [ ] 3.3 Modo pasivos en `PROC_GEN_CONTROL_INFORMES`, `PROC_GET_CONTROL_INFORMES` (parámetro
  `P_VER_DIFERENCIA_PASIVOS`), `PROC_GEN_CONTROL_INFORMES_DET` y `PROC_GET_CONTROL_INFORMES_DET`:
  `db-scripts/control_informes_contable/pendientes/05-proc-control-informes-pasivos.sql`.
- [ ] 3.4 Webservice `PROC_GET_CONTROL_INFORMES` (111741691): `agregar_parametro_webservice` `P_VER_DIFERENCIA_PASIVOS`,
  con el mismo `TIPO` que `P_VER_DIFERENCIA_CTA_CTE`, y `modificar_webservice` para sumar `@P_VER_DIFERENCIA_PASIVOS`
  al final del `SSQL`. Verificar con `consultar_parametros_webservice`.

## 4. Formulario

- [ ] 4.1 `crear_control` `btnControlPasivos` (BUTTON, texto "Control pasivos") en `CONTROL_FORM_1117411104`, después de
  `btnControlProveedores`, con `RESPONSIVE` `col-md-3`. Con `modificar_control`, pasar a `col-md-3`
  `btnControlClientes`, `selCuentaControl` y `btnControlProveedores` (mandar DATASET + CLAVE + DESC + CAMPO_FILTRO
  completos en `selCuentaControl` para no borrar su dataset).
- [ ] 4.2 `crear_control` `chkDiferenciaPasivos` (CHECKBOX, "Ver diferencias de pasivos") en `CONTROL_FORM_1117411107`,
  con `col-md-3`. `modificar_control` a `col-md-3` de `chkDiferenciaBalance`, `chkDiferenciaCxCCxP` y
  `chkDiferenciaCtaCte`.
- [ ] 4.3 `agregar_columna_grilla` en `grillaDiferencias`: `FONDOS_NETO` ("Fondos"), `PASIVOS` ("Pasivos"),
  `DIFERENCIA_FONDOS` ("Dif. fondos vs contable") y `DIFERENCIA_PASIVOS` ("Dif. pasivos vs fondos"), con `CLASE`
  `jk_Numero` y `POSICION` explícita al final.
- [ ] 4.4 `crear_control` `grillaPasivos` (SELGRID, 20) en `CONTROL_FORM_1117411115`, `col-md-12`, con
  `agregar_columna_grilla` `TIPO`, `NRO_COMPROBANTE`, `FECHA`, `CONCEPTO`, `MONTO_ORIGINAL`, `PAGADO`, `SALDO`
  (numéricas con `jk_Numero`).
- [ ] 4.5 `crear_evento_control` `btnControlPasivos` click: `generarInforme(2);`. `crear_evento_control`
  `chkDiferenciaPasivos` click: `mostrarDiferencias();`. Usar el mismo tipo de evento que
  `BTNCONTROLPROVEEDORES_CLICK`/`CHKDIFERENCIABALANCE_CLICK` y confirmarlo en `relaciones_controles` de
  `esquema-eventos.json`.
- [ ] 4.6 Editar `eventos/111741629-FORM_SCRIPTS.js` (código completo, releído en frío contra el original):
  - `generarInforme(tipoControl)` manda `P_ES_CLIENTE: tipoControl` y guarda `varGlobales.tipoControl`.
  - `mostrarDiferencias` manda `P_VER_DIFERENCIA_PASIVOS`.
  - `mostrarDetallesTodos` llena `grillaPasivos` ("PASIVOS") solo con `tipoControl == 2`.
  - `mostrarDetalle` limpia la grilla (`FuncionesGrillas.limpiarGrilla`) cuando no hay filas.
  - Los callbacks de error nuevos o tocados usan `BSAlert`.
- [ ] 4.7 Editar `BTNCONTROLCLIENTES_CLICK` (`generarInforme(1)`) y `BTNCONTROLPROVEEDORES_CLICK` (`generarInforme(0)`):
  quedan igual si ya pasan 1/0. En `FORM_ONLOAD`: `activarBuscador` y `ocultarSeleccion` de `grillaPasivos`.
- [ ] 4.8 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar con lectura fresca de `form.json`/`form.html`
  los IDs `btnControlPasivos`, `chkDiferenciaPasivos`, `grillaPasivos` y las columnas nuevas de `grillaDiferencias`.

## 5. Verificación

- [ ] 5.1 En DESARROLLO: control de proveedores y de clientes sobre una cuenta con datos. Deben dar lo mismo que antes
  del change, con las cuatro columnas nuevas en 0.
- [ ] 5.2 Validaciones del modo pasivos: sin cuenta, sin fecha hasta y con una cuenta sin cuentas de fondos de pasivos.
  En cada caso, `BSAlert` con el mensaje y grilla sin llenar.
- [ ] 5.3 En plenitud-test (copia con los objetos aplicados a mano por el desarrollador, fuera de `db-scripts/`):
  control de la 21200502 con corte 31/10/2026. BANCOLOMBIA S.A. debe dar `FONDOS_NETO` 167.842.057, `PASIVOS`
  164.487.820 y `DIFERENCIA_PASIVOS` -3.354.237. El detalle debe mostrar S-0101-00000006 (saldo -164.487.820) y el
  débito sin aplicar E-1023-00001887 por 3.354.237.
- [ ] 5.4 Mismo control sobre la 21200501: la fila de COMPAÑIA DE FINANCIAMIENTO LEASING BANCOLOMBIA S.A y su detalle
  (S-0101-00000022 y C-0101-00001811 por 173.167,64).
- [ ] 5.5 Control de la 23600501 (dividendos): revisar contra `docs/explorations/plenitud-dividendos-23600501-pasivos-vs-balance.md`
  (débito sin aplicar del pago 1302205 por 341.712) y medir el tiempo de respuesta.
- [ ] 5.6 `chkDiferenciaPasivos`: con y sin el check, y combinado con `chkDiferenciaBalance`.

## 6. Testing automatizado (Playwright)

- [ ] 6.1 `control_informes_contable` ya está en `playwright/formularios.json`: el smoke genérico lo cubre, sin spec
  nuevo. Correr `npm test -- -g "control_informes_contable"` y confirmar que abre y que `btnControlPasivos` y
  `chkDiferenciaPasivos` responden.

## 7. Verificación manual

- [ ] 7.1 Layout de las filas de botones y checks con cuatro controles en `col-md-3`, y de `grillaPasivos` debajo del
  detalle (con captura confirmada por el desarrollador).

## Workflow follow-up

- Al archivar (`jkmate-archive`), excluir de la subida de migraciones las filas de `00-base-semi-control-informes.sql`
  (las tablas ya existen en Plenitud). El resto (`01`, `02`, `03`, `04`, `05` y el webservice) se sube.
- Señalar aparte (GRID-02) que las columnas numéricas existentes de `grillaDiferencias` y de las grillas de detalle no
  tienen `jk_Numero`: proponer actualizarlas sin cambiarlas en este change.
