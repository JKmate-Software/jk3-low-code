## ADDED Requirements

### Requirement: Calle de texto libre persistida en la rama Argentina/Arévalo
En `abm/frame_domicilios`, cuando el frame se inicializa por la rama Argentina/Arévalo
(`inicializarCamposArevalo` o `inicializarCamposArgentina`: precompilador `PRJ_AREVALO`,
`PRJ_ARGENTINA` o sin precompilador de país), el selector del nomenclador `FDomicilio_ddlcalle` SHALL
quedar fuera de la página, de modo que al grabar (`Insertar_Domicilio_Web` /
`Actualizar_Domicilio_Web`) no se envíe `COD_CALLE` y la calle escrita en `FDomicilio_calle` se
persista en `DOMICILIOS.CALLE` sin ser reemplazada por `CALLES.NOMBRE` en
`PROC_MODIF_DOMICILIO_WEB`.

#### Scenario: Modificar la calle de un domicilio con COD_CALLE cargado
- **WHEN** en `abm/clientes` (rama Argentina/Arévalo) se abre un domicilio con `DOMICILIOS.COD_CALLE`
  poblado, se cambia el texto de `FDomicilio_calle` (ej. "POETA LUGONES") y se graba
- **THEN** al reabrir el domicilio `FDomicilio_calle` muestra la calle nueva, `DOMICILIOS.CALLE` y
  `DOMICILIOS.DIRECCION` la contienen y `DOMICILIOS.COD_CALLE` queda en NULL

#### Scenario: Modificar un domicilio sin COD_CALLE
- **WHEN** en la rama Argentina/Arévalo se modifica la calle de un domicilio con `COD_CALLE` en NULL
- **THEN** la calle escrita se persiste igual que hoy, sin cambios de comportamiento

#### Scenario: Domicilio con COD_CALLE y CALLE vacío se sigue mostrando
- **WHEN** en la rama Argentina/Arévalo se abre un domicilio con `COD_CALLE` poblado y `CALLE` vacío
- **THEN** `FDomicilio_calle` sigue mostrando `NOMBRE_CALLE` (requisito "Fallback al nombre de calle
  vinculado") y, si se graba sin tocarla, `DOMICILIOS.CALLE` queda con ese nombre

#### Scenario: Países con selector del nomenclador visible sin cambios
- **WHEN** el frame se inicializa con `PRJ_PARAGUAY` (selector `FDomicilio_ddlcalle` visible) y se
  elige otra calle del nomenclador
- **THEN** se sigue grabando `COD_CALLE` y `DOMICILIOS.CALLE` toma el nombre del nomenclador, igual
  que hoy
