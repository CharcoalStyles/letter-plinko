// Decoder for assets/data/words.txt (front-coded word list, see tools/dict/build.py). Node only.
const fs = require('fs');
const path = require('path');
const DEFAULT = path.join(__dirname, '../../assets/data/words.txt');
const HEADER = '#letter-plinko-words 1 ';

function decode(text) {
  const lines = text.split('\n');
  if (!lines[0].startsWith(HEADER)) throw new Error('words.txt: unknown header ' + lines[0]);
  const expected = +lines[0].slice(HEADER.length);
  const out = []; let prev = '';
  for (let i = 1; i < lines.length; i++) {
    const l = lines[i].replace(/\r$/, ''); if (!l) continue;
    prev = prev.slice(0, l.charCodeAt(0) - 48) + l.slice(1); out.push(prev);
  }
  if (out.length !== expected) throw new Error(`words.txt: header says ${expected}, decoded ${out.length}`);
  return out;
}
// Loads the game list, or a JSON array file (e.g. the old Literary Cannon words.json) for comparison.
function load(file) {
  file = file || DEFAULT;
  const text = fs.readFileSync(file, 'utf8');
  return file.endsWith('.json') ? JSON.parse(text) : decode(text);
}
module.exports = { decode, load };
