# prototipo-recorte-foto-perfil Specification

## Purpose

Prototipo descartable de carga y recorte circular (1:1) de foto de perfil, construido 100%
client-side en `abm/pruebaAdjuntos`, para validar la UX antes de llevarla a un formulario real.

## Requirements

### Requirement: Encabezado estándar de la pantalla de perfil
El formulario `abm/pruebaAdjuntos` SHALL mostrar un breadcrumb y un título "Perfil", con el mismo
estilo que el resto de los formularios del sistema.

#### Scenario: Carga inicial del formulario
- **WHEN** se abre `abm/pruebaAdjuntos`
- **THEN** se ve el breadcrumb y el título "Perfil" antes de cualquier otra opción

### Requirement: Opción "Foto de perfil" abre la modal de recorte
El formulario SHALL mostrar como primera opción visible un elemento "Foto de perfil" (icono/avatar
placeholder) que, al accionarlo (click/touch), abre una modal de recorte de imagen.

#### Scenario: Click en la opción abre la modal
- **WHEN** el usuario hace click/touch sobre "Foto de perfil"
- **THEN** se abre la modal de carga y recorte de foto de perfil

### Requirement: Carga y previsualización de imagen en la modal
La modal SHALL permitir elegir/cargar una imagen desde el dispositivo y mostrarla en una vista
previa con un cuadrado de encuadre y, superpuesto, un círculo que representa el recorte final del
avatar.

#### Scenario: Selección de archivo de imagen
- **WHEN** el usuario selecciona una imagen desde el selector de archivos de la modal
- **THEN** la imagen se muestra dentro del cuadrado de encuadre con el círculo de previsualización
  superpuesto

### Requirement: Ajuste de encuadre con arrastre y zoom
Dentro del cuadrado de encuadre, el usuario SHALL poder mover/arrastrar la imagen cargada y
ajustar su zoom, sin recargar la imagen.

#### Scenario: Arrastre de la imagen cargada
- **WHEN** el usuario arrastra la imagen dentro del cuadrado de encuadre
- **THEN** la posición de la imagen dentro del círculo de previsualización se actualiza en vivo

#### Scenario: Ajuste de zoom
- **WHEN** el usuario mueve el control deslizante de zoom
- **THEN** el tamaño de la imagen dentro del círculo de previsualización se actualiza en vivo

### Requirement: Recorte final cuadrado (1:1) calculado client-side
Al confirmar, el sistema SHALL calcular el recorte final como un cuadrado (proporción 1:1)
exclusivamente por JavaScript en el navegador, independientemente de las proporciones originales de
la imagen cargada, sin enviar la imagen a ningún webservice ni persistir nada en base de datos.

#### Scenario: Confirmar recorte de una imagen apaisada
- **WHEN** el usuario carga una imagen con proporción distinta a 1:1 y confirma el recorte
- **THEN** el resultado recortado es cuadrado (1:1) y se calcula enteramente en el navegador, sin
  ninguna llamada a `WebserviceJKMT.Ejecutar()` ni `WebapiJKMT.llamada()`

### Requirement: Preview del avatar actualizado tras confirmar
Al confirmar el recorte, el avatar de la pantalla principal SHALL actualizarse con la imagen
recortada en memoria (preview), sin ningún guardado en base de datos.

#### Scenario: Confirmar actualiza el avatar visible
- **WHEN** el usuario confirma el recorte en la modal
- **THEN** el avatar de "Foto de perfil" en la pantalla principal muestra la imagen recortada, y no
  se ejecuta ningún INSERT/UPDATE en base de datos

### Requirement: Panel de foto de perfil visible solo para administradores
El panel que contiene `#PERFIL_FOTO` en `abm/pruebaAdjuntos` SHALL mostrarse únicamente cuando
`_usuario.ES_ADMIN = 1`, y permanecer oculto para el resto de los usuarios.

#### Scenario: Usuario administrador ve el panel
- **WHEN** `_usuario.ES_ADMIN = 1` y se abre `abm/pruebaAdjuntos`
- **THEN** el panel que contiene `#PERFIL_FOTO` (opción "Foto de perfil") se muestra

#### Scenario: Usuario no administrador no ve el panel
- **WHEN** `_usuario.ES_ADMIN` es distinto de `1` y se abre `abm/pruebaAdjuntos`
- **THEN** el panel que contiene `#PERFIL_FOTO` permanece oculto

### Requirement: Panel de foto de perfil a ancho completo
El panel que contiene `#PERFIL_FOTO` SHALL ocupar el ancho completo del formulario
(`RESPONSIVE = col-12`).

#### Scenario: Ancho del panel de foto de perfil
- **WHEN** se renderiza `abm/pruebaAdjuntos` y el panel de `#PERFIL_FOTO` está visible
- **THEN** ese panel ocupa el 100% del ancho disponible (`col-12`)
