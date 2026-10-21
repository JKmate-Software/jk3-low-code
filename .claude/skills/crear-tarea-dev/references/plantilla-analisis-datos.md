# Plantilla: tarea de análisis de datos

Para quien va a **investigar y resolver un problema en los datos**: un saldo que no cierra, un
comprobante mal generado, registros que no aparecen, o datos ya cargados que el cliente pide
corregir (fechas, importes, estados, imputaciones). Estas tareas suelen terminar con la solución
incluida: el entregable puede ser un diagnóstico, una corrección de datos, un ajuste de configuración
o una combinación. Si la solución exige cambiar código (SP, evento, formulario), eso sale como una
tarea de desarrollo o un change aparte.

- **Verificar objetos JK3**: sí, las tablas, SPs y formularios donde se va a buscar o corregir.
- **Tipo de asignación sugerido**: 2 (Análisis I+D). Si el trabajo es solo SQL (consultar o corregir
  datos con un script), 3 (Sql).
- **Mínimo obligatorio**: Síntoma, Casos concretos y Resultado esperado.
- Los casos concretos son lo más importante: sin IDs, comprobantes o fechas reales, quien investiga
  tiene que empezar por reconstruirlos. Si el ticket no los trae, pedírselos al usuario antes de crear
  la tarea (o apuntar al adjunto del ticket donde están).
- Si se espera corrección de datos: incluir siempre el rollback (estado previo guardado) y el chequeo
  de períodos cerrados o restricciones antes de modificar.
- No incluir datos sensibles del cliente más allá de lo necesario para ubicar los registros.

## Estructura

```markdown
## Resumen
[Qué hay que investigar y/o corregir, en 2-3 líneas]

## Síntoma
[Qué ve el usuario o qué pide corregir, dónde (formulario, reporte, cliente/base) y desde cuándo.]

## Casos concretos
- [Comprobante / ID / cliente / fecha, con el valor que muestra el sistema y el valor que el cliente
  espera, si lo dijo. O "ver adjunto del ticket #nro".]

## Hipótesis iniciales
- [Qué podría explicarlo, si ya hay alguna sospecha. Marcar como hipótesis, no como causa.]

## Dónde mirar
- [Tablas, SPs, formularios y reportes verificados; módulos donde se replica el dato (ventas,
  contabilidad, cuenta corriente, IVA, stock...). Base a consultar (DESARROLLO con `firebird-desarrollo`, o la del
  cliente con `firebird-clientes` y `base` = alias del cliente).]

## Resultado esperado
[Elegir los que apliquen:]
- Diagnóstico: causa raíz (o descarte de las hipótesis, con evidencia) y alcance (cuántos registros
  y desde cuándo, con la consulta que lo muestra).
- Corrección de datos: registros corregidos en todos los módulos afectados, datos consistentes
  después del cambio (saldos, asientos balanceados) y script de rollback guardado con el estado previo.
- Ajuste de configuración: parámetro/configuración modificado y comportamiento verificado.

## Fuera de alcance
- [Ej.: cambios de código (van como tarea o change aparte), cambios en organismos externos
  (DIAN/AFIP), corregir el proceso que originó el error.]

## Referencias
- Ticket asociado: #[nro] (si aplica)
```
