## Context

Ver `proposal.md` - Why/Impact para la motivación y el relevamiento de archivos candidatos.

`WebserviceJKMT.Ejecutar` soporta, de forma retrocompatible, dos firmas:

```js
// Clásica (callbacks)
WebserviceJKMT.Ejecutar(nombreMetodo, params, onSuccess, onError, asincrono);

// Nueva (Promise) - se activa al invocar con solo 2 parámetros
const resultados = await WebserviceJKMT.Ejecutar(nombreMetodo, params);
```

Los eventos propios de JK3 (`onLoad`, `onClick`, `ONPINTARCELDA`, `onBefore*`/`onAfter*`, etc.) no
son funciones `async` — son invocados por el runtime de JK3 con su firma fija, documentada en el
esquema de eventos del VFS. `await` solo puede usarse dentro de una función declarada `async`.

Convención vigente del repo (`jk3-javascript-conventions`): "Funciones camelCase declaradas solo
en `SCRIPT`; los eventos solo llaman funciones, sin lógica extensa inline" — este refactor
refuerza esa misma convención, ahora también para el manejo de la respuesta async.

## Goals / Non-Goals

**Goals:**
- Reemplazar, en los `eventos/*.js` de los formularios montados listados en `proposal.md` -
  Impact, cada invocación de `WebserviceJKMT.Ejecutar` con firma clásica por la firma Promise
  (`await` + `try/catch`), sin cambiar ningún resultado observable.
- Eliminar los `asincrono: false` detectados.
- Aplanar los callbacks anidados detectados a `await` secuencial.
- Dejar cada evento de JK3 (no-async) como un disparador simple de una función `async` propia
  declarada en el bloque `SCRIPT` del mismo formulario.

**Non-Goals:**
- No se toca `WebserviceJKMT.EjecutarVCS` (variante distinta, fuera de alcance de la tarea) ni
  `WebapiJKMT.llamada` (mecanismo HTTP, no SP).
- No se migra una llamada que ya usa la firma clásica asíncrona (`asincrono` por defecto / no
  seteado explícitamente en `false`) y que no participa de ningún callback anidado detectado — se
  deja como está salvo que aparezca evidencia concreta de un problema al revisarla.
- No se agregan funcionalidades nuevas ni se cambia ningún webservice/SP.
- No se migran formularios no montados en esta instancia.

## Decisions

- **Dónde va la función `async`:** se declara en el bloque `SCRIPT` del formulario/control que ya
  contenía la lógica (mismo archivo `eventos/<form>-FORM_SCRIPTS.js` o el `.js` del control
  puntual si la lógica ya vivía ahí), nunca inline en el handler del evento. El evento no-async
  solo llama a la función async (sin `await` en el evento mismo). Alternativa descartada: volver
  `async` directamente la firma del handler del evento — rechazada porque el runtime de JK3 invoca
  los eventos con una firma fija y no espera (`await`) su Promise; un handler `async` silenciaría
  cualquier rechazo (`unhandled rejection`) y rompería el contrato esperado por el framework.
- **Manejo de errores:** un único `try/catch` por función async, con el mensaje de error mostrado
  vía `BSAlert`/`BSNotify` según la convención existente en cada callback de error que se
  reemplaza (mismo texto/criterio que ya usaba el `onError` original, para no cambiar el mensaje
  que ve el usuario). Alternativa descartada: una captura global con un wrapper genérico de
  `WebserviceJKMT.Ejecutar` — rechazada por estar fuera de alcance (cambiaría la librería, no el
  JS de eventos que es lo que pide la tarea).
- **Callbacks anidados → secuencial:** cuando una llamada depende del resultado de otra (caso
  `detalleTicketInterno`: `insertTablaTempFiltroCompAdicional` → `PROC_GET_FORMATO_COMPROBANTE`),
  se migra a dos `await` secuenciales dentro de la misma función async, preservando el orden y las
  validaciones intermedias que ya existían entre ambas llamadas.
- **Validaciones/retornos tempranos:** se mantienen como guard clauses (`if (!continuar) return;`)
  dentro de la función async, antes o entre los `await`, igual que hoy están antes o entre
  callbacks - no se centralizan en una función aparte salvo que ya estuvieran separadas.
- **Formulario por formulario:** cada formulario se migra y compila
  (`compilar_y_previsualizar`) de forma independiente, no en una sola tanda gigante - permite
  verificar cada uno antes de pasar al siguiente y acota el impacto de un error de refactor a un
  solo formulario.

## Risks / Trade-offs

- [Un `try/catch` demasiado amplio podría tragarse silenciosamente un error que antes sí se veía
  en un callback `onError` específico] → mitigación: por cada migración, comparar explícitamente
  qué hacía el `onError` original (alert/BSAlert/log) y reproducir el mismo mensaje/acción dentro
  del `catch`, no un mensaje genérico.
- [El relevamiento de archivos candidatos en `proposal.md` viene de búsquedas de texto sobre un
  filesystem virtual (VFS por WinFsp) que dio resultados parcialmente distintos entre corridas] →
  mitigación: al tomar cada formulario para migrar, volver a grepear su propia carpeta
  `eventos/` (acotada, rápida y confiable) en vez de confiar solo en el listado ya relevado.
- [Cambiar el flujo de `asincrono: false` a asíncrono real puede exponer una condición de carrera
  que el código síncrono ocultaba (ej. un valor leído antes de que la llamada previa termine)] →
  mitigación: revisar quién llama a la función que tenía `asincrono: false` y, si el llamador
  depende del valor de retorno síncrono, migrar también al llamador a `await` en cadena en vez de
  dejarlo leyendo un valor todavía no resuelto.

## Migration Plan

1. Tomar un formulario de la lista de `proposal.md` - Impact.
2. Re-grepear su carpeta `eventos/` para `WebserviceJKMT.Ejecutar` y confirmar los callsites
   reales (puede haber más o menos que lo relevado en la proposal).
3. Migrar cada callsite según las decisiones de este documento.
4. `compilar_y_previsualizar` ese formulario y revisar `form.json`/`form.html` frescos.
5. Pasar al siguiente formulario.

Rollback: al ser edición directa de `.js` de eventos ya existentes (no cambios estructurales vía
MCP), un rollback es revertir el archivo `.js` puntual a su versión anterior (control de versión
del repo) y volver a compilar ese formulario.

## Open Questions

(ninguna - el alcance y el enfoque técnico quedaron resueltos arriba; cualquier duda sobre si un
callsite puntual encontrado al implementar entra o no en alcance se resuelve con el criterio de
Goals/Non-Goals de esta misma sección, no requiere nueva decisión de diseño)
