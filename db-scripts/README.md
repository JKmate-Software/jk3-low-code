# db-scripts

Scripts SQL de cambios de base de datos originados en changes de OpenSpec (creación o modificación
de objetos: tablas, procedures, vistas, triggers, índices, etc.).

## Estructura

```
db-scripts/
  <NombreFormulario>/
    pendientes/
    aplicados/
    rollback/
    datos-prueba/
```

Una carpeta por formulario (identificador sin prefijo de módulo, igual al primer tramo del
capability-path del change). Si un change puntual toca más de un formulario (caso raro), el agente
pregunta al desarrollador dónde ubicar el script en lugar de asumir una carpeta.

- `pendientes/`: scripts propuestos por un change, esperando la confirmación del programador o su
  aplicación.
- `aplicados/`: registro de todo lo que se ejecutó, con prefijo de fecha `AAAAMMDD-nombre.sql`.

## Flujo

1. **Propuesta** (`jkmate-propose`): el SQL completo de cada task de BD se escribe en
   `<Formulario>/pendientes/<nombre>.sql` y la task lo referencia. Scripts cortos e idempotentes
   (`CREATE OR ALTER`).
2. **Confirmación explícita del programador** (`jkmate-apply`), una vez por grupo: el agente muestra
   todos los `.sql` del change en `pendientes/` (lista y contenido actual) y un solo ok autoriza a
   aplicar todo el grupo mostrado. La aprobación del change o un "seguí" genérico **no** valen como
   confirmación. Si un archivo cambia, se agrega o se quita después del ok, hace falta un ok nuevo; un
   script que aparece más adelante necesita su propio ok.
3. **Aplicación**, según si el server `firebird-escritura` está conectado en la sesión:
   - **Por el agente** (checkouts con escritura habilitada): requiere que `firebird-escritura` esté
     declarado en el `.mcp.json` local y conectado. Hoy solo DESARROLLO. El agente ejecuta el contenido confirmado, en el orden de las tasks, una
     sentencia por llamada a `execute-query`, y se detiene en el primer error sin seguir con el resto
     del grupo (sin rollback: el reporte detalla qué quedó aplicado). Nunca usa
     `execute-batch-queries` para DDL.
   - **Manual** (fallback): el desarrollador corre los scripts confirmados a mano cuando el checkout no
     declara `firebird-escritura` (todos los de producción), el server no está conectado, o
     una sentencia fue rechazada con `SECURITY_ERROR` por el filtro `validateSql`. En ese último caso
     el script **no** se reescribe para esquivar el filtro: queda intacto en `pendientes/`.
     `query_database` de `jk3-*` bloquea DDL, así que no sirve para esto.
4. **Registro**: recién cuando el script se aplicó (por el agente, o tras confirmar el desarrollador
   que lo corrió a mano), se mueve a `<Formulario>/aplicados/AAAAMMDD-nombre.sql` con este encabezado
   en la primera línea, y la task se marca como hecha:

   ```sql
   -- Change: <nombre-change> | Task: <n.m> | Server: <firebird-escritura o manual> | Aplicado: AAAA-MM-DD
   ```

Los scripts que ya estaban en `pendientes/` de changes anteriores siguen el mismo flujo: al
confirmarlos, pueden aplicarse con el server de escritura.

Ver también la regla "Seguridad de datos" en el `CLAUDE.md` raíz del repo y
`docs/automatizacion-modificaciones-bd.md` (arquitectura, configuración y rollback).
