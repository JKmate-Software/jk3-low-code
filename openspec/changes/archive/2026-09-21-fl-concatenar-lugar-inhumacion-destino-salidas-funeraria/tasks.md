## 1. Script de base de datos

- [x] 1.1 Escribir el script en `db-scripts/salidas_funeraria/pendientes/concatenar-lugar-inhumacion-destino.sql`
      con `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA`: en el branch `TIPO_SALIDA = 'Cierre'`,
      agregar `LEFT JOIN LUGARES_INHUMACIONES LI ON LI.COD_LUGAR_INHUMACION = S.COD_LUGAR_INHUMACION`
      y componer `DESTINO` como `<subselect ENTIDADES.NOMBRE> || COALESCE(' [' || LI.DESCRIPCION || ']', '')`
      (o equivalente que no agregue corchetes/espacio cuando `COD_LUGAR_INHUMACION` es nulo). El
      branch `'Sin coordinación'` no se modifica.
- [x] 1.2 No ejecutar el script contra la base: queda pendiente de confirmación explícita del
      desarrollador. Una vez confirmado (y ejecutado, si el agente puede vía `query_database`, o
      confirmado por el desarrollador que lo corrió manualmente), mover el archivo a
      `db-scripts/salidas_funeraria/aplicados/AAAAMMDD-concatenar-lugar-inhumacion-destino.sql`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Actualizar `playwright/specs/salidasFuneraria.spec.js` (o `funerariaDestinoFinal.spec.js`,
      según dónde ya se cubre el listado de salidas del día) agregando/ajustando un caso que verifique
      que la fila de un servicio con `COD_LUGAR_INHUMACION` cargado muestra `DESTINO` con el sufijo
      `"[<lugar inhumación>]"`.
- [x] 2.2 Agregar un caso que verifique que un servicio sin `COD_LUGAR_INHUMACION` sigue mostrando
      `DESTINO` sin sufijo (comportamiento actual sin cambios).

## 3. Verificación manual

- [x] 3.1 Con el script aplicado, abrir `abm/salidasFuneraria` contra datos reales y confirmar
      visualmente ambos casos (con y sin lugar de inhumación cargado) en el dashboard TV
      (`#salidasFunTV`) — requiere confirmación del desarrollador, preferentemente con captura.
