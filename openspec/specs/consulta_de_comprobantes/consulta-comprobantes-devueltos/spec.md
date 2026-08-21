# consulta-comprobantes-devueltos Specification

## Purpose

Permite a los operadores actualizar manualmente la grilla de comprobantes devueltos del formulario Consulta de Comprobantes con un solo clic, sin recargar el formulario completo ni disparar acciones que reenvíen comprobantes a la cola.

## Requirements

### Requirement: Botón de refresco de la grilla de devueltos
El formulario Consulta de Comprobantes SHALL exponer un control `BUTTON` dentro del contenedor "Devueltos", ubicado arriba de la grilla `G_DEVUELTOS2` y con un ancho de un tercio de pantalla, cuyo único efecto sea repoblar la grilla `G_DEVUELTOS2` con los datos actuales.

#### Scenario: El botón está visible arriba de la grilla, ocupando un tercio de pantalla
- **WHEN** el usuario abre el formulario Consulta de Comprobantes y se posiciona en el contenedor "Devueltos"
- **THEN** el botón de refresco aparece visible arriba de la grilla `G_DEVUELTOS2`, con un ancho equivalente a un tercio del ancho de pantalla (`col-md-4`)

#### Scenario: Clic en el botón repuebla la grilla sin recargar el formulario
- **WHEN** el usuario hace clic en el botón de refresco
- **THEN** el sistema vuelve a ejecutar la consulta de comprobantes devueltos y repuebla `G_DEVUELTOS2` con los datos actuales, sin recargar la página ni el resto del formulario

#### Scenario: El refresco no afecta otros controles del formulario
- **WHEN** el usuario hace clic en el botón de refresco
- **THEN** ni la grilla principal de comprobantes (`G_COMPROBANTES`), ni las estadísticas, ni el comportamiento de `Btn_regenerar`, `btnRegenerarTodos` o `btnExportar` cambian como consecuencia de ese clic
