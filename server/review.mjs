// W21-6: what the owner reads of the runs behind the Top 10, on the host. A flagged score
// shows on the board like any other until the owner takes it off.
//
//   node server/review.mjs                the posted scores with something odd about them
//   node server/review.mjs --all          every posted score that has a run on record
//   node server/review.mjs --remove ID    takes that run's score off its board
//
// --db FILE, or ROGUEWOOD_SCORES_DB, names the score file; the default is the mounted app's
// (mount.cjs). It is safe beside a running server.
import { existsSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { parseArgs } from "node:util";
import { pathToFileURL } from "node:url";

const rows = {
  league: ["league_scores", ["league", "kit", "seed", "pool", "opens", "score"], row => `${row.score} points, ${row.league} League, seed ${row.seed}`],
  endless: ["endless_tours", ["seed", "kit", "leg", "half_points"], row => `leg ${row.leg}, ${row.half_points / 2} points, seed ${row.seed}`],
  world: ["world_circuits", ["initials", "throws"], row => `${row.throws} throws`],
};

export function posted(db, all = false) {
  return db.prepare("SELECT * FROM runs WHERE posted IS NOT NULL ORDER BY seen DESC").all()
    .map(run => ({ ...run, posted: JSON.parse(run.posted), flags: JSON.parse(run.flags), device: JSON.parse(run.device) }))
    .filter(run => all || run.flags.length > 0)
    .map(run => {
      const [table, keys] = rows[run.board];
      const where = keys.map(key => `${key} = ?`).join(" AND ");
      return { ...run, shown: Boolean(db.prepare(`SELECT 1 FROM ${table} WHERE ${where}`).get(...keys.map(key => run.posted[key]))) };
    });
}

// The score and the run behind it, so that its token cannot post it again.
export function remove(db, id) {
  const run = posted(db, true).find(run => run.id === id);
  if (!run) return null;
  const [table, keys] = rows[run.board];
  const { changes } = db.prepare(`DELETE FROM ${table} WHERE ${keys.map(key => `${key} = ?`).join(" AND ")}`).run(...keys.map(key => run.posted[key]));
  db.prepare("DELETE FROM runs WHERE id = ?").run(id);
  return changes;
}

export function describe(run) {
  const minutes = Math.round((run.seen - run.begun) / 60_000);
  return [`${run.id}  ${run.posted.initials}  ${rows[run.board][2](run.posted)}${run.shown ? "" : "  (not on the board now)"}`,
    `  Posted ${new Date(run.seen).toISOString().slice(0, 16).replace("T", " ")} UTC, ${minutes} minutes after it was begun`,
    `  Screen ${run.device.screen.join(" by ")}, ${run.device.ua}`,
    ...run.flags.map(flag => `  ! ${flag}`)].join("\n");
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const { values } = parseArgs({ options: { db: { type: "string" }, all: { type: "boolean" }, remove: { type: "string" } } });
  const file = values.db || process.env.ROGUEWOOD_SCORES_DB || join(homedir(), ".local", "share", "roguewood", "scores.sqlite");
  if (!existsSync(file)) throw new Error(`No score file at ${file}: name it with --db`);
  const db = new DatabaseSync(file);
  db.exec("PRAGMA busy_timeout = 3000");
  if (values.remove) {
    const taken = remove(db, values.remove);
    console.log(taken === null ? "No posted score has that run." : taken ? "Taken off the board." : "It was not on the board. Its run is gone.");
  } else {
    const found = posted(db, values.all);
    console.log(found.map(describe).join("\n\n") || (values.all ? "No posted score has a run on record." : "Nothing odd."));
  }
  db.close();
}
