#!/bin/bash
# prep_user.sh <uid> <lang>: seed the demo weeks for a guest on getworkout-dev,
# named as the app names them in <lang> (one of capture.sh's), and drop what
# the app itself stored for the guest: the workout a lock screen capture left
# open, which ends itself after four hours (before the seed, so its stats do
# not count it, and after it, should the app store it meanwhile), and the
# onboarding's own weigh-in (70 kg today), which would break the demo trend.
set -eo pipefail
U=${1:?prep_user.sh <uid> <lang>} L=${2:?prep_user.sh <uid> <lang>}
# The uid goes into the URLs below.
[[ $U =~ ^[A-Za-z0-9_-]+$ ]] || { echo "Not a uid: $U" >&2; exit 2; }
cd "$(dirname "$0")/../.."
T=$(../../tools/google_token.sh)
B="https://firestore.googleapis.com/v1/projects/getworkout-dev/databases/(default)/documents/users/$U"
call() {
  curl -sS --fail-with-body -m 30 --retry 3 --retry-all-errors -H "Authorization: Bearer $T" \
    -H "x-goog-user-project: getworkout-dev" "$@"
}
# drop <collection> <field>: its documents that are not the demo's (the
# field keeps the list small). A list or a delete the server refuses stops
# the script: curl fails on an error status.
drop() {
  local list ids said id
  list=$(call "$B/$1?pageSize=100&mask.fieldPaths=$2") ||
    { echo "$1 not listed: $list" >&2; return 1; }
  # An assignment, so a list that is no JSON stops the script too.
  ids=$(python3 -c "
import json,sys
for d in json.load(sys.stdin).get('documents',[]):
    n=d['name'].split('/')[-1]
    if not n.startswith('demo'): print(n)" <<<"$list")
  for id in $ids; do
    said=$(call -X DELETE "$B/$1/$id") || { echo "$1/$id not deleted: $said" >&2; return 1; }
    echo "deleted $1/$id"
  done
}
drop workouts name
GOOGLE_ACCESS_TOKEN=$T dart run tool/seed_demo.dart --project getworkout-dev --uid "$U" --language "$L" 2>&1 | tail -1
drop workouts name
drop bodyEntries weightKg
