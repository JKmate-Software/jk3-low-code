# galerias_imagenes_mov/validacion-imagen Specification

## Purpose

Evitar que Fotos Galerías (`abm/galerias_imagenes_mov`, 1002011615) intente guardar una foto sin galería o
sin imagen subida, y avisar al usuario cuando la subida de la imagen falla.

## Requirements

### Requirement: Validar galería e imagen antes de guardar
`FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD` SHALL cancelar el guardado (devolver `false`) y
mostrar un mensaje con `BSAlert` cuando `select_galeria` no tiene una galería elegida (valor `0` o vacío) o
cuando `ruta_imagen` (campo `IMAGEN` de `GALERIA_IMAGENES_MOV`) está vacío. Si ambos tienen valor, el guardado
MUST continuar como hoy.

#### Scenario: Guardar sin subir la imagen
- **WHEN** el usuario elige una galería en `select_galeria`, no aprieta `btnSubir` (o la subida no terminó) y
  aprieta Guardar
- **THEN** `FORM_ONBEFOREINSERTRECORD` devuelve `false`, se muestra "Primero subí la imagen" y no se ejecuta
  `SIS_INSJK3_REGISTRO`

#### Scenario: Guardar sin elegir galería
- **WHEN** `select_galeria` vale `0` ("--- Seleccione un item ---") y el usuario aprieta Guardar
- **THEN** el guardado se cancela y se muestra un mensaje pidiendo elegir la galería

#### Scenario: Modificar una foto dejando la ruta vacía
- **WHEN** en modificación el usuario borra `ruta_imagen` y aprieta Guardar
- **THEN** `FORM_ONBEFOREUPDATERECORD` devuelve `false` y se muestra "Primero subí la imagen"

#### Scenario: Guardar con galería e imagen
- **WHEN** `select_galeria` tiene una galería (p. ej. 166) y `ruta_imagen` tiene la URL devuelta por la subida
- **THEN** el registro se guarda en `GALERIA_IMAGENES_MOV` sin mensajes

### Requirement: Subida de la imagen con estado y aviso de error
Al apretar `btnSubir`, `subirArchivo()` SHALL deshabilitar `btnSubir` y el botón Guardar del ABM
(`#boton-barra-guardar`) hasta que termine la llamada a `archivos/recibirarchivobase64`, y rehabilitarlos al
terminar, con éxito o con error. Si la llamada falla o la respuesta no trae `URL`, MUST mostrar un aviso con
`BSAlert` y no completar `ruta_imagen` ni `miniatura`.

#### Scenario: Subida exitosa
- **WHEN** el usuario elige un archivo en `inputFileToLoad` y aprieta `btnSubir`, y el servidor devuelve `URL`
- **THEN** `ruta_imagen` y `miniatura` quedan con esa URL y `btnSubir` y `#boton-barra-guardar` vuelven a
  estar habilitados

#### Scenario: Guardar durante la subida
- **WHEN** la subida está en curso
- **THEN** `#boton-barra-guardar` y `btnSubir` están deshabilitados

#### Scenario: Falla de la subida
- **WHEN** la llamada a `recibirarchivobase64` devuelve error, o responde sin `URL`
- **THEN** se muestra un aviso de que no se pudo subir la imagen, `ruta_imagen` no cambia y los botones se
  rehabilitan

#### Scenario: Subir sin elegir archivo
- **WHEN** el usuario aprieta `btnSubir` sin haber elegido un archivo en `inputFileToLoad`
- **THEN** se muestra un aviso pidiendo elegir la imagen y no se llama a `recibirarchivobase64`
