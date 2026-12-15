# Tasks

## 1. Completado común en FORM_SCRIPTS

- [x] 1.1 En `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js` agregar
  `obtenerLargosNroComprobante()` con la tabla de largos y la prioridad de ramas de la spec
  `ordenescompra/autocompletar-numero-comprobante` (`ORDENCOMPRA`/`NOTAPEDIDO` siempre 1-4-8). Verificar
  releyendo el archivo en frío que la función cubre las seis ramas y las dos familias de modalidades.
- [x] 1.2 Agregar `completarCerosNroComprobante(idCaja, campoLargo)` (blur que lee los largos dentro del
  manejador y completa solo valores `/^\d+$/` con largo ≤ destino) y registrarla para
  `NRO_COMPROBANTE_EMPRESA_NROTALONARIO`, `NRO_COMPROBANTE_PUNTO_NROTALONARIO` y
  `NRO_COMPROBANTE_VALOR_NROTALONARIO` en el lugar de los registros actuales (~124-158), antes del bloque
  `PRJ_PARAGUAY`. Verificar con relectura en frío que el registro queda antes del bloque de Paraguay.
- [x] 1.3 Comentar (con fecha, sin firma) los blur de `PRJ_PLENITUD` y las tres llamadas a
  `completarCerosHonduras` (y la función), sin tocar `esComprobanteProveedorHonduras` ni
  `armarNroComprobanteHonduras`. Verificar con Grep que no queda otro `.blur` activo sobre esas tres
  cajas salvo el común y el de Paraguay.
- [x] 1.4 En el bloque `PRJ_PARAGUAY` (~3893) sacar el `padStart(7)` del blur del número y dejar solo la
  llamada a `validarCompParaguay()`. Verificar con relectura en frío.
- [x] 1.5 Escribir el archivo completo y compararlo en frío contra el original (cantidad de líneas y
  funciones intactas fuera de los bloques tocados), según "Escritura sobre el VFS" de `CLAUDE.md`.

## 2. maxlength en FORM_ONLOAD

- [x] 2.1 En `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_ONLOAD.js`, después de
  `inicializarFormulario()`, subir el `maxlength` de cada caja al largo destino de
  `obtenerLargosNroComprobante()` cuando lo supere (nunca bajarlo). Verificar con relectura en frío.

## 3. Compilación y verificación

- [x] 3.1 `compilar_y_previsualizar` (1002011537) con `exitoso: true`; releer en frío `form.html` y
  confirmar que `NRO_COMPROBANTE_*_NROTALONARIO` siguen como `<input>` y que el JS compilado contiene
  `completarCerosNroComprobante`. (Nota de implementación: `form.html` y `form.json` no traen el JS de
  eventos; se verificó releyendo `eventos/*.js` después de compilar.)

## 4. Testing

- [x] 4.1 **Testing automatizado (Playwright)**: `ordenescompra` ya está en `playwright/formularios.json`;
  correr `npm test -- -g "ordenescompra"` (smoke genérico, sin spec nuevo) y confirmar verde.
- [x] 4.2 **Testing con Claude in Chrome**: en DESARROLLO, abrir el formulario en
  `MODALIDAD=FACTURACIONPROVEEDORES` y en `MODALIDAD=ORDENCOMPRA`; cargar `1`, `5`, `123` y salir de
  cada caja, verificando los largos de la rama de la base. Para las otras ramas, forzar `_PRECOMPILADORES`
  desde la consola antes de salir de la caja y verificar los escenarios de Paraguay (3-3-7 y que se llama
  a `validarCompParaguay`), Santa Rosa ND (3-3-9), Ecuador (3-3-9, número de 9 admitido), Honduras FC
  (3-3-8) y NP (punto `0011`), Plenitud+Paraguay (1-4-8) y los casos sin cambios (`P`, vacío, valor más
  largo). Dejar captura o descripción de lo visto.

## Workflow follow-up

- Enviar el formulario a la central (`jkmate-form-checkout`) al terminar y archivar el change con
  `jkmate-archive`.
