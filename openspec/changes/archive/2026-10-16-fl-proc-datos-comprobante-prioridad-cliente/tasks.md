## 1. Definir ubicación del script de BD

- [x] 1.1 Preguntar al desarrollador en qué carpeta `db-scripts/<NombreFormulario>/pendientes/`
      corresponde este script, dado que `PROC_DATOS_COMPROBANTE_JK3` no tiene un formulario
      Low-Code dueño en esta instancia (lo consumen `WEBSERVICE getDatosComprobantesJK3` y
      `REPORTE cuponesPlenitud`, ver proposal.md - Impact y design.md - Open Questions). No asumir
      una carpeta existente.
      **Resuelto:** desarrollador indicó `Z:\PLENITEST\workspace\sql varios`, con subcarpetas
      `pendientes/` y `aplicados/` creadas ahí mismo (no sigue el patrón `db-scripts/<Form>/`).

## 2. Modificar PROC_DATOS_COMPROBANTE_JK3

- [x] 2.1 Escribir el script con el nuevo `CREATE OR ALTER PROCEDURE PROC_DATOS_COMPROBANTE_JK3`
      en `db-scripts/<NombreFormulario definido en 1.1>/pendientes/<fecha>-priorizar-datos-
      comprobante-sobre-cliente.sql`, implementando la decisión de design.md (ancla
      `COMPROBANTES.CLIENTE IS NOT NULL` tras `TRIM`): si tiene valor, asignar `CLIENTE`,
      `CUIT_CLIENTE`, `NRO_DOCUMENTO`, `DIRECCION_CLIENTE`, `LOCALIDAD_CLIENTE`,
      `TELEFONO_CLIENTE` directamente desde las columnas ya leídas de `COMPROBANTES` (sin
      consultar `CLIENTES`/`DOMICILIO_COMPLETO_TODOS_PARAM`); si no, mantener el flujo actual
      (consulta a `CLIENTES` + `DOMICILIO_COMPLETO_TODOS_PARAM`).
      **Escrito en:** `Z:\PLENITEST\workspace\sql varios\pendientes\20261016-priorizar-datos-
      comprobante-sobre-cliente.sql`. Mapeo de columnas confirmado con el desarrollador:
      `COMPROBANTES.CUIT`→`CUIT_CLIENTE`, `COMPROBANTES.NRO_DOCUMENTO`→`NRO_DOCUMENTO`
      (`CUIT2`/`DNI` no se usan). Efecto colateral aceptado por design.md: en la rama "datos
      propios" se omite la consulta a `CLIENTES`, por lo que `CAT_IVA_CLIENTE` (no forma parte
      del bloque de facturación) queda `NULL` para esos comprobantes.
- [x] 2.2 Mantener sin cambios el resto del procedure (detalle de artículos, montos, CAE,
      talonario, empresa/sucursal, etc.) — no tocar ninguna otra sección.
- [x] 2.3 Pedirle confirmación explícita al desarrollador antes de ejecutar el script contra la
      base (regla "Seguridad de datos" de CLAUDE.md). Tras la confirmación, ejecutarlo con
      `query_database` y mover el archivo a `aplicados/` con prefijo `AAAAMMDD-`.
      **Nota:** `query_database` prohíbe DDL explícitamente y `agregar_script_sql_pedido` requiere
      un `formId` que este cambio no tiene (sin formulario dueño) — el desarrollador lo ejecutó
      manualmente y confirmó. Movido a `Z:\PLENITEST\workspace\sql varios\aplicados\20261016-
      priorizar-datos-comprobante-sobre-cliente.sql`.

## 3. Verificar consumidores existentes

- [x] 3.1 Abrir `WEBSERVICE getDatosComprobantesJK3` en el IDE JK3 y confirmar que sus parámetros
      de salida mapean por nombre a las mismas columnas del procedure (sin asumir que alguna
      lógica propia del webservice ya daba por sentado "siempre viene de `CLIENTES`").
      **Verificado:** `SSQL` es `SELECT * FROM PROC_DATOS_COMPROBANTE_JK3(@PCOD_TALONARIO_ENT,
      @PNRO_COMPROBANTE_ENT)` — pass-through directo de todas las columnas, sin lógica propia.
- [x] 3.2 Abrir `REPORTE cuponesPlenitud` y confirmar lo mismo para los campos de facturación que
      imprime (`CLIENTE`, `CUIT_CLIENTE`, `NRO_DOCUMENTO`, `DIRECCION_CLIENTE`,
      `LOCALIDAD_CLIENTE`, `TELEFONO_CLIENTE`).
      **Verificado:** el JSON Stimulsoft bindea cada columna por nombre (`Name`/`NameInSource`)
      desde el dataset `getDatosComprobantesJK3`, sin expresiones condicionales que asuman origen
      cliente.

## 4. Testing automatizado (Playwright)

- [x] 4.1 No aplica un spec de Playwright nuevo — este change no agrega ni modifica un formulario
      Low-Code (no hay UI involucrada), solo un procedure Firebird consumido por un webservice y
      un reporte. La verificación de comportamiento queda cubierta por la sección 5
      (verificación manual/SQL directo).

## 5. Verificación manual

- [x] 5.1 Con el script ya aplicado (tarea 2.3), ejecutar `PROC_DATOS_COMPROBANTE_JK3` por
      `query_database` para: (a) un comprobante real con `CLIENTE` propio cargado en
      `COMPROBANTES` y (b) un comprobante real sin esos datos propios cargados. Confirmar que (a)
      devuelve los datos del comprobante y (b) devuelve los datos del cliente, sin campos
      mezclados entre ambas fuentes — pedir al desarrollador que confirme el resultado (con
      captura o descripción explícita de lo visto), ya que no hay UI para ejercitar el caso vía
      Playwright/Claude in Chrome.
      **Verificado:**
      - (a) `PROC_DATOS_COMPROBANTE_JK3(54, 'M-0012-00734945')` (COMPROBANTES.CLIENTE =
        "EMPRESAS PUBLICAS DE HISPANIA S.A.E.S.P") → devolvió `CLIENTE`, `CUIT_CLIENTE`,
        `NRO_DOCUMENTO`, `DIRECCION_CLIENTE`, `LOCALIDAD_CLIENTE`, `TELEFONO_CLIENTE` idénticos a
        las columnas propias del comprobante.
      - (b) `PROC_DATOS_COMPROBANTE_JK3(38, 'I-0106-00000021')` (sin `CLIENTE` propio,
        `COD_CLIENTE=7448630`) → devolvió los datos de `CLIENTES` ("LEHMANN COSTA FRANCO
        SEGUNDO", CUIT/NRO_DOCUMENTO/TELEFONO verificados contra la tabla `CLIENTES` directamente),
        igual que el comportamiento anterior al fix.
      - Caso de borde detectado durante la verificación: comprobantes con `CLIENTE` propio
        cargado pero `DIRECCION=''` y `BARRIO`/`LOCALIDAD`/`PROVINCIA` cargados (ej.
        `COD_TALONARIO=54, NRO_COMPROBANTE='M-0012-00411740'` y `'M-0012-00411764'`). Se amplió
        el diseño (ver design.md) y se aplicó un segundo script
        (`20261016-fallback-direccion-propia-comprobante.sql`) con un fallback de composición
        (`CALLE + PISO_DEPARTAMENTO + BARRIO + LOCALIDAD + PROVINCIA`, mismo patrón que el
        fallback existente del lado `CLIENTES`). Re-verificado: `M-0012-00411740` ahora devuelve
        `DIRECCION_CLIENTE=' - MEDELLIN - MEDELLIN - ANTIOQUIA'`; los casos (a) y (b) originales
        siguen devolviendo lo mismo que antes.
      - **Confirmado por el desarrollador** (resultado del fallback revisado y aprobado).
