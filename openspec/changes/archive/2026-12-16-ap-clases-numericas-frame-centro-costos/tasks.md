# Tasks

Formulario: `JK3-ADA/Forms/100841367-frame_centro_costos_asientos_modulos/` (formId 100841367). No hay scripts de
BD. Sin `design.md`: son dos cambios de clase y un ajuste de evento, sin decisiones técnicas abiertas.

## 1. Clases de las columnas

- [x] 1.1 `modificar_columna_grilla` sobre `CONTROL_GRID_100845836_3` (Monto): `CLASE` `jk_Numero` y `POSICION` 3
  explícita (la tool pisa la posición si se omite). El resto de las propiedades quedan como están (`RESPONSIVE`
  `col-md-12 col-monto`, `EDITABLE` 1).
- [x] 1.2 `modificar_columna_grilla` sobre `CONTROL_GRID_100845836_4` (Porcentaje): `CLASE` `text-right jk_Numero`
  y `POSICION` 4 explícita.

- [x] 1.3 `crear_evento_columna_grilla` (`focus`) en la columna 4 (Porcentaje): guarda en el control el porcentaje que
  tenía al recibir el foco.
- [x] 1.4 Modificar `CONTROL_GRID_100845836_4_BLUR`: si el porcentaje no cambió desde el foco, llamar solo a
  `calcularTotalesCentrosCostos()` y salir, sin recalcular `MONTO_ASIGNADO`. Releer en frío contra el original.

## 2. Compilación y verificación

- [x] 2.1 `compilar_y_previsualizar` (formId 100841367) con `exitoso: true`. Después, releer en frío
  `form.json` y buscar los dos `ID`:
  - `CONTROL_GRID_100845836_3` tiene `CLASE` `jk_Numero` y `POSICION` 3;
  - `CONTROL_GRID_100845836_4` tiene `text-right jk_Numero` y `POSICION` 4;
  - ninguna columna de `GRILLA_CENTRO_COSTOS` tiene `jk_Moneda`;
  - el orden de las columnas no cambió.

  Compilar también `1111111530-asientos_modulos`, que embebe el frame.
- [x] 2.2 Recompilar los dos formularios después de 1.3 y 1.4 y verificar en `form.html` que la columna Porcentaje tiene
  enlazados `focus` y `blur`.

## 3. Testing con Claude in Chrome (DESARROLLO)

- [x] 3.1 Abrir en `asientos_modulos` la distribución (C.C) de un renglón:
  - Monto y Porcentaje se ven con el formato de la empresa, sin símbolo de moneda;
  - editar un monto recalcula el porcentaje;
  - editar un porcentaje recalcula el monto, y entrar y salir de Porcentaje sin editar no lo cambia;
  - Aceptar graba en `IMPUTACIONES_DET_MOD` los valores numéricos esperados (verificar con `SELECT`).

## 4. Testing automatizado (Playwright)

- [x] 4.1 `frame_centro_costos_asientos_modulos` ya está en `playwright/formularios.json`: lo cubre el smoke
  genérico. Correr `npm test -- _smoke.spec.js -g "frame_centro_costos_asientos_modulos" --project=DESARROLLO` con el toolchain
  externo de `playwright/README.md`. Exit 78 = entorno inalcanzable, se reporta.
