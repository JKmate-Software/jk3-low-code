## Context

`abm/perfil_usuario_tickets` está montado pero vacío (sin controles, eventos ni dependencias). Ver
`proposal.md` para la motivación y, en particular, la sección final de "What Changes" para la
decisión de reusar `USUARIOS.FOTO_USUARIO` (BLOB) guardando ahí la ruta, sin columna nueva — no se
repite acá.

Dos piezas ya resueltas en el sistema que este change reusa tal cual, sin modificarlas:
- `PRV_ASIG_COLOR_PERFIL_JK` y el criterio de asignación de color (capability
  `usuarios/color-perfil-fijo-usuario`): todo usuario activo ya debería tener
  `USUARIOS.COLOR_PERFIL_JK` asignado al loguearse (vía `PROC_GET_USUARIO_JK3`). Este change solo
  agrega una asignación defensiva (mismo criterio) por si ese invariante no se cumpliera para el
  usuario que abre el formulario.
- El patrón de subida de archivos de `detalleTicket` (`subirArchivoBase64AServidor` →
  `WebapiJKMT.llamada({controlador:"archivos", metodo:"recibirarchivobase64"})` →
  `resultado.URL`): es el único mecanismo confirmado en este repo para llevar una imagen generada
  en el navegador a un archivo físico persistente en el servidor.

## Goals / Non-Goals

**Goals:**
- Resolver y mostrar el avatar del usuario actual (foto o color+iniciales) al abrir el formulario.
- Permitir cargar una foto nueva (recorte circular 1:1) y persistirla de verdad.
- Permitir quitar la foto persistida y volver al placeholder.

**Non-Goals:**
- No se borra el archivo físico en disco al "sacar foto" ni al reemplazar una foto existente por
  una nueva — solo se limpia/reemplaza la referencia en `USUARIOS.FOTO_USUARIO`. Mismo criterio que
  ya tolera el sistema para adjuntos de tickets (no hay borrado físico documentado en ningún flujo
  existente); si se quiere limpieza de archivos huérfanos, es un change aparte.
- No se valida tamaño máximo de imagen más allá de lo que ya valide el controlador
  `archivos/recibirarchivobase64` existente (no se audita ese controlador en este change).

## Decisions

### Reuso de `FOTO_USUARIO` (BLOB) para guardar la ruta, sin columna nueva
Ver decisión documentada en `proposal.md`. Se descarta la columna `VARCHAR(500)` nueva que se había
evaluado inicialmente: se reusa `USUARIOS.FOTO_USUARIO` (BLOB binario, sub_type 0) escribiendo ahí
la ruta relativa como string en vez de bytes de imagen. Firebird no distingue en escritura entre un
`VARCHAR` y un string corto persistido en un campo `BLOB`, así que no hace falta `ALTER TABLE`.

### `PROC_GET_PERFIL_USUARIO_ACTUAL` — una sola consulta trae todo lo necesario para pintar el avatar
```sql
CREATE OR ALTER PROCEDURE PROC_GET_PERFIL_USUARIO_ACTUAL (
    P_COD_USUARIO_ENTRADA INTEGER
)
RETURNS (
    COD_USUARIO INTEGER,
    NOMBRE_MOSTRAR VARCHAR(100),
    COLOR_PERFIL_JK VARCHAR(7),
    FOTO_USUARIO VARCHAR(500)
)
AS
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
DECLARE VARIABLE V_NOMBRE VARCHAR(50);
BEGIN
  SELECT COD_USUARIO, COD_CLIENTE, NOMBRE, COLOR_PERFIL_JK, FOTO_USUARIO
    FROM USUARIOS
    WHERE COD_USUARIO = :P_COD_USUARIO_ENTRADA
    INTO :COD_USUARIO, :V_COD_CLIENTE, :V_NOMBRE, :COLOR_PERFIL_JK, :FOTO_USUARIO;

  IF (:V_COD_CLIENTE IS NOT NULL) THEN
    SELECT NOMBRE FROM CLIENTES WHERE COD_CLIENTE = :V_COD_CLIENTE INTO :NOMBRE_MOSTRAR;
  ELSE
    -- No se usa USUARIOS.ALIAS: un alias de una sola palabra (sin apellido) arruina el cálculo de
    -- iniciales de dos letras (ver ba-avatar-perfil-usuario-tickets, ajuste post-verificación
    -- manual). USUARIOS.NOMBRE siempre trae nombre y apellido.
    NOMBRE_MOSTRAR = :V_NOMBRE;

  IF (:COLOR_PERFIL_JK IS NULL) THEN
  BEGIN
    EXECUTE PROCEDURE PRV_ASIG_COLOR_PERFIL_JK :V_ALIAS RETURNING_VALUES :COLOR_PERFIL_JK;
    UPDATE USUARIOS SET COLOR_PERFIL_JK = :COLOR_PERFIL_JK WHERE COD_USUARIO = :P_COD_USUARIO_ENTRADA;
  END

  SUSPEND;
END
```
No lleva contrato `RESULTADO`/`MENSAJE_ERROR` porque es un `PROC_GET_` de consulta simple (mismo
criterio que `PROC_GET_COLOR_PERFIL_USUARIO`/`PROC_GET_USUARIOS_COLOR_PERFIL`, que tampoco lo
llevan).

### `PROC_INS_FOTO_PERFIL_USUARIO` / `PROC_DEL_FOTO_PERFIL_USUARIO` — sí llevan el contrato estándar
Ambos modifican datos (alta/baja de la referencia a la foto), así que sí llevan
`RESULTADO`/`MENSAJE_ERROR`:
```sql
CREATE OR ALTER PROCEDURE PROC_INS_FOTO_PERFIL_USUARIO (
    P_COD_USUARIO_ENTRADA INTEGER,
    P_RUTA_ENTRADA VARCHAR(500)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  UPDATE USUARIOS SET FOTO_USUARIO = :P_RUTA_ENTRADA
    WHERE COD_USUARIO = :P_COD_USUARIO_ENTRADA;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  SUSPEND;
END
```
```sql
CREATE OR ALTER PROCEDURE PROC_DEL_FOTO_PERFIL_USUARIO (
    P_COD_USUARIO_ENTRADA INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  UPDATE USUARIOS SET FOTO_USUARIO = NULL
    WHERE COD_USUARIO = :P_COD_USUARIO_ENTRADA;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  SUSPEND;
END
```

### `P_COD_USUARIO_ENTRADA` viene del cliente (`_usuario.COD_USUARIO`), sin verificación adicional en el SP
Mismo patrón que el resto de los webservices de este repo que reciben un `COD_USUARIO`/`COD_*`
desde JS (ej. `PROC_GET_COLOR_PERFIL_USUARIO`): la validación de sesión/token es responsabilidad de
la capa de `WebserviceJKMT`/backend, no del SP. No se introduce ningún mecanismo nuevo de
autorización en este change.

### UI: adaptar (no reusar en vivo) las funciones `perfilFoto*` de `pruebaAdjuntos`
El prototipo (`abm/pruebaAdjuntos`, capability `prueba_adjuntos/prototipo-recorte-foto-perfil`) es
100% client-side e intencionalmente no se modifica. Este change copia y adapta esa lógica
(`perfilFotoIniciales`, `perfilFotoDibujarEn`, zoom/arrastre, etc.) dentro del propio
`eventos/170771190-FORM_SCRIPTS.js` de `perfil_usuario_tickets`, agregándole:
- `cargarPerfilUsuarioActual()`: invocada en `onLoad`, pinta el avatar inicial.
- `perfilFotoConfirmarYGuardar()`: reemplaza al `perfilFotoConfirmar()` del prototipo — en vez de
  solo hacer `toDataURL()` y pintar el `<img>` en memoria, sube el resultado con
  `subirArchivoBase64AServidor` (misma función que `detalleTicket`, copiada/adaptada), pasando
  `"perfiles"` como folder (ya creada en el backend, en vez del default `"others"` — mismo patrón
  que `"ticket"` en `detalleTicket`/`emisionReclamo`) y recién en el callback de éxito llama a
  `PROC_INS_FOTO_PERFIL_USUARIO`.
- `perfilFotoDejarSinFotoYGuardar()`: reemplaza a `perfilFotoDejarSinFoto()` — agrega la llamada a
  `PROC_DEL_FOTO_PERFIL_USUARIO` antes de actualizar el DOM.

## Risks / Trade-offs

- [Archivo físico huérfano al reemplazar/quitar una foto] → Aceptado como Non-Goal (ver arriba);
  mismo comportamiento que adjuntos de tickets hoy.
- [`USUARIOS.FOTO_USUARIO` cambia de propósito: de BLOB binario de imagen (sin uso real hoy) a
  string de ruta] → Aceptado y documentado en `proposal.md`/este archivo; no se agrega columna
  nueva, no hay otro objeto que dependa de `FOTO_USUARIO` (confirmado por `RDB$DEPENDENCIES`).
- [Doble asignación de color de perfil: `PROC_GET_USUARIO_JK3` en el login y el fallback acá] →
  Es intencional y defensivo (ver capability `usuarios/color-perfil-fijo-usuario`); si el login ya
  lo asignó, el `IF` acá nunca se ejecuta.

## Migration Plan

1. DDL de los 3 procedures (sin `ALTER TABLE` — se reusa `USUARIOS.FOTO_USUARIO` tal cual existe)
   vía script en `db-scripts/perfil_usuario_tickets/pendientes/`, aplicado recién tras confirmación
   explícita del desarrollador (ver `tasks.md`).
2. Alta de los 3 webservices y link al formulario (`linkear_webservice_formulario`), declarándolos
   en `dependencias/dependencias.json`.
3. Controles + eventos del formulario, `compilar_y_previsualizar` al final.
4. Sin rollback especial: si algo falla, el formulario queda sin la funcionalidad nueva (no hay
   dato previo que migrar ni usuarios con `FOTO_USUARIO` cargada todavía).
