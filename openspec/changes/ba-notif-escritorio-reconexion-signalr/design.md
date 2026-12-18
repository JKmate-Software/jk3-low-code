## Context

Ver `proposal.md` - Why para la causa raíz confirmada (conexión de SignalR sin reconexión automática,
se cae mientras la pestaña está oculta).

Estado actual en cada uno de los 10 `api/cControlesChat.js` (idénticos entre sí, confirmado por diff):

```js
const connection = new signalR.HubConnectionBuilder()
    .withUrl("/hubs/chat")
    .build();

var ControlesChat = {
    ConectarServidor: function () {
        connection.start().catch(err => console.error(err.toString()));
    },
    Conectar: function (usuario) {
        connection.invoke("SetUsers", usuario);
    },
    Send: function (UsuarioDes, Mensaje, MethodRes) {
        connection.invoke("SendMessage", UsuarioDes, Mensaje, MethodRes).catch(err => console.error(err.toString()));
    },
    GetUserOnLine: function (MethodRes) {
        connection.invoke(MethodRes, user);
    },
    ReSend: function (MethodRes, MethodResStr) {
        connection.on(MethodResStr, (message) => {
            MethodRes(message);
        });
    }
}

connection.on("UsuarioDesError", (message) => {
    alert(message);
});
```

`JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (`reconectarCampanaNotificaciones()`) es quien
llama `ControlesChat.ConectarServidor()` y, tras un `setTimeout` de 2s, `ControlesChat.Conectar("U"+
_usuario.COD_USUARIO)` (y `"C"+_usuario.COD_CLIENTE` si aplica) — una vez, al inicializar la página, y
de nuevo cada vez que la pestaña vuelve a estar visible (`visibilitychange`). Ninguno de esos dos
caminos reacciona a una conexión que se cae *mientras la pestaña sigue oculta*.

## Goals / Non-Goals

**Goals:**
- Que la conexión de SignalR de cada formulario se recupere sola si se cae, sin necesidad de que la
  pestaña vuelva a foco.
- Que, tras una reconexión, la identidad del usuario quede re-registrada en el hub (`SetUsers`) para
  esa conexión nueva, sin esperar a un cambio de visibilidad.
- Mantener intacto el mecanismo existente de "la pestaña en foco reclama la conexión vigente" (no es
  parte de este bug, y el desarrollador confirmó que lo necesita para su uso con múltiples pestañas).

**Non-Goals:**
- No se migra a Service Worker + Web Push (notificaciones nativas sin depender de ninguna pestaña
  abierta): evaluado y descartado explícitamente por el desarrollador por ser una reescritura mucho
  mayor que el bug puntual que hay que resolver.
- No se toca `plantilla.js` ni el listener de `visibilitychange`: siguen cubriendo el caso de
  múltiples pestañas, que es ortogonal a este bug.
- No se cambia qué dispara cada tipo de notificación (toast, campana, nativa) ni sus condiciones: eso
  ya funciona bien una vez que la conexión está viva.

## Decisions

### `.withAutomaticReconnect()` sin configuración de reintentos custom

```js
const connection = new signalR.HubConnectionBuilder()
    .withUrl("/hubs/chat")
    .withAutomaticReconnect()
    .build();
```

Se usa la política de reintentos **default** de SignalR (reintenta a los 0s, 2s, 10s y 30s, y después
deja de reintentar salvo que la página se recargue) en vez de pasar un array custom de intervalos. Es
lo mínimo que resuelve el bug (el caso real es "se cae en algún momento mientras está oculta", no hace
falta afinar los tiempos de reintento) y evita introducir un parámetro arbitrario sin un motivo
concreto. Si en el futuro se observa que los reintentos default no alcanzan para pestañas ocultas
muchas horas, se puede ajustar en un change aparte con evidencia de ese caso.

### `connection.onreconnected(...)` vuelve a llamar `SetUsers` para TODAS las identidades activas

El callback de `onreconnected` no sabe qué identidad(es) había registrado esa pestaña antes de la
caída (`ControlesChat` no guarda ese estado hoy). Se agrega una lista interna simple dentro de cada
`api/cControlesChat.js`:

```js
var identidadesRegistradas = [];

var ControlesChat = {
    ...
    Conectar: function (usuario) {
        if (identidadesRegistradas.indexOf(usuario) === -1) identidadesRegistradas.push(usuario);
        connection.invoke("SetUsers", usuario);
    },
    ...
}

connection.onreconnected(function () {
    identidadesRegistradas.forEach(function (usuario) {
        connection.invoke("SetUsers", usuario);
    });
});
```

Reusa el mismo `Conectar()` ya expuesto (no un método nuevo), así que `plantilla.js` no cambia: sigue
llamando `ControlesChat.Conectar("U"+...)` / `("C"+...)` igual que hoy, y esas llamadas quedan
recordadas para repetirse solas tras una reconexión. Evita duplicar en `onreconnected` el criterio de
qué identidades construir (`"U"+COD_USUARIO`, `"C"+COD_CLIENTE` si aplica) — ese criterio vive en un
solo lugar, `plantilla.js`, y acá simplemente se repite lo que ya se pidió.

### Por qué tocar los 10 `api/cControlesChat.js` y no centralizar en `plantilla.js`

`ControlesChat` (el objeto con `ConectarServidor`/`Conectar`/`Send`/`ReSend`) y el `HubConnection` en
sí viven en `api/cControlesChat.js`, un archivo propio de cada formulario (no en la Plantilla
compartida) — es la pieza que sabe conectarse al hub. `plantilla.js` solo lo consume. Mover el
`HubConnectionBuilder` a `plantilla.js` sería un cambio de arquitectura mucho más grande (cambiaría
quién es dueño de la conexión) para un fix que no lo necesita: alcanza con que cada copia de
`cControlesChat.js` sepa reconectarse y re-anunciarse sola.

## Risks / Trade-offs

- [Riesgo] Son 10 archivos idénticos que hay que editar igual, uno por uno (no hay un include
  compartido) → Mitigación: el cambio es mecánico y chico (mismas líneas en los 10), y se verifica con
  un diff final de que las 10 copias siguen siendo idénticas entre sí después del fix.
- [Trade-off] La política de reconexión default de SignalR deja de reintentar después del último
  intento (30s) si sigue sin poder conectar → aceptado: en ese escenario (red caída/servidor abajo
  mucho tiempo) el usuario tampoco tendría acceso al resto de la plataforma; recuperar la conexión al
  volver a foco (`visibilitychange`, ya existente) sigue cubriendo ese caso límite.
