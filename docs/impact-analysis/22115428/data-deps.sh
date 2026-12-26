#!/bin/sh
# data-deps.sh - WIF3005 impact analysis, Heng Wen Yang (22115428)
# B2(b) data-dependency search: who reads/writes the alert data the CR touches.
# Run from the repo root:  sh docs/impact-analysis/22115428/data-deps.sh
# Pinned to the analysis baseline commit so the output is repeatable.
BASE=8788bc8

for pat in 'whendisabled' 'alert_type' '->alerts' 'edit_alert'; do
    echo
    echo "=============================================================="
    echo " git grep -n -F '$pat'  ($BASE, perllib/ + templates/)"
    echo "=============================================================="
    git --no-pager grep -n -F -e "$pat" $BASE -- perllib/ templates/ | sed "s/^$BASE://"
    echo "-- files: $(git grep -l -F -e "$pat" $BASE -- perllib/ templates/ | wc -l)   lines: $(git grep -n -F -e "$pat" $BASE -- perllib/ templates/ | wc -l)"
done

# Which existing tests exercise the same data (used to pick the retest set)
echo
echo "=============================================================="
echo " tests: git grep -n -E 'whendisabled|->alerts|/A/|edit_alert|/admin/timeline'  ($BASE, t/)"
echo "=============================================================="
git --no-pager grep -n -E -e 'whendisabled|->alerts|/A/|edit_alert|/admin/timeline' $BASE -- t/ | sed "s/^$BASE://"
