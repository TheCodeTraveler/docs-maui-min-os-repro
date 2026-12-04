#!/usr/bin/env bash
# usage: run-leg.sh <leg> <project> <SupportedOSPlatformVersion> <bug|control> <minimum the SDK reports>
set -u
leg=$1; project=$2; version=$3; kind=$4; sdk_minimum=$5
mkdir -p results
log="results/$leg.log"
dotnet build "$project" -c Debug -p:SupportedOSPlatformVersion="$version" -nologo -v:minimal > "$log" 2>&1
exit_code=$?
cat "$log"

rejection="The SupportedOSPlatformVersion value '$version' in the project file is lower than the minimum value '$sdk_minimum'."
# MSBuild prints each error twice (inline, then in the summary), so count distinct lines.
error_lines=$(grep ' error ' "$log" | sort -u | wc -l | tr -d ' ')
rejected=$(grep -F "$rejection" "$log" | sort -u | wc -l | tr -d ' ')
status=FAIL; expected=; observed=

if [ "$kind" = bug ]; then
  expected="build fails with only: $rejection"
  observed="exit $exit_code, $error_lines error line(s), rejection message count $rejected"
  [ "$exit_code" -ne 0 ] && [ "$error_lines" -eq 1 ] && [ "$rejected" -eq 1 ] && status=PASS
else
  expected="build succeeds, no minimum-version error"
  observed="exit $exit_code, $error_lines error line(s), 'lower than the minimum' count $(grep -c 'lower than the minimum' "$log")"
  [ "$exit_code" -eq 0 ] && [ "$error_lines" -eq 0 ] && ! grep -q 'lower than the minimum' "$log" && status=PASS
fi

printf '{"leg":"%s","kind":"%s","version":"%s","sdkMinimum":"%s","status":"%s","expected":"%s","observed":"%s"}\n' \
  "$leg" "$kind" "$version" "$sdk_minimum" "$status" "$expected" "$observed" > "results/$leg.json"
echo "LEG $leg: $status ($observed)"
[ "$status" = PASS ]
