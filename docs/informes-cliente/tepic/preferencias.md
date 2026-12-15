# Preferencias de informes — Desarrollo Urbano de Tepic

Lo que figura acá prevalece sobre las plantillas y reglas generales del skill `jkmate-client-report`,
solo para este cliente. Se completa con el paso 6 del skill.

## Tono y formato

- Números en formato mexicano (14,585 y $4,713.88).

## Secciones extra

| Informe | Sección | Contenido | Desde |
|---|---|---|---|

## Glosario del cliente

| Término nuestro | Cómo lo llama el cliente |
|---|---|
| Intelisis | Intelisis (el archivo de referencia se llama "ISR INTELSIS") |

## Bases y changes del cliente

- Base de producción: `tepic-prod`. Base de pruebas: `tepic-test`. Los scripts sobre esas bases son
  de Tepic.
- Los changes de Tepic llevan el prefijo `apt-` (Andrés Peláez, Tepic). Los demás prefijos (`fl-`,
  `dm-`, `rg-`, `dreg-`, `ap-` sin `t`) suelen ser de otros clientes o internos: quedan afuera salvo
  que el proposal o el ticket nombren a Tepic.

## Glosario técnico de este cliente

| Técnico | En el informe |
|---|---|
| `PROC_EXPORTAR_DIOT` | la DIOT |
| `PROC_EXPORTAR_DIOT_BORRADOR` | el borrador de la DIOT |
| `PROC_COBROS_ACT`, `PROC_CONSULTA_ISR_TEPIC` | el reporte (o la consulta) de ISR |
| `PROC_LIST_RECUPERO_IVA` | el reporte de recupero de IVA |

## Casos verificados

Errores de informes anteriores; las reglas generales que los cubren están en el plugin y en
`.claude/repo/jkmate-client-report/verificaciones.md`.

| Informe | Qué se afirmó | Qué era |
|---|---|---|
| 22–28/11/2026 | Tarea 6982: "4 contratos" (título de la tarea) | 3 contratos (4 renglones), según el proposal |
| 22–28/11/2026 | Tarea 7016: "213 cesiones" | 213 son los contratos con cesión en producción; el reporte al corte muestra 20 |
| 22–28/11/2026 | 1,743 NC "destrabadas" | Corregido el dato, sin registro del nuevo timbrado: sigue como pendiente |
| 11/2026 | Fechas de decisiones del cliente tomadas de la fecha del change | Hay que tomarlas de la exploración con la respuesta |
