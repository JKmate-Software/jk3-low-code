# Formularios Delphi como referencia (referencia compartida de los skills jkmate-*)

No es un skill: lo leen `jkmate-explore` (pedidos sobre el sistema Delphi o de migrar un formulario a
JK3) y `jkmate-explore`/`jkmate-propose` cuando el pedido nombra un archivo o formulario Delphi como
referencia ("mirá cómo está hecho abmclientes.pas"). El código es una copia local de solo lectura
sincronizada desde JEDI VCS (`tools/delphi-sync/README.md`): **nunca se edita** y no ve cambios sin
enviar al VCS.

## 1. Disponibilidad

Leé `DELPHI_SRC_PATH` de `.env` (raíz del repo). Si falta o la carpeta no existe, decilo en una línea
y pedí el archivo o la ruta (o que el desarrollador configure el sync): **no inventes la lógica** del
formulario a partir del nombre.

El índice está en `<DELPHI_SRC_PATH>\_indice\`: `forms.json` (formularios) y `sp-usos.json` (SPs).
Rutas relativas a `DELPHI_SRC_PATH`; `proyecto` es la carpeta de primer nivel (proyecto del VCS).

## 2. Ubicar el formulario o archivo

Según cómo lo nombre el pedido:

- **Nombre de archivo** (`abmclientes.pas`, `abmclientes.dfm`, `abmclientes`): `Glob` en
  `DELPHI_SRC_PATH` con `**/<nombre>.pas` y `**/<nombre>.dfm` (sin distinguir mayúsculas; si el
  pedido no trae extensión, buscá ambas).
- **Título que ve el usuario** ("la pantalla de ABM de Clientes"): buscá en `forms.json` por
  `caption` (contiene, sin distinguir mayúsculas ni acentos); también sirve `clase` (`TFrmClientes`)
  o `nombre`. Cada entrada trae `pas`, `dfm` y `proyecto`.
- **Un SP** ("el formulario Delphi que usa `PROC_X`"): clave del SP en `sp-usos.json`.

Resultado:

- **Uno solo**: seguí con el paso 3.
- **Varios** (mismo nombre en más de un proyecto, o varios `caption` parecidos): listá las rutas
  candidatas con su proyecto (y `caption` si vino de `forms.json`) y **preguntá cuál usar**; no elijas
  vos.
- **Ninguno**: decilo y pedí el archivo o la ruta exacta. No sigas con un formulario "parecido".

## 3. Leer el formulario

Leé siempre el par `.dfm` + `.pas` (mismo nombre de base). Son texto en Windows-1252; en los `.dfm`, los
acentos de los literales suelen venir como códigos (`'Direcci'#243'n'` = "Dirección").

**`.dfm`** (estructura): árbol de `object <Nombre>: <Tipo>` ... `end` (también `inherited`/`inline`
si el formulario hereda de otro: leé también el padre).

- Controles visibles y su jerarquía (`TPanel`, `TGroupBox`, `TPageControl`/`TTabSheet`, `TEdit`,
  `TComboBox`, `TDBGrid`, `TButton`...), con `Caption`, `Visible`, `Enabled`, `ReadOnly`, `MaxLength`.
- Datos: datasets (`TIBQuery`, `TIBStoredProc`, `TClientDataSet`, `TADOQuery`...) con su
  `SQL.Strings`, `StoredProcName` y `Params`; `DataSource`/`DataField` que bindean controles a campos.
- Bindings de eventos: `OnClick = btnGrabarClick`, `OnChange`, `OnExit`, `OnCreate`/`OnShow` del
  formulario, `OnCalcFields`... Cada uno apunta a un método del `.pas`.

**`.pas`** (comportamiento):

- Los handlers (`procedure TFrmX.btnGrabarClick(Sender: TObject)`): validaciones, cálculos, llamadas a
  SPs (`ExecProc`, `Open`, `ParamByName(...)`), habilitado/ocultado de controles, mensajes al usuario.
- `FormCreate`/`FormShow`: valores iniciales y carga de combos.
- Units de `uses` propias del sistema (utilidades compartidas): seguilas solo si el handler depende
  de ellas para entender la regla.
- SQL armado en código (`SQL.Text := ... + ...`): anotalo, porque no se ve en el `.dfm`.

Resumí: controles principales, origen de datos (SPs/SQL), reglas de negocio de cada handler y el
flujo (qué pasa al abrir, al cambiar X, al grabar). Citá los objetos por su nombre real
(`btnGrabar`, `spGrabar`, `PROC_X`).

## 4. Traducción a JK3

| Delphi | JK3 |
|---|---|
| Control del `.dfm` | Control con `crear_control` (tipo según `listar_tipos_control` y `docs/convenciones/preferencias-formularios.md`); el ancho va por `RESPONSIVE`, no por `Width`/`Left`. |
| Panel / GroupBox / TabSheet | Contenedor (`contenedorPadreId`). |
| `TDBGrid` sobre un dataset | Grilla con columnas (`agregar_columna_grilla`). |
| Handler (`OnClick`, `OnChange`, `OnExit`...) | Evento JS con `crear_evento_control` / `crear_evento_formulario` (`FormCreate`/`FormShow` → `onLoad`); confirmar el tipo de evento en `relaciones_controles` de `skills/esquema-eventos.json`. |
| `TIBStoredProc` / `ExecProc` de un SP existente | Webservice sobre ese SP (`crear_webservice_desde_procedure`) llamado con `WebserviceJKMT.Ejecutar()`. |
| SQL embebido en `SQL.Strings` o armado en el `.pas` | SP nuevo (script en `db-scripts/`, flujo de `jkmate-propose`) + webservice; nunca SQL desde el JS. |
| Búsquedas / lookups | Browser (`crear_browser`) o SELECTDATASET. |
| `ShowMessage` / `MessageDlg` | Mensajes según `preferencias-formularios.md`. |

Si el SP que usa el formulario Delphi se va a modificar para JK3, corré "Consumidores Delphi" de
`_shared/donde-se-usa.md`: el ejecutable Delphi puede seguir usándolo.

## 5. Referencia nombrada en un pedido

Cuando el pedido a `jkmate-explore` o `jkmate-propose` nombra un `.pas`/`.dfm` o un formulario Delphi
como referencia:

1. Ubicalo según el paso 2 (varios candidatos o ninguno: preguntá, sin elegir ni inventar).
2. Leé `.pas` y `.dfm` según el paso 3 y quedate con la lógica que pide el pedido (no hace falta
   resumir todo el formulario).
3. En `jkmate-propose`, `design.md` cita la **ruta relativa a `DELPHI_SRC_PATH`** de cada archivo
   leído (ej. `Ventas\abmclientes.pas`, `Ventas\abmclientes.dfm`) y **qué lógica se reutiliza** (handler,
   validación, SQL, SP), con su nombre real. En `jkmate-explore`, lo mismo en la conversación.
