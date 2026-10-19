# Plantilla: tarea de análisis de datos

Para quien va a **investigar un error o una diferencia en los datos**: un saldo que no cierra, un
comprobante mal generado, registros que no aparecen. El entregable es un diagnóstico, no una
corrección.

- **Verificar objetos JK3**: sí, las tablas, SPs y formularios donde se va a buscar.
- **Tipo de asignación sugerido**: 2 (Análisis I+D). Si es solo consultar la base, 3 (Sql).
- **Mínimo obligatorio**: Síntoma, Casos concretos y Resultado esperado.
- Los casos concretos son lo más importante: sin IDs, comprobantes o fechas reales, quien investiga
  tiene que empezar por reconstruirlos. Si el ticket no los trae, pedírselos al usuario antes de crear
  la tarea.
- No incluir datos sensibles del cliente más allá de lo necesario para ubicar los registros.

## Estructura

```markdown
## Resumen
[Qué hay que investigar, en 2-3 líneas]

## Síntoma
[Qué ve el usuario, dónde (formulario, reporte, cliente/base) y desde cuándo.]

## Casos concretos
- [Comprobante / ID / cliente / fecha, con el valor que muestra el sistema y el valor que el cliente
  espera, si lo dijo.]

## Hipótesis iniciales
- [Qué podría explicarlo, si ya hay alguna sospecha. Marcar como hipótesis, no como causa.]

## Dónde mirar
- [Tablas, SPs, formularios y reportes verificados. Base a consultar (DESARROLLO o la del cliente vía
  firebird-<base>, solo lectura).]

## Resultado esperado
- Causa raíz del problema (o descarte de las hipótesis, con evidencia).
- Alcance: cuántos registros están afectados y desde cuándo, con la consulta que lo muestra.
- Propuesta de corrección (código, datos o ambos), sin aplicarla.

## Fuera de alcance
- Corregir datos o código: cualquier cambio sale como una tarea o un change aparte, con aprobación.

## Referencias
- Ticket asociado: #[nro] (si aplica)
```
