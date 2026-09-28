## Context

Ver `proposal.md` - Why. `GenerarCertificado()` (`FORM_SCRIPTS.js`) ya es una función compartida:
la invocan tanto el click directo del botón "Generar Certificado" (`CONTROL_FORM_111121519_CLICK.js`)
como `BTNAPLICARCAMBIOS_CLICK.js`. Termina en una de dos ramas según `PROC_GET_TODOS_BAJA_CONFIG`:
si `RESULTADO == '0'` muestra un `BSAlert` de éxito y llama a `limpiarFormulario()`; si no, llama a
`iniciarBaja()`. `BTNRENOVACION_CLICK.js` hoy es mucho más simple: solo invoca
`PROC_RENOVAR_CONFIG_USU` y muestra `BSAlert("Contrato renovado")` en su callback de éxito.

## Goals / Non-Goals

**Goals:**
- Que un solo click en "Generar Certificado con Renovación" dispare, en orden, la renovación
  (`PROC_RENOVAR_CONFIG_USU`) y el guardado/generación de certificado (`GenerarCertificado()`), sin
  duplicar la lógica de esta última.
- Que el usuario vea un único mensaje de éxito ("Solicitud `<COD_CONFIGURACION>` renovada, los datos
  se grabaron con éxito"), no dos mensajes apilados.
- Que los llamadores existentes de `GenerarCertificado()` seguir mostrando su mensaje genérico
  actual, sin cambios de comportamiento.

**Non-Goals:**
- No se toca la lógica interna de `GenerarCertificado()` más allá del texto de un único mensaje
  (validaciones previas, guardado de cuotas periódicas, recálculo de precios, chequeo de baja,
  `limpiarFormulario()`/`iniciarBaja()` quedan exactamente igual).
- No se modifica `PROC_RENOVAR_CONFIG_USU` ni ningún objeto de base de datos.

## Decisions

**Parámetro opcional `esRenovacion` en `GenerarCertificado()`, en vez de duplicar la función o
condicionar por variable global.**

Alternativas consideradas:
- *Duplicar `GenerarCertificado()` en una función nueva* (ej. `GenerarCertificadoPostRenovacion()`):
  descartado — el propio pedido es reusar la función existente, y duplicarla arriesga que las dos
  copias diverjan con el tiempo (uno de los riesgos que ya identifica `jk3-javascript-conventions`
  al desalentar lógica extensa duplicada entre eventos).
- *Variable global tipo `flagRenovacion` seteada antes de llamar a `GenerarCertificado()`*:
  descartado — un parámetro explícito dice a simple vista, en el propio call site, qué comportamiento
  se está pidiendo; una variable global implícita obligaría a leer ambas funciones para entender el
  flujo, y arriesga quedar en `true` si una ejecución previa no la resetea.
- **Elegido**: agregar `esRenovacion = false` como parámetro opcional. Los dos llamadores existentes
  no pasan nada (quedan en `false`, comportamiento sin cambios); `BTNRENOVACION_CLICK.js` pasa
  `true`. Dentro de la función, el único punto que cambia es el `BSAlert` de la rama de éxito
  (`todosBaja[0].RESULTADO == '0'`):

  ```js
  if (todosBaja[0].RESULTADO == '0') {
      if (esRenovacion) {
          BSAlert(`Solicitud ${codConfiguacion} renovada, los datos se grabaron con éxito`);
      } else {
          BSAlert(`Los datos se grabaron con éxito. Nro. de Afiliación: ${codConfiguacion}`);
      }
      limpiarFormulario();
  } else {
      iniciarBaja();
  }
  ```

**`BTNRENOVACION_CLICK.js` deja de mostrar `BSAlert("Contrato renovado")` y llama a
`GenerarCertificado(true)` en su lugar, dentro del mismo callback de éxito.**

Confirmado con el desarrollador (ver decisiones de mensaje abajo): no se apilan los dos mensajes
("Contrato renovado" y luego el de `GenerarCertificado()`) — el mensaje de "Contrato renovado" se
reemplaza por el nuevo mensaje combinado, que ya lo cubre. Si `GenerarCertificado()` determina que
la configuración queda en baja, sigue su propio flujo de baja tal cual hoy, sin ningún mensaje de
renovación adicional (ese caso no lo toca este change).

**Mensaje exacto: `` `Solicitud ${codConfiguacion} renovada, los datos se grabaron con éxito` `` vía
`BSAlert()`.**

Confirmado explícitamente con el desarrollador (incluye el `COD_CONFIGURACION` en el texto, igual
que ya hace el mensaje genérico existente con "Nro. de Afiliación").

## Risks / Trade-offs

- **[Riesgo] `GenerarCertificado()` es una función pesada (recalcula precios vía
  `ActualizarRegistroSolicitud()`/`JKMT_EVAL_CONFIG`, guarda cuotas periódicas, primer pago, etc.) —
  correrla en cada renovación manual agrega ese costo a un flujo que antes era liviano.** →
  Mitigación: ninguna en este change — es exactamente el comportamiento pedido (reusar el flujo
  completo de "Generar Certificado" tal cual existe hoy); si el costo se vuelve un problema medible
  en producción, es una optimización a evaluar aparte.
- **[Riesgo] Si en el futuro cambia el criterio de éxito/baja dentro de `GenerarCertificado()`, el
  mensaje de renovación podría quedar inconsistente con el nuevo criterio.** → Mitigación: el
  parámetro `esRenovacion` solo cambia el texto de un mensaje, no la condición que decide la rama —
  cualquier cambio futuro a esa condición sigue aplicando igual a ambos casos (renovación y
  generación manual) sin tocar este change.
