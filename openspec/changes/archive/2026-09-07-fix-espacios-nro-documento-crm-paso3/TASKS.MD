## 1. Sanitizar el input al tipear/pegar

- [x] 1.1 En `JK3-ADA/Forms/1002011661-crm_paso3/eventos/1002011661-FORM_SCRIPTS.js`, en el
      template del input `NRO_DOCUMENTO${i}` (~línea 2472), agregar un handler `oninput` que
      elimine cualquier espacio en blanco del valor tipeado/pegado (`this.value =
      this.value.replace(/\s/g, '')`). Verificar tipeando y pegando un valor con espacios en
      el input renderizado: el resultado no contiene espacios.

## 2. Recortar el valor en las validaciones existentes

- [x] 2.1 En `guardarPersona()` (mismo archivo, ~líneas 790-807), cambiar las lecturas de
      `$("#NRO_DOCUMENTO" + i).val()` usadas en los chequeos de obligatoriedad para que
      comparen contra el valor con `.trim()` aplicado. Verificar que un valor de solo
      espacios dispare el mensaje "Debe ingresar nro de documento para cada persona." en vez
      de pasar la validación.
- [x] 2.2 En el bloque de detección de duplicados entre integrantes (mismo archivo, ~líneas
      816-827), aplicar `.trim()` tanto al array `arrNrosDocumentos` como al valor de
      `NRO_DOCUMENTO${i}` comparado. Verificar que dos integrantes con el mismo documento
      pero espacios perimetrales distintos disparen el mensaje de duplicado.

## 3. Enviar el valor recortado al guardar

- [x] 3.1 En el armado de `parametros` antes de invocar `ws_crm_agregar_beneficiario` (mismo
      archivo, ~línea 1267), asignar `parametros.NRO_DOCUMENTO` con el valor de
      `NRO_DOCUMENTO${i}` recortado (`.trim()`). Verificar con `Claude in Chrome` (o
      inspección de la llamada de red) que el payload enviado no trae espacios perimetrales.

## 4. Compilación

- [x] 4.1 Este change edita únicamente el `.js` de un evento ya existente
      (`FORM_SCRIPTS`), no toca `form.json`/`form.html` ni controles — no requiere
      `compilar_y_previsualizar` ni tools MCP de estructura.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear/actualizar `playwright/specs/crm_paso3.spec.js` con un caso que, en el paso
      de carga de un integrante/beneficiario, intente ingresar solo espacios en
      `NRO_DOCUMENTO0` y verifique que el input queda vacío y que al intentar guardar se
      muestra el mensaje "Debe ingresar nro de documento para cada persona.".
      **Nota:** el spec real (`crm_paso3.spec.js`) verifica el efecto observable (campo tratado
      como vacío, guardado bloqueado) en vez del string exacto — con `TIPO_DOCUMENTO`
      seleccionado, un chequeo preexistente y ajeno a este change (línea ~792 de
      `FORM_SCRIPTS.js`) dispara antes un mensaje distinto ("Por favor completar el tipo y el
      nro de documento si desea cargarlos."). Ver comentario en el test; convendría corregir el
      texto de `specs/crm_paso3/carga-nro-documento-integrante/spec.md` con
      `openspec-update-change` para que quede fiel a este comportamiento real.
- [x] 5.2 Sumar un caso en el mismo spec que cargue dos integrantes con el mismo número de
      documento (uno de ellos con espacios perimetrales antes del filtro, simulando pegado)
      y verifique que se muestra el mensaje de documento duplicado y no se guarda.
- [x] 5.3 Sumar un caso que cargue un integrante con un número de documento válido sin
      espacios y verifique que el guardado se completa normalmente (caso de no-regresión).
