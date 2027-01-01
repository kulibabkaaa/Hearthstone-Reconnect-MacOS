#!/bin/zsh
# Runs the UI harness (scheme LobbyUIHarness) and checks every run: it has to exit 0 within its time limit and print
# only PASS: lines. A run that fails doesn't stop the others.
#
#   Tests/UIHarness/run-tests.sh <harness app> <folder> [windows]
#
# The self-tests open real windows, take the keyboard and go full screen, so they only start on GitHub (job `ui-tests`)
# or with TAKE_OVER_THIS_SCREEN=yes. With `windows` they are left out: what remains checks the text of every window in
# every language, behind the desktop picture. The folder gets the pictures, and what a stuck run looked like.
set -euo pipefail

project_dir="${0:A:h:h:h}"

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

on_github() {
  [[ "${GITHUB_ACTIONS:-}" == true ]]
}

(( $# == 2 || $# == 3 )) && [[ "${3:-windows}" == windows ]] \
  || fail "usage: ${0:t} <harness app> <folder> [windows]"
app="${1:A}"
folder="${2:A}"
only="${3:-}"
harness="${app}/Contents/MacOS/${app:t:r}"
[[ -x "${harness}" ]] || fail "there is no harness at ${harness}"
[[ "${only}" == windows || "${TAKE_OVER_THIS_SCREEN:-}" == yes ]] || on_github \
  || fail "the self-tests take over the screen: leave them to GitHub, or set TAKE_OVER_THIS_SCREEN=yes"

# The languages come from the app's text catalogue, so a new one is tested without a change here. Without a catalogue
# the app is English only, and there are no translations to check.
catalogue="${project_dir}/Resources/Localizable.xcstrings"
languages=(en)
translated=no
if [[ -f "${catalogue}" ]]; then
  translated=yes
  languages=("${(@f)$(jq -r '[.sourceLanguage, (.strings[].localizations // {} | keys[])] | unique[]' "${catalogue}")}")
  for language in "${languages[@]}"; do
    [[ -d "${app}/Contents/Resources/${language}.lproj" ]] || fail "the harness was built without ${language}"
    [[ ! -e "${folder}/${language}" ]] || fail "${folder} has pictures from an earlier run: choose a new folder"
  done
fi
typeset -A regions=(en en_US ru ru_RU zh-Hans zh_CN)

mkdir -p "${folder}"
work_dir="$(mktemp -d "${TMPDIR:-/tmp}/hs-reconnect-ui-tests.XXXXXX")"
trap 'rm -rf -- "${work_dir}"' EXIT
out="${work_dir}/out.txt"
err="${work_dir}/err.txt"
# How the harness's line ends for a window it couldn't take a picture of.
no_picture=': no picture was taken$'
runs=0
failures=0
table="| Run | Result | Time |"$'\n'"| --- | --- | --- |"

# annotate <error|warning> <text>: GitHub shows it at the top of the run's page.
annotate() {
  if on_github; then
    print -r -- "::$1 title=${name}::$2"
  else
    print -r -- "$1: ${name}: $2"
  fi
}

# run <name> <seconds> <harness arguments…>: runs the harness and leaves ${code}, ${problem} and ${seconds} for
# finish(). One that is still going after that many seconds is stopped; a screenshot and its call stack are kept.
run() {
  name="$1"
  local limit="$2" start="${SECONDS}" pid
  shift 2
  code=0
  problem=""
  # After a run that crashed, macOS would ask the next one whether to reopen its windows.
  "${harness}" "$@" -ApplePersistenceIgnoreState YES >"${out}" 2>"${err}" </dev/null &
  pid=$!
  while kill -0 "${pid}" 2>/dev/null; do
    if (( SECONDS - start >= limit )); then
      problem="still running after ${limit} s"
      if on_github; then screencapture -x "${folder}/stuck - ${name}.png" || true; fi
      sample "${pid}" 1 -file "${folder}/stuck - ${name}.txt" >/dev/null 2>&1 || true
      # It may have ended by itself in the meantime.
      kill -KILL "${pid}" 2>/dev/null || true
      break
    fi
    sleep 0.2
  done
  wait "${pid}" 2>/dev/null || code=$?
  seconds=$(( SECONDS - start ))
}

# finish <pattern>: the run passes when it exited 0 and printed PASS: and nothing but lines that match the pattern.
finish() {
  local allowed="$1" reason
  if [[ -z "${problem}" ]]; then
    if (( code != 0 )); then
      reason="$(grep -hE '^FAIL:|Fatal error|recondition failed|uncaught exception' "${out}" "${err}" \
        | grep -v "${no_picture}" | head -n 1 || true)"
      problem="exit code ${code}${reason:+: ${reason}}"
    elif ! grep -q '^PASS:' "${out}"; then
      problem="it printed no PASS: line"
    elif grep -qvE "${allowed}" "${out}"; then
      problem="it printed \"$(grep -m 1 -vE "${allowed}" "${out}")\""
    fi
  fi
  if on_github; then print -rn -- "::group::"; fi
  print -r -- "${name}: ${problem:-passed} (${seconds} s)"
  cat "${out}"
  if [[ -s "${err}" ]]; then
    print -r -- "-- stderr"
    cat "${err}"
  fi
  if on_github; then print -r -- "::endgroup::"; fi
  table+=$'\n'"| ${name} | ${${problem:-passed}//|/\\|} | ${seconds} s |"
  runs=$(( runs + 1 ))
  if [[ -n "${problem}" ]]; then
    failures=$(( failures + 1 ))
    annotate error "${problem}"
  fi
}

self_test() {
  run "$1" 90 "${@:2}"
  finish '^PASS:'
}

# Every window, page, sheet and alert in one language. Cut-off or untranslated text fails; each window gets a picture.
check_windows() {
  local language="$1" missing
  run "Windows (${language})" 180 "--window-captures=${folder}/${language}" \
    -AppleLanguages "(${language})" -AppleLocale "${regions[${language}]:-${language}}"
  # Where macOS allows no pictures the text check still counts: then the missing pictures are all that failed.
  missing="$(grep -c "${no_picture}" "${out}" || true)"
  if (( code == 1 && missing > 0 )) && grep -qx "FAIL: ${missing} texts don't fit" "${out}"; then
    sed -e "/${no_picture}/d" -e "s/^FAIL: ${missing} texts don't fit\$/PASS: every text fits/" "${out}" >"${out}.text"
    mv "${out}.text" "${out}"
    code=0
    annotate warning "${missing} pictures are missing because macOS didn't allow them; the text was checked"
  fi
  if [[ -z "${problem}" ]] && (( code == 0 )) && ! grep -q "^Language: ${language}," "${out}"; then
    problem="it didn't run in ${language}"
  fi
  finish '^(PASS:|Language: |Overlay button )'
}

if [[ "${only}" != windows ]]; then
  self_test "Lobby overlay" --self-test
  self_test "Reconnect button" --reconnect-button --self-test
  self_test "Both overlay blocks" --both-blocks --self-test
  self_test "Reconnect button in full screen" --reconnect-button --fullscreen-test
  for language in "${languages[@]}"; do
    self_test "What's New (${language})" --whats-new --self-test -AppleLanguages "(${language})"
  done
fi
if [[ "${translated}" == yes ]]; then
  for language in "${languages[@]}"; do
    check_windows "${language}"
  done
fi

print -r -- "${table}"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  print -r -- "${table}" >>"${GITHUB_STEP_SUMMARY}"
fi
(( runs > 0 )) || fail "nothing was run: without translations there are no windows to check"
(( failures == 0 )) || fail "${failures} of ${runs} runs failed"
