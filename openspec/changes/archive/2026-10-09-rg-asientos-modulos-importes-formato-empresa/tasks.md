## 1. Funciones de importe (FORM_SCRIPTS)

- [x] 1.1 Agregar `parsearImporte(texto)` en `eventos/1111111530-FORM_SCRIPTS.js` según design.md
  Decisión 1; verificar en consola de DESARROLLO (coma decimal) que `"1.234,50"`→1234.5,
  `"184.5000"`→184.5, `"1.000"`→1000, `""`→0 y `"abc"`→`null`, y simulando la config de Tepic
  (`D_SEPARADOR_DECIMAL="."`, `D_SEPARADOR_MILES=","`) que `"1,234.50"`→1234.5 y `"18,20"`→`null`
- [x] 1.2 Agregar `formatearImporte(valor)` (Decisión 3); verificar en consola que `formatearImporte("123200.00")`
  devuelve `123.200,00` en DESARROLLO y que un valor no interpretable se devuelve sin cambios
- [x] 1.3 Agregar `normalizarImportesDetalle()` (Decisión 2: filas `_ESTADO_ != 3`, `BSAlert` con ítem/columna/valor/
  ejemplo, `toFixed(2)` en `_data_` + `#GRID_DATA_5540`); verificar en consola que con un DEBE `"abc"`
  devuelve `false` y muestra el mensaje, y con importes válidos devuelve `true` y `#GRID_DATA_5540`
  contiene los valores en formato de máquina
- [x] 1.4 Reescribir `obtenerCalculosDetalle()` con `parsearImporte` (inválido = 0), excluyendo `_ESTADO_ = 3`
  y seteando `stDebe`/`stHaber`/`stDiferencia` vía `formatearTotal()` (`formatearNumeroVisual`), comentando con
  fecha el código reemplazado; verificar que los totales del asiento 1332084 se ven con formato de empresa y nunca
  `NaN` *(ajuste: con `toFixed(2)` crudo los totales se veían sin formato al cargar, porque el override `jk_Moneda`
  todavía no está activo; ver design.md Decisión 4)*

## 2. Eventos

- [x] 2.1 En `eventos/1111111530-FORM_ONBEFOREUPDATERECORD.js`, llamar `normalizarImportesDetalle()` antes de
  `PROC_IMPUTAC_DET_MOD_ASEMI` y devolver `false` si falla; verificar que con un importe inválido no se
  dispara el POST a `abm/guardar`
- [x] 2.2 En `eventos/1111111530-FORM_ONBEFOREINSERTRECORD.js`, devolver `normalizarImportesDetalle()`;
  verificar dando de alta un asiento de prueba en DESARROLLO con importes `1.234,50` que se graba 1234.50
  *(asiento de prueba 1332086 "PRUEBA importes formato empresa": ítem 1 DEBE 1234.5 / ítem 2 HABER 1234.5; el POST
  a `abm/agregar` llevó `"1234.50"`)*
- [x] 2.3 En `eventos/1111111530-5540-CONTROL_FORM_5541_ONPINTARCELDA.js`, devolver `formatearImporte(valor)`
  para `columna` DEBE/HABER, manteniendo `return valor;` al final; verificar que la grilla del asiento
  1332084 muestra `123.200,00` y que no hay doble formato (design.md, riesgo 2)
- [x] 2.4 Ejecutar `compilar_y_previsualizar` (formId 1111111530), esperar `exitoso: true` y releer en frío
  `form.html` buscando `normalizarImportesDetalle` y `formatearImporte` para confirmar que quedaron compilados
  *(`form.html` no incluye el JS de eventos, tampoco el previo: verificado en `PROCESOS_SISTEMAS_EVENTOS` y en
  runtime con Playwright que las funciones existen y se ejecutan)*

## 3. Verificación funcional en DESARROLLO

- [x] 3.1 En el asiento 1332084, modificar un ítem a `123.200,00` (formato de empresa) y guardar: verificar con
  `SELECT DEBE FROM DET_ASIENTOS_MODULOS WHERE COD_ASIENTO = 1332084` que el ítem conserva 123200 y que
  ninguna fila desaparece *(el ítem 5 se había borrado en la reproducción previa: se usó el ítem 3 con HABER
  `112.000,00` → quedó 112000 y las 2 filas siguen)*
- [x] 3.2 En el mismo asiento, cargar `abc` en HABER y guardar: verificar que aparece el mensaje con ítem/columna
  y que `DET_ASIENTOS_MODULOS` no cambia
- [x] 3.3 Eliminar una fila en la grilla sin guardar: verificar que Total Debe/Haber dejan de sumarla
  *(simulado marcando `_ESTADO_ = 3` en el ítem 3: Total Haber pasó de $123.200,00 a $11.200,00)*

## 4. Despliegue y validación en Tepic

- [x] 4.1 Revisar con el equipo la diferencia de versiones del formulario entre DESARROLLO y Tepic (cambios desde
  mayo 2026, incluido `rg-asientos-modulos-mostrar-tercero`) y desplegar la versión completa de 1111111530;
  verificar en Tepic que `obtenerCalculosDetalle.toString()` en consola coincide con la versión nueva
- [x] 4.2 En Tepic, asiento 415877: verificar que la grilla muestra `184.50` (punto decimal), que `18,20` en DEBE
  bloquea el guardado con el mensaje esperado y que `18.20` se graba correctamente *(4.1 y 4.2 validadas por el
  desarrollador en Tepic, 2026-10-09)*

## 5. Testing automatizado (Playwright)

- [x] 5.1 `asientos_modulos` ya está en `playwright/formularios.json`: correr el ritual smoke genérico con
  `npm test -- -g "asientos_modulos" --project=DESARROLLO` y verificar que pasa (abre, controles responden,
  sin errores JS). No requiere spec puntual. Los escenarios de negocio (formato, bloqueo, totales) quedan
  cubiertos por las secciones 3 y 4. *(Corrido como `npm test -- _smoke.spec.js -g "asientos_modulos"
  --project=DESARROLLO`, porque el spec ajeno `visualizacion_datos_contratos_ss2.spec.js` rompe la carga de la suite.
  `1111111530-asientos_modulos` pasa; falla `1002011620-frame_asientos_modulos` por un error ajeno a este change.)*

## 6. Verificación manual

- [x] 6.1 Las tareas 3.x y 4.2 exigen confirmación del desarrollador con captura (grilla, totales y mensaje de
  error) o descripción explícita de lo visto. *(Confirmado por el desarrollador, 2026-10-09: "ya validé y quedó ok".)*

## 7. Reporte a plataforma (fuera de alcance de código)

- [x] 7.1 Reportar al equipo de plataforma: el editor inline `jk_Numero` no normaliza lo tipeado y `abm/guardar`
  informa éxito aunque falle el insert del detalle (la fila se pierde); verificar que queda registrado (tarea o
  ticket con número) *(dado por hecho por el desarrollador, 2026-10-09; número de tarea/ticket no informado)*
