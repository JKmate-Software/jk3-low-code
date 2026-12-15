**Tarea JKmate:** #6446 -- Revisar boton Consulta Mostrador Serv. Soc. sin funcionar (llamada_dat_per)

## Why

En el formulario `llamada_dat_per` (100384994), el botón "Consulta Mostrador Serv. Soc." (control
dentro del `div.consultaMostrador`) no abre nada al presionarlo. El diagnóstico de la tarea #6446
encontró tres causas acumuladas: un atributo HTML malformado en el div que lo contiene, una condición
de visibilidad nunca documentada que lo mantiene oculto salvo en el flujo de Previsión, y una función
de apertura del modal que pasa el cliente por querystring en vez de sembrarlo en sesión del lado
servidor — el mismo patrón que sí usa el botón hermano "Consulta de Cliente" que funciona bien.

## What Changes

- Corregir el atributo `class` malformado del `div.consultaMostrador` en `form.json`/`form.html`
  (comilla doble sobrante antes del `>`, HTML inválido aunque tolerado por el navegador).
- Alinear `consultaMostrador(e)` (`eventos/100384994-FORM_SCRIPTS.js`) al mismo patrón que
  `consultaCliente(e)`: sembrar `COD_CLIENTE_SS` vía `WebserviceJKMT.Sesion.guardar` antes de setear
  el `src` del iframe `#frameCliente`, en vez de pasarlo por querystring (`&codCliente=...`) — sujeto a
  confirmar primero (task de verificación, ver design.md) que el formulario destino
  `/abm/ConsultaMostradorServiciosSociales` efectivamente lee ese valor de sesión y no de querystring.
- Documentar como comportamiento intencional (no tocar) que el botón solo se muestra cuando el tipo de
  servicio elegido en `DDLTIPSER` es "Previsión" (`ES_PREVISION == 1`).

## Capabilities

### New Capabilities
- `llamada_dat_per/consulta-mostrador-servicios-sociales`: comportamiento del botón "Consulta
  Mostrador Serv. Soc." — cuándo se muestra y qué debe pasar al presionarlo — nunca documentado antes
  en specs.

### Modified Capabilities
(ninguna — no hay spec existente que cubra este botón)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/100384994-llamada_dat_per/` — `form.json`/`form.html`
  (atributo `class` del `div.consultaMostrador`, vía tool MCP `modificar_control`, no edición manual) y
  `eventos/100384994-FORM_SCRIPTS.js` (función `consultaMostrador`, edición directa del `.js` por ser
  evento existente).
- **Tools MCP**: `modificar_control` para el `div.consultaMostrador` + `compilar_y_previsualizar`
  después de cualquier tanda de cambios estructurales.
- **Base de datos**: sin cambios de esquema.
- **Dependencias**: sin webservices/browsers/reportes nuevos a declarar en
  `dependencias/dependencias.json` — se reutiliza el endpoint `/abm/ConsultaMostradorServiciosSociales`
  ya existente y el mecanismo `WebserviceJKMT.Sesion.guardar` ya usado por `consultaCliente`.
- **Formulario fuera de este checkout**: `/abm/ConsultaMostradorServiciosSociales` no está montado en
  esta instancia — su forma de leer `codCliente` (sesión vs. querystring) queda como verificación
  explícita antes de tocar `consultaMostrador`, ver design.md.
