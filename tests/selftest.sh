#!/bin/bash
set -uo pipefail

SCRIPTS_DIR="$(cd "${1:-$(dirname "$0")/../scripts}" && pwd)"
AIDLC_TEST_VERSION="${AIDLC_TEST_VERSION:-2.9.0}"

make_workdir_reachable_by_delegated_user() {
  local dir
  dir="$(mktemp -d /var/tmp/selftest.XXXXXX)"
  chmod 0755 "$dir"
  echo "$dir"
}

work="$(make_workdir_reachable_by_delegated_user)"
trap 'rm -rf "$work"' EXIT

git -C "$work" init -q
echo "$AIDLC_TEST_VERSION" > "$work/.aidlc-version"

report_failure() {
  grep '^+' "$1" | tail -2 | sed 's/^/  trace: /'
  grep -v '^+' "$1" | tail -3 | sed 's/^/  /'
}

run_script() {
  local name log rc
  name="$(basename "$1")"
  log="$work/$name.log"
  ( cd "$work" && bash -x "$1" ) > "$log" 2>&1
  rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "PASS $name"
    return 0
  fi
  echo "FAIL $name (exit $rc)"
  report_failure "$log"
  return 1
}

fail=0
for script in "$SCRIPTS_DIR"/*.sh; do
  run_script "$script" || fail=1
done

exit "$fail"
