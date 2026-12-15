## 1. Relevamiento del estado real

- [x] 1.1 Tomar en inspección la Plantilla "Portal de Tickets" (`COD_PLANTILLA_JK3 170424`) y leer
      en `plantilla.js` la estructura real del mapeo valor → clase `badge-*` (nombre de
      función/objeto, puede diferir de lo documentado en changes archivados anteriores).
- [x] 1.2 Consultar `ESTADOS_RECLAMOS` y `RESULTADOS_RECLAMOS` (`query_database`) para obtener el
      listado completo y vigente de valores, incluyendo marcados inactivos/`ACTIVO = 0`.
- [x] 1.3 Comparar el listado de 1.2 contra el mapeo de 1.1: identificar valores sin clase `badge-*`
      asignada (altas) y entradas del mapeo para valores que ya no existen o no se usan ni activa ni
      históricamente (bajas).
- [x] 1.4 Localizar en `plantilla.css` la o las clases `badge-*` de bajo contraste (fondo muy claro)
      y la/s regla/s `:hover` que afectan a los badges.
- [x] 1.5 Documentar una tabla valor → clase `badge-*` propuesta (altas, bajas, y las clases
      existentes a las que se les corrige el contraste) y mostrarla al desarrollador para aprobación
      explícita antes de tocar código.

## 2. Aplicar el fix en la Plantilla

- [x] 2.1 En `plantilla.js`, agregar las entradas de mapeo para los valores sin badge (según 1.5),
      usando `crear_evento_control`/edición del evento ya existente según corresponda.
- [x] 2.2 En `plantilla.js`, quitar las entradas de mapeo correspondientes a valores dados de baja
      en 1.5.
- [x] 2.3 En `plantilla.css`, corregir el color de fondo de las clases `badge-*` de bajo contraste
      identificadas en 1.4/1.5.
- [x] 2.4 En `plantilla.css`, eliminar la/s regla/s `:hover` localizadas en 1.4.
- [x] 2.5 Compilar con `compilar_y_previsualizar` y releer en frío el `form.json`/`form.html` de la
      Plantilla (buscando el `ID` puntual tocado) para confirmar que el cambio quedó persistido.

## 3. Verificación de consumidores

- [x] 3.1 Verificar visualmente `misTicketsInterno` (badge de bandeja) tras el fix de contraste.
- [x] 3.2 Verificar visualmente `misTareas` y `agendaEventoTickets`.
- [x] 3.3 Si alguno de 3.1/3.2 muestra una regresión o requiere ajuste propio, documentarlo y
      resolverlo puntualmente (no se espera cambio de código en estos formularios salvo hallazgo).

## 4. Verificación final

- [x] 4.1 Confirmar manualmente (con captura) que los badges de cada valor relevado en 1.2 se ven
      con clase/color asignado y sin efecto `:hover`.

### Testing automatizado (Playwright)
- [x] 4.2 Actualizar o crear `playwright/specs/misTicketsInterno.spec.js` con un caso que recorra
      tickets de distintos valores y verifique que cada badge tiene una clase `badge-*` asignada (no
      el fallback `_default`), cubriendo al menos un valor legacy si existe un ticket de prueba con
      ese valor en el entorno de testing.

### Verificación manual
- [x] 4.3 El desarrollador confirma manualmente (con captura) que ningún badge resulta de difícil
      lectura y que el `:hover` fue efectivamente removido.
