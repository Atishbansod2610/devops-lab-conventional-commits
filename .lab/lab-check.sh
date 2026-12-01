#!/usr/bin/env bash
rc=0
if [ -f verify.txt ] && grep -q '^ALL CHECKS PASSED (' verify.txt; then echo "- ✅ verify.txt ends with ALL CHECKS PASSED"
else echo "- ❌ verify.txt is missing or not green: run ./verify.sh | tee verify.txt after Part 5, then commit and push it"; rc=1; fi
for f in hooks/commit-msg changelog.sh; do
  if [ -f "$f" ] && bash -n "$f" 2>/dev/null; then echo "- ✅ $f is still there and valid"
  else echo "- ❌ $f has a syntax error: if you added the Documentation line in Part 3, check its quotes (two \" and two ')"; rc=1; fi
done
exit $rc
