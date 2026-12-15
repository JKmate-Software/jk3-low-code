**Tarea JKmate:** #7267 -- OMSA: cubo Origen y Aplicacion de Fondos Detallado con ingresos por grupo de plan
**Ticket JKmate:** #75684 -- CRAR UN CUBO (CUBO DE ORIGEN Y APLICACION DE FONDOS DETALLADO)

## Why

ORGANIZACION MARTINEZ S.A. (OMSA) pide el cubo Desktop "Origen y Aplicación de Fondos Detallado" en
JK3 y, dentro de ese cubo, los ingresos separados en dos grupos: clientes de plan OMSA y Básico por
un lado, y de plan Comunidad por otro. Hoy no hay ningún panel equivalente en su base. Además,
`ORIGEN_APLI_DETAL`, el SP del cubo, falla en producción de OMSA ("string right truncation") por
cinco tipos de comprobante de cobro de más de 40 caracteres. El alcance quedó confirmado en
`docs/explorations/75684-cubo-origen-aplicacion-fondos-detallado-validacion.md` ("Alcance
confirmado").

## What Changes

- Nuevo panel JK3 **"Origen y Aplicacion de Fondos Detallado"** en la base de OMSA, con las mismas
  dimensiones e indicadores que el panel del #75682 (Oasis, ya ajustado al visor), más la dimensión
  **"Grupo de plan"**.
- La dimensión clasifica cada renglón de **ingreso** en `OMSA / BASICO`, `COMUNIDAD` u
  `OTROS INGRESOS`, según el carnet del cliente (`COD_CONFIGURACION` de la cuota cobrada), con la
  regla que confirmó el cliente:
  - Carnet 1 a 10.000: OMSA / BASICO.
  - Carnet 10.001 a 13.418: COMUNIDAD.
  - Carnet mayor a 13.418: según el plan del grupo (32 Comunidad; 33 Básico y 34 OMSA, OMSA / BASICO).
  - Ingresos que no son cobros de cuotas: OTROS INGRESOS. Egresos: NO APLICA.
- Los débitos automáticos por CBU, que en el cubo aparecen como un recaudo sin cliente, se reparten
  entre los grupos según los recibos que componen cada recaudo.
- Disposición del visor: Tipo Resultado › Grupo de plan › Cuenta › Detalle › …, con las columnas DEBE
  y HABER. Así, dentro de INGRESO se ven los totales de cada grupo.
- Nuevo SP `PROC_LIST_ORIGEN_APLI_DET_PLAN` (fuente del panel), que envuelve `ORIGEN_APLI_DETAL` sin
  cambiar su lógica, y nuevos SPs privados `PRV_GET_GRUPO_PLAN_CONFIG` (regla del carnet) y
  `PRV_GET_CUOTAS_GRUPO_MOV` (cuotas cobradas por un movimiento, por grupo).
- `ORIGEN_APLI_DETAL` en la base de OMSA: la salida `TIPO_COMPROBANTE` pasa de VARCHAR(40) a
  VARCHAR(100). Sin otro cambio de lógica.
- Entrega por scripts que el desarrollador aplica a mano en omsa-test y después en producción de
  OMSA, como en el #75682. No se aplica en DESARROLLO.

## Capabilities

### New Capabilities
- `cubos_paneles/cubo-origen-aplicacion-fondos-grupo-plan`: cubo de origen y aplicación de fondos
  detallado con los ingresos clasificados por grupo de plan del cliente (OMSA / Básico, Comunidad).

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: ningún formulario cambia. El panel se ve desde el visor
  "Cubos Paneles" (proceso 100841153) de la base de OMSA. Ese visor necesita la corrección de la
  primera ejecución del change `rg-cubos-paneles-indicadores-primera-ejecucion`, que se actualiza
  desde la central (no es parte de este change).
- **Tools MCP para el cambio estructural**: ninguna.
- **Cambios de BD** (base de OMSA; scripts en `db-scripts/cubos_paneles/otras-bases/`):
  - `ORIGEN_APLI_DETAL` (existente): se amplía una salida. Riesgo por consumidor (el tipo de un campo
    de salida existente cambia, solo se ensancha):
    - `JKMT_DONDE_SE_USA` (DESARROLLO): sin consumidores JK3.
    - Delphi `modulofondos\uCuboOrigenAplicacionDetalles.pas` (`TFormCuboOrigenAplicFondosDetallado`,
      riesgo BAJO): consulta `select * FROM ORIGEN_APLI_DETAL(...)` y toma los campos en tiempo de
      ejecución. Hoy también falla en OMSA y con el cambio vuelve a funcionar. No requiere recompilar.
  - `PROC_LIST_ORIGEN_APLI_DET_PLAN`, `PRV_GET_GRUPO_PLAN_CONFIG` y `PRV_GET_CUOTAS_GRUPO_MOV`: nuevos.
  - Datos de configuración: `PANELES` (1 fila), `PARAMETROS_PANELES` (2), `INDICADORES_PANELES` (2) y
    `DIMENSIONES_PANELES` (25).
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Fuera de alcance** (hallazgos de la exploración):
  - El filtro de `LIST_COBRANZA_CUOTASRED_NOMSA` (panel 5014 "Cobranza Sin Plan Comunidad"), que
    cuenta dos veces los grupos de carnet 10.001 a 13.418.
  - El recaudo de tarjeta de crédito, que el cubo suma dos veces, y las "Transferencia de fondos", que
    cuenta como ingreso. Es el mismo comportamiento que el cubo Desktop: quedan en OTROS INGRESOS.
