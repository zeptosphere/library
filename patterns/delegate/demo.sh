#!/usr/bin/env bash
# Delegate — scoped authority, demonstrated against a running server.
#
#   BASE=http://127.0.0.1:5070 KEY=dev-key-123 bash patterns/delegate/demo.sh
#
# Why this is a script and not a provisioning definition: an entity carrying an access rule cannot be
# written again by a provisioner that has only a key. That is the rule working, so the creation
# is shown here explicitly, with an actor named.
set -uo pipefail

BASE="${BASE:-http://127.0.0.1:5070}"
KEY="${KEY:-dev-key-123}"
ID="urn:dev:pattern:delegated"

body=$(cat <<'JSON'
{
  "@context": "https://sodea.org/context/1",
  "@id": "urn:dev:pattern:delegated",
  "@type": "Contract",
  "category": "patterns",
  "slug": "delegated",
  "title": "A contract with a delegated reader",
  "party": "Acme",
  "value": 12500,
  "_private": { "acl": { "read": ["ana@example.org", "boris@example.org"], "write": ["boris@example.org"] } }
}
JSON
)

say() { printf '\n\033[1m%s\033[0m\n' "$*"; }

say "1. Create it, as its author"
curl -s -o /dev/null -w '   PUT with X-Actor boris → %{http_code}\n' -X PUT "$BASE/objects/$ID" \
  -H "X-API-Key: $KEY" -H 'X-Actor: boris@example.org' -H 'Content-Type: application/json' -d "$body"

say "2. Read it as the author (write authority)"
curl -s -o /dev/null -w '   GET as boris → %{http_code}\n' "$BASE/objects/$ID" -H 'X-Actor: boris@example.org'

say "3. Read it as a delegated reader"
curl -s -o /dev/null -w '   GET as ana → %{http_code}\n' "$BASE/objects/$ID" -H 'X-Actor: ana@example.org'

say "4. Read it as someone with no relationship to it"
curl -s -o /dev/null -w '   GET as caius → %{http_code}\n' "$BASE/objects/$ID" -H 'X-Actor: caius@example.org'

say "5. Read it anonymously"
curl -s -o /dev/null -w '   GET with no actor → %{http_code}\n' "$BASE/objects/$ID"

say "6. Try to write it as the delegated reader"
curl -s -o /dev/null -w '   PUT as ana → %{http_code}\n' -X PUT "$BASE/objects/$ID" \
  -H "X-API-Key: $KEY" -H 'X-Actor: ana@example.org' -H 'Content-Type: application/json' -d "$body"

say "Expected: 200, 200, 200, 403, 401, 403 — the rule is on the entity, so every participant meets it."
