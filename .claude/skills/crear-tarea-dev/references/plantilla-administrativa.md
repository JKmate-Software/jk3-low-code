# Plantilla: tarea administrativa

Para reuniones con el cliente, reuniones de trabajo internas, llamadas, capacitaciones,
presentaciones o relevamientos. La tarea registra el tiempo y deja claro para qué es el encuentro.

- **Verificar objetos JK3**: no (saltear el paso 3), salvo que la reunión sea sobre un formulario
  puntual y convenga nombrarlo exacto.
- **Tipo de asignación sugerido**: el catálogo no tiene un tipo administrativo. Preguntar al usuario
  y ofrecer 999 (DEFECTO) o el que use el equipo; no elegirlo sin confirmar.
- **FECHA_COMPROMISO**: la fecha de la reunión. Si el usuario no la dio, preguntarla.
- **HORAS_ESTIMADAS**: la duración prevista (más preparación, si el usuario la quiere contar).
- **Mínimo obligatorio**: Objetivo, Participantes y Resultado esperado.
- Debe ser breve: no inventar secciones de análisis que no aportan.

## Estructura

```markdown
## Objetivo
[Para qué es la reunión, en 1-2 líneas.]

## Participantes
- [Nombre y rol / empresa. Del ticket sale el contacto del cliente.]

## Modalidad
[Presencial / videollamada / teléfono, y la hora si el usuario la dio. La fecha va en
FECHA_COMPROMISO.]

## Temas
1. [Agenda o puntos a tratar. Si sale de un ticket, las preguntas pendientes con el cliente.]

## Material previo
- [Qué hay que preparar o llevar: análisis, validación, demo, documento.]

## Resultado esperado
- [Minuta con acuerdos y próximos pasos, respuestas a las preguntas, decisión tomada, etc.]

## Referencias
- Ticket asociado: #[nro] (si aplica)
```
