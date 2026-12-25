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

  return function validate(data) {
    if (!exactly(data, fields)) return null;
    const { initials, score, seed, league, kit, pool, opens, version, build, matches } = data;
    const schedule = schedules.get(league);
    if (!schedule || !kits.has(kit) || version !== "RW2" || !text(initials, initialsPattern)
        || !text(build, /^(?:native|local|[0-9a-f]{7,12})$/) || !bits(pool, gateCount) || !bits(opens, leagues.length)
        || !validSeed(seed) || !Number.isSafeInteger(score) || score < 1
        || !Array.isArray(matches) || matches.length < 1 || matches.length > schedule.length) return null;

    let total = 0;
    for (const [index, result] of matches.entries()) {
      if (!Array.isArray(result) || result.length !== 3 || !result.every(Number.isSafeInteger)) return null;
      const [points, target, frames] = result;
      const match = schedule[index];
      const last = index + 1 === matches.length;
      if (!match.targets.includes(target) || points < 0 || frames < 1 || frames > match.frames) return null;
      // A miss ends the run and uses every frame; a win ends it only at the final boss.
      if (points < target ? !last || frames !== match.frames : last && matches.length !== schedule.length) return null;
      total += points;
    }
    if (total !== score) return null;
    return { initials, score, seed, league, kit, pool, opens, version, build, matches: matches.length };
  };
}

// Around The World, replayed as src/rules/around_world.gd does. The trace is the pins left
// standing after each throw, A for ten; its length is the score.
export function validateWorld(card) {
  if (!exactly(card, ["initials", "trace"]) || !text(card.initials, initialsPattern)
      || !text(card.trace, /^[0-9A]{31,8000}$/)) return null;
  let target = 1;
  let pending = 0; // standing pins kept for the next throw; 0 on a fresh rack
  let converting = false; // 11-19: the leave was exact, one throw to clear it
  for (const symbol of card.trace) {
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
  return target === 23 ? { initials: card.initials, throws: card.trace.length } : null;
}

// The Endless Tour (TOP10-TOUR): the leg it ended on and its Tour Points, in halves.
// What a cleared match pays on Safe Lane, High Stakes (3 for a Tour begun before TOUR-SCALE)
// and the Gauntlet, which joins at leg 9 (src/rules/endless_run.gd).
export const tourPay = [[2], [3, 6], [4]];
const longestTour = 1_000_000;

// Every leg but the last cleared three matches; the last, on any route it took, none to two.
function tourPoints(routes, half) {
  return routes.some((legs, last) => legs > 0 && [3, 2, 1].some(missed => {
    const [safe, high, gauntlet] = routes.map((count, route) => 3 * count - (route === last ? missed : 0));
    const stakes = half - tourPay[0][0] * safe - tourPay[2][0] * gauntlet;
    const [old, now] = tourPay[1];
    return stakes >= old * high && stakes <= now * high && (now * high - stakes) % (now - old) === 0;
  }));
}

export function makeTourValidator(specs) {
  const kits = kitsOf(specs);
  return function validateTour(card) {
    if (!exactly(card, ["initials", "seed", "kit", "leg", "half_points", "routes"])) return null;
    const { initials, seed, kit, leg, half_points, routes } = card;
    if (!text(initials, initialsPattern) || !validSeed(seed) || !kits.has(kit)
        || !Number.isSafeInteger(leg) || leg < 1 || leg > longestTour
        || !Number.isSafeInteger(half_points) || half_points < 1
        || !Array.isArray(routes) || routes.length !== 3 || !routes.every(count => Number.isSafeInteger(count) && count >= 0)
        || routes[0] + routes[1] + routes[2] !== leg || routes[2] > Math.max(0, leg - 8)
        || !tourPoints(routes, half_points)) return null;
    return { initials, seed, kit, leg, half_points };
  };
}
