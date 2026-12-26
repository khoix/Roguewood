// What the three boards accept (W20-17, TOP10-TOUR). Scores are self-reported (owner, D12): this checks
// a scorecard against the League's schedule, a circuit against its rules and a Tour's points
// against its legs. It does not replay the throws.

// Both follow src/rules/run_code.gd, whose lists are bit positions; scores.test.mjs
// compares them.
export const leagues = ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"];
export const gateCount = 57;

// D12: "initials pass a short blocklist", on every board. Whole tags only.
export const blockedInitials = new Set(["ASS", "COK", "CUM", "CUN", "DIK", "FAG", "FGT", "FUC", "FUK",
  "FUX", "JAP", "KKK", "KYS", "NGR", "NIG", "PIS", "SEX", "SHT", "TIT", "XXX"]);

const startFields = ["version", "league", "kit", "seed", "pool", "opens", "build"];
const fields = ["initials", "score", "seed", "league", "kit", "pool", "opens", "version", "build", "matches"];
const text = (value, pattern) => typeof value === "string" && pattern.test(value);
const initialsPattern = /^[A-Z]{3}$/;
// A hex number in its one shortest form, within so many bits.
const bits = (value, count) => text(value, /^(?:0|[1-9a-f][0-9a-f]{0,14})$/) && BigInt("0x" + value) < 1n << BigInt(count);
const exactly = (data, keys) => data !== null && typeof data === "object" && !Array.isArray(data)
  && Object.keys(data).length === keys.length && keys.every(key => Object.hasOwn(data, key));

const kitsOf = specs => new Set(specs.flatMap(spec => spec.kits.map(kit => kit.id)));
const validSeed = seed => Number.isSafeInteger(seed) && seed >= 1 && seed <= 2147483646;

export function makeValidator(specs) {
  const kits = kitsOf(specs);
  // Each match's frames and targets: its own, and High Stakes' at the features that offer it.
  const schedules = new Map(specs.map(spec => [
    spec.id.slice("league.".length),
    spec.divisions.flatMap(division => division.matches.map(match => ({
      frames: division.frames_per_match,
      targets: match.high_stakes ? [match.target, match.high_stakes.target] : [match.target],
    }))),
  ]));

  // The matches of a run, over or still going: null when no run could have them.
  function played(league, matches) {
    const schedule = schedules.get(league);
    if (!schedule || !Array.isArray(matches) || matches.length > schedule.length) return null;
    let total = 0;
    let frames = 0;
    let over = matches.length === schedule.length;
    for (const [index, result] of matches.entries()) {
      if (!Array.isArray(result) || result.length !== 3 || !result.every(Number.isSafeInteger)) return null;
      const [points, target, used] = result;
      const match = schedule[index];
      if (!match.targets.includes(target) || points < 0 || used < 1 || used > match.frames) return null;
      if (points < target) { // a miss ends the run and uses every frame
        if (index + 1 !== matches.length || used !== match.frames) return null;
        over = true;
      }
      total += points;
      frames += used;
    }
    return { total, frames, over };
  }

  const validStart = data => data.version === "RW2" && schedules.has(data.league) && kits.has(data.kit) && validSeed(data.seed)
    && text(data.build, /^(?:native|local|[0-9a-f]{7,12})$/) && bits(data.pool, gateCount) && bits(data.opens, leagues.length);

  function validate(data) {
    if (!exactly(data, fields)) return null;
    const { initials, score, seed, league, kit, pool, opens, version, build, matches } = data;
    if (!validStart(data) || !text(initials, initialsPattern) || !Number.isSafeInteger(score) || score < 1) return null;
    const run = played(league, matches);
    if (!run?.over || run.total !== score) return null;
    return { initials, score, seed, league, kit, pool, opens, version, build, matches: matches.length };
  }

  // W21-6, for runs.mjs: a run's start, how far it has come, and whether one point of a run
  // can lead to another. `least` is the fewest frames or throws it can have taken.
  return Object.assign(validate, {
    start: data => exactly(data, startFields) && validStart(data) ? data : null,
    progress(data, { league }) {
      const run = exactly(data, ["matches"]) ? played(league, data.matches) : null;
      return run && { at: { matches: data.matches }, least: run.frames };
    },
    follows: (was, now) => now.matches.length >= was.matches.length
      && was.matches.every((result, index) => result.every((value, part) => value === now.matches[index][part])),
    begun: { matches: [] },
    // A game updated during a run finishes it on another build.
    startOf: ({ version, league, kit, seed, pool, opens }) => ({ version, league, kit, seed, pool, opens }),
    progressOf: ({ matches }) => ({ matches }),
  });
}

// Around The World, replayed as src/rules/around_world.gd does. The trace is the pins left
// standing after each throw, A for ten; its length is the score.
function targetAfter(trace) {
  let target = 1;
  let pending = 0; // standing pins kept for the next throw; 0 on a fresh rack
  let converting = false; // 11-19: the leave was exact, one throw to clear it
  for (const symbol of trace) {
    const standing = parseInt(symbol, 11);
    if (target > 22 || (pending && standing > pending)) return null;
    pending = 0;
    const strike = target === 10 || target >= 20;
    const leave = target < 10 ? target : 20 - target;
    if (!converting && !strike && standing > leave) {
      pending = standing;
      continue;
    }
    if (!converting && !strike && standing === leave && target > 10) {
      converting = true;
      pending = standing;
      continue;
    }
    const hit = !converting && !strike ? standing === leave : standing === 0;
    converting = false;
    if (hit) target++;
    else if (target > 21) target = 21;
  }
  return target;
}

export const validateWorld = Object.assign(card => exactly(card, ["initials", "trace"]) && text(card.initials, initialsPattern)
    && text(card.trace, /^[0-9A]{31,8000}$/) && targetAfter(card.trace) === 23
  ? { initials: card.initials, throws: card.trace.length } : null, {
  start: data => exactly(data, []) ? data : null,
  progress: data => exactly(data, ["trace"]) && text(data.trace, /^[0-9A]{0,8000}$/) && targetAfter(data.trace) !== null
    ? { at: { trace: data.trace }, least: data.trace.length } : null,
  follows: (was, now) => now.trace.startsWith(was.trace),
  begun: { trace: "" },
  startOf: () => ({}),
  progressOf: ({ trace }) => ({ trace }),
});

// The Endless Tour (TOP10-TOUR): the leg it ended on and its Tour Points, in halves.
// What a cleared match pays on Safe Lane, High Stakes (3 for a Tour begun before TOUR-SCALE)
// and the Gauntlet, which joins at leg 9 (src/rules/endless_run.gd).
export const tourPay = [[2], [3, 6], [4]];
const longestTour = 1_000_000;

// Every leg but the last cleared three matches; the last, on any route it took, none to two.
// `missed`: how many of that leg's three are not cleared.
function tourPoints(routes, half, may = [3, 2, 1]) {
  return routes.some((legs, last) => legs > 0 && may.some(missed => {
    const [safe, high, gauntlet] = routes.map((count, route) => 3 * count - (route === last ? missed : 0));
    const stakes = half - tourPay[0][0] * safe - tourPay[2][0] * gauntlet;
    const [old, now] = tourPay[1];
    return stakes >= old * high && stakes <= now * high && (now * high - stakes) % (now - old) === 0;
  }));
}

export function makeTourValidator(specs) {
  const kits = kitsOf(specs);
  const whole = value => Number.isSafeInteger(value) && value >= 0;
  const validStart = ({ seed, kit }) => validSeed(seed) && kits.has(kit);
  const validLegs = ({ leg, half_points, routes }, may) => whole(leg) && leg >= 1 && leg <= longestTour && whole(half_points)
    && Array.isArray(routes) && routes.length === 3 && routes.every(whole)
    && routes[0] + routes[1] + routes[2] === leg && routes[2] <= Math.max(0, leg - 8) && tourPoints(routes, half_points, may);
  return Object.assign(function validateTour(card) {
    if (!exactly(card, ["initials", "seed", "kit", "leg", "half_points", "routes"])) return null;
    const { initials, seed, kit, leg, half_points } = card;
    return text(initials, initialsPattern) && validStart(card) && half_points >= 1 && validLegs(card)
      ? { initials, seed, kit, leg, half_points } : null;
  }, {
    start: data => exactly(data, ["seed", "kit"]) && validStart(data) ? data : null,
    // Still going, a leg may have all three of its matches cleared.
    progress: data => exactly(data, ["leg", "half_points", "routes"]) && validLegs(data, [3, 2, 1, 0])
      ? { at: data, least: 3 * (data.leg - 1) } : null,
    follows: (was, now) => now.leg >= was.leg && now.half_points >= was.half_points && now.routes.every((count, route) => count >= was.routes[route]),
    begun: { leg: 0, half_points: 0, routes: [0, 0, 0] },
    startOf: ({ seed, kit }) => ({ seed, kit }),
    progressOf: ({ leg, half_points, routes }) => ({ leg, half_points, routes }),
  });
}
