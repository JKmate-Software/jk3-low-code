# Plantilla — Informe para responsables de área

**Lector**: el responsable del área que trabajó con nosotros (por ejemplo, la contadora o la
responsable de IT). Lo usa para responder si gerencia le pregunta por un punto, y como registro de lo
acordado. **Extensión**: lo que haga falta para los ítems de su área, sin ser exhaustivo: 2 a 5 páginas.

**Nivel técnico**: el de la fila de su área en `areas.md`. Nunca código ni SQL.

## Esqueleto del doc

```
# Informe de actividades — <Área> — <Cliente>
<fecha de emisión> · <autor>

Para: <tratamiento y nombre>, <cargo>. Período: <desde> al <hasta>. Complementa el informe gerencial
del mismo período: la numeración de los ítems es la misma.

## Resumen
## Detalle por ítem
## Decisiones tomadas en conjunto
## Pendientes y consultas abiertas
## Anexo (opcional)
```

## Secciones

**Resumen**: 3 o 4 oraciones con lo principal del período para esta área.

**Detalle por ítem**: un `###` por ítem, con **el mismo número y título que en el gerencial**. Dentro,
párrafos cortos con estas etiquetas en negrita (omití las que no apliquen):
- **Situación anterior**: qué pasaba y el caso concreto con el que se detectó.
- **Qué cambió**: pantallas, campos, reportes y reglas nuevas, con el nombre que ve el usuario.
- **Impacto en datos**: registros corregidos, cuántos, de qué período, y si hay respaldo para
  volver atrás.
- **Cómo verificarlo**: dónde mirar en el sistema para comprobarlo.
- **A tener en cuenta**: limitaciones, casos que quedan afuera y qué hacer si aparece uno.
- **Referencia**: tarea / ticket y fecha de puesta en producción.

**Decisiones tomadas en conjunto**: tabla `Fecha | Tema | Decisión | Quién la tomó`. Solo decisiones
registradas en el repo (respuestas a consultas, decisiones en `proposal.md`/`design.md`). Respaldan al
responsable si gerencia cuestiona un criterio.

**Pendientes y consultas abiertas**: qué falta, de quién depende y por qué importa.

**Anexo**: cifras de cruces o corridas. Una serie (por ejemplo, diferencias por corrida) va en una
tabla compacta, con una oración que diga qué causa explica cada caída importante.
