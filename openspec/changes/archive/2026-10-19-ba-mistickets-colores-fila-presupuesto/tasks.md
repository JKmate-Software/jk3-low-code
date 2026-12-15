## 1. Relevamiento de helpers de plataforma

- [x] 1.1 Ubicar la definición real de `getEstiloEstado` y `getEstiloPrioridad` (buscar en otros
  formularios/librerías compartidas del VFS, no están en este formulario) y documentar en un
  comentario en `FORM_SCRIPTS.js` qué colores devuelven hoy para cada estado/prioridad.
- [x] 1.2 Según el hallazgo de 1.1 y la Decision "Extender getEstiloEstado/getEstiloPrioridad..." de
  `design.md`, decidir si se extienden esos helpers con un parámetro opcional de fondo o se resuelve
  con un wrapper local en `armarFilasGrilla`, dejando la decisión y su motivo documentados en un
  comentario en `FORM_SCRIPTS.js`.

## 2. Infraestructura de variantes de color

- [x] 2.1 Agregar en `eventos/170421179-FORM_SCRIPTS.js` (SCRIPT) la constante
  `VARIANTES_COLOR_FILA` con los 4 fondos de fila (`#fffdf0`, naranja `#F39C12`, verde `#D7FFE5`,
  rojo `#FFE6E5`) como claves, sin valores todavía (se completan en las secciones 3-7), y verificar
  que el formulario compila sin errores tras agregarla (`compilar_y_previsualizar`, `exitoso: true`).
- [x] 2.2 Implementar la función `obtenerColorFilaPorFondo(colorFondo, tipoElemento, colorBase)` en
  SCRIPT, que devuelve la variante de `VARIANTES_COLOR_FILA` si existe para esa combinación, o
  `colorBase` si no hay variante definida, y verificar con casos de prueba manuales (consola del
  navegador tras `compilar_y_previsualizar`) que devuelve el valor esperado para al menos un caso con
  variante y uno sin variante.

## 3. Variantes de ESTADO y PRIORIDAD

- [x] 3.1 En `armarFilasGrilla`, aplicar la decisión de la tarea 1.2 para que el color del badge
  `ESTADO` y del texto `PRIORIDAD` reaccionen al fondo de la fila, y verificar compilando y revisando
  visualmente ambos elementos sobre los 4 fondos.
- [x] 3.2 Definir en `VARIANTES_COLOR_FILA` los valores de variante para `ESTADO`/`PRIORIDAD` donde la
  revisión visual de 3.1 muestre contraste insuficiente, documentando en comentario el tono de
  referencia reusado, y verificar que tras el ajuste el contraste se ve correcto en los 4 fondos.

## 4. Variante del número de ticket y de "SIN ASIGNAR" genérico

- [x] 4.1 Aplicar `obtenerColorFilaPorFondo` al color del número de ticket (`COD_RECLAMO`, hoy
  `#1C6EBF` fijo) en `armarFilasGrilla`, y verificar visualmente sobre los 4 fondos.
- [x] 4.2 Aplicar `obtenerColorFilaPorFondo` a las etiquetas "SIN ASIGNAR" de
  `RESPONSABLE`/`CLIENTE`/`TIPO_SISTEMA` (hoy `text-primary` fijo) en `armarFilasGrilla`, y verificar
  visualmente sobre los 4 fondos.
- [x] 4.3 Definir en `VARIANTES_COLOR_FILA` los valores de variante que hagan falta según 4.1/4.2,
  documentando el tono de referencia reusado.

## 5. Variantes de PRESUPUESTO (columna)

- [x] 5.1 Aplicar `obtenerColorFilaPorFondo` a los dots (vista reducida) y al texto apilado (vista
  normal) de `PRESUPUESTO` (`COLORES_PRESUPUESTO`) en `armarHtmlPresupuesto`, y verificar visualmente
  sobre los 4 fondos, prestando especial atención al fondo naranja combinado (donde se muestran a la
  vez "Aprobado" y "Rechazado").
- [x] 5.2 Definir en `VARIANTES_COLOR_FILA` los valores de variante que hagan falta según 5.1,
  documentando el tono de referencia reusado.

## 6. Variantes de AGENDA

- [x] 6.1 Aplicar `obtenerColorFilaPorFondo` al texto de AGENDA según vencimiento (verde/rojo) y al
  "SIN ASIGNAR" azul de la columna AGENDA en `armarFilasGrilla`, y verificar visualmente sobre los 4
  fondos.
- [x] 6.2 Aplicar `obtenerColorFilaPorFondo` al dot de pertenencia al usuario actual (azul/morado)
  sobre el ícono de agenda, en modo normal y en modo reducido (ver
  `misTicketsInterno/vista-reducida-grilla`), y verificar visualmente sobre los 4 fondos.
- [x] 6.3 Definir en `VARIANTES_COLOR_FILA` los valores de variante que hagan falta según 6.1/6.2,
  documentando el tono de referencia reusado.

## 7. Columnas sin color explícito

- [x] 7.1 Revisar visualmente `ASUNTO`, las columnas de fecha y `ULTIMA_ACTUALIZACION` sobre los 4
  fondos de fila, y documentar en un comentario en `FORM_SCRIPTS.js` el resultado de la revisión (con
  o sin hallazgos).
- [x] 7.2 Si 7.1 encuentra alguna columna con contraste insuficiente en algún fondo, aplicarle una
  variante vía `obtenerColorFilaPorFondo` y definirla en `VARIANTES_COLOR_FILA`, documentando el tono
  de referencia reusado; si no encuentra ninguna, dejar constancia de que no hizo falta ningún cambio.

## 8. Compilación y validación final

- [x] 8.1 Ejecutar `compilar_y_previsualizar` tras la última tanda de cambios y confirmar
  `exitoso: true`.
- [x] 8.2 Releer en frío (lectura fresca, no por memoria de la conversación) los IDs puntuales
  tocados en `form.json`/`form.html` de `abm/misTicketsInterno` para confirmar que el formulario
  compiló sin romper nada.
- [x] 8.3 Confirmar que `FuncionesGrillas.pintarFila` (`api/cFuncionesGrillas.js`) no tiene ninguna
  modificación.

## 9. Testing

- [x] 9.1 Testing automatizado (Playwright): no aplica — este change es puramente de contraste
  visual de color, sin comportamiento funcional nuevo verificable por selector/lógica; no se crea ni
  actualiza ningún spec de `playwright/specs/`.
- [x] 9.2 Verificación manual: con casos reales/de prueba de los 4 estados de presupuesto (pendiente,
  combinado, aprobado, rechazado), revisar visualmente `GRID_MISTICKETS` en modo normal y en modo
  reducido, confirmando que todos los elementos con color propio (badge `ESTADO`, texto `PRIORIDAD`,
  número de ticket, texto/dot de `AGENDA`, dots/texto de `PRESUPUESTO`, etiquetas "SIN ASIGNAR")
  mantienen buen contraste en los 4 fondos — CONFIRMADO explícitamente por el desarrollador tras 3
  rondas de ajuste (naranja suavizado dos veces, de `#F39C12` a `#FFD48F` y finalmente a `#FFE8C4`;
  paleta de color unificada por familia × fondo en `PALETA_POR_FAMILIA_Y_FONDO`, `FORM_SCRIPTS.js`).
