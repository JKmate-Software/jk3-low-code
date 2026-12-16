# Tasks

Formulario: `JK3-ADA/Forms/100841367-frame_centro_costos_asientos_modulos/` (formId 100841367). No hay scripts de
BD. Sin `design.md`: son dos cambios de clase sin decisiones técnicas abiertas.

## 1. Clases de las columnas

- [ ] 1.1 `modificar_columna_grilla` sobre `CONTROL_GRID_100845836_3` (Monto): `CLASE` `jk_Numero` y `POSICION` 3
  explícita (la tool pisa la posición si se omite). El resto de las propiedades quedan como están (`RESPONSIVE`
  `col-md-12 col-monto`, `EDITABLE` 1).
- [ ] 1.2 `modificar_columna_grilla` sobre `CONTROL_GRID_100845836_4` (Porcentaje): `CLASE` `text-right jk_Numero`
  y `POSICION` 4 explícita.

## 2. Compilación y verificación

- [ ] 2.1 `compilar_y_previsualizar` (formId 100841367) con `exitoso: true`. Después, releer en frío
  `form.json` y buscar los dos `ID`:
  - `CONTROL_GRID_100845836_3` tiene `CLASE` `jk_Numero` y `POSICION` 3;
  - `CONTROL_GRID_100845836_4` tiene `text-right jk_Numero` y `POSICION` 4;
  - ninguna columna de `GRILLA_CENTRO_COSTOS` tiene `jk_Moneda`;
  - el orden de las columnas no cambió.

  Compilar también `1111111530-asientos_modulos`, que embebe el frame.

## 3. Testing con Claude in Chrome (DESARROLLO)

- [ ] 3.1 Abrir en `asientos_modulos` la distribución (C.C) de un renglón:
  - Monto y Porcentaje se ven con el formato de la empresa, sin símbolo de moneda;
  - editar un monto recalcula el porcentaje;
  - Aceptar graba en `IMPUTACIONES_DET_MOD` los valores numéricos esperados (verificar con `SELECT`).

## 4. Testing automatizado (Playwright)

- [ ] 4.1 `frame_centro_costos_asientos_modulos` ya está en `playwright/formularios.json`: lo cubre el smoke
  genérico. Correr `npm test -- -g "frame_centro_costos_asientos_modulos" --project=DESARROLLO` con el toolchain
  externo de `playwright/README.md`. Exit 78 = entorno inalcanzable, se reporta.
