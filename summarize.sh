#!/usr/bin/env bash
# Fails unless all four result files exist and every leg shows what it should.
set -u
legs="ios-docs-value ios-sdk-minimum maccatalyst-docs-value maccatalyst-sdk-minimum"
{
  echo "| Leg | Kind | SupportedOSPlatformVersion | Expected | Observed | Result |"
  echo "|---|---|---|---|---|---|"
} >> "${GITHUB_STEP_SUMMARY:-/dev/stdout}"
overall=0
for leg in $legs; do
  f="results/$leg.json"
  if [ ! -f "$f" ]; then
    echo "| $leg | - | - | leg must run | no result (leg did not run) | FAIL |" >> "${GITHUB_STEP_SUMMARY:-/dev/stdout}"
    overall=1; continue
  fi
  python3 - "$f" >> "${GITHUB_STEP_SUMMARY:-/dev/stdout}" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
print(f"| {r['leg']} | {r['kind']} | {r['version']} | {r['expected']} | {r['observed']} | {r['status']} |")
PY
  grep -q '"status":"PASS"' "$f" || overall=1
done
if [ $overall -eq 0 ]; then echo "Bug legs show the SDK rejecting the docs' values; control legs build." >> "${GITHUB_STEP_SUMMARY:-/dev/stdout}"; fi
exit $overall
