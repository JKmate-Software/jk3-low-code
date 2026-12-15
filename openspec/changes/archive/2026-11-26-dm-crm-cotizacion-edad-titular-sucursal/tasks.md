## 1. Configuración (BD e IDE)

- [x] 1.1 Aplicar `db-scripts/crm_cotizacion_productos/pendientes/dm-crm-edad-titular-01-macro-crmedadtit.sql`
  (INSERT idempotente de la macro `CRMEDADTIT`, Entero, 18). Se aplica en DESARROLLO con la confirmación del
  programador (flujo `jkmate-apply`). Verificar con
  `SELECT MACRO, TIPO_DATO, VALOR_ENTERO FROM CONFIGURACION_GENERAL WHERE MACRO = 'CRMEDADTIT'` (una fila, 18).
- [x] 1.2 El desarrollador carga desde el IDE JK3 el requisito tipo Macro `CRMEDADTIT` del formulario
  `abm/crm_cotizacion_productos` (proceso 111741626). Verificar con
  `SELECT * FROM PROC_SIST_REQUISITOS WHERE COD_PROCESO_SISTEMA = 111741626 AND NOMBRE = 'CRMEDADTIT'`: tiene que
  aparecer con `ACTIVO = 1`.

## 2. Validaciones en FORM_SCRIPTS.js

- [x] 2.1 En `eventos/111741626-FORM_SCRIPTS.js`, `validarDatosCotizacion()`: con `PRJ_ROVIEDO` activo, después de
  la validación de modalidad, si `$("#selSucursal").val()` es `null` o `""` → `BSAlert("Seleccione una sucursal.")` y
  `return false`. Verificar releyendo el archivo en frío y comparándolo con el original (sin perder código).
- [x] 2.2 En la misma función, para todos los clientes, agregar la validación de edad del titular según design.md:
  lectura defensiva de `requisitos.CRMEDADTIT[0].VALOR_ENTERO`; si N > 0 y la edad del primer `.integrante` (vacía o
  `NaN` cuenta como no válida) es menor que N → `BSAlert("El titular no puede ser menor de " + N + " años.")` y
  `return false`. Va antes de la regla de 65 años de ROVIEDO. Verificar releyendo el archivo en frío.
- [x] 2.3 En `cotizar()`, cambiar los tres armados de `COD_SUCURSAL` (`ws_crm_listar_planes` y los dos
  `ws_crm_cotizar`) para que `null` o `""` se envíen como `undefined`. Verificar con grep que no quede
  `$("#selSucursal").val() == "") ?` sin contemplar `null`.
- [x] 2.4 Correr `compilar_y_previsualizar` (`jk3-DESARROLLO`) y esperar `exitoso: true`.

## 3. Testing

- [x] 3.1 ~~Testing automatizado (Playwright): `abm/crm_cotizacion_productos` ya está en `playwright/formularios.json`
  y lo cubre el smoke genérico, sin spec nuevo. Correr `npm test -- -g "crm_cotizacion_productos"` (toolchain aparte,
  ver `playwright/README.md`) y confirmar que pasa.~~
  **Anulada por el desarrollador (2026-11-26).** Corrido con `--project=DESARROLLO`: el smoke genérico falla al cargar
  con `No se encontró el contenedor: divShowStep` (`crearStepperConfigurado` en `inicializarValores`), código que
  este change no toca (misma falla que en `2026-11-19-dm-crm-cotizacion-saltear-adicionales`); el spec puntual pasa.
- [x] 3.2 **Verificado por el desarrollador (2026-11-26).** Verificación manual (requiere confirmación del desarrollador, de ser posible con captura), porque el smoke
  no ejerce el flujo de cotizar:
  - Titular con 17 años → aparece el aviso "El titular no puede ser menor de 18 años." y no se cotiza.
  - Titular con 18 años → se cotiza normalmente.
  - Titular con 40 años y segundo integrante con 10 → se cotiza.
  - Macro `CRMEDADTIT` en 0 → se cotiza con un titular de 17 años (después volver a dejarla en 18).
  - Con `PRJ_ROVIEDO` y sin sucursal → aparece el aviso "Seleccione una sucursal." y no sale el error "Input string".
  - Sin `PRJ_ROVIEDO` → se cotiza sin pedir sucursal.
