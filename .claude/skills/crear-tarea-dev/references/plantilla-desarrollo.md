# Plantilla: tarea de desarrollo

Para quien va a **implementar** algo: un formulario, un evento, una columna, un SP, un webservice, un
reporte. La tarea tiene que alcanzarle para trabajar sin ir a buscar contexto a otro lado.

- **Verificar objetos JK3**: sí, siempre (paso 3 del skill).
- **Tipo de asignación sugerido**: 1 (Desarrollo). Si el trabajo es solo SQL (SP, vista, script), 3 (Sql).
- **Mínimo obligatorio**: Resumen y Criterios de aceptación.
- Si ya hay un change de OpenSpec para este trabajo, citarlo en Referencias y no copiar las specs:
  resumir y apuntar al change.

## Estructura

```markdown
## Resumen
[Qué hay que hacer, en 2-3 líneas]

## Análisis
[Contexto: por qué hace falta, qué comportamiento actual hay, qué lo dispara]

## Objetivos
- [Qué tiene que lograr la tarea]

## Fuera de alcance
- [Qué explícitamente NO incluye esta tarea, para evitar scope creep]

## Mockup del layout
[Solo si la tarea implica un cambio visual. Ver abajo.]

## Criterios de aceptación
- [Condición verificable 1]
- [Condición verificable 2]

## Especificaciones técnicas
- Formulario/Browser/Reporte: [nombre exacto verificado]
- Procedure(s) involucrados: [nombre]
- [Cualquier otro detalle concreto: tabla, columna, evento, parámetro]

## Referencias
- Ticket asociado: #[nro] (si aplica)
- Change de OpenSpec: openspec/changes/[nombre] (si aplica)
```

## Mockup del layout — solo cuando hay cambio visual

Si la tarea agrega/mueve/reordena algún control visible en un formulario, incluir esta sección con un
mockup de esa parte puntual del formulario (la fila o el panel afectado, no la pantalla entera). Si la
tarea es puramente de backend (webservice, procedure, lógica sin impacto visual), omitir la sección.

El mockup va **siempre en ASCII art puro** (`+ - | > <` y similares, solo caracteres del rango ASCII
básico) — nunca caracteres de dibujo de caja Unicode (`┌┐└┘─│`), emojis, ni flechas Unicode
(`→ ▼ ✓`). Ver la regla de charset ISO-8859-1 en el SKILL.md.
