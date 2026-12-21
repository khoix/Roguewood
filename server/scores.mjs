// Only the five live Leagues can post. Kits can travel between Leagues.
export const leagues = ["house", "neon", "salvage", "royal", "spectral"];
const fields = ["initials", "score", "seed", "league", "kit", "pool", "version", "build", "matches"];
const text = (value, pattern) => typeof value === "string" && pattern.test(value);

// Use the shipped schedules to check terminal match records and the run total.
// These community scores are self-reported. This does not replay the throws.
export function makeValidator(specs) {
  const kits = new Set(specs.flatMap(spec => spec.kits.map(kit => kit.id)));
  const schedules = new Map(specs.map(spec => [
    spec.id.slice("league.".length),
    spec.divisions.flatMap(division => division.matches.map(match => ({
      target: match.target, frames: division.frames_per_match,
      highStakes: division.division === 3 && match.kind === "feature",
    }))),
  ]));

  return function validate(data) {
    if (!data || typeof data !== "object" || Array.isArray(data)
        || Object.keys(data).length !== fields.length || !fields.every(key => Object.hasOwn(data, key))) return null;

    const { initials, score, seed, league, kit, pool, version, build, matches } = data;
    const schedule = schedules.get(league);
    if (!schedule || !kits.has(kit) || version !== "RW1"
        || !text(initials, /^[A-Z]{3}$/) || !text(build, /^(?:native|local|[0-9a-f]{7,12})$/)
        || !text(pool, /^[0-7][0-9a-f]{9}$/) || !Number.isSafeInteger(seed) || seed < 1 || seed > 2147483646
        || !Number.isSafeInteger(score) || score < 1
        || !Array.isArray(matches) || matches.length < 1 || matches.length > schedule.length) return null;

    let total = 0;
    for (const [index, result] of matches.entries()) {
      if (!Array.isArray(result) || result.length !== 3 || !result.every(Number.isSafeInteger)) return null;
      const [points, target, frames] = result;
      const expected = schedule[index];
      if (target !== expected.target && !(expected.highStakes && target === Math.ceil(expected.target * 1.25))) return null;
      if (points < 0 || frames < 1 || frames > expected.frames) return null;
      if (points < target) {
        // Losing ends the run and requires all available frames.
        if (index + 1 !== matches.length || frames !== expected.frames) return null;
      } else if (index + 1 === matches.length && matches.length !== schedule.length) {
        // Stopping after a win is only possible after the final boss.
        return null;
      }
      total += points;
    }
    if (total !== score) return null;
    return { initials, score, seed, league, kit, pool, version, build, matches: matches.length };
  };
}

// Around The World is a fixed circuit. Derive the throw count from the
// sequence of standing counts, one character per throw (A denotes ten).
export function validateWorld(card) {
  if (typeof card?.initials !== "string" || !/^[A-Z0-9]{3}$/.test(card.initials)
      || typeof card.trace !== "string" || !/^[0-9A]{31,8000}$/.test(card.trace)) return null;
  const legacy = card.legacyThrows ?? 0;
  if (!Number.isInteger(legacy) || legacy < 0 || legacy > card.trace.length) return null;
  let target = 1, pending = 0;
  for (let i = 0; i < card.trace.length; i++) {
    if (target > 22) return null;
    const left = parseInt(card.trace[i], 11);
    if (pending) {
      if (left > pending) return null;
      if (left === (target < 10 ? target : 0)) target++;
      pending = 0;
    } else if (target < 10) {
      if (left === target) target++;
      else if (left > target && i >= legacy) pending = left;
    } else if (target === 10 || target >= 20) {
      if (left === 0) target++;
      else if (target === 22) target = 21;
    } else {
      if (left === 20 - target) pending = left;
    }
  }
  return target === 23 ? { initials: card.initials, throws: card.trace.length } : null;
}
