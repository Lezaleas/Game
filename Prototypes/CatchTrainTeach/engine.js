// The rules of the prototype, without anything of the screen
const NONE = SKILLS.length, SIZE = NONE + 1, ROUNDS = 12, SEE = 2, EVOLVED_POWER = 5;
const EVOLVED = [0, 0, 1, 1, 1, 2, 2, 3, 3, 4, 4, 4, 4]; // how many creatures of each team are evolved, by round
const NEED = [8, 16, 28, 42, 56, 70, 82, 92, 100, 106, 111, 115]; // power that each fight asks for
const START = ['Agumon', 'Gazimon', 'Elecmon', 'Tentomon'].map(n => LINES.findIndex(l => l[0] === n));

const ALONE = new Int32Array(SIZE), TOGETHER = new Int32Array(SIZE * SIZE);
SKILLS.forEach((s, i) => { ALONE[i] = s[2]; PAIRS[i].forEach((v, j) => TOGETHER[i * SIZE + j] = TOGETHER[j * SIZE + i] = v); TOGETHER[i * SIZE + i] = -999; }); // the same skill counts once

const ORDERS = []; (function go(p) { if (p.length === 4) ORDERS.push(p); else for (let i = 0; i < 4; i++) if (!p.includes(i)) go([...p, i]); })([]);

// The best set of skills of a team: at most one from each creature and one from each slot
function skillPower(team) {
  let top = 0;
  for (const o of ORDERS) {
    const a = team[0].skills[o[0]], b = team[1].skills[o[1]], c = team[2].skills[o[2]], d = team[3].skills[o[3]];
    const A = ALONE[a], B = ALONE[b], C = ALONE[c], D = ALONE[d], pa = a * SIZE, pb = b * SIZE, pc = c * SIZE;
    const ab = TOGETHER[pa + b], ac = TOGETHER[pa + c], ad = TOGETHER[pa + d], bc = TOGETHER[pb + c], bd = TOGETHER[pb + d], cd = TOGETHER[pc + d];
    const AB = A + B + ab, CD = C + D + cd, ABC = AB + C + ac + bc, ABD = AB + D + ad + bd, ACD = A + CD + ac + ad, BCD = B + CD + bc + bd;
    top = Math.max(top, A, B, C, D, AB, CD, A + C + ac, A + D + ad, B + C + bc, B + D + bd, ABC, ABD, ACD, BCD, ABC + D + ad + bd + cd);
  }
  return top;
}
const power = team => skillPower(team) + EVOLVED_POWER * (team[0].level + team[1].level + team[2].level + team[3].level);

// The same set, as a list of [creature, slot], to show it
function bestSet(team) {
  let top = 0, best = [];
  (function go(c, set, value) {
    if (value > top) { top = value; best = set; }
    for (let x = c; x < 4; x++) for (let slot = 0; slot < 4; slot++) {
      const s = team[x].skills[slot]; if (s === NONE || set.some(p => p[1] === slot)) continue;
      go(x + 1, [...set, [x, slot]], set.reduce((v, p) => v + TOGETHER[s * SIZE + team[p[0]].skills[p[1]]], value + ALONE[s]));
    }
  })(0, [], 0);
  return best;
}

class Random {
  constructor(seed) { this.s = seed >>> 0; }
  next() { this.s = (this.s + 0x6D2B79F5) >>> 0; let t = this.s; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }
  below(n) { return Math.floor(this.next() * n); }
}
const randomTeam = r => { const t = []; while (t.length < 4) { const x = r.below(LINES.length); if (!t.includes(x)) t.push(x); } return t; };
const catchable = (state, lane, x, ahead = 0) => creature(state.lanes[lane][state.at[lane] + ahead][x], x < EVOLVED[state.round + ahead]);
function creature(line, evolved) {
  const [first, second] = LINES[line][2];
  return { line, level: evolved ? 1 : 0, skills: [first, evolved ? second : NONE, NONE, NONE], training: LINES[line][4] };
}
function newGame(seed) {
  const r = new Random(seed), team = START.map(line => ({ ...creature(line, false), training: 0 }));
  return { round: 0, team, lanes: [0, 1, 2].map(() => Array.from({ length: ROUNDS + SEE }, () => randomTeam(r))), at: [0, 0, 0] };
}
const known = c => { const n = c.skills.indexOf(NONE); return n < 0 ? 4 : n; };
const canLearn = (c, skill) => known(c) < 4 && !c.skills.includes(skill);

// A turn: {lane, pick, leaver, skill, learner}. Win that fight, catch that creature of it, and it takes the place of the
// leaver, who teaches the skill to the learner if it's trained. Without a leaver, the team stays as it is.
function teamAfter(state, turn) {
  if (turn.leaver === undefined) return state.team;
  const team = state.team.slice(); team[turn.leaver] = catchable(state, turn.lane, turn.pick);
  if (turn.learner !== undefined) {
    const c = team[turn.learner], skills = c.skills.slice(); skills[known(c)] = turn.skill;
    team[turn.learner] = { ...c, skills, level: Math.min(3, c.level + 1) };
  }
  return team;
}
function play(state, turn) {
  const at = state.at.slice(); at[turn.lane]++;
  const team = teamAfter(state, turn).map(c => c.training ? { ...c, training: c.training - 1 } : c); // all of them fight the next one
  return { round: state.round + 1, team, lanes: state.lanes, at };
}
function turnsFor(state, lane, pick) {
  const turns = [{ lane, pick }];
  for (let leaver = 0; leaver < 4; leaver++) {
    turns.push({ lane, pick, leaver });
    if (state.team[leaver].training) continue;
    for (const skill of state.team[leaver].skills) if (skill !== NONE)
      for (let learner = 0; learner < 4; learner++) if (learner !== leaver && canLearn(state.team[learner], skill)) turns.push({ lane, pick, leaver, skill, learner });
  }
  for (const t of turns) t.power = power(teamAfter(state, t));
  return turns;
}

// Takes what is best for now
function bestNow(state) {
  let best = null;
  for (let lane = 0; lane < 3; lane++) for (let pick = 0; pick < 4; pick++) for (const t of turnsFor(state, lane, pick)) if (!best || t.power > best.power) best = t;
  return best;
}

// Tries every turn, imagines how the run could go on after each one, and takes the one that gets further on average. It
// doesn't look at the teams that the player can't see. A generator, so that the page can do it a bit at a time.
function* thinkAhead(state, r) {
  const guesses = Array.from({ length: 8 }, () => state.lanes.map((l, i) => l.map((t, x) => x < state.at[i] + SEE ? t : randomTeam(r)))), list = [];
  for (let lane = 0; lane < 3; lane++) for (let pick = 0; pick < 4; pick++) {
    const turns = turnsFor(state, lane, pick).sort((a, b) => b.power - a.power);
    for (const t of [...turns.filter(t => t.learner !== undefined).slice(0, 6), ...turns.filter(t => t.learner === undefined).slice(0, 2)]) list.push({ turn: t, sum: 0 });
  }
  const imagine = (turn, guess) => {
    let s = { ...state, lanes: guess }, alive = 1, sum = 0;
    for (;;) {
      s = play(s, turn); if (s.round >= ROUNDS) return sum;
      const spare = power(s.team) - NEED[s.round]; alive *= 1 / (1 + Math.exp(-(spare + 2) / 3)); sum += alive; if (alive < .02) return sum;
      turn = bestNow(s);
    }
  };
  for (const x of list) for (let g = 0; g < 2; g++) { x.sum += imagine(x.turn, guesses[g]); yield; }
  list.sort((a, b) => b.sum - a.sum); const top = list.slice(0, 8);
  for (const x of top) for (let g = 2; g < 8; g++) { x.sum += imagine(x.turn, guesses[g]); yield; }
  return top.reduce((a, b) => b.sum > a.sum ? b : a).turn;
}
