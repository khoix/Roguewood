// What the two boards accept (W20-17). Scores are self-reported (owner, D12): this checks
// a scorecard against the League's schedule and a circuit against its rules. It does not
// replay the throws.

// Both follow src/rules/run_code.gd, whose lists are bit positions; scores.test.mjs
// compares them.
export const leagues = ["house", "neon", "salvage", "royal", "spectral", "foundry"];
export const gateCount = 48;

// D12: "initials pass a short blocklist", on both boards. Whole tags only.
export const blockedInitials = new Set(["ASS", "COK", "CUM", "CUN", "DIK", "FAG", "FGT", "FUC", "FUK",
  "FUX", "JAP", "KKK", "KYS", "NGR", "NIG", "PIS", "SEX", "SHT", "TIT", "XXX"]);

const fields = ["initials", "score", "seed", "league", "kit", "pool", "opens", "version", "build", "matches"];
const text = (value, pattern) => typeof value === "string" && pattern.test(value);
const initialsPattern = /^[A-Z]{3}$/;
// A hex number in its one shortest form, within so many bits.
const bits = (value, count) => text(value, /^(?:0|[1-9a-f][0-9a-f]{0,14})$/) && BigInt("0x" + value) < 1n << BigInt(count);
const exactly = (data, keys) => data !== null && typeof data === "object" && !Array.isArray(data)
  && Object.keys(data).length === keys.length && keys.every(key => Object.hasOwn(data, key));

export function makeValidator(specs) {
  const kits = new Set(specs.flatMap(spec => spec.kits.map(kit => kit.id)));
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
        || !Number.isSafeInteger(seed) || seed < 1 || seed > 2147483646
        || !Number.isSafeInteger(score) || score < 1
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
