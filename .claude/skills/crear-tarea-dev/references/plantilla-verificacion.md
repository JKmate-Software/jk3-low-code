# Plantilla: tarea de verificación de comportamiento

Para quien va a **responder una pregunta sobre cómo funciona el sistema** ("¿el formulario X valida
Y?", "¿qué pasa si...?") revisando el código: JS de eventos, SPs, triggers. No hay un error reportado
con datos concretos (eso es análisis de datos): hay una duda, muchas veces de un compañero o de
soporte, que puede o no destapar un hueco.

- **Verificar objetos JK3**: sí. Ubicar el formulario exacto (`COD_PROCESO_SISTEMA`; si hay versiones
  Delphi/aspx/JK3 con el mismo nombre, confirmar con el usuario cuál es), sus webservices linkeados
  (`listar_webservices_del_formulario`) y los SPs relevantes.
- **Tipo de asignación sugerido**: 2 (Análisis I+D).
- **Mínimo obligatorio**: Pregunta, Dónde mirar y Resultado esperado.
- No dar por respondida la pregunta en la tarea: la primera impresión ("no creo") va como hipótesis.
- Si la pregunta usa un término que puede variar por país o cliente (p. ej. "timbrado" = CFDI en
  México, CAE en Argentina), preguntar al usuario el alcance antes de redactar.

## Estructura

```markdown
## Resumen
[Qué hay que verificar, en 2-3 líneas. Si no lo hace: diagnóstico y propuesta, sin aplicar.]

## Pregunta
[La consulta tal cual, quién la hizo, por qué canal y cuándo. Por qué importa: qué pasaría si el
sistema no lo hace.]

## Casos para probar
- [El caso que la pregunta plantea.]
- [Variantes (estados intermedios, por país/cliente si aplica).]
- [El caso que tiene que seguir funcionando como hoy.]

## Hipótesis
- [La primera impresión, marcada como hipótesis.]

## Dónde mirar
- [Formulario (código y ruta), webservices linkeados, SPs, triggers, bases a consultar (solo lectura).]

## Resultado esperado
- Respuesta a la pregunta, citando dónde está (o falta) la lógica: archivo/SP y línea.
- Si hay un hueco: la regla que falta, qué dato la permite, si ya hay casos afectados (con la
  consulta) y una propuesta de corrección, sin aplicarla.
- Respuesta a quien preguntó.

## Fuera de alcance
- Corregir código o datos: cualquier cambio sale como un change aparte, con aprobación.

## Referencias
- Consulta de [persona], [canal], [fecha] / Ticket asociado: #[nro] (si aplica)
```
