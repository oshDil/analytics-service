#!/usr/bin/env bash
# Applies schema.sql to ClickHouse. Its HTTP interface rejects multi-statement
# requests, so this splits on ';' and sends each statement separately.
#
# Usage: CLICKHOUSE_URL=http://localhost:8123 ./apply-schema.sh

set -euo pipefail

CLICKHOUSE_URL="${CLICKHOUSE_URL:-http://localhost:8123}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

python3 - "$SCRIPT_DIR/schema.sql" "$CLICKHOUSE_URL" <<'PYEOF'
import sys, subprocess

schema_path, url = sys.argv[1], sys.argv[2]
lines = open(schema_path).readlines()
sql = "".join(line for line in lines if not line.strip().startswith("--"))
statements = [s.strip() for s in sql.split(";") if s.strip()]

for statement in statements:
    print(f"==> {statement.splitlines()[0][:60]}...")
    result = subprocess.run(["curl", "-s", "-f", url, "--data", statement], capture_output=True, text=True)
    if result.returncode != 0:
        print(result.stdout, result.stderr, file=sys.stderr)
        sys.exit(1)

print("Schema applied.")
PYEOF
