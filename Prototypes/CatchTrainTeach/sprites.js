// The creatures of the prototype, drawn here: the left half of each one, from the outside to the middle, and the right half mirrors it.
// a, b, c: main color, light, dark. w white, k black, o orange, y yellow
const DRAWN = {
Agumon: '....caa ...aaab ...awka ...aaaa ...cwwa ....aaa ..aaacb ..a.abb ....abb ....aab ....cac ...aaa. ...www.',
Biyomon: '.....ab ....aab ...aaaa ...awka ...aaao a...aoo aa.caao aaacabb .aacabb ..cccab ....aaa ....o.. ...oo..',
Candlemon: '......o .....oy .....oy ......k ...wwww ...wkww ...wkww .bwwwww .b.wwkk ...wwww ...bwww ..aaaaa .caaaaa',
Crabmon: '.aa.... aa.a... aaaa.w. .aa..k. ..a.aaa ..aaaaa .caaaab .caaabb ..ccaaa .a.cccc a..a.c. a..a..c .......',
DemiDevimon: '...a... ...aa.. ....aaa a..aaaa aa.awka aaaawka caaaaaa .ccaaaw ..c.aaa ....caa .....w. ....ww. .......',
Elecmon: '..a.... ..aa... ...aab. ..aaaab ..aawka ..aaaaa ...aaww ....aaa .o.caac .oocabb ..ooabb ...aa.. ..ccc..',
Gazimon: '.aa.... .aba... .abaa.. ..aaaaa ...awka ...aaaa ....aak ....aaa ..aaabb .w..abb ....aab ...aa.. ..www..',
Gomamon: '.....o. ....oo. ...aaao ..aaaaa ..awkaa ..aaaak ...awww ..aaaaa .aaaabb aac.abb a...aab ...caaa ..aa.aa',
Gotsumon: '...cc.. ..caaac .caaaaa .aabaaa .aaccca .aywkaa .caaaaa ..ccaaa aa.caaa aaacaab .a.caaa ..caa.. ..aaa..',
Hagurumon: '.....aa .a...aa .aaaaaa ..aaccc ..acwka aaacwka aaacaaa ..acawk ..aaccc .aaaaaa .a...aa .....aa .......',
Kunemon: '....... ....aaa ...aaab ..kkaaa ..akkaa ..aakka ..aaaao ...aaoo ..caaaa ...kkkk ..caaaa ...kkkk ....caa',
Palmon: '...oo.. ..ooo.o ...oooo ....oyy ...aaaa ..aawka ..aaaaa ...aakk ....aaa .aacaab .a..aab .w..caa ...aa.a',
Penguinmon: '....aaa ...aaaa ..aaaww ..aawkw ..aawww ..aawoo .aaaaow .aaawww aaawwww aa.wwww ...awww ....aaa ...oo..',
Salamon: '....... .aa.... .aaawww .cawwww ..wwkww ..wwwww ..bwwkk ...wwww ....aaa ...wwww ..wwwww ..ww.ww ..aa.aa',
Tentomon: '.a..... ..a.... ...aaaa ..aaaab ..kkaaa ..kwkaa ...aaaa .a..cco .aacaaa ...aaab .aacaab ....caa ...a..a',
ToyAgumon: '.....oo ...aaaa ..aaaaa ..awwka ..awwka ..aaaaa ..awwww ....ccc .aaaaaa .aa.aab .ww.aab ...aaaa ..aaa..',
};
const HORNS = '.w..... .ww.... ..ww...'; // evolved creatures get these, and shoulders
const PAINT = [['#f0504a', '#ff9b7d', '#9c1f2b'], ['#6cbcf5', '#c4e8ff', '#2b6cb0'], ['#45bd68', '#a5eeb0', '#1b7540'], ['#f3bf2f', '#ffe88a', '#a8720c']];
const drawings = {};
function drawing(line, evolved) {
  const key = line + (evolved ? 'e' : ''); if (drawings[key]) return drawings[key];
  const [name, , , attribute] = LINES[line], [a, b, c] = PAINT[attribute], ink = { a, b, c, w: '#fff', k: '#0b1220', o: '#ff8f2e', y: '#ffe45c' };
  const rows = [...(evolved ? HORNS.split(' ') : []), ...DRAWN[name].split(' ')], canvas = document.createElement('canvas'), h = rows.length + 2;
  canvas.width = 16; canvas.height = h; const g = canvas.getContext('2d'), at = (x, y) => { const r = rows[y - 1]; if (!r) return '.'; return r[x < 8 ? x - 1 : 14 - x] || '.'; };
  for (let y = 0; y < h; y++) for (let x = 0; x < 16; x++) {
    const p = at(x, y); if (p !== '.') { g.fillStyle = ink[p]; g.fillRect(x, y, 1, 1); if ('abc'.includes(p) && x > 8) { g.fillStyle = '#00122033'; g.fillRect(x, y, 1, 1); } }
    else if ([at(x - 1, y), at(x + 1, y), at(x, y - 1), at(x, y + 1)].some(q => q !== '.')) { g.fillStyle = '#04101d'; g.fillRect(x, y, 1, 1); } // dark line around it
  }
  return drawings[key] = canvas.toDataURL();
}
