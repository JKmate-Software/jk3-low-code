# Design

## Context

Ver proposal.md (Why). Estado verificado el 17/12/2026 en DESARROLLO:

- `CONTROL_FORM_5541` es una grilla con tabla asociada (`COD_TIPO_CONTROL` 19, `TABLA_ASOCIADA`
  `DET_ASIENTOS_MODULOS`). Tiene eventos `antesAgregarFilaForm`, `antesEditarFilaForm`, `despuesAgregarFilaForm` y
  `onPintarCelda`; no tiene evento de eliminar fila.
- Con la papelera y el confirm, la fila queda con `_ESTADO_` 3 en `FuncionesGrillas.data(...).filas` y en el JSON de
  `#GRID_DATA_5540`, que es lo que viaja al guardar.
- Las claves de cada fila son `_claves` `COD_CUENTA;COD_ASIENTO;ITEM` y `_valores` `<cuenta>;<asiento>;<item>`. El campo
  `COD_CUENTA` de la fila trae valor y descripción del select (`1663;13, Mortajas y Blondas`), con el mismo `;` que
  separa las claves.
- `DET_ASIENTOS_MODULOS` no tiene triggers. `FK_IMPUTACIONES_DET_MOD3` (`COD_ASIENTO`, `ITEM`) es `ON DELETE CASCADE`.
  `PROC_IMPUTAC_DET_MOD_ASEMI` y `PROC_IMPUTAC_DET_MOD_DESDESEMI` (antes y después del guardado) no borran renglones.

## Goals / Non-Goals

**Goals:**

- Encontrar la causa con evidencia antes de tocar nada.
- Si está en el formulario, que el guardado borre los renglones eliminados con las tools de estructura o el JS de los
  eventos.

**Non-Goals:**

- Parchear por JS un defecto de la plataforma (por ejemplo, borrar con un webservice propio desde
  `onAfterUpdateRecord`): duplica lógica del motor y se rompe cuando la plataforma lo corrija.
- Crear SPs o scripts de BD.
- Cambiar el aviso de centros de costo o la numeración de renglones (changes ya archivados).

## Decisions

**1. Diagnóstico primero, con un formulario de comparación.** Se mira el request del guardado y se repite el mismo
borrado en otra grilla con tabla asociada que sí borre. Sin esa comparación no se distingue un defecto del formulario
de uno general de la plataforma. Alternativa descartada: probar arreglos al azar sobre el formulario, que deja cambios
sin causa demostrada.

**2. Hipótesis a descartar en orden.**
1. La clave `COD_CUENTA` se arma con la descripción del select (`valor;descripción`) o el `;` de esa descripción corre
   las demás claves, y el `DELETE` no encuentra la fila.
2. Algún evento del formulario (`onBeforeUpdateRecord`, `antesEditarFilaForm`) altera las filas eliminadas o el JSON de
   `#GRID_DATA_5540` antes de enviarlo.
3. La plataforma no procesa `_ESTADO_` 3 en grillas con tabla asociada (defecto general).

**3. Bifurcación según la causa, con decisión del desarrollador.** Si la causa es 1 o 2 y se corrige en el formulario,
se implementa y se verifica. Si es 3, el change termina en diagnóstico: se documenta en
`docs/explorations/73822-borrado-renglones-asientos-modulos.md` y se arma el issue para el equipo de plataforma
(`informar-issue-github`, con ok del desarrollador antes de publicarlo). Esa rama no cumple el spec dentro de este
repo: se actualiza el change (`jkmate-update`) antes de seguir.

## Risks / Trade-offs

- [El formulario de comparación también falla] → refuerza la hipótesis 3. Se prueba con una segunda grilla de otro
  módulo antes de concluir.
- [Corregir la columna `COD_CUENTA` cambia cómo se ve o edita la cuenta] → `modificar_columna_grilla` con `POSICION`
  explícita y verificación en Chrome del alta, la edición y la distribución de centros de costo.
- [Datos de prueba] → se usan asientos de DESARROLLO (1332101 tiene los ítems 31 y 311 de pruebas anteriores).
