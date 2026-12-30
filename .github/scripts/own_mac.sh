#!/usr/bin/env bash
# Asks our own Mac to run the task $TASK of CI (mac_task.sh) for the commit
# $SHA, and waits for the result. GitHub has fewer Macs than our jobs ask for,
# and a job may wait for one for hours.
#
# The Mac takes its work only from the private repository saymyframe/mac-ci:
# with a runner in this public one, a pull request from a fork could run its
# code there. Its workflow run.yml runs the task in a throwaway virtual
# machine, which takes the commit from here. MAC_CI_TOKEN is a key for the
# Actions of that repository alone: it cannot change the code there.
#
# Writes passed=true to $GITHUB_OUTPUT when the tests passed there, and fails
# only when they failed. In every other case, without the key, as in a pull
# request from a fork, or when the Mac is off, busy for too long or could not
# run the tests, it ends well without the output, and the job on a Mac of
# GitHub takes the task. `own_mac.sh cancel` cancels the run $RUN_ID.
# tools/own_mac_test.dart runs the script with stand-ins for gh and the clock,
# and checks that the job of apps.yml has the time for all the limits.
set -uo pipefail

repository=saymyframe/mac-ci
# Seconds until a run has to have started: when the Mac works on nothing, and
# when it is busy with other runs. Then until it has to have ended, and how
# long GitHub may give no answer.
idle_limit=300
busy_limit=2700
run_limit=2880
silence_limit=900

now() { date +%s; }

# gh waits for an answer without an end, so each request has a minute.
api() {
  GH_TOKEN="$MAC_CI_TOKEN" perl -e 'alarm shift; exec @ARGV' 60 \
    gh api -H "X-GitHub-Api-Version: 2022-11-28" "$@"
}

# What GitHub answers, asked up to three times: it answers 502 now and then.
ask() {
  local answer try
  for try in 1 2 3; do
    if answer="$(api "$@" 2> /dev/null)"; then
      printf '%s\n' "$answer"
      return
    fi
    [ "$try" -eq 3 ] || sleep 10
  done
  return 1
}

# Leaves the task to a Mac of GitHub.
leave() {
  echo "::warning::$1 A Mac of GitHub takes the task."
  exit 0
}

cancel() {
  ask --method POST "repos/$repository/actions/runs/$1/cancel" > /dev/null || true
}

if [ -z "${MAC_CI_TOKEN:-}" ]; then
  echo "This run has no key of our own Mac, so a Mac of GitHub takes the task."
  exit 0
fi
if [ "${1:-}" = cancel ]; then
  [ -z "${RUN_ID:-}" ] || cancel "$RUN_ID"
  exit 0
fi

# Asked once: a second request after an answer that got lost would start a
# second run.
refusal="$(mktemp)"
asked="$(now)"
run="$(jq -n --arg before "$((asked + busy_limit))" '{
    ref: "main", return_run_details: true, inputs: {
      task: env.TASK, sha: env.SHA, pull_request: (env.PULL_REQUEST // ""),
      flutter_version: env.FLUTTER_VERSION, flutter_sha256: env.FLUTTER_SHA256,
      dart_version: env.DART_SDK, start_before: $before}}' |
  api --method POST "repos/$repository/actions/workflows/run.yml/dispatches" --input - --jq .workflow_run_id 2> "$refusal")"
if ! [[ "$run" =~ ^[0-9]+$ ]]; then
  cat "$refusal"
  ! grep -q "HTTP 401" "$refusal" ||
    leave "GitHub refuses the key MAC_CI_TOKEN of our own Mac: renew it."
  leave "Our own Mac could not be asked ($(tail -n 1 "$refusal"))."
fi
echo "run=$run" >> "$GITHUB_OUTPUT"
echo "Our own Mac has the task, as the run $run of $repository."

started='' idle_since="$asked" heard="$asked"
while true; do
  sleep 15
  time="$(now)"
  if status="$(api "repos/$repository/actions/runs/$run" --jq .status 2> /dev/null)"; then
    heard="$time"
  else
    status=''
    [ $((time - heard)) -lt "$silence_limit" ] ||
      { cancel "$run"; leave "GitHub does not tell how the run of our own Mac goes."; }
  fi
  [ "$status" != completed ] || break
  if [ -z "$started" ] && [ "$status" = in_progress ]; then
    started="$time"
    echo "It started after $((started - asked)) seconds."
  fi
  if [ -n "$started" ]; then
    [ $((time - started)) -lt "$run_limit" ] ||
      { cancel "$run"; leave "Our own Mac took too long."; }
    continue
  fi
  [ $((time - asked)) -lt "$busy_limit" ] ||
    { cancel "$run"; leave "Our own Mac is busy."; }
  # Counted here rather than with the filter status=in_progress, which GitHub
  # does not keep exact. No answer is no idle Mac.
  busy="$(api "repos/$repository/actions/workflows/run.yml/runs?per_page=50" \
    --jq '[.workflow_runs[] | select(.status == "in_progress")] | length' 2> /dev/null)" || busy=1
  [ "$busy" = 0 ] || idle_since="$time"
  [ $((time - idle_since)) -lt "$idle_limit" ] ||
    { cancel "$run"; leave "Our own Mac is off."; }
done

# The job with its steps, once GitHub has the result of each of them.
ended="$(now)"
while true; do
  if job="$(api "repos/$repository/actions/runs/$run/jobs" --jq '.jobs[0]' 2> /dev/null)"; then
    ! jq -e '.status == "completed" and all(.steps[]?; .conclusion != null)' <<< "$job" > /dev/null || break
    [ $(($(now) - ended)) -lt 60 ] || break
  else
    [ $(($(now) - ended)) -lt "$silence_limit" ] ||
      leave "GitHub does not tell the result of our own Mac."
  fi
  sleep 15
done
result() {
  jq -r --arg name "$1" '[.steps[]? | select(.name == $name) | .conclusion][0] // "none"' <<< "$job"
}
if [ "$(result "Tests passed")" = success ]; then
  echo "The tests passed on our own Mac."
  echo "passed=true" >> "$GITHUB_OUTPUT"
  exit 0
fi
[ "$(result "Tests failed")" = failure ] ||
  leave "Our own Mac could not run the tests."

# The log of the tests, without the times that GitHub puts before each line.
# gh refuses a log with escape sequences, which every log has, without the
# flag. What the log says is no command for GitHub, but for the annotations of
# the failed tests.
log="$(ask --allow-escape-sequences "repos/$repository/actions/jobs/$(jq -r .id <<< "$job")/logs" |
  sed -E 's/^[0-9TZ:.-]+ //' |
  sed -n '/^== output of the machine begins/,/^== output of the machine ends/p')"
if [ -z "$log" ]; then
  echo "::error::The tests failed on our own Mac. GitHub does not give the log; it is at https://github.com/$repository/actions/runs/$run."
  exit 1
fi
stop="$(uuidgen)"
echo "::stop-commands::$stop"
printf '%s\n' "$log"
echo "::$stop::"
grep -E '^::error (file|title)=[^:]*::' <<< "$log"
echo "::error::The tests failed on our own Mac; the log is above."
exit 1
