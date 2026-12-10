# Preferencias de reportes Stimulsoft JK3

Reglas de diseño propias de este proyecto para los Reportes Web (Stimulsoft 2020, JSON en
`REPORTES_WEB.REPORTE`, editado con `obtener_json_reporte` / `modificar_json_reporte`). Se aplican
siempre que se trabaja sobre un reporte: analizarlo, modificarlo, crearlo o clonarlo.

**Qué no está acá** (no se duplica; consultarlo en su fuente):

- Estructura del JSON, bandas, bindings y flujo de edición → skill `editar_json_reporte.md` (en
  `skills/` de cualquier formulario montado).
- Reglas de formularios → `preferencias-formularios.md`.

**Formato de cada regla:** el mismo de `preferencias-formularios.md` (Regla / Por qué / Ejemplo
real / Excepción / Cómo verificar / Alcance). Prefijo de área: `REP`. Los números no se
reutilizan: una regla dada de baja queda tachada con su motivo.

## Textos

### REP-01 — Los campos de datos no se cortan en el PDF
- Regla: todo `StiText` con datos de largo variable (domicilios, nombres, conceptos,
  observaciones, descripciones) tiene que poder mostrarse completo en el PDF: con ajuste de línea
  (`TextOptions.WordWrap: true`) y `CanGrow: true`, o con `ShrinkFontToFit` si no hay lugar para
  crecer. Al trabajar sobre cualquier reporte, aunque el pedido sea otro, se revisan sus campos y
  se señalan los que están en riesgo en una tabla (campo, dato, tamaño, WordWrap/CanGrow) con el
  arreglo propuesto. No se cambian sin ok del desarrollador.
- Por qué: el visor de Stimulsoft 2020 es HTML y deja ver el texto que sobra del rectángulo del
  campo, pero el PDF lo recorta al `ClientRectangle`. Además el PDF mide el texto distinto que el
  navegador: algo que en pantalla entra justo puede pasar a dos renglones en el PDF. El resultado
  es "en la vista previa se ve bien, en el PDF se corta".
- Ejemplo real: `reporteReciboCaja` (COD_REPORTE_WEB 1117494). El domicilio del cliente (`Text79`,
  `CLI_DOMICILIO`) tenía WordWrap pero no `CanGrow`, con 0,4 cm de alto (un renglón en Arial 8):
  se cortaba en el PDF. Se corrigió el 2026-12-10 metiendo la etiqueta y el dato en un `StiPanel`
  (`PanelDomicilioCliente`) con `CanGrow`, con el dato también en `CanGrow`, y agrandando 0,4 cm el
  recuadro del bloque del cliente.
- Excepción: campos de largo acotado y conocido (fechas, números de comprobante, importes,
  códigos) cuyo ancho alcanza para el valor máximo.
- Cómo verificar: en el JSON, para cada `StiText` con `{DATASET.CAMPO}` en `Text.Value`:
  - Alto de un renglón (~0,4 cm con fuente 8) sin `CanGrow: true`, tenga o no WordWrap: el PDF
    corta lo que no entra en el primer renglón.
  - Sin WordWrap y angosto para el contenido esperado: el PDF corta a lo ancho.
  - Con `CanGrow`, revisar el entorno:
    - Lo de abajo se corre solo si se solapa horizontalmente con el campo que crece (ShiftMode).
      Si la etiqueta de la fila de abajo no se solapa, queda desfasada de su dato: agrupar
      etiqueta y dato en un `StiPanel` con `CanGrow`.
    - Un `StiRectanglePrimitive` es un marco fijo y no crece: dejarle margen o agrandarlo.
  - Confirmar siempre imprimiendo a PDF un caso con el dato largo, no solo con el visor.
- Alcance: proyecto
