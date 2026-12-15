**Tarea JKmate:** #7107 -- Santa Rosa - Turnos: texto en blanco en formularios de atención, impresión en turnos_cliente y diseño para pantalla vertical

# Proposal

## Why

En Santa Rosa (PRJ_SANTA_ROSA), `abm/turnos_cliente` imprime el ticket del turno con una impresora Zebra (BrowserPrint + ZPL), mientras que `abm/turnos_inicio` ya imprime con QZ Tray en la impresora térmica `POS-80C` (ESC/POS). El kiosco usa esta última impresora, así que los turnos que se sacan desde `turnos_cliente` no salen impresos igual que los del inicio. Además, `turnos_cliente` se va a mostrar en la misma pantalla vertical de 1080x1920 que `turnos_inicio` (change `jr-tarea-7107-turnos-inicio-pantalla-vertical`), y su layout actual no está pensado para esa pantalla.

## What Changes

- **Impresión:** `ImprimirT(NRO_TICKET)` de `turnos_cliente` pasa a imprimir igual que `turnos_inicio`: QZ Tray, impresora `POS-80C`, ticket ESC/POS con "TURNO", número y fecha/hora, y corte de papel.
  - Si imprime bien, vuelve a `/abm/turnos_inicio`, igual que hoy después de la Zebra.
  - Si falla, muestra el error con `BSAlert` y se queda en la pantalla.
  - La versión Zebra queda comentada con fecha y no se borra.
- **Firma de QZ Tray:** `FORM_SCRIPTS` incorpora el mismo certificado, la misma clave privada y la misma configuración `qz.security` que `turnos_inicio` (decisión del desarrollador, por paridad).
- **Librerías:** `qz-tray` y `jsrsasign` se cargan desde el mismo origen que en `turnos_inicio`. Los scripts de BrowserPrint dejan de cargarse.
- **Pantalla vertical:**
  - El DIV del logo y ATRÁS (`CONTROL_FORM_100382006`) y el del teclado (`CONTROL_FORM_100382003`) se apilan por debajo de 1200px de ancho, solo con `RESPONSIVE`.
  - Un `@media (orientation: portrait)` agranda la caja del documento, el teclado y la botonera del modal, y evita el desborde horizontal de los botones (hoy `width: 105%`).
  - En horizontal el formulario se ve igual que hoy.

## Capabilities

### New Capabilities
- `turnos_cliente/impresion-ticket-turno`: impresión del ticket del turno generado desde turnos_cliente y comportamiento posterior (volver al inicio o avisar el error).
- `turnos_cliente/kiosco-pantalla-vertical`: presentación de turnos_cliente en la pantalla vertical del kiosco, sin cambiar la horizontal.

### Modified Capabilities
- (ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100385072-turnos_cliente/` (`abm/turnos_cliente`, COD_PROCESO_SISTEMA 100385072). Ya tomado en esta instancia.
- **Eventos:** se edita directamente el `.js` del evento existente `eventos/100385072-FORM_SCRIPTS.js` (código completo, relectura en frío). Los `CLICK` de los botones, el de ACEPTAR (`CONTROL_FORM_100381991_CLICK`) y `FORM_ONLOAD` no cambian.
- **Tools MCP:**
  - `modificar_control` sobre `CONTROL_FORM_100382006` y `CONTROL_FORM_100382003` (`RESPONSIVE`), `CONTROL_FORM_100381990` (`TEXTO`, CSS) y `CONTROL_FORM_100382779` (`TEXTO`, logo y scripts);
  - `compilar_y_previsualizar` al final.
  - **Riesgo conocido:** en DESARROLLO falta `PROC_UPD_PROC_SIST_CONT_TEXTO_U`, así que `modificar_control` no puede guardar `TEXTO`. Se deja el `TEXTO` listo para pegar desde el IDE de JK3, como en el change de `turnos_inicio`.
- **BD:** sin cambios de esquema ni de datos. Sin scripts en `db-scripts/`.
- **Webservices:** sin cambios. Se siguen usando `Get_Tipos_Turnos_Det`, `Insertar_Turno`, `Get_Tipos_Turnos`, `Get_Clientes_Buscador` y `Get_Empleado_xNroDoc`. Sin dependencias nuevas en `dependencias/dependencias.json`.
- **Requisito de la estación:** QZ Tray instalado y corriendo, con la impresora `POS-80C`, igual que en `turnos_inicio`. Una estación que hoy imprime solo con Zebra BrowserPrint deja de imprimir desde `turnos_cliente`.
- **Riesgos, fuera de alcance** (heredados de `turnos_inicio`, se resuelven juntos más adelante):
  - la clave privada de QZ Tray queda embebida en el JS y visible en el navegador, ahora en dos formularios;
  - las librerías se cargan desde `cdn.jsdelivr.net`, algo que las convenciones de JK3 prohíben.
- **Observado, fuera de alcance:** en `CONTROL_FORM_100381991_CLICK` (rama `tipoB==1`) no se limpia `DIVTIPOS` antes de agregar botones, así que puede duplicarlos si se acepta dos veces. Muchos callbacks de error usan `alert()`. No se tocan en este change.
