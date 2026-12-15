// Genera un .xlsx minimo (OOXML) a mano, sin dependencias externas (zlib ya trae
// deflateRawSync/crc32 desde Node 21+). Cada celda se escribe como inlineStr para
// no necesitar sharedStrings.xml -- alcanza para los fixtures de test, que solo
// necesitan texto plano (fechas y codigos incluidos, como el cliente real los
// manda a WebserviceJKMT.Ejecutar).
const zlib = require('zlib');

function xmlEscape(value) {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function columnLetter(index) {
  let n = index + 1;
  let letters = '';
  while (n > 0) {
    const rem = (n - 1) % 26;
    letters = String.fromCharCode(65 + rem) + letters;
    n = Math.floor((n - 1) / 26);
  }
  return letters;
}

// Serial de fecha de Excel (dias desde 1899-12-30, epoch con el bug de leap year
// de Excel incluido). Valido para cualquier fecha real de test (posterior a
// 1900-03-01) -- alcanza para fixtures, no para uso general.
function excelDateSerial(fechaDDMMYYYY) {
  const [dia, mes, anio] = fechaDDMMYYYY.split('/').map(Number);
  const ms = Date.UTC(anio, mes - 1, dia) - Date.UTC(1899, 11, 30);
  return Math.round(ms / 86400000);
}

function buildSheetXml(rows) {
  const rowsXml = rows.map((row, rowIndex) => {
    const rowNum = rowIndex + 1;
    const cellsXml = row.map((value, colIndex) => {
      if (value === null || value === undefined || value === '') return '';
      const ref = `${columnLetter(colIndex)}${rowNum}`;
      // Celda de fecha nativa de Excel (numero de serie + estilo con formato de
      // fecha), a diferencia del resto de las celdas que son texto plano
      // (inlineStr) -- usada para el fixture que cubre la tarea 8.1.
      if (typeof value === 'object' && value.excelDate) {
        return `<c r="${ref}" s="1"><v>${excelDateSerial(value.excelDate)}</v></c>`;
      }
      return `<c r="${ref}" t="inlineStr"><is><t xml:space="preserve">${xmlEscape(value)}</t></is></c>`;
    }).join('');
    return `<row r="${rowNum}">${cellsXml}</row>`;
  }).join('');

  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n` +
    `<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">` +
    `<sheetData>${rowsXml}</sheetData></worksheet>`;
}

// Estilo minimo con 2 cellXfs: indice 0 (default, sin formato) e indice 1
// (numFmtId=14, formato de fecha corto incorporado de Excel) -- referenciado por
// las celdas de fecha nativa con s="1". SheetJS solo convierte una celda numerica
// a Date (con cellDates:true) si su estilo tiene un numFmt de fecha.
const STYLES_XML = `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n` +
  `<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">` +
  `<fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts>` +
  `<fills count="1"><fill><patternFill patternType="none"/></fill></fills>` +
  `<borders count="1"><border/></borders>` +
  `<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>` +
  `<cellXfs count="2">` +
  `<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>` +
  `<xf numFmtId="14" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>` +
  `</cellXfs>` +
  `</styleSheet>`;

function buildWorkbookXml(sheetNames) {
  const sheetsXml = sheetNames.map((name, i) =>
    `<sheet name="${xmlEscape(name)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>`
  ).join('');
  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n` +
    `<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" ` +
    `xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">` +
    `<sheets>${sheetsXml}</sheets></workbook>`;
}

function buildWorkbookRelsXml(sheetNames) {
  const relsXml = sheetNames.map((_, i) =>
    `<Relationship Id="rId${i + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet${i + 1}.xml"/>`
  ).join('');
  const stylesRel = `<Relationship Id="rId${sheetNames.length + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>`;
  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n` +
    `<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">${relsXml}${stylesRel}</Relationships>`;
}

function buildContentTypesXml(sheetNames) {
  const overridesXml = sheetNames.map((_, i) =>
    `<Override PartName="/xl/worksheets/sheet${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>`
  ).join('');
  return `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n` +
    `<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">` +
    `<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>` +
    `<Default Extension="xml" ContentType="application/xml"/>` +
    `<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>` +
    `<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>` +
    `${overridesXml}</Types>`;
}

const ROOT_RELS_XML = `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n` +
  `<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">` +
  `<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>` +
  `</Relationships>`;

function zipEntries(files) {
  const localParts = [];
  const centralParts = [];
  let offset = 0;

  for (const { name, data } of files) {
    const nameBuf = Buffer.from(name, 'utf8');
    const compressed = zlib.deflateRawSync(data);
    const crc = zlib.crc32(data);

    const localHeader = Buffer.alloc(30);
    localHeader.writeUInt32LE(0x04034b50, 0);
    localHeader.writeUInt16LE(20, 4);
    localHeader.writeUInt16LE(0, 6);
    localHeader.writeUInt16LE(8, 8);
    localHeader.writeUInt16LE(0, 10);
    localHeader.writeUInt16LE(0, 12);
    localHeader.writeUInt32LE(crc, 14);
    localHeader.writeUInt32LE(compressed.length, 18);
    localHeader.writeUInt32LE(data.length, 22);
    localHeader.writeUInt16LE(nameBuf.length, 26);
    localHeader.writeUInt16LE(0, 28);

    localParts.push(localHeader, nameBuf, compressed);

    const centralHeader = Buffer.alloc(46);
    centralHeader.writeUInt32LE(0x02014b50, 0);
    centralHeader.writeUInt16LE(20, 4);
    centralHeader.writeUInt16LE(20, 6);
    centralHeader.writeUInt16LE(0, 8);
    centralHeader.writeUInt16LE(8, 10);
    centralHeader.writeUInt16LE(0, 12);
    centralHeader.writeUInt16LE(0, 14);
    centralHeader.writeUInt32LE(crc, 16);
    centralHeader.writeUInt32LE(compressed.length, 20);
    centralHeader.writeUInt32LE(data.length, 24);
    centralHeader.writeUInt16LE(nameBuf.length, 28);
    centralHeader.writeUInt16LE(0, 30);
    centralHeader.writeUInt16LE(0, 32);
    centralHeader.writeUInt16LE(0, 34);
    centralHeader.writeUInt16LE(0, 36);
    centralHeader.writeUInt32LE(0, 38);
    centralHeader.writeUInt32LE(offset, 42);

    centralParts.push(centralHeader, nameBuf);

    offset += localHeader.length + nameBuf.length + compressed.length;
  }

  const centralDirStart = offset;
  const centralDir = Buffer.concat(centralParts);

  const end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50, 0);
  end.writeUInt16LE(0, 4);
  end.writeUInt16LE(0, 6);
  end.writeUInt16LE(files.length, 8);
  end.writeUInt16LE(files.length, 10);
  end.writeUInt32LE(centralDir.length, 12);
  end.writeUInt32LE(centralDirStart, 16);
  end.writeUInt16LE(0, 20);

  return Buffer.concat([...localParts, centralDir, end]);
}

/**
 * @param {Array<{name: string, rows: Array<Array<string|{excelDate: string}>>}>} sheets
 *   Cada celda es texto plano, o `{ excelDate: 'DD/MM/YYYY' }` para simular una
 *   celda de Excel con formato de fecha nativo (no de texto) -- se escribe como
 *   numero de serie con el estilo de fecha de STYLES_XML.
 * @returns {Buffer}
 */
function buildXlsxBuffer(sheets) {
  const sheetNames = sheets.map((s) => s.name);

  const files = [
    { name: '[Content_Types].xml', data: Buffer.from(buildContentTypesXml(sheetNames), 'utf8') },
    { name: '_rels/.rels', data: Buffer.from(ROOT_RELS_XML, 'utf8') },
    { name: 'xl/workbook.xml', data: Buffer.from(buildWorkbookXml(sheetNames), 'utf8') },
    { name: 'xl/_rels/workbook.xml.rels', data: Buffer.from(buildWorkbookRelsXml(sheetNames), 'utf8') },
    { name: 'xl/styles.xml', data: Buffer.from(STYLES_XML, 'utf8') },
    ...sheets.map((s, i) => ({
      name: `xl/worksheets/sheet${i + 1}.xml`,
      data: Buffer.from(buildSheetXml(s.rows), 'utf8'),
    })),
  ];

  return zipEntries(files);
}

module.exports = { buildXlsxBuffer };
