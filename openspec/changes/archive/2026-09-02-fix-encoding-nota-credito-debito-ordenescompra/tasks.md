## 1. Corregir literales en `PERFIL_ONSELECTITEM.js`

- [x] 1.1 En `eventos/1002011537-10020850-PERFIL_ONSELECTITEM.js`, reemplazar `'Nota de crÃ©dito'` → `'Nota de crédito'` en las líneas 272, 547, 557, 566 y 581 (`TIPO_COMPROBANTE` y `TIPO_COMPROBANTE_ENTRA`), y `'Nota de dÃ©bito'` → `'Nota de débito'` en las líneas 595 y 603, y verificar releyendo el archivo en frío que las 7 ocurrencias quedaron con `é` bien codificado y que no quedó ningún `Ã©` residual

## 2. Corregir literales en `FORM_SCRIPTS.js`

- [x] 2.1 En `eventos/1002011537-FORM_SCRIPTS.js`, reemplazar `'Nota de crÃ©dito'` → `'Nota de crédito'` (línea 201), `'Nota de dÃ©bito'` → `'Nota de débito'` (línea 202) y `"Formulario Nota de CrÃ©dito"` → `"Formulario Nota de Crédito"` (línea 329), y verificar releyendo el archivo en frío que las 3 ocurrencias quedaron corregidas y que la línea 356 (`"Formulario Nota de Débito"`, ya correcta) no se alteró
- [x] 2.2 Buscar en todo el archivo (y en el resto del formulario) la secuencia `Ã©` para confirmar que no queda ninguna ocurrencia mojibake fuera de las 10 ya identificadas

## 3. Compilar

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre el formulario y confirmar que compila sin errores (según AGENTS.md del formulario, editar un evento existente directo en `/eventos/*.js` no requiere tomar/enviar/liberar por VCS — solo recompilar)

## 4. Testing

**Testing automatizado (Playwright):** no existe hoy `playwright/specs/ordenescompra.spec.js`; no se justifica crearlo solo para este fix puntual de encoding (no hay comportamiento nuevo que cubrir). Si en un cambio futuro se crea ese spec por otro motivo, agregar ahí una aserción de texto sobre el título del formulario y los mensajes de cierre para NOTACREDITO/NOTADEBITO.

**Verificación manual** (no cubierto por automatización existente — requiere abrir el formulario real y leer texto renderizado):
- [x] 4.1 Abrir el ABM en modalidad `NOTACREDITO`: confirmar visualmente que el título del formulario dice "Formulario Nota de Crédito" (sin caracteres corruptos) y grabar una Nota de Crédito para confirmar que el mensaje de cierre y cualquier campo `TIPO_COMPROBANTE` mostrado quedan con "Nota de crédito" bien escrito — adjuntar captura
- [x] 4.2 Repetir el mismo chequeo en modalidad `NOTADEBITO` ("Nota de débito") — adjuntar captura

**Confirmación del desarrollador (2026-09-02):** "te confirmo que quedo bien" (dmedina@crearsa.com.ar), cubriendo ambas modalidades verificadas en 4.1 y 4.2.
