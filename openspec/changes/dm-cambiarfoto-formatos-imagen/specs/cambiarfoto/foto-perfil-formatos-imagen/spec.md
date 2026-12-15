## Purpose

Define qué formatos de imagen acepta el formulario `abm/cambiarfoto` para la foto de perfil del cliente, cómo se
informan al usuario y qué pasa con un archivo no admitido, para que la foto guardada en `CLIENTES.FOTO` nunca se
pierda por un formato no contemplado.

## ADDED Requirements

### Requirement: Leyenda de formatos permitidos
El HTMLBOX `CONTROL_FORM_10001873` SHALL mostrar, junto a la opción "Elegir imagen existente", la leyenda
"Formatos permitidos: PNG, JPG o BMP".

#### Scenario: El usuario ve los formatos antes de elegir
- **WHEN** el usuario abre el formulario `abm/cambiarfoto`
- **THEN** debajo de "Elegir imagen existente" se ve el texto "Formatos permitidos: PNG, JPG o BMP"
- **AND** la opción dice "Elegir imagen existente" (sin el error de tipeo "Eliger")

### Requirement: Selector restringido a los formatos permitidos
El `input#fotoarchivo` SHALL declarar `accept=".png,.jpg,.jpeg,.bmp"`.

#### Scenario: El selector de archivos filtra por tipo
- **WHEN** el usuario hace clic en "Elegir imagen existente"
- **THEN** el diálogo del navegador ofrece por defecto solo archivos `.png`, `.jpg`, `.jpeg` y `.bmp`

### Requirement: Guardado de imágenes PNG, JPG y BMP
El handler `$("#fotoarchivo").change` SHALL enviar a `SetFotoCliente` (`PROC_SET_FOTO_CLIENTE`) el contenido
base64 de la imagen elegida cuando su tipo sea PNG, JPEG o BMP, sin importar el prefijo del dataURL.

#### Scenario: Se sube un JPG
- **WHEN** el usuario elige un archivo `.jpg` válido
- **THEN** se llama a `SetFotoCliente` con `FOTO` igual al base64 del archivo (no vacío ni `undefined`)
- **AND** `#fotoperfil` muestra la imagen nueva al recargarse con `getfotocliente`

#### Scenario: Se sube un PNG
- **WHEN** el usuario elige un archivo `.png` válido
- **THEN** se guarda y se muestra igual que antes de este cambio

#### Scenario: Se sube un BMP
- **WHEN** el usuario elige un archivo `.bmp` válido
- **THEN** se llama a `SetFotoCliente` con el base64 del archivo y `#fotoperfil` muestra la imagen nueva

### Requirement: Rechazo de formatos no admitidos
Si el archivo elegido en `input#fotoarchivo` no es PNG, JPEG ni BMP, el formulario SHALL mostrar un mensaje con
`BSAlert` que indique los formatos permitidos y MUST NOT llamar a `SetFotoCliente`.

#### Scenario: Se elige un archivo de otro tipo
- **WHEN** el usuario cambia el filtro del diálogo y elige un `.gif`, `.webp`, `.pdf` u otro archivo no admitido
- **THEN** aparece un `BSAlert` con el texto "Formato no permitido. Formatos permitidos: PNG, JPG o BMP"
- **AND** no se llama a `SetFotoCliente` y la foto actual en `CLIENTES.FOTO` no cambia

### Requirement: Nunca se envía una foto vacía
`$("#fotoarchivo").change` y `guardarfoto()` MUST NOT llamar a `SetFotoCliente` si el base64 obtenido está vacío.

#### Scenario: No se pudo obtener el contenido de la imagen
- **WHEN** el base64 obtenido del dataURL queda vacío
- **THEN** no se llama a `SetFotoCliente` y la foto actual se mantiene

### Requirement: Indicador de espera mientras se guarda la foto
Mientras se procesa y guarda la foto (lectura del archivo, `SetFotoCliente` y recarga con `getfotocliente`), el
formulario SHALL mostrar el control "Pantalla de cargando" (`COD_TIPO_CONTROL` 38) del formulario `abm/cambiarfoto`
y SHALL ocultarlo al terminar, tanto si sale bien como si falla.

#### Scenario: Se sube una imagen válida
- **WHEN** el usuario elige un PNG, JPG o BMP válido
- **THEN** aparece la pantalla de cargando hasta que `#fotoperfil` muestra la foto nueva, y después desaparece

#### Scenario: Se guarda una foto de la cámara
- **WHEN** el usuario presiona "Listo" después de tomar la foto
- **THEN** aparece la pantalla de cargando hasta que la foto nueva se muestra, y después desaparece

#### Scenario: El guardado falla o la imagen queda vacía
- **WHEN** `SetFotoCliente` o `getfotocliente` devuelven error, o el base64 queda vacío
- **THEN** la pantalla de cargando se oculta y el usuario puede seguir usando el formulario

#### Scenario: Se elige un formato no admitido
- **WHEN** el archivo elegido no es PNG, JPG ni BMP
- **THEN** no aparece la pantalla de cargando, solo el `BSAlert`

### Requirement: Captura de cámara guardada como PNG
La captura de la cámara (`screenshotButton.onclick` en `CONTROL_FORM_10001875`) SHALL generarse como
`image/png`, y `guardarfoto()` SHALL enviar su base64 a `SetFotoCliente`.

#### Scenario: Se guarda una foto tomada con la cámara
- **WHEN** el usuario abre "Cámara", toma la foto y presiona "Listo"
- **THEN** se llama a `SetFotoCliente` con el base64 PNG de la captura (no vacío)
- **AND** `#fotoperfil` muestra la foto nueva
