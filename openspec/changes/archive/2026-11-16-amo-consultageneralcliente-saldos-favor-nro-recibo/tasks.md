## 1. Verificación previa en la base de Honduras (solo lectura)

- [x] 1.1 Con `firebird-clientes` y el alias de Honduras (sale de `list-databases`; si es ambiguo,
      preguntar), comparar `RDB$PROCEDURE_SOURCE` de `PROC_GET_SALDOS_A_FAVOR` y
      `PROC_GET_SALDOS_A_FAVOR_PARAM` contra DESARROLLO. Verificado si ambos SPs existen en Honduras y
      devuelven `NRO_COMPROBANTE_SALDO` con el mismo cálculo. Si difieren, parar y consultar al
      desarrollador antes de seguir.
- [x] 1.2 En Honduras, correr la consulta del caso de ejemplo:
      `SELECT S.COD_SALDO_A_FAVOR, S.COD_CLIENTE, S.NRO_COMPROBANTE, M.NRO_COMPROBANTE AS NRO_MOV, M.NRO_COMPROBANTE_FONDO FROM SALDOS_A_FAVOR S LEFT JOIN MOVIMIENTOS_FONDOS M ON M.COD_MOVIMIENTO_FONDO = S.COD_MOVIMIENTO_FONDO WHERE S.FECHA = '2026-10-27' AND (S.SALDO = 1895.25 OR S.MONTO = 1895.25)`.
      Verificado si `NRO_MOV` (o, si viene vacío, `NRO_COMPROBANTE_FONDO`) es exactamente `Z-0017-00037852`.
      Si trae solo una parte del número (sin prefijo), parar y avisar: hay que alinear el formato con
      el recibo impreso (`PROC_GET_FORMATO_COMPROBANTE`), y eso amplía el alcance de este change.
      > 2026-11-16 (corrido a mano por el dev en HON): 1.1 fuentes con el mismo largo que DESARROLLO
      > (836 / 2113). 1.2 `COD_SALDO_A_FAVOR` 54331, cliente 1085102 → `NRO_MOV` = `Z-0017-00037852`
      > completo. `PROC_GET_SALDOS_A_FAVOR_PARAM(1085102, 1)` devuelve `Z-0017-00037852` (27/10/2026)
      > y `Z-0017-00037480` (26/09/2026). Todos los saldos de ese cliente ya tienen `SALDO = 0`, así
      > que no se ven en la pestaña: para 6.1 hace falta otro saldo pendiente originado en un cobro.

## 2. Webservice `Get_Saldos_aFavor_Consulta`

- [x] 2.1 Con `modificar_webservice` sobre `Get_Saldos_aFavor_Consulta` (COD 100395277), reemplazar el SSQL por:
      ```sql
      SELECT P.TALONARIO, P.NRO_COMPROBANTE_SALDO AS NRO_COMPROBANTE, P.FECHA, P.SALDO
      FROM PROC_GET_SALDOS_A_FAVOR(@COD_CLIENTE) P
      ORDER BY FECHA DESC
      ```
      Sin tocar parámetros (`COD_CLIENTE`). Verificado si la tool responde con éxito.
- [x] 2.2 Releer el webservice en frío con `consultar_webservice_por_codigo(100395277)`. Verificado si
      el SSQL es el de 2.1 y NOMBRE (`Get_Saldos_aFavor_Consulta`), TIPO (`DATASET_SQL`),
      REQUIERE_TOKEN (0) y COD_CATEGORIA_WEBSERVICE (1000) no cambiaron. Confirmar también con
      `consultar_parametros_webservice` que `COD_CLIENTE` sigue registrado.
- [x] 2.3 Ejecutar el mismo SELECT del SSQL con `query_database` en DESARROLLO para los clientes 364073 y
      470589 (`@COD_CLIENTE` reemplazado por el código). Verificado si 364073 trae `X-0001-00027373` en
      `NRO_COMPROBANTE` para el saldo del 19/06/2025, y 470589 trae `0-0001-20241023` para el del
      23/10/2024. Sumar un cliente con saldo de comprobante del talonario
      (`SALDOS_A_FAVOR.NRO_COMPROBANTE` no nulo y `SALDO > 0`) y verificar que su número no cambió.

## 3. Formulario (sin cambios estructurales)

- [x] 3.1 Confirmar que no hace falta tocar `GRID_SALDO_FAVOR` ni `cargarSaldosFavor()`: buscar en
      `JK3-ADA/Forms/1002011519-consultageneralcliente/form.json` la columna de `GRID_SALDO_FAVOR`
      enlazada a `NRO_COMPROBANTE`. Verificado si existe con ese campo. No se usa
      `modificar_columna_grilla` ni `crear_evento_*`, así que no hace falta `compilar_y_previsualizar`.
      Si la columna no está enlazada a `NRO_COMPROBANTE`, parar y revisar el diseño.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 `consultageneralcliente` ya está en `playwright/formularios.json` (smoke genérico) y tiene
      spec propio (`playwright/specs/consultageneralcliente.spec.js`). Este change no agrega spec:
      los datos de prueba dependen de cada instancia y el smoke no valida contenido de negocio.
      Correr `npm test -- -g "consultageneralcliente"` desde el toolchain de `playwright/` (sin
      `npm install` dentro de `playwright/`). Verificado si pasa en verde.

## 5. Testing con Claude in Chrome

- [ ] 5.1 En DESARROLLO, abrir Consulta General de Cliente, buscar el cliente 364073 y abrir la pestaña
      "Saldos a Favor". Verificado si la fila del 19/06/2025 muestra `X-0001-00027373` en "Nro
      Comprobante" y si el mismo número aparece en la pestaña "Pagos Clientes" para ese cobro.
      Repetir con 470589 (fila del 23/10/2024 → `0-0001-20241023`) y con el cliente de saldo por
      comprobante de la tarea 2.3. En ningún caso deben aparecer errores en pantalla ni en consola.

## 6. Verificación manual

- [x] 6.1 Una vez desplegado en Honduras, el desarrollador confirma (con captura) que el caso REYES
      LOPEZ ISABEL XIOMARA (DNI 0101-1969-00240), saldo de L 1,895.25 del 27/10/2026, muestra
      `Z-0017-00037852` en "Nro Comprobante", igual que el recibo impreso. Es la base del cliente:
      no se puede reproducir desde DESARROLLO.
      > 2026-11-16: el caso REYES LOPEZ ya tiene `SALDO = 0` y no aparece en la pestaña (ver 1.2). Se
      > verificó en Honduras, con el webservice desplegado, sobre el cliente 2038631 (RAMOS HERNANDEZ
      > CLAUDIA ROSIO): la pestaña Saldos a Favor muestra `Z-0003-00046100` (L 20,556.25) y
      > `Z-0003-00046099` (L 32,067.75), del 16/11/2026, y la suma coincide con el "Saldo a favor" de
      > la cabecera (L 52,624.00). Captura tomada por el dev.
