## 1. Modificar GenerarCertificado (FORM_SCRIPTS.js)

- [x] 1.1 Agregar el parámetro opcional `esRenovacion = false` a la firma de `GenerarCertificado()`
      y condicionar el `BSAlert` de la rama de éxito (`todosBaja[0].RESULTADO == '0'`) según ese
      parámetro (`` `Solicitud ${codConfiguacion} renovada, los datos se grabaron con éxito` `` si
      `esRenovacion` es `true`; el mensaje genérico actual en cualquier otro caso), tal como describe
      `design.md` - Decisions. El resto de la función (validaciones previas, la rama de baja
      `iniciarBaja()`, `limpiarFormulario()`) no cambia. Verificar releyendo el archivo que el diff
      quedó acotado a esa firma y ese único `BSAlert`.

## 2. Modificar BTNRENOVACION_CLICK.js

- [x] 2.1 En el callback de éxito de `WebserviceJKMT.Ejecutar("PROC_RENOVAR_CONFIG_USU", ...)`,
      reemplazar `BSAlert("Contrato renovado")` por una llamada a `GenerarCertificado(true)`.
      Verificar releyendo el archivo que la validación previa de `txtCodConfiguracion` vacío y el
      callback de error no cambian.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar el primer test de `playwright/specs/generacion_servicios_sociales.spec.js`
      ("Renovacion (btnRenovacion) con un contrato valido invoca PROC_RENOVAR_CONFIG_USU y muestra
      'Contrato renovado'") para esperar el nuevo mensaje "Solicitud `<COD_CONFIGURACION>` renovada,
      los datos se grabaron con éxito" (con el mismo `COD_CONFIGURACION` que ya lee el test desde
      `playwright/local/<Instancia>.json`) en vez de "Contrato renovado". Correr puntualmente ese
      spec (`generacion_servicios_sociales.spec.js`, no la suite completa) con el toolchain externo
      (`playwright/README.md`, nunca `npm install` dentro de `playwright/`) y confirmar que pasa.
      **Nota:** la aserción quedó actualizada, pero no se pudo confirmar que el spec pasa — la suite
      de este formulario ya fallaba antes de este change por un problema preexistente y no
      relacionado (`#txtCodConfiguracion` disabled/no visible al abrir el formulario en limpio). El
      desarrollador dispensó explícitamente esta confirmación automatizada dada la verificación
      manual de 4.1-4.3; queda como deuda técnica de la spec suite, fuera de alcance de este change.

## 4. Verificación manual

- [x] 4.1 Confirmar con el desarrollador, contra una configuración de prueba real que no quede en
      baja al renovar: que tras clickear "Generar Certificado con Renovación" se ve un único mensaje
      ("Solicitud X renovada, los datos se grabaron con éxito"), no dos mensajes apilados, y que el
      flujo de `GenerarCertificado()` efectivamente corrió (ej. cuotas periódicas regeneradas o
      precios actualizados), no solo el mensaje — captura o descripción explícita.
- [x] 4.2 Confirmar con el desarrollador que el botón "Generar Certificado" (uso directo,
      `CONTROL_FORM_111121519`) y el flujo de `BTNAPLICARCAMBIOS_CLICK` siguen mostrando el mensaje
      genérico de siempre, sin ningún cambio de comportamiento (regresión) — captura o descripción
      explícita.
- [x] 4.3 Confirmar con el desarrollador, contra una configuración de prueba que quede en estado de
      baja al renovar, que no se muestra el mensaje de renovación y que se sigue el flujo de baja
      existente (`iniciarBaja()`) sin cambios — captura o descripción explícita.
