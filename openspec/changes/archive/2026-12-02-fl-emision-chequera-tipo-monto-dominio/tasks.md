# Tasks

## 1. Respaldo

- [x] 1.1 Verificar que `db-scripts/EmisionChequera/rollback/01-drop-proc-get-tipos-monto-rollback.sql` coincide con el `RDB$PROCEDURE_SOURCE` actual de `PROC_GET_TIPOS_MONTO` en DESARROLLO (consulta por `firebird-desarrollo`); si difiere, reextraerlo.
- [x] 1.2 Verificar que `db-scripts/EmisionChequera/rollback/02-proc-ins-semi-filtro-comp-venc-rollback.sql` coincide con el `RDB$PROCEDURE_SOURCE` actual de `PROC_INS_SEMI_FILTRO_COMP_VENC`; si difiere, reextraerlo.

## 2. Base de datos (DESARROLLO)

- [x] 2.1 `db-scripts/EmisionChequera/pendientes/01-drop-proc-get-tipos-monto.sql`: `DROP PROCEDURE PROC_GET_TIPOS_MONTO`. Se aplica **después** de 3.1 (las columnas dejan de usarlo). Verificar que ya no existe en `RDB$PROCEDURES`.
- [x] 2.2 `db-scripts/EmisionChequera/pendientes/02-proc-ins-semi-filtro-comp-venc.sql`: `PROC_INS_SEMI_FILTRO_COMP_VENC` valida los tipos contra `PROC_GET_DOMINIO('TIPO_MONTO')`. Verificar `RDB$VALID_BLR = 1` y que `SELECT * FROM PROC_INS_SEMI_FILTRO_COMP_VENC(NULL, '2027-01-10;;Importe;;Otro')` devuelve `RESULTADO = 0` con "El vencimiento N° 1 tiene un tipo de monto inválido." (sin insertar), y con `Porcentaje` devuelve `RESULTADO = 1` (descartar ese lote con `PROC_DEL_SEMI_FILTRO_COMP_VENC`).

## 3. Formulario `abm/EmisionChequera` (1111210210)

- [x] 3.1 `modificar_columna_grilla` sobre `TIPO_MONTO_PUNITORIO` y `TIPO_MONTO_DESCUENTO` de `grillaVencimientos` (111121317), con los 4 campos juntos: `DATASET = SELECT * FROM PROC_GET_DOMINIO('TIPO_MONTO')`, `CAMPO_CLAVE_DATASET = CADENA`, `CAMPO_DESC_DATASET = CADENA`, `CAMPO_FILTRO = A`.
- [x] 3.2 `compilar_y_previsualizar` (`exitoso: true`) y verificación en frío: en `form.json` las dos columnas tienen el `DATASET` nuevo y ninguna referencia a `PROC_GET_TIPOS_MONTO` (buscar el texto en `form.json`/`form.html`).

## 4. Testing

- [x] 4.1 Testing con Claude in Chrome (PLENITEST): agregar un vencimiento, desplegar los dos combos de tipo (opciones `Importe` y `Porcentaje`), elegir `Porcentaje` en descuento, emitir para un cliente y confirmar en `PRE_VENCIMIENTOS_COMPROBANTES` el descuento porcentual. Consola sin errores nuevos del combo.
  - Ejercitado 2026-12-02: fila nueva con `Importe` en ambos combos; los dos despliegan `Importe` y `Porcentaje` (de `PROC_GET_DOMINIO`); con descuento `Porcentaje`, `armarFilasVencimientos()` arma `2027-01-20;500;Importe;10;Porcentaje`. Consola: solo `resizeIframe` y `google is not defined` (ajenos). Sin emisión real: el desarrollador la dio por cubierta con la prueba directa del SP (task 2.2) y la emisión ya probada en el change anterior.
- [x] 4.2 Testing automatizado (Playwright): `abm/EmisionChequera` ya está en `playwright/formularios.json`; el smoke genérico lo cubre. Correr `npm test -- -g "EmisionChequera"` en la carpeta real del repo; los dos errores de consola previos y ajenos (`resizeIframe`, `CHKCOBRADOR_CHANGE`) quedan fuera de este change.
  - 2026-12-02 (`--project=PLENITEST`): el test falla solo por esos dos errores ajenos (`resizeIframe is not defined` y `CargarDdl` desde `CHKCOBRADOR_CHANGE`); ningún error del combo de tipo de monto ni de `PROC_GET_DOMINIO`.

## Workflow follow-up

- Archivado 2026-12-02: las filas del change anterior (53-59) ya estaban subidas como script 79; este change subió como script 80 (filas 61 y 62, sin conflictos), que borra `PROC_GET_TIPOS_MONTO` y deja `PROC_INS_SEMI_FILTRO_COMP_VENC` validando contra el dominio.
- Pase a Zunda: lo indicado en el change anterior (`design.md`, Migration Plan, paso 3) más este change: aplicar el script 79 y después el 80, y recién ahí el formulario.
- Copia local de Zunda (`ZUNDA_or.fdb`): borrar a mano `PROC_GET_TIPOS_MONTO` y aplicar `02-proc-ins-semi-filtro-comp-venc.sql` si se la sigue usando.
- No commitear ni pushear el change anterior por separado: va todo junto con este.
