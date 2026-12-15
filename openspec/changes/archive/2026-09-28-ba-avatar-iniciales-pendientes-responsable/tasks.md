## 1. Implementación JS del evento existente

- [x] 1.1 En `eventos/170421174-FORM_SCRIPTS.js` de `abm/dashboardTicketsInterno`, agregar la
      función `getIniciales(nombre)` (copiando el criterio de `getIniciales()` de
      `eventos/170421183-FORM_SCRIPTS.js` de `abm/misTareas`, línea ~234): primera letra de las
      primeras dos palabras en mayúscula; primeras 2 letras si el nombre tiene una sola palabra;
      `"-"` si no hay responsable o el nombre es "sin asignar". Verificar con casos manuales
      (`"Juan Perez"` -> `"JP"`, `"Admin"` -> `"AD"`, vacío/"sin asignar" -> `"-"`).
- [x] 1.2 En la misma función `pendientesPorResponsable(datos)` (~línea 123), reemplazar el `div`
      de color de 10x10px por un avatar circular `.rounded-circle` (~30-38px), con
      `background-color: item.COLOR_PERFIL_JK` (fallback `#3B82F6` si es nulo/vacío), texto
      blanco y negrita, mostrando `getIniciales(item.RESPONSABLE)`; mantener sin cambios el resto
      de la fila (nombre, cantidad, botón "Ver"). Verificar leyendo el diff del archivo y
      confirmando que no se tocó ninguna otra sección del dashboard.
- [x] 1.3 Correr `compilar_y_previsualizar` sobre `170421174-dashboardTicketsInterno` y esperar
      `exitoso: true`.
- [x] 1.4 Releer en frío `form.html` de `170421174-dashboardTicketsInterno` (buscando el marcado
      de la sección "Pendientes por responsable", no listando el árbol completo) para confirmar
      que el avatar circular quedó reflejado tras la compilación.

## 2. Testing

- [x] 2.1 Verificación manual: abrir `abm/dashboardTicketsInterno` con datos reales/de prueba que
      incluyan al menos un responsable con `COLOR_PERFIL_JK` definido y uno sin asignar, y
      confirmar visualmente (captura) que la sección "Pendientes por responsable" muestra avatares
      circulares con las iniciales correctas y los colores esperados, sin alterar el resto de la
      fila. Requiere confirmación explícita del desarrollador.
