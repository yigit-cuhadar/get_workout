#!/bin/bash
# prep_user.sh <uid>: seed the demo data for a guest on getworkout-dev and
# delete the weigh-in the onboarding wrote, so Body shows only demo entries.
# prep_user.sh <uid>: seed the demo weeks on a fresh guest and drop the
# onboarding's own weigh-in (70 kg today), which would break the demo trend.
set -e
U=$1
cd "$(dirname "$0")/../.."
T=$(../../tools/google_token.sh)
GOOGLE_ACCESS_TOKEN=$T dart run tool/seed_demo.dart --project getworkout-dev --uid "$U" 2>&1 | tail -1
B="https://firestore.googleapis.com/v1/projects/getworkout-dev/databases/(default)/documents/users/$U/bodyEntries"
for id in $(curl -s -H "Authorization: Bearer $T" -H "x-goog-user-project: getworkout-dev" "$B?pageSize=100&mask.fieldPaths=weightKg" | python3 -c "
import json,sys
for d in json.load(sys.stdin).get('documents',[]):
    n=d['name'].split('/')[-1]
    if not n.startswith('demo'): print(n)"); do
  curl -s -X DELETE -H "Authorization: Bearer $T" -H "x-goog-user-project: getworkout-dev" "$B/$id" >/dev/null
  echo "deleted $id"
done
