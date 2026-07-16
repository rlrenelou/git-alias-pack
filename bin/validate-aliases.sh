#!/usr/bin/env bash
# Check aliases.json against schema/aliases.schema.json using only the stdlib.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
data="${1:-$root/aliases.json}"
schema="$root/schema/aliases.schema.json"

exec python3 - "$data" "$schema" <<'PY'
import json
import re
import sys

data_path, schema_path = sys.argv[1], sys.argv[2]

with open(schema_path, encoding="utf-8") as fh:
    schema = json.load(fh)
with open(data_path, encoding="utf-8") as fh:
    data = json.load(fh)

errors = []
expected_version = schema["properties"]["version"]["const"]
if data.get("version") != expected_version:
    errors.append("version must be %r" % expected_version)

aliases = data.get("aliases")
if not isinstance(aliases, list):
    errors.append("aliases must be a list")
    aliases = []

minimum = schema["properties"]["aliases"]["minItems"]
if len(aliases) < minimum:
    errors.append("need at least %d aliases, found %d" % (minimum, len(aliases)))

fields = schema["$defs"]["alias"]["properties"]
name_re = re.compile(fields["name"]["pattern"])
max_description = fields["description"]["maxLength"]
seen = set()

for index, entry in enumerate(aliases):
    where = "aliases[%d]" % index
    if not isinstance(entry, dict):
        errors.append("%s must be an object" % where)
        continue
    for key in ("name", "command", "description"):
        value = entry.get(key)
        if not isinstance(value, str) or not value.strip():
            errors.append("%s.%s must be a non-empty string" % (where, key))
    name = entry.get("name", "")
    if isinstance(name, str):
        if not name_re.match(name):
            errors.append("%s.name %r breaks the name pattern" % (where, name))
        if name in seen:
            errors.append("%s.name %r is duplicated" % (where, name))
        seen.add(name)
    description = entry.get("description", "")
    if isinstance(description, str) and len(description) > max_description:
        errors.append("%s.description is too long" % where)

if errors:
    for message in errors:
        print("error: %s" % message, file=sys.stderr)
    sys.exit(1)

label = data_path.rsplit("/", 1)[-1]
print("%s: %d aliases ok" % (label, len(aliases)))
PY
