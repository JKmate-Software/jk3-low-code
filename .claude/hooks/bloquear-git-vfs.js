#!/usr/bin/env node
// Hook PreToolUse (Bash|PowerShell): bloquea git cuando opera a través de la unidad virtual Z:.
// Con ADA-JK3-FS >= 1.5.1, .git no se ve en Z: y git falla con "not a git repository"; con un ADA
// anterior, git reescribía .git/index a través del VFS (índice corrupto el 2026-10-13).
// Git va siempre con `git -C "<carpeta real>"`.
// Fail-open: ante cualquier error de parseo o excepción sale con 0.

'use strict';

// Separa por ; && || | y saltos de línea, respetando comillas.
function segmentos(comando) {
  const out = [];
  let actual = '';
  let comilla = null;
  for (let i = 0; i < comando.length; i++) {
    const c = comando[i];
    if (comilla) {
      actual += c;
      if (c === comilla) comilla = null;
      continue;
    }
    if (c === '"' || c === "'") { comilla = c; actual += c; continue; }
    if (c === ';' || c === '\n' || c === '\r' || c === '|' || (c === '&' && comando[i + 1] === '&')) {
      out.push(actual);
      actual = '';
      if ((c === '|' || c === '&') && comando[i + 1] === c) i++;
      continue;
    }
    actual += c;
  }
  out.push(actual);
  return out.map((s) => s.trim()).filter(Boolean);
}

// Tokeniza un segmento respetando comillas (las comillas se quitan del token).
function tokens(segmento) {
  const out = [];
  const re = /"([^"]*)"|'([^']*)'|(\S+)/g;
  let m;
  while ((m = re.exec(segmento)) !== null) out.push(m[1] !== undefined ? m[1] : m[2] !== undefined ? m[2] : m[3]);
  return out;
}

const MENSAJE = [
  'BLOQUEADO: git a través de la unidad virtual Z:.',
  'Git va contra la carpeta real del repo (con ADA-JK3-FS >= 1.5.1, .git no existe en Z:):',
  '  git -C "<REPO_REAL_PATH de .env>" <comando>',
  'Si REPO_REAL_PATH no está en .env, pedile la carpeta al desarrollador; no la adivines.',
  'Detalle en CLAUDE.md, "Git — nunca a través de la unidad virtual".',
].join('\n');

function normalizar(ruta) {
  return String(ruta).trim().replace(/^["']|["']$/g, '').replace(/\\/g, '/').toLowerCase();
}

function esZ(ruta) {
  const r = normalizar(ruta);
  return /^z:/.test(r) || r === '/z' || r.startsWith('/z/');
}

function esAbsoluta(ruta) {
  const r = normalizar(ruta);
  return r.startsWith('/') || /^[a-z]:/.test(r) || r.startsWith('~') || r.startsWith('$');
}

// Directorio efectivo tras `ruta` relativa a `cwd` (solo importa si cae o no en Z:).
function resolver(ruta, cwd) {
  return esAbsoluta(ruta) ? ruta : cwd;
}

const CAMBIO_DIR = ['cd', 'set-location', 'sl', 'chdir', 'pushd', 'push-location'];

// Valores de -C, --git-dir y --work-tree de un git. Devuelve { dirC, rutasRepo }.
function opcionesGit(args) {
  let dirC = null;
  const rutasRepo = [];
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    if (a === '-C' && i + 1 < args.length) { dirC = dirC && !esAbsoluta(args[i + 1]) ? dirC : args[i + 1]; i++; continue; }
    const m = /^--(git-dir|work-tree)(?:=(.*))?$/.exec(a);
    if (m) {
      if (m[2] !== undefined) rutasRepo.push(m[2]);
      else if (i + 1 < args.length) rutasRepo.push(args[++i]);
      continue;
    }
    if (!a.startsWith('-')) break; // subcomando: lo que sigue no son opciones globales
  }
  return { dirC, rutasRepo };
}

function comandoBloqueado(comando, cwdInicial) {
  let cwd = cwdInicial || '';
  for (const segmento of segmentos(comando)) {
    const toks = tokens(segmento);
    for (let i = 0; i < toks.length; i++) {
      const nombre = toks[i].toLowerCase().replace(/^.*[\\/]/, '');
      const args = toks.slice(i + 1);
      if (CAMBIO_DIR.includes(nombre) && i === 0) {
        const destino = args.find((a) => !a.startsWith('-'));
        if (destino) cwd = resolver(destino, cwd);
        break;
      }
      // git como comando: primer token, o precedido solo de VAR=valor o del operador & de PowerShell
      const enPosicionDeComando = toks.slice(0, i).every((t) => /^[A-Za-z_][A-Za-z0-9_]*=/.test(t) || t === '&');
      if ((nombre === 'git' || nombre === 'git.exe') && enPosicionDeComando) {
        const { dirC, rutasRepo } = opcionesGit(args);
        if (rutasRepo.some(esZ)) return true;
        const efectivo = dirC ? resolver(dirC, cwd) : cwd;
        if (esZ(efectivo)) return true;
        break;
      }
    }
  }
  return false;
}

function main() {
  let entrada = '';
  process.stdin.setEncoding('utf8');
  process.stdin.on('data', (d) => { entrada += d; });
  process.stdin.on('end', () => {
    try {
      const datos = JSON.parse(entrada);
      const herramienta = datos && datos.tool_name;
      const comando = datos && datos.tool_input && datos.tool_input.command;
      if ((herramienta !== 'Bash' && herramienta !== 'PowerShell') || typeof comando !== 'string') process.exit(0);
      if (comandoBloqueado(comando, datos.cwd || '')) {
        process.stderr.write(MENSAJE + '\n');
        process.exit(2);
      }
      process.exit(0);
    } catch (e) {
      process.exit(0);
    }
  });
  process.stdin.on('error', () => process.exit(0));
}

if (require.main === module) main();

module.exports = { comandoBloqueado };
