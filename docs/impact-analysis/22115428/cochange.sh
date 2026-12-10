#!/bin/sh
# cochange.sh - WIF3005 impact analysis, Heng Wen Yang (22115428)
# B2(c) co-change (evolutionary coupling) check: for every commit up to the
# baseline that touched one of the target files, list the other files changed
# in the same commit, and count how often each file appears.
# Run from the repo root:  sh docs/impact-analysis/22115428/cochange.sh
BASE=8788bc8
TOP=${TOP:-20}

for target in perllib/FixMyStreet/App/Controller/My.pm \
              perllib/FixMyStreet/DB/Result/Alert.pm \
              perllib/FixMyStreet/Script/Alerts.pm; do
    n=$(git rev-list --count --full-history --no-merges $BASE -- "$target")
    echo
    echo "=============================================================="
    echo " $target"
    echo " commits touching it (no merges, up to $BASE): $n"
    echo " top $TOP files changed in the same commits:"
    echo "=============================================================="
    # --full-diff makes --name-only show ALL files in each commit, not just the target
    git --no-pager log --full-history --no-merges --full-diff --format= --name-only $BASE -- "$target" \
        | grep -v '^$' | grep -v -x -F "$target" \
        | sort | uniq -c | sort -rn | head -n "$TOP" \
        | awk -v n="$n" '{ printf "  %3d  (%3.0f%%)  %s\n", $1, 100*$1/n, $2 }'
done

echo
echo "=============================================================="
echo " pairwise: commits that changed BOTH files"
echo "=============================================================="
pair() {
    a=$(git log --full-history --no-merges --format=%H $BASE -- "$1" | sort)
    b=$(git log --full-history --no-merges --format=%H $BASE -- "$2" | sort)
    c=$(printf '%s\n%s\n' "$a" "$b" | sort | uniq -d | grep -c .)
    printf "  %3d  %s  <->  %s\n" "$c" "$1" "$2"
}
P=perllib/FixMyStreet
T=templates/web/base
pair $P/App/Controller/My.pm         $T/my/my.html
pair $P/App/Controller/My.pm         t/app/controller/my.t
pair $P/App/Controller/My.pm         $P/App/Controller/Alert.pm
pair $P/DB/Result/Alert.pm           $P/DB/Result/User.pm
pair $P/DB/Result/Alert.pm           $P/App/Controller/Alert.pm
pair $P/DB/Result/Alert.pm           $P/Script/Alerts.pm
pair $P/Script/Alerts.pm             $P/App/Controller/Alert.pm
pair $P/Script/Alerts.pm             t/app/controller/alert_new.t
pair $P/App/Controller/Alert.pm      $P/App/Controller/Tokens.pm
pair $P/App/Controller/Admin/Users.pm $T/admin/users/alerts.html

echo
echo "=============================================================="
echo " rename check: plain path history vs git log --follow"
echo "=============================================================="
for f in $P/App/Controller/My.pm $P/DB/Result/Alert.pm $P/Script/Alerts.pm; do
    plain=$(git rev-list --count --full-history --no-merges $BASE -- "$f")
    follow=$(git log --follow --no-merges --format=%h $BASE -- "$f" | wc -l)
    printf "  %-45s plain=%3d  follow=%3d\n" "$f" "$plain" "$follow"
done
echo "  earlier names of Script/Alerts.pm:"
git --no-pager log --follow --diff-filter=R --name-status --format='    %h %ad' --date=short $BASE -- $P/Script/Alerts.pm | grep -v '^$'
