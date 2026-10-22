## 1. Base de datos

- [x] 1.1 Escribir el script en
      `db-scripts/ingreso_reclamo/pendientes/agregar-observaciones-a-tipo-cat-mensaje.sql` con el
      `ALTER PROCEDURE PROC_GET_TIPO_CAT_MENSAJE_X_COD` que agrega `OBSERVACIONES` (`BLOB SUB_TYPE 1`,
      mismo tipo que la columna en `TIPOS_CATEGORIAS_MENSAJES`) al `SELECT`, al `GROUP BY`, a la
      cláusula `RETURNS` y al `INTO`, preservando intacto el resto de la definición (parámetro de
      entrada `COD_TIPO_CAT_MENSAJE_ENTRADA INTEGER`, columnas de salida ya existentes
      `COD_TIPO_CATEGORIA_MENSAJE INTEGER`, `DESCRIPCION VARCHAR(50)`, `ICONO VARCHAR(300)`, mismo
      cuerpo/join contra `CAT_MENSAJE`/`CAT_MENSAJE_ORIGENES_MENSAJES`, mismo filtro por
      `COD_ORIGEN_MENSAJE`).
- [x] 1.2 Mostrarle el script completo al desarrollador y esperar confirmación explícita antes de
      ejecutarlo — no ejecutar el `ALTER PROCEDURE` sin esa confirmación.
- [x] 1.3 Tras la confirmación: si el agente puede ejecutarlo (`query_database`), ejecutarlo y mover
      el archivo a `db-scripts/ingreso_reclamo/aplicados/` con prefijo `AAAAMMDD-`. Si no puede,
      esperar a que el desarrollador confirme haberlo aplicado él mismo antes de mover el archivo.

## 2. Formulario — evento FORM_SCRIPTS

- [x] 2.1 Editar directamente `eventos/1002011566-FORM_SCRIPTS.js` (evento `FORM_SCRIPTS` ya
      existente, no requiere tool de estructura) en la función `crearListadoTiposReclamos`:
      reemplazar la concatenación directa de `resultados[i].OBSERVACIONES` por
      `let obs = resultados[i].OBSERVACIONES || '';` y usar `obs` en el HTML de la tarjeta — mismo
      patrón que ya usan `crearListadoCategoriasReclamos`/`crearListadoSubCategoriasReclamos` en el
      mismo archivo.
- [x] 2.2 `compilar_y_previsualizar` sobre el formulario `1002011566` y verificar en frío (releyendo
      `form.html`, no confiando en el estado previo) que el cambio de JS quedó reflejado.

## 3. Verificación manual

- [x] 3.1 Cargar el asistente de `abm/ingreso_reclamo` con los tipos actuales (los 3 tienen
      `OBSERVACIONES` en `null` hoy) y confirmar que ninguna tarjeta de tipo muestra `"undefined"` ni
      ningún otro texto espurio en el lugar de `OBSERVACIONES`.
- [x] 3.2 Con la colaboración del desarrollador, cargar temporalmente un valor de prueba en
      `OBSERVACIONES` para un tipo, confirmar que ese texto se muestra en su tarjeta, y revertir el
      valor de prueba al terminar.

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/ingreso_reclamo.spec.js` (ya existe), agregar un caso que cargue el
      asistente y verifique que ninguna tarjeta de tipo contiene el texto literal `"undefined"`.
