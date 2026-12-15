## 1. Control select de motivos predefinidos

- [x] 1.1 Crear el control select (`selectMotivoEdicionManual`, `COD_TIPO_CONTROL` 15 "SELECT" --
  no "SELECT AJAX": es una lista fija de 5 opciones, no un catálogo de BD a buscar/tipear) con
  `crear_control`, como hijo de `modal-editar-horas-manual` (`COD_PROCESO_SIST_CONTROL_PADRE`
  `170772731`), `RESPONSIVE` `col-4` (deja `col-8` para el textarea en la misma fila), `ORDEN` antes
  que `txtMotivoEdicionManual` para que el select quede a la izquierda en la misma línea. Opciones
  cargadas vía `DATASET` con un SQL que arma las filas fijas sin tocar ninguna tabla real, con
  `CAMPO_CLAVE_DATASET` = `id`, `CAMPO_DESC_DATASET` = `nombre` y las 5 filas (etiqueta corta ->
  texto predefinido que autocompleta el textarea):
  Los textos predefinidos van en primera persona (el historial los muestra como "Editado por:
  <texto>", como si los escribiera el propio desarrollador) y SIN TILDES (el VFS no renderiza bien
  los acentos en los literales de `DATASET`/eventos de este formulario -- se ven como "." en
  `form.html`, confirmado en este mismo control):
  - `NINGUNO` -> "Ninguno" (no tiene texto predefinido asociado; vacía el textarea, ver 2.1)
  - `TRABAJO_SIN_CONEXION` -> "Sin conexion al sistema" -> "Trabaje sin conexion al sistema (en el
    cliente/en campo) y cargo el tiempo manualmente."
  - `HORAS_OTRA_TAREA` -> "Horas en otra tarea" -> "Cargue estas horas por error en otra tarea y
    las corrijo en esta."
  - `OLVIDO_PAUSA` -> "Olvido de pausar" -> "Me olvide de pausar la tarea y quedo en curso de un
    dia para el otro, acumulando mas horas de las esperadas." (ya implementado)
  - `OLVIDO_PONER_EN_CURSO` -> "Olvido poner en curso" -> "Me olvide de poner la tarea en curso
    antes de empezar a trabajar, asi que cargo las horas manualmente."

  Verificar con `compilar_y_previsualizar` + lectura fresca de `form.json`/`form.html` que el
  control aparece con el `ID` esperado y las 5 opciones.
- [x] 1.2 Ajustar `RESPONSIVE` de `txtMotivoEdicionManual` de `col-12` a `col-8` con
  `modificar_control`, para que comparta fila con el select nuevo. Verificar con
  `compilar_y_previsualizar` + lectura fresca de `form.json`/`form.html` que ambos controles quedan
  en la misma fila (misma clase de Bootstrap row implícita por `ORDEN`/contenedor) sin romper el
  layout del resto del modal.

## 2. Evento de autocompletado

- [x] 2.1 Actualizar el evento `change` (ya creado) de `selectMotivoEdicionManual` con
  `crear_evento_control` (mismo `nombreEvento`, actualiza en el lugar): la función
  `aplicarMotivoPredefinidoEdicionManual(valorSeleccionado)` pasa a tener un mapa con los 4 motivos
  predefinidos (`TRABAJO_SIN_CONEXION`, `HORAS_OTRA_TAREA`, `OLVIDO_PAUSA`,
  `OLVIDO_PONER_EN_CURSO`, ver 1.1 para el texto de cada uno) y escribe el texto correspondiente en
  `$("#txtMotivoEdicionManual").val(...)` vía jQuery; si el valor es `NINGUNO` (o cualquier valor
  sin mapeo), vacía el textarea (`$("#txtMotivoEdicionManual").val('')`). El evento en sí solo llama
  a la función, sin lógica inline. Verificar con `compilar_y_previsualizar` + lectura fresca de
  `form.html`/`eventos/` que el archivo del evento sigue existiendo con el mismo nombre (no se
  duplica).
- [x] 2.2 Confirmar que el textarea sigue siendo editable después de que el evento lo autocompleta
  (no se agrega ningún atributo `readonly`/`disabled` sobre `txtMotivoEdicionManual` en ningún paso
  de este change).

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar/actualizar `playwright/specs/mistareas.spec.js` con un caso que abra el modal de
  edición manual de horas, seleccione la opción de "olvido de pausa" en
  `selectMotivoEdicionManual` y verifique que `txtMotivoEdicionManual` queda con el texto
  predefinido esperado.
- [x] 3.2 Agregar un caso que, tras autocompletar con el select, edite manualmente el texto del
  textarea y verifique que la edición se conserva (no se revierte ni se bloquea el campo).
- [x] 3.3 Agregar un caso que seleccione "Ninguno" con el textarea ya conteniendo texto escrito a
  mano y verifique que el textarea queda vacío.
- [x] 3.4 Agregar/confirmar un caso que guarde la edición manual de horas (botón
  `btn-guardar-horas-manual`) con un motivo originado por el select y verifique que el guardado
  sigue funcionando igual que con motivo tipeado a mano (sin romper el requisito existente de
  motivo obligatorio).
