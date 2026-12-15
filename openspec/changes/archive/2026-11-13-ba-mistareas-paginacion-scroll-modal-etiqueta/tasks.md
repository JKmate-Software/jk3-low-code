## 1. Scroll contenido

- [x] 1.1 Fijar `.dataTables_scrollBody` de esa grilla con `height: 50vh !important` (vía la
      propiedad de estilo del control correspondiente, con `modificar_control`), y verificar en
      `form.html`/`form.json` (lectura fresca tras `compilar_y_previsualizar`) que el estilo quedó
      aplicado. Implementado con `crear_control` (HTMLBOX nuevo, ID `CONTROL_FORM_170772692`) dentro
      del panel de `#modal-select-etiqueta`, no `modificar_control`: no existe una propiedad de
      estilo libre en el esquema de propiedades (solo `CLASE`), y el patrón ya establecido en este
      formulario para reglas CSS acotadas a un control puntual es un HTMLBOX con `<style>` (ver
      `CONTROL_FORM_170772609`).

## 2. Compilación y verificación

- [x] 2.1 Ejecutar `compilar_y_previsualizar` tras la tanda de cambios anterior y confirmar
      `exitoso: true`. (`compiladoExitosamente: true`)
- [x] 2.2 Releer `form.json`/`form.html` buscando puntualmente el control de
      `#modal-select-etiqueta` (sin listar el árbol completo) y confirmar la altura fija de
      `.dataTables_scrollBody`. Confirmado en `form.html` líneas 1933-1939.

## 3. Testing

- [x] 3.1 Verificación manual: abrir `#modal-select-etiqueta` y confirmar que el scroll queda
      contenido dentro de `.dataTables_scrollBody` sin que el modal completo crezca — requiere
      confirmación del desarrollador (captura o descripción explícita de lo visto). Confirmado por
      el desarrollador (2026-11-13).
