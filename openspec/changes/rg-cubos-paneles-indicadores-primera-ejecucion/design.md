## Context

Ver proposal.md (Why). Estado actual de `eventos/100841153-FORM_SCRIPTS.js` (DESARROLLO, igual a
oasis-test evento 9044):

- `btnCuboPanel` → `consultarCuboPanel(1)` → `WebserviceJKMT.PanelServicio` → `crearColumnas()`.
- `crearColumnas()` llama a `getColumnasCuboPanel` y en su callback ejecuta, en este orden,
  `actualizarColumnas()` (que termina en `paramQueryGrid()`), `moverEnFila()` e
  `indicadoresPaneles()`, y oculta `#spinnerPanel`.
- `indicadoresPaneles()` llama a `getIndicadoresPaneles`, guarda el resultado en la global
  `operacionColumna`, llena el combo `#indicadores` y llama a `formularioChart()` (combos
  `#ejeX`/`#ejeY`, que dependen de `columnasPanelFila`).
- `paramQueryGrid()` usa `operacionColumna` para dos cosas: asignar `summary`/formato a cada columna
  indicador y armar `camposNoPermitidos`, que saca los indicadores de `filasGroup` (agrupación).
- La grilla se arma antes de cargar `operacionColumna`. En la primera ejecución está vacía; en la
  siguiente tiene los indicadores de la ejecución anterior, del mismo panel o de otro.
- `paramQueryGrid()` también se llama desde `moverEnFila()` (reordenar filas) y desde
  `moverColumnas()` → `actualizarColumnas()` (barra ↔ fila). Esos caminos ya corren con
  `operacionColumna` cargada.
- `exportarExcel` → `consultarCuboPanel(0)` → `generateAsExcel(data)`: no pasa por `crearColumnas`.
- Las llamadas usan `WebserviceJKMT.Ejecutar(nombre, params, ok, error, asincrono)` con
  `asincrono = false`.

## Goals / Non-Goals

**Goals:**
- Cargar `operacionColumna` con los indicadores del panel actual antes del primer `paramQueryGrid()`.
- Que un error de `getIndicadoresPaneles` se vea y no deje la grilla sin armar.

**Non-Goals:**
- Corregir otros problemas del visor que no tengan que ver con este bug (p. ej. que use
  `columnasPanel[i]` fuera del loop en `moverColumnas`, la fecha mostrada como ISO o la posición
  'Columna' que se ignora).
- Cambiar webservices, SPs o la estructura del formulario.
- Unificar las versiones del visor entre clientes.

## Decisions

1. **Encadenar `getIndicadoresPaneles` dentro del callback de `getColumnasCuboPanel` y armar la
   grilla en el callback de los indicadores.** Orden nuevo: columnas → `columnasPanel`; indicadores
   → `operacionColumna` (se asigna, no se acumula) y combo `#indicadores`; recién entonces
   `actualizarColumnas()`, `moverEnFila()`, `formularioChart()` y ocultar `#spinnerPanel`.
   - Alternativa descartada: agregar `paramQueryGrid()` al final de `indicadoresPaneles()`. Es más
     corta, pero arma la grilla dos veces (la primera, mal) y `paramQueryGrid` es lo más pesado del
     visor en paneles grandes.
   - Alternativa descartada: llamar a los dos webservices en paralelo. No aporta con
     `asincrono = false` y complica el manejo de errores.
2. **`indicadoresPaneles()` recibe un callback de continuación** (o se separa en una función que
   solo carga los indicadores), de modo que el camino de error también continúe. Se mantiene el
   nombre de la función para no romper otras llamadas. Hoy solo la llama `crearColumnas`; se
   confirma en la task 1.1.
3. **Error de indicadores**: `BSAlert` con el detalle (convención: un error de webservice nunca se
   traga), `operacionColumna = []`, combo `#indicadores` vacío y se arma la grilla igual. Es el
   mismo resultado que da hoy la primera ejecución, así que el peor caso no empeora respecto de hoy.
4. **Spinner**: ocultar `#spinnerPanel` también en los callbacks de error de los dos webservices.
5. **Mantener `asincrono = false`** en las llamadas existentes, para no cambiar el comportamiento de
   carga en las bases de los clientes.
6. **Edición**: se reescribe el `.js` completo (Write/Edit sobre el archivo, nunca por shell) y se
   relee en frío contra el original (diff), para confirmar que solo cambió `crearColumnas` /
   `indicadoresPaneles`. El código reemplazado no se borra: queda comentado con fecha, según la
   convención.

## Risks / Trade-offs

- [El visor de un cliente tiene una versión distinta] → inventario previo (task 1.2) y despliegue
  base por base. A una base con versión distinta se le aplica el mismo cambio puntual sobre su
  código, o se deja afuera; nunca se copia el archivo de DESARROLLO entero.
- [Otra función del visor dependía de que la grilla estuviera armada antes de cargar los
  indicadores] → revisión de llamadas en la task 1.1 y plan de prueba completo (sección 3).
- [Doble `paramQueryGrid` o grilla sin armar si el callback de error no continúa] → escenario de
  error simulado en el plan de prueba.
- [Una llamada más en secuencia antes de mostrar la grilla] → impacto mínimo frente a
  `PanelServicio`; se toma el tiempo antes y después con el mismo panel.

## Migration Plan

1. DESARROLLO: implementar, compilar, probar (secciones 2 y 3 de tasks).
2. Central: enviar el formulario con `jkmate-form-checkout` (el envío también libera el formulario).
3. Oasis: comparar el evento de producción contra el de DESARROLLO previo al cambio; si coincide,
   llevarlo primero a oasis-test, probar, y después a producción.
4. Otros clientes: solo a pedido o ante un reclamo, después de comparar su versión.

**Rollback**: cada guardado del evento inserta una versión nueva en `PROCESOS_SISTEMAS_EVENTOS`
(`COD_MODIFICACION + 1`). Para volver atrás se repone el código de la versión anterior del
`FORM_SCRIPTS` del formulario 100841153 en esa base. La task 2.1 anota cuál es la versión vigente
en DESARROLLO antes del cambio.
