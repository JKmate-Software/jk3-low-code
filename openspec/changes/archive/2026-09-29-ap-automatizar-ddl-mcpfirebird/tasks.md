## 1. Servers mcpFirebird en el `.mcp.json` local de DESARROLLO

- [x] 1.1 Tomar `DbHost`, `DbPort` y la ruta de la base de la entrada `DESARROLLO` de
      `C:\jakemate\ADA_VFS\appsettings.json`, sin copiar la clave a ningún archivo versionado.
- [x] 1.2 Verificar en `D:\Desarrollo\_Repos\mcpFirebird\dist\cli.js` cómo recibe la password (arg
      `--password` o variable `FIREBIRD_PASSWORD`). Elegido: `env.FIREBIRD_PASSWORD` con el valor
      literal en `.mcp.json`, para que no quede en la línea de comandos del proceso (design D7).
- [x] 1.3 Cargar la password de DESARROLLO en `env.FIREBIRD_PASSWORD` de los dos servers del
      `.mcp.json` local (gitignorado). Nunca en un archivo versionado.
- [x] 1.4 Agregar el server de lectura al `.mcp.json` local: `node` + ruta al `dist/cli.js` del fork,
      sin `ALLOW_RAW_SQL` (hoy `firebird-lectura`, ver grupo 9).
- [x] 1.5 Agregar el server de escritura al `.mcp.json` local con `ALLOW_RAW_SQL=true` y sin
      `MCP_FIREBIRD_SKIP_SAFETY_CHECK` (hoy `firebird-escritura`, ver grupo 9).
- [x] 1.6 Pedirle al desarrollador que reinicie la sesión de Claude Code y confirmar que los dos servers
      aparecen conectados. Con el server de lectura, correr un `SELECT` de prueba
      (`SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE`).

## 2. Mapeo de entornos

> Reemplazado (jkmate-update): `mcp-firebird.json` se eliminó en el grupo 9. Los servers tienen nombre
> fijo por checkout (design D1/D2).

- [x] 2.1 Crear `mcp-firebird.json` en la raíz con la forma de design D2: solo la entrada
      `DESARROLLO`, con `lectura` y `escritura`.
- [x] 2.2 Confirmar que `.gitignore` no excluye `mcp-firebird.json` y que el archivo no contiene
      credenciales.

## 3. Skill `jkmate-propose`

> Replanificado (jkmate-update): la primera implementación sacó el staging en `pendientes/`. Hay que
> revertir eso: el SQL se sigue escribiendo en `pendientes/` para que el programador lo valide.

- [x] 3.1 Paso 4 de `.claude/skills/jkmate-propose/SKILL.md`: restaurar `db-scripts/<Formulario>/pendientes/<nombre>.sql`
      como destino del SQL completo de cada task de BD, con la task referenciando ese archivo. Aclarar
      que la ejecución requiere la confirmación explícita del programador y que, después del ok, puede
      aplicarla el agente en entornos con escritura (eso es parte de apply, no de propose). Mantener la
      regla de nombre de `<Formulario>` y el caso multi-formulario.
- [x] 3.2 Pedirle en el mismo paso 4 que prefiera tasks de BD cortas e idempotentes (`CREATE OR ALTER`)
      por el riesgo de aplicación parcial (design D3).
- [x] 3.3 Ajustar la `description`, el paso 7 (resumen final) y los guardrails de ese skill al mismo
      criterio: `pendientes/` sigue siendo el destino y la confirmación del programador es obligatoria.

## 4. Skill `jkmate-apply`

- [x] 4.1 Reescribir el paso 3 de `.claude/skills/jkmate-apply/SKILL.md` con la condición fail-closed:
      `firebird-escritura` conectado; si no, ejecución manual por el desarrollador (design D1/D2;
      simplificado en 9.3).
- [x] 4.2 Documentar la ejecución por el agente **después del ok**: scripts en el orden de las tasks,
      una llamada a `execute-query` por sentencia, parada al primer error (sin ejecutar lo que resta del
      grupo) y prohibido `execute-batch-queries` para DDL. Ante una falla, reportar qué quedó aplicado y
      dejar las tasks sin marcar (design D3).
- [x] 4.3 Documentar la confirmación explícita, una vez por grupo (design D4): mostrar todos los `.sql`
      del change en `pendientes/` (lista y contenido actual) y un solo ok autoriza el grupo. No valen la
      aprobación del change, un "seguí" genérico previo ni un ok sobre un grupo que después cambió;
      cualquier cambio de archivos tras el ok exige confirmación nueva, y un script que aparece más
      adelante necesita su propio ok. Quitar la regla de "SQL congelado / jkmate-update" y la de "no
      pedir confirmación puntual" de la primera implementación.
- [x] 4.4 Documentar el manejo de `SECURITY_ERROR`: nunca reescribir el SQL, detenerse, dejar el script
      intacto en `pendientes/` y pedirle al desarrollador que lo corra a mano (design D5).
- [x] 4.5 Documentar el registro: mover el script de `pendientes/` a `aplicados/<AAAAMMDD>-<nombre>.sql`
      con el encabezado de design D8 (server de escritura o `manual`), y que la task se marca recién
      después.
- [x] 4.6 Documentar la ejecución manual como fallback explícito (sin escritura, server no conectado,
      `SECURITY_ERROR`): tras el ok, el desarrollador corre los scripts y se mueven a `aplicados/` solo
      cuando confirma que los aplicó.
- [x] 4.7 Actualizar la `description`, el paso 5 (resumen final: qué se confirmó, qué aplicó el agente,
      qué quedó para ejecución manual y por qué) y los guardrails.

## 5. Skill `jkmate-archive`

- [x] 5.1 Revertir la extensión del paso 3 de `.claude/skills/jkmate-archive/SKILL.md` (y la línea
      agregada al paso 7) hecha en la primera implementación: como el SQL sigue pasando por
      `pendientes/`, el aviso original por `.sql` pendientes alcanza.

## 6. Documentación

- [x] 6.1 Reescribir la sección "Flujo" de `db-scripts/README.md`: SQL en `pendientes/` → confirmación
      explícita del programador (una por grupo) → aplicación por el agente en entornos con escritura, o
      ejecución manual como fallback (sin escritura, server no conectado, `SECURITY_ERROR`) → movimiento
      a `aplicados/` con encabezado.
- [x] 6.2 Actualizar la sección "Seguridad de datos" de `CLAUDE.md` con el mismo criterio. Dejar
      explícito que la confirmación del programador es obligatoria, que la escritura en producción no
      está habilitada y que `MCP_FIREBIRD_SKIP_SAFETY_CHECK` nunca se activa.
- [x] 6.3 Ajustar `docs/automatizacion-modificaciones-bd.md` (creado en la primera implementación) al
      mismo flujo: arquitectura (servers, mapeo, fail-closed), gate de confirmación por grupo, cómo
      configurar un checkout, rollback (quitar el server de escritura) y límites conocidos (sin
      atomicidad, falsos positivos de `validateSql`).
- [x] 6.4 Revisar que ningún archivo modificado contenga passwords (spec: "Credenciales fuera de
      archivos versionados").
- [x] 6.5 Ajustar `CLAUDE.md` ("Seguridad de datos") y `docs/automatizacion-modificaciones-bd.md`
      ("Configurar un checkout") a la D7 revisada: password literal en `env.FIREBIRD_PASSWORD` del
      `.mcp.json` local, sin variable de entorno de Windows.

## 7. Verificación

- [x] 7.1 Fail-closed: en el checkout de DESARROLLO, desconectar (comentar) temporalmente
      el server de escritura en `.mcp.json` y confirmar que `jkmate-apply`, ante una task de BD
      de prueba ya confirmada, no intenta ejecutar y le pide al desarrollador que la corra a mano.
- [x] 7.2 Aplicación por el agente: con el server conectado, crear y después eliminar el procedure
      descartable `ZZ_PRUEBA_ESCRITURA_MCP` en DESARROLLO. Como todo script, pedir antes la
      confirmación explícita del desarrollador:
      ```sql
      SET TERM ^ ;
      CREATE OR ALTER PROCEDURE ZZ_PRUEBA_ESCRITURA_MCP
      RETURNS (OK INTEGER)
      AS
      BEGIN
        OK = 1;
        SUSPEND;
      END^
      SET TERM ; ^
      ```
      ```sql
      DROP PROCEDURE ZZ_PRUEBA_ESCRITURA_MCP;
      ```
      Confirmar la creación con `SELECT * FROM ZZ_PRUEBA_ESCRITURA_MCP` antes del `DROP`, y confirmar
      la eliminación consultando `RDB$PROCEDURES`. No se registra en `aplicados/` porque no es un
      cambio de negocio.
- [x] 7.3 Después del `CREATE` de 7.2, consultar el procedure también con `query_database` de
      `jk3-DESARROLLO`. Si no lo ve o devuelve metadata vieja, documentar el paso de reconexión en
      `docs/automatizacion-modificaciones-bd.md`.
- [x] 7.4 `SECURITY_ERROR` (antes del `DROP` de 7.2): reenviar el mismo `CREATE OR ALTER PROCEDURE
      ZZ_PRUEBA_ESCRITURA_MCP` con un comentario `-- DELETE placeholder` en el cuerpo. Es un disparador
      conocido del filtro y, si igual pasara, solo recrea el mismo procedure inocuo. Confirmar que
      devuelve `SECURITY_ERROR`. Si no lo devuelve, registrarlo en `docs/automatizacion-modificaciones-bd.md`
      como cambio de comportamiento del filtro.

## 8. Testing automatizado (Playwright)

- [x] 8.1 No aplica: el change no toca ningún formulario ni `playwright/formularios.json`. La
      cobertura es la verificación del grupo 7.

## 9. Nombres fijos sin mapeo y consultas por `firebird-lectura`

> Replanificado (jkmate-update): cada checkout es de una sola instancia, así que el mapeo de
> `mcp-firebird.json` sobraba (design D1, D2, D9).

- [x] 9.1 Renombrar los servers a `firebird-lectura` y `firebird-escritura` en el `.mcp.json` local y
      en `.mcp.json.example`.
- [x] 9.2 Borrar `mcp-firebird.json`.
- [x] 9.3 Crear `.claude/skills/_shared/firebird-mcp.md` con la regla común (D9) y reducir 3.1 de
      `jkmate-apply` a la condición única de D2 (description, 3.2, 3.4, resumen y guardrails incluidos).
- [x] 9.4 Pasar las consultas de `_shared/donde-se-usa.md`, `jkmate-document-form-ayuda` y
      `crear-tarea-dev` a `firebird-lectura` (este último, además, deja de nombrar `jk3-localhost7011`).
- [x] 9.5 Actualizar `CLAUDE.md` ("Seguridad de datos" y "MCP servers"), `db-scripts/README.md` y
      `docs/automatizacion-modificaciones-bd.md` sin referencias a `mcp-firebird.json`.
- [x] 9.6 Reiniciar la sesión de Claude Code y verificar que `firebird-lectura` y `firebird-escritura`
      aparecen conectados; correr `SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE` con `firebird-lectura`.
