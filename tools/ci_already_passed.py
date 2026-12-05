"""QA-10: has this code already passed CI? Prints `run=true` or `run=false` for $GITHUB_OUTPUT.

The Bootstrap workflow's first job. A push re-tests nothing that already passed:
- a PR's merge into main, whose code is the PR head's (or differs only in docs);
- the same commit pushed to a second branch, while or after the first branch tests it.

A commit counts as passed when a Bootstrap run for it succeeded (a run this check
skipped counts too: it was itself the same code as a passed one) and the only
differences from it are paths the workflow ignores (docs/**, **.md). For the very same
commit, an older run still in progress counts too; the newer run defers to it.

Usage (CI): python3 tools/ci_already_passed.py (writes run=... to $GITHUB_OUTPUT)
Locally:    GITHUB_REPOSITORY=owner/repo python3 tools/ci_already_passed.py --sha <commit>
"""
import argparse
import json
import os
import subprocess

WORKFLOW = "bootstrap.yml"
LOOKBACK = 30  # commits to consider
LOOKUPS = 10  # API queries at most
RUNNING = ("queued", "in_progress", "waiting", "pending", "requested")


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout


def ignored(path):
    return path.startswith("docs/") or path.endswith(".md")


def runs_for(repo, sha):
    out = subprocess.run(["gh", "api", f"repos/{repo}/actions/workflows/{WORKFLOW}/runs?head_sha={sha}&per_page=30"],
                         capture_output=True, text=True, check=True).stdout
    return json.loads(out)["workflow_runs"]


def answer(run):
    line = "run=%s" % ("true" if run else "false")
    print(line)
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a") as out:
            out.write(line + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sha", default="HEAD")
    args = parser.parse_args()
    if os.environ.get("GITHUB_EVENT_NAME") == "workflow_dispatch":
        answer(True)
        return
    repo = os.environ["GITHUB_REPOSITORY"]
    this_run = int(os.environ.get("GITHUB_RUN_ID", "0"))
    head = git("rev-parse", args.sha).strip()
    lookups = 0
    for commit in git("rev-list", f"--max-count={LOOKBACK}", head).split():
        changed = [p for p in git("diff", "--name-only", commit, head).splitlines() if p]
        if not all(ignored(p) for p in changed):
            continue
        if lookups == LOOKUPS:
            break
        lookups += 1
        for run in runs_for(repo, commit):
            if run["id"] == this_run:
                continue
            passed = run["conclusion"] == "success"
            older_same = commit == head and run["status"] in RUNNING and run["id"] < this_run
            if passed or older_same:
                what = "passed" if passed else "is being tested"
                print(f"::notice::Already tested: this code {what} in Bootstrap #{run['run_number']} "
                      f"({run['head_branch']} {commit[:7]}); the shards are skipped.")
                answer(False)
                return
    answer(True)


if __name__ == "__main__":
    main()
