# carga-recorte-foto-perfil Specification

## Purpose

Permitir que el usuario actual suba una foto nueva de perfil, recortándola en un círculo 1:1 antes
de confirmar, y que esa foto quede persistida de verdad (no solo en memoria/preview).

## Requirements

### Requirement: Apertura del modal de carga y recorte
Al accionar el control `PERFIL_FOTO_AVATAR_WRAP` (evento `PERFIL_FOTO_CLICK`), el sistema SHALL
abrir la modal `PERFIL_MODAL_FOTO` con el `canvas` de recorte vacío y el control
`PERFIL_FOTO_ZOOM` deshabilitado hasta que se cargue una imagen. `PERFIL_FOTO_AVATAR_WRAP` sigue
siendo el contenedor único que renderiza el avatar vía `construirAvatarUsuario`; el click-handler
se conserva sobre ese mismo contenedor.

#### Scenario: Click en el avatar abre el modal
- **WHEN** el usuario hace click en `PERFIL_FOTO_AVATAR_WRAP`
- **THEN** se muestra la modal `PERFIL_MODAL_FOTO` con el canvas de recorte limpio

### Requirement: Carga y recorte circular 1:1 en memoria
Al elegir una imagen (evento `PERFIL_FOTO_INPUT_CHANGE` sobre `PERFIL_FOTO_INPUT`), el sistema
SHALL dibujarla en el `canvas` de recorte cubriendo siempre el cuadrado completo (cover-fit,
independiente de la proporción original), permitiendo ajustar zoom (`PERFIL_FOTO_ZOOM`, slider y
rueda del mouse) y arrastre dentro del cuadrado, sin enviar nada al servidor todavía.

#### Scenario: Cargar una imagen habilita el recorte
- **WHEN** el usuario elige un archivo de imagen válido desde `PERFIL_FOTO_INPUT`
- **THEN** la imagen se dibuja en el canvas cubriendo el cuadrado completo y el slider
  `PERFIL_FOTO_ZOOM` se habilita

#### Scenario: Archivo elegido no es una imagen
- **WHEN** el archivo elegido desde `PERFIL_FOTO_INPUT` no es de tipo imagen
- **THEN** el sistema muestra un error (`BSAlert`) y no modifica el estado de recorte vigente

### Requirement: Persistencia real al confirmar el recorte
Al confirmar (evento `PERFIL_FOTO_CONFIRMAR_CLICK`), el sistema SHALL exportar el recorte vigente
como imagen, subirla como archivo físico (`WebapiJKMT.llamada` al controlador `archivos`, método
`recibirarchivobase64` — mismo mecanismo que usa `detalleTicket` para adjuntos), y persistir la
ruta devuelta invocando `PROC_INS_FOTO_PERFIL_USUARIO` (vía `WebserviceJKMT.Ejecutar`) con el
`COD_USUARIO` del usuario actual. Recién al confirmarse la persistencia, el avatar en pantalla
SHALL actualizarse re-invocando `construirAvatarUsuario(3, rutaFotoNueva, nombreMostrar)` sobre
`PERFIL_FOTO_AVATAR_WRAP`, sin recargar el formulario.

#### Scenario: Confirmar un recorte válido
- **WHEN** el usuario confirma el recorte con una imagen ya cargada
- **THEN** la imagen recortada se sube a `archivos/recibirarchivobase64` (folder `"perfiles"`), la
  ruta resultante se guarda en `USUARIOS.FOTO_USUARIO` para ese usuario vía
  `PROC_INS_FOTO_PERFIL_USUARIO`, y el contenido de `PERFIL_FOTO_AVATAR_WRAP` se reemplaza por el
  HTML que devuelve `construirAvatarUsuario` con esa foto, sin recargar la página

#### Scenario: Confirmar sin haber cargado ninguna imagen
- **WHEN** el usuario acciona `PERFIL_FOTO_CONFIRMAR_CLICK` sin haber elegido ninguna imagen antes
- **THEN** el sistema muestra un error (`BSAlert`) y no invoca ningún webservice

### Requirement: Cancelar el modal sin persistir cambios
Al accionar `PERFIL_FOTO_CANCELAR_CLICK`, el sistema SHALL cerrar la modal sin invocar ningún
webservice y sin alterar el avatar mostrado en la pantalla principal.

#### Scenario: Cancelar con una imagen ya cargada en el recorte
- **WHEN** el usuario tiene una imagen cargada en el canvas de recorte y acciona "Cancelar"
- **THEN** la modal se cierra y el avatar de la pantalla principal queda exactamente como estaba
  antes de abrir el modal
