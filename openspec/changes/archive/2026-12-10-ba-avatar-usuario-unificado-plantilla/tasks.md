## 1. Implementación de la función compartida

- [x] 1.1 Editar directamente `Plantillas/Portal de Tickets/plantilla.js` (evento/script ya
  existente) agregando la función `construirAvatarUsuario(tamano, fondo, nombreUsuario)`: detecta si
  `fondo` arranca con `#` (color) o no (imagen), aplica el color/imagen de fondo y muestra u oculta
  las iniciales según corresponda (derivándolas de `nombreUsuario` -- nombre completo, ej. "Bautista
  Rodriguez" -- con la función ya existente `toastNotifIniciales(nombre)`, sin reimplementar ese
  cálculo), y usa el color default `#3B82F6` cuando `fondo` viene vacío. Verificar leyendo el archivo
  editado y confirmando que la función está declarada junto al resto de funciones compartidas
  (`toastNotifIniciales`, `construirMensaje`, etc.), sin tocar ninguna función existente.
- [x] 1.2 Implementar los 3 tamaños predefinidos (`1` = 30px/12px, `2` = 38px/12px, `3` = 64px/22px)
  como constantes/mapa dentro de la función, calcados de los 3 usos de referencia. Verificar
  comparando los valores contra `170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` (render
  del chat, tamaño 2) y `170421180-pruebaAdjuntos/form.html` (`.perfil-foto-avatar-placeholder`,
  tamaño 3).

## 2. Compilación y verificación

- [x] 2.1 Ejecutar `compilar_y_previsualizar` sobre un formulario que cargue la Plantilla "Portal de
  Tickets" (ej. `misTareas` o `detalleTicket`) para regenerar `form.html` con el `plantilla.js`
  actualizado, y esperar `exitoso: true`.
- [x] 2.2 Releer en frío (lectura fresca, no releer estado previo) el `plantilla.js` compilado del
  formulario usado en 2.1, buscando la función `construirAvatarUsuario` por nombre, para confirmar
  que el cambio se propagó correctamente a la compilación.

## 3. Testing

**Testing automatizado (Playwright)**
- [x] 3.1 Crear `playwright/specs/plantilla-avatar-circular-compartido.spec.js`: loguear contra la
  instancia local, abrir un formulario que cargue la Plantilla "Portal de Tickets" (el mismo usado
  en 2.1), y mediante `page.evaluate` invocar `construirAvatarUsuario` en el contexto de la página
  pasando siempre nombre completo (ej. `"Juan Perez"`) como tercer parámetro, cubriendo los casos:
  color válido (`"#3B82F6"`), color con formato inválido (`"#asda"`), URL de imagen, y `fondo`
  vacío/`null` — asertando en cada caso el HTML devuelto (presencia/ausencia de iniciales `JP`
  derivadas correctamente del nombre completo, `background-color` vs. imagen de fondo, color
  default). Agregar un caso más que recorra los 3 tamaños (`1`/`2`/`3`) asertando diámetro y
  `font-size` exactos de cada uno.

**Verificación manual**
- [x] 3.2 Pedir al desarrollador que confirme visualmente (captura o descripción explícita) que los
  3 tamaños, comparados uno al lado del otro en el formulario de prueba de 2.1, coinciden
  pixel a pixel con los usos de referencia existentes (card kanban, chat de detalleTicket, perfil de
  pruebaAdjuntos) — el pixel-perfect no es verificable solo con aserciones de Playwright sobre
  estilos computados.
