#!/bin/sh
# Runs every test file and fails on any failed or missing test result. Files run
# from the repository root, so git-import! keeps one PeTTaChainer in ./repos.
cd "$(dirname "$0")" || exit 1
petta="${PETTA:-petta}"
status=0
for f in tests/*.metta examples/*/*.metta; do
    out=$("$petta" "$f" 2>&1 | sed 's/\x1b\[[0-9;]*m//g')
    pass=$(printf '%s\n' "$out" | grep -c '✅')
    fail=$(printf '%s\n' "$out" | grep -c '❌')
    expected=$(grep -c '^!(test' "$f")
    echo "$f: $pass passed, $fail failed, $expected expected"
    if [ "$fail" -ne 0 ] || [ "$pass" -ne "$expected" ]; then
        printf '%s\n' "$out" | grep '❌'
        status=1
    fi
done
exit $status
