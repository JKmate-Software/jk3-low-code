# Design

## Context

`abm/turnos_cliente` (100385072, plantilla 10008, Bootstrap 5) es el teclado en pantalla para ingresar el documento y sacar un turno. Se abre desde `turnos_inicio` con `?Cli=` (`FORM_ONLOAD` lo guarda en `tipoB`: 1 = empleado, si no = cliente).

| Orden | Control | Tipo | RESPONSIVE | Contenido |
|---|---|---|---|---|
| 2 | `CONTROL_FORM_100382006` | DIV | col-md-3 | HTMLBOX `CONTROL_FORM_100382779` (logo + `<script>` `/js/BrowserPrint.js`, `/js/DevDemo.js`) y botón ATRÁS `CONTROL_FORM_100382007` |
| 3 | `CONTROL_FORM_100382003` | DIV | col-md-6 | `txtNroDoc` (clase `caja-turno`), botones 1-9, BORRAR, 0, ACEPTAR (`btn-turno`, col-md-4) |
| 22 | `CONTROL_FORM_100381990` | HTMLBOX | col-md-12 | `<style>` con el CSS del formulario (`.btn-primary` en `width: 105%`, 90px de alto y 40px de letra; `.caja-turno`; `.modal-dialog`; `.botonm`) |
| 23 | `MODBOT` | MODAL | col-md-12 | `DIVTIPOS` |

`FORM_SCRIPTS` tiene `generarTurno` (Get_Tipos_Turnos_Det -> Insertar_Turno -> `ImprimirT`) e `ImprimirT` con Zebra BrowserPrint (ZPL), que al imprimir redirige a `/abm/turnos_inicio`.

La referencia de impresión es `FORM_SCRIPTS` de `turnos_inicio` (100385071): `CERTIFICADO`, `LLAVE_PRIVADA`, `qz.security.*`, `pad`, `toHex` e `ImprimirT` con ESC/POS a `POS-80C`. El vertical sigue el patrón del change `jr-tarea-7107-turnos-inicio-pantalla-vertical`, ya verificado por el desarrollador.

## Goals / Non-Goals

**Goals:**
- Misma salida impresa que `turnos_inicio`, con retorno al inicio tras imprimir.
- Pantalla vertical sin scroll y apta para uso táctil, con la horizontal intacta.

**Non-Goals:**
- Sacar la clave del navegador, alojar las librerías localmente o refactorizar `generarTurno` y `CONTROL_FORM_100381991_CLICK`.

## Decisions

### 1. Copiar la impresión de `turnos_inicio` tal cual (con ajustes mínimos)
`FORM_SCRIPTS` de `turnos_cliente` recibe arriba, sin cambios, `CERTIFICADO`, `LLAVE_PRIVADA`, el bloque `qz.security.*` y las funciones `pad` y `toHex` de `turnos_inicio`. La nueva `ImprimirT` copia la de `turnos_inicio` con dos diferencias:
- en `.then` de `qz.print`: `location.href = "/abm/turnos_inicio";` (decisión del desarrollador: volver al inicio);
- en `.catch`: `BSAlert("Error al imprimir el turno " + NRO_TICKET + ": " + ...)` en vez de `alert`, por la convención JS de JK3, y sin redirigir.

La `ImprimirT` Zebra se conserva comentada con un encabezado `// Reemplazado 2026-12-03 por impresión QZ Tray (tarea 7107)` (la convención pide no borrar código). Así no quedan dos funciones con el mismo nombre.
- **Alternativa descartada:** una función externa o un `.js` compartido para los dos formularios. Sería lo ideal, pero se decidió copiar para no ampliar el alcance. Se resuelve junto con la firma en el servidor.
- **Alternativa descartada:** firmar en el servidor (decisión del desarrollador: copiar igual).

### 2. Carga de `qz-tray` y `jsrsasign`
En el `TEXTO` del HTMLBOX `CONTROL_FORM_100382779` se reemplazan los `<script>` de `/js/BrowserPrint.js` y `/js/DevDemo.js` por los de `turnos_inicio`: `https://cdn.jsdelivr.net/npm/qz-tray@2.2.4/qz-tray.js` y `https://cdn.jsdelivr.net/npm/jsrsasign@11.1.0/lib/jsrsasign-all-min.js`. El `<img>` del logo queda igual.
- Mismas versiones que `turnos_inicio`, para que se comporten igual en la estación.
- CDN: contradice la convención JS de JK3. Se acepta por paridad y se anota como riesgo.
- **A verificar en la implementación:** que en `form.html` las librerías carguen antes de que corra `FORM_SCRIPTS` (si `qz` no existe, `qz.security...` tira `ReferenceError`). Si no se cumple, el bloque `qz.security.*` se envuelve en una función que se llama desde `FORM_ONLOAD`, documentándolo en tasks.

### 3. Apilado por `RESPONSIVE` (igual que `turnos_inicio`)
- `CONTROL_FORM_100382006`: `col-md-3` -> `col-md-12 col-xl-3`
- `CONTROL_FORM_100382003`: `col-md-6` -> `col-md-12 col-xl-6`

Los botones del teclado siguen en `col-md-4` (3 por fila), que en vertical es lo buscado.

### 4. CSS vertical en el HTMLBOX `CONTROL_FORM_100381990`
Se agrega al final del `TEXTO` un `<style>` con `@media (orientation: portrait)` (valores orientativos):

```css
@media (orientation: portrait) {
  .btn-primary.btn-turno { width: 100% !important; height: 150px !important; font-size: 60px !important; }
  .caja-turno { height: 120px !important; font-size: 80px !important; }
  #MODBOT .modal-dialog { max-width: 95% !important; }
  #DIVTIPOS .botonm { width: 48% !important; margin: 1% !important; height: 150px !important;
                      font-size: 38px !important; white-space: normal; }
}
```

`width: 100%` corrige en vertical el `105%` actual, que en ancho completo genera scroll horizontal. En horizontal no se toca.

### 5. Escritura de `TEXTO`
Como en `turnos_inicio`, primero se intenta `modificar_control`. Si falla por `PROC_UPD_PROC_SIST_CONT_TEXTO_U`, se deja el `TEXTO` completo (original + cambio) en un archivo y el desarrollador lo pega desde el IDE. La verificación compara el `TEXTO` compilado contra ese archivo, sin contar los saltos de línea `\r\n` que agrega el IDE.

## Risks / Trade-offs

- [Clave privada de QZ Tray expuesta, ahora en dos formularios] -> Decisión del desarrollador. Se anota en la tarea #7107 para resolverlo en los dos formularios juntos (firma en el servidor).
- [Dependencia de `cdn.jsdelivr.net`] -> Si el kiosco no tiene internet, no imprime. Mismo riesgo que `turnos_inicio`. Se anota.
- [Estación sin QZ Tray] -> `BSAlert` con el número de turno: el turno queda generado en la base aunque no se imprima, igual que hoy con la Zebra.
- [Orden de carga de librerías vs `FORM_SCRIPTS`] -> Verificación explícita en tasks (Decisión 2).
- [Tamaños estimados] -> Revisión visual del desarrollador.

## Migration Plan

Sin migración de datos. Rollback: restaurar `FORM_SCRIPTS`, los dos `TEXTO` y los `RESPONSIVE` desde `estado-previo.md` del change.
