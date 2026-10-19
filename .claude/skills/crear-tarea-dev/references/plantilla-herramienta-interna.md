# Plantilla: tarea de herramienta interna

Para quien va a **implementar o modificar tooling propio del equipo fuera de JK3**: un servidor MCP,
un skill, un hook, un script, un plugin, o el flujo de trabajo de cualquier repo propio (en
`D:\Desarrollo\_Repos\`, `D:\Desarrollo\Delphi` u otra ruta) que no sea un formulario/objeto de
`JK3-ADA/`. Si el repo lleva un `todo.md` o similar con lo pendiente, usarlo como base.

- **Verificar objetos JK3**: no (saltear el paso 3 del skill). En su lugar, revisar el repo: si tiene
  un change de OpenSpec para este trabajo (`openspec/changes/<nombre>/`), leer su `proposal.md` y
  `tasks.md` y basar la tarea en ellos. Citarlos en Referencias y resumir: no copiar las specs.
- **Tipo de asignación sugerido**: 1 (Desarrollo).
- **Mínimo obligatorio**: Resumen y Criterios de aceptación.
- Las rutas de repos van tal cual (p. ej. `D:\Desarrollo\_Repos\<repo>`): sirven para ubicar el código.
- Para git sobre ese repo vale la misma regla que en este: lecturas con `GIT_OPTIONAL_LOCKS=0`.

## Estructura

```markdown
## Resumen
[Qué hay que implementar y en qué repo, en 2-3 líneas]

## Análisis
[El problema actual, quién usa la herramienta (programadores, agentes, otros repos) y por qué hace
falta el cambio.]

## Objetivos
- [Qué tiene que lograr la tarea: funciones, argumentos, tools, comportamiento nuevo]

## Fuera de alcance
- [Changes relacionados que van aparte, migración de consumidores, etc.]

## Criterios de aceptación
- [Compatibilidad hacia atrás: qué tiene que seguir funcionando igual que hoy.]
- [Build y tests del repo completos sin fallas, y tests puntuales de lo nuevo.]
- [Prueba real con el consumidor (p. ej. desde Claude Code con el .mcp.json real).]
- [Seguridad: credenciales que nunca se exponen, si aplica.]
- [Documentación y CHANGELOG/versión actualizados, si el repo los lleva.]

## Especificaciones técnicas
- Repo: [ruta]
- Módulos/archivos afectados: [lista]
- [Decisiones de diseño relevantes ya tomadas en el change]

## Impacto en consumidores
- [Qué repos, .mcp.json, skills o personas tienen que actualizar algo después, y si eso entra o no
  en esta tarea.]

## Referencias
- Change de OpenSpec: [repo]/openspec/changes/[nombre] (si aplica)
- Ticket asociado: #[nro] (si aplica)
```
