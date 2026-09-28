## 1. Implementación

- [x] 1.1 En `JK3-ADA/Forms/1002011527-telecobranzas/eventos/1002011527-FORM_SCRIPTS.js`, dentro
  del bloque `if (resultados[0].TELEFONO_LABORAL) { ... }` del callback del webservice
  `getClientesXCodigo`, agregar la concatenación de `resultados[0].NOMBRE_REFERENCIA_TEL` al valor
  que se setea en `TelefonoLaboralClienteGestionado`: si `resultados[0].NOMBRE_REFERENCIA_TEL`
  tiene valor, agregar `" - " + resultados[0].NOMBRE_REFERENCIA_TEL.toString()` al final de
  `telefonoLaboral` antes de `.val(telefonoLaboral)`. No tocar la rama
  `if (existePrecompilador("PRJ_ECUADOR"))` (líneas siguientes, mismo callback). Es edición directa
  del `.js` de un evento ya existente — no usar `crear_evento_control`/`crear_evento_formulario`.
  Verificar guardando el archivo y confirmando que el bloque quedó como se espera con una lectura
  del archivo.
- [x] 1.2 Llamar a `compilar_y_previsualizar` sobre el formulario `1002011527` y esperar
  `exitoso: true` antes de dar el cambio por aplicado — aunque sea edición de un evento ya
  existente, el guardado del `.js` por sí solo no actualiza la vista previa/ejecución real (ver
  precedente confirmado en el change `dm-crm-paso3-gate-buscar-cliente-blur`).

## 2. Testing automatizado (Playwright)

- [x] 2.1 Crear o actualizar `playwright/specs/telecobranzas.spec.js` con un caso que abra el ABM de
  Telecobranzas, gestione un cliente de prueba cuyo `NOMBRE_REFERENCIA_TEL` tenga valor conocido, y
  verifique que `#TelefonoLaboralClienteGestionado` muestra `"<característica><número> -
  <NOMBRE_REFERENCIA_TEL>"`.
- [x] 2.2 Sumar al mismo spec un caso con un cliente cuyo `NOMBRE_REFERENCIA_TEL` sea nulo/vacío y
  verificar que `#TelefonoLaboralClienteGestionado` muestra solo característica+número, sin `" - "`
  colgando.

## 3. Verificación manual

- [x] 3.1 Con el formulario compilado, gestionar en el ABM real un cliente con
  `NOMBRE_REFERENCIA_TEL` cargado y confirmar visualmente (captura) que "Teléfono 3" concatena el
  nombre con el separador `" - "` — cubre el caso visual que Playwright no valida (aspecto real del
  campo, no solo su `value`). Requiere confirmación explícita del desarrollador.
