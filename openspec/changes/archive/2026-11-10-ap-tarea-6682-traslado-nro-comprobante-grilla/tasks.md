# Tasks

## 1. Traslado del número de comprobante

- [x] 1.1 Leer `JK3-ADA/Forms/1002011643-recepcion_mercaderia/AGENTS.md` y respaldar
  `eventos/1002011643-FORM_SCRIPTS.js` completo en el scratchpad, para compararlo después. Verificación:
  la copia existe y pesa lo mismo que el original (~48 KB).
- [x] 1.2 En `actualizarnrocompgrilla()` de `1002011643-FORM_SCRIPTS.js`, reemplazar el relleno fijo
  (3-3-8, o 3-3-7 con `PRJ_FUTURO`) según `design.md`:
  - cada parte se rellena al `prop("maxLength")` de `NRO_COMPROBANTE_EMPRESA_NRO_COMP`,
    `NRO_COMPROBANTE_PUNTO_NRO_COMP` y `NRO_COMPROBANTE_VALOR_NRO_COMP`;
  - si ese valor no es un entero positivo, la parte se copia sin relleno;
  - excepciones con largos fijos: `PRJ_FUTURO` 3-3-7 y `PRJ_SANTA_ROSA` 3-3-8;
  - el bloque anterior queda comentado con fecha y número de tarea.

  Se edita el `.js` existente escribiendo el archivo completo, nunca con append. Verificación: diff en
  frío contra el respaldo de 1.1, donde solo cambia esa función y el resto del archivo es idéntico,
  incluidas `cargarGrid`, `actualizarInputsVisibles` y las variables globales.
- [x] 1.3 Llamar `compilar_y_previsualizar` (jk3-DESARROLLO) y esperar `exitoso: true`. Verificación:
  una lectura fresca de `form.html` contiene la nueva `actualizarnrocompgrilla` (buscar
  `maxLength`).

## 2. Verificación funcional

- [x] 2.1 Probar en DESARROLLO, con la rama por defecto, los escenarios de
  `specs/recepcion_mercaderia/numero-comprobante-recepcion/spec.md`. Verificación con
  `abrir_vista_previa_formulario` o Claude in Chrome:
  - con `NRO_COMP` = `A-1-123` y el botón `CONTROL_FORM_11208971`, todas las filas muestran
    `A-0001-00000123` en `RECEPCION`;
  - al pasar a la página 2 y al cambiar la cantidad de filas por página, se mantiene el mismo valor;
  - grabar una recepción sigue funcionando (`PROC_SET_DET_CIRCUITOS_COMP_JK3` con `RESULTADO` = 1).

  Datos de prueba cargados en DESARROLLO (2026-11-10, usuario JAKEMATE 370, circuito 85, modelo 20):
  - Nota de pedido `COMPROBANTES_PROVEEDORES` 129261 (001-005-0000157, OLAM S.R.L., sucursal 14,
    12 renglones) cargada y autorizada por la UI; luego `CANTIDAD_REALIZADO = CANTIDAD` en su detalle.
  - OC 129262 (O-0001-00008883) insertada directo: cabecera, 12 renglones de detalle e historial
    del circuito 85 para los procesos 12, 36 y 32 (cotización y aut. gerencia salteadas).
  - `ESTACIONES_PROCESO_AUTORIZA` (37, 14, 370, 0, 99999999): permiso de aut. de nota de pedido.
  - Recepción 129265 (00M-001-0000495) generada por la UI sin renglones (ver abajo). La 129263,
    igual de vacía, se borró.

  Resultado (2026-11-10, confirmado por el desarrollador). DESARROLLO tiene activos `PRJ_FUTURO` y
  `PRJ_PARAGUAY` (cabecera 3-3-7), no la rama por defecto:
  - Real, con FUTURO: `1-2-345` → `001-002-0000345` en las 12 filas (datos e inputs visibles), y se
    mantiene en la página con las 2 filas restantes y al pasar a 25 filas por página.
  - Simulado en la página (`existePrecompilador` y `maxLength` forzados): por defecto 1-4-8
    `A-1-123` → `A-0001-00000123`; Paraguay `001-002-0000345`; Santa Rosa (maxlength 4-4-8)
    `001-002-00000345`; FUTURO con maxlength 1-4-8 `001-002-0000345`; sin `maxlength` → sin relleno.
  - Grabación: las 12 llamadas a `PROC_SET_DET_CIRCUITOS_COMP_JK3` con `001-002-0000345` y
    `RESULTADO` = 1; la recepción grabó `NRO_REMITO_PROVEEDOR` = `001-002-0000345`. La recepción
    salió sin renglones ni stock por causas ajenas al change (depósito vacío / OC de prueba
    insertada a mano). Bugs previos encontrados: ver "Fuera de alcance" en `proposal.md`.
- [ ] 2.2 Revisar con el desarrollador los escenarios de `PRJ_PARAGUAY` (3-3-7), `PRJ_SANTA_ROSA`
  (3-3-8, que graba 3-3-9) y `PRJ_FUTURO` (3-3-7). En DESARROLLO no se pueden activar esos
  precompiladores: se revisa el código contra cada escenario, o se prueba en la base del cliente si
  el desarrollador lo indica. Verificación: confirmación explícita del desarrollador por cada uno.

## 3. Testing automatizado (Playwright)

- [ ] 3.1 `recepcion_mercaderia` (1002011643) ya está en `playwright/formularios.json`, así que el
  smoke genérico lo cubre y no hay spec nuevo. Correr `npm test -- -g "recepcion_mercaderia"` (fuera
  de `Z:`, ver `playwright/README.md`). Verificación: verde. Es solo un smoke: no avala el formato del
  traslado, que se cubre en 2.1.

## Workflow follow-up

- Comentar la tarea #6682 con el resultado y archivar el change con `jkmate-archive`.
