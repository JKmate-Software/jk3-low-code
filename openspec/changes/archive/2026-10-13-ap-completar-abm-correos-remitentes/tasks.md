# Tasks

Formulario: `abm/correos_remitentes` (`formId` `111741708`). Mapeo completo de campos → controles en
`design.md` ("Mapeo campo → control"). Sin scripts de BD.

## 1. Contenedores

- [x] 1.1 Crear con `crear_control` (raíz, `tipoControl: "PANEL"`, `columnasBootstrap: "col-md-12"`) los paneles "Datos generales", "Servidor SMTP" y "Autenticación", en ese orden; anotar los `controlId` devueltos y verificar que la tool responde éxito para los tres

## 2. Controles de campo

- [x] 2.1 Crear con `crear_control` dentro del panel "Datos generales" los controles de `DESCRIPCION` (`REQUERIDO: 1`), `EMAIL_ORIGEN`, `ACTIVO`, `ENVIO_SMTP_HABILITADO`, `MOSTRAR_MSJ_ERROR_EMAIL`, `FILAS_PAGINACION` y `OBSERVACION`, con tipo, ancho y `propiedades` (`CAMPO`, `ID`, `LONGITUD`) según la tabla de `design.md`; verificar que cada llamada devuelve un `controlId`
- [x] 2.2 Crear con `crear_control` dentro del panel "Servidor SMTP" los controles de `SMTP_HOST`, `SMTP_PORT`, `SMTP_USUARIO`, `SMTP_USUARIO_PASSWORD` (`INPUT PASSWORD`), `SMTP_ENCRIP_SSL_TSL` (`PLACEHOLDER: "TLSv1"`), `REQUIERE_SSL` y `REQUIERE_TSL` según `design.md`; verificar que cada llamada devuelve un `controlId`
- [x] 2.3 Crear con `crear_control` dentro del panel "Autenticación" los controles de `SMTP_REQUIERE_AUTENT`, `SMTP_USUARIO_AUTENT` y `SMTP_PASSWORD_AUTENT` (`INPUT PASSWORD`) según `design.md`; verificar que cada llamada devuelve un `controlId`
- [x] 2.4 Llamar `compilar_y_previsualizar("111741708")`, esperar `exitoso: true` y releer en frío `form.json`: deben aparecer los 3 `PANEL` y los 17 controles con su `CAMPO`, y ninguno enlazado a `COD_CORREO`
- [x] 2.5 Releer en frío `form.html` y buscar cada `ID`: `SMTP_USUARIO_PASSWORD` y `SMTP_PASSWORD_AUTENT` como `type="password"`, los 6 indicadores como `type="checkbox"`, `OBSERVACION` como `<textarea>` y `DESCRIPCION` marcado como requerido

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): regenerar `playwright/formularios.json` según `playwright/README.md` ("Regenerar el manifiesto de formularios": consulta de solo lectura + `node playwright/scripts/generar-manifiesto.js --entorno DESARROLLO < filas.txt` + `node playwright/scripts/validar-manifiesto.js`), revisar que el diff agregue `correos_remitentes` (`111741708`) y correr `npm test -- -g "correos_remitentes"` según la toolchain de `playwright/README.md` (nunca `npm install` dentro de `playwright/`); verificar que el smoke genérico `playwright/specs/_smoke.spec.js` pasa. No hace falta un spec puntual: no hay solapas ni modales
- [x] 3.2 Testing con Claude in Chrome sobre DESARROLLO, solo con datos ficticios (nunca contraseñas reales): abrir `COD_CORREO = 2` y verificar que los valores coinciden con `CORREOS_REMITENTES` y que las contraseñas se ven enmascaradas; dar de alta un remitente de prueba (verificar `COD_CORREO` nuevo en la tabla con `firebird-lectura`); modificar su `SMTP_PORT` y destildar `ENVIO_SMTP_HABILITADO` (verificar por `SELECT` que se actualizó la misma fila y no se insertó otra); intentar grabar sin `DESCRIPCION` (verificar que no graba). Informar al desarrollador el `COD_CORREO` del registro de prueba para que decida si borrarlo
- [x] 3.3 Verificación manual: el desarrollador confirma con una captura (o una descripción explícita) que la distribución de los tres paneles se ve prolija en pantalla, un juicio visual que no cubren los puntos anteriores
