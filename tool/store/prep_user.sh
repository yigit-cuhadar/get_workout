#!/bin/bash
# prep_user.sh <uid> <lang>: seed the demo weeks for a guest on getworkout-dev,
# named as the app names them in <lang> (one of capture.sh's), and drop the
# onboarding's own weigh-in (70 kg today), which would break the demo trend.
set -eo pipefail
U=$1 L=$2
cd "$(dirname "$0")/../.."
T=$(../../tools/google_token.sh)
GOOGLE_ACCESS_TOKEN=$T dart run tool/seed_demo.dart --project getworkout-dev --uid "$U" --language "$L" 2>&1 | tail -1
B="https://firestore.googleapis.com/v1/projects/getworkout-dev/databases/(default)/documents/users/$U/bodyEntries"
call() {
  curl -sS -m 30 --retry 3 --retry-all-errors -H "Authorization: Bearer $T" \
    -H "x-goog-user-project: getworkout-dev" "$@"
}
# An assignment, so a list that could not be read stops the script.
ids=$(call "$B?pageSize=100&mask.fieldPaths=weightKg" | python3 -c "
import json,sys
for d in json.load(sys.stdin).get('documents',[]):
    n=d['name'].split('/')[-1]
    if not n.startswith('demo'): print(n)")
for id in $ids; do
  call -X DELETE "$B/$id" >/dev/null
  echo "deleted $id"
done
