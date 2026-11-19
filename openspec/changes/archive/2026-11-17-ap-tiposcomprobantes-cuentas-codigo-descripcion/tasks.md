## 1. Combos de cuenta

- [x] 1.1 `modificar_control` sobre `CONTROL_FORM_10084107` (`COD_CUENTA`, "Cuenta debe"): `CAMPO_DESC_DATASET = CODIGO_DESCRIPCION`. `DATASET` (`SELECT * FROM PROC_GET_CUENTAS_FONDOS`) y `CAMPO_CLAVE_DATASET` (`COD_CUENTA`) sin cambios. Verificación: respuesta exitosa de la tool.
- [x] 1.2 `modificar_control` sobre `CONTROL_FORM_10084109` (`COD_CUENTA_HABER`, "Cuenta haber"): mismo cambio que 1.1. Verificación: respuesta exitosa de la tool.
- [x] 1.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html` buscando `CONTROL_FORM_10084107` y `CONTROL_FORM_10084109`. Verificación: ambos con `CAMPO_DESC_DATASET: CODIGO_DESCRIPCION`, `CAMPO_CLAVE_DATASET: COD_CUENTA` y el DATASET (base64) sin cambios.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Correr el smoke genérico de `tipos_de_comprobantes` (ya está en `playwright/formularios.json`, sin spec puntual): `npm test -- -g "tipos_de_comprobantes"` desde el toolchain de `playwright/` (nunca `npm install` en `Z:`). Verificación: verde. Solo confirma que el formulario abre y sus controles responden; no valida el texto de los combos. Resultado (2026-11-17): falla solo por `pageerror: google is not defined`, error preexistente de la plataforma ajeno al formulario; ignorado por decisión de APELAEZ.

## 3. Verificación manual

- [x] 3.1 En DESARROLLO, abrir `tipos_de_comprobantes` y, en "Cuenta debe" y "Cuenta haber" de "Datos básicos", comprobar que las opciones se ven como "código, descripción" y que escribir parte de un código (p. ej. "11") y parte de un nombre encuentra la cuenta. Confirmación del desarrollador con captura.
- [x] 3.2 Abrir un tipo de comprobante existente con cuentas cargadas en los combos y en los buscadores de "Datos Adicionales": los cuatro muestran "código, descripción" de la cuenta correcta. Modificar una cuenta en cada combo, grabar y reabrir: se conserva la cuenta elegida. Confirmación del desarrollador.
