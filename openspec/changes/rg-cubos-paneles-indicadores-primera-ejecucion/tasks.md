## 1. Relevamiento previo (sin cambios)

- [ ] 1.1 Revisar en `JK3-ADA/Forms/100841153-cubos_paneles/eventos/` todas las llamadas a
  `crearColumnas`, `actualizarColumnas`, `paramQueryGrid`, `indicadoresPaneles`, `formularioChart`
  y los usos de `operacionColumna` (también en los `.js` de controles, no solo en `FORM_SCRIPTS`).
  Verificación: una lista de llamadas en este archivo que confirma que solo `crearColumnas` llama a
  `indicadoresPaneles` y que `moverEnFila`/`moverColumnas`/`exportarExcel` no dependen del orden
  actual. Si aparece otra dependencia, parar y revisar `design.md` antes de seguir.
- [ ] 1.2 Inventario de versiones del visor: con `firebird-clientes` (solo `SELECT`, `base` explícita
  en cada llamada), traer el `CODIGO_JAVASCRIPT` vigente (mayor `COD_PROCESO_SISTEMA_EVENTO`) del
  `FORM_SCRIPTS` del proceso 100841153 (`PROCESOS_SISTEMAS_EVENTOS`, `COD_TIPO_EVENTO` 1030) en
  producción de Oasis y en las bases de cliente que el desarrollador indique, y compararlo contra
  el de DESARROLLO previo al cambio (normalizando saltos de línea y charset). Verificación: una
  tabla en este archivo por base (idéntica / distinta / sin el formulario). oasis-test ya figura
  como idéntica (evento 9044, 2026-12-15).

## 2. Implementación en DESARROLLO

- [ ] 2.1 Anotar en este archivo el `COD_PROCESO_SISTEMA_EVENTO` y el `COD_MODIFICACION` vigentes del
  `FORM_SCRIPTS` del 100841153 en DESARROLLO (`firebird-desarrollo`, `SELECT`), como punto de
  rollback. Verificación: los dos valores anotados.
- [ ] 2.2 Editar `eventos/100841153-FORM_SCRIPTS.js` (Read + Edit/Write, nunca por shell) según
  `design.md`, decisiones 1 a 5: en `crearColumnas`, cargar los indicadores (`getIndicadoresPaneles`
  → `operacionColumna`, que se asigna y no se acumula, y combo `#indicadores`) antes de
  `actualizarColumnas()`; después `moverEnFila()`, `formularioChart()` y ocultar `#spinnerPanel`.
  En el error de indicadores: `BSAlert`, `operacionColumna = []` y armar la grilla igual. Ocultar el
  spinner en los dos callbacks de error. Comentar con fecha el código reemplazado. Verificación:
  releer el archivo en frío y comparar con el original (diff): solo cambian `crearColumnas` e
  `indicadoresPaneles`, sin código perdido.
- [ ] 2.3 Llamar a `compilar_y_previsualizar` del formulario 100841153 y esperar `exitoso: true`;
  después buscar `getIndicadoresPaneles` en `form.html` con una lectura fresca y confirmar que
  aparece el código nuevo. Verificación: compilación OK y código nuevo en `form.html`.

## 3. Pruebas en DESARROLLO

Cada prueba se hace en el visor real de DESARROLLO, con paneles y datos reales de esa base.

- [ ] 3.1 Panel con indicadores `Sumar`, primera ejecución con el formulario recién abierto:
  verificación: los indicadores muestran totales por grupo y total general y no agrupan; la segunda
  ejecución da los mismos totales.
- [ ] 3.2 Panel sin indicadores: verificación: agrupa por todas las columnas Fila, igual que antes
  del cambio, y `#indicadores` queda vacío.
- [ ] 3.3 Cambio de panel A → B sin recargar, con indicadores distintos: verificación: B suma solo
  sus indicadores desde su primera ejecución.
- [ ] 3.4 Mover dimensiones barra ↔ fila, reordenar filas y aplicar un filtro después de ejecutar:
  verificación: la grilla se rearma con los indicadores sumados y fuera de la agrupación.
- [ ] 3.5 Gráfico (`#ejeX`/`#ejeY`/`#indicadores`) y `exportarExcel`: verificación: los combos se
  llenan como antes y el Excel trae los mismos datos que antes del cambio.
- [ ] 3.6 Error simulado de `getIndicadoresPaneles` (p. ej. forzándolo desde la consola del
  navegador, sin tocar el webservice): verificación: aparece el `BSAlert`, la grilla se arma sin
  sumas y el spinner no queda visible.
- [ ] 3.7 Tiempo hasta mostrar la grilla con el mismo panel y período, antes y después del cambio
  (log `zzzz__fin demoro` de la consola). Verificación: los dos tiempos anotados; la diferencia no
  es significativa.

## 4. Central y despliegue

- [ ] 4.1 Enviar el formulario 100841153 a la central con `jkmate-form-checkout` (con ok explícito;
  el envío lo libera). Verificación: la respuesta de `enviar_formulario_vcs` es OK.
- [ ] 4.2 Oasis: si la task 1.2 dio producción idéntica, llevar el cambio primero a oasis-test, repetir
  3.1 con el panel "Origen y Aplicacion de Fondos Detallado" (COD_PANEL 5001), y después a
  producción. Verificación: en producción la primera ejecución de noviembre 2026 da EFECTIVO
  INGRESO/DEBE 44.010.893,94 y EGRESO/HABER 19.029.173,03 (redondeo aparte). Si producción es
  distinta, aplicar el cambio puntual sobre su código y repetir la comparación antes de seguir.
- [ ] 4.3 Dejar en este archivo qué bases recibieron el cambio y cuáles quedan pendientes, según la
  tabla de 1.2. Verificación: lista actualizada.

## Testing automatizado (Playwright)

El formulario `cubos_paneles` (100841153) ya está en `playwright/formularios.json`: el smoke
genérico lo cubre con `npm test -- -g "cubos_paneles"` y confirma que el formulario abre sin errores
de consola después del cambio. Ese smoke no ejecuta un panel con parámetros, así que no cubre el bug.
No se agrega un spec propio en esta etapa.

## Testing con Claude in Chrome

Opcional, como complemento de la sección 3: abrir el visor de DESARROLLO, ejecutar un panel con
indicadores con el formulario recién abierto y capturar la grilla de la primera ejecución.

## Verificación manual

- 3.1 a 3.6: los totales y la agrupación de la grilla son visuales y dependen de los datos de la
  base. Cada uno necesita la confirmación del desarrollador, preferentemente con captura.
