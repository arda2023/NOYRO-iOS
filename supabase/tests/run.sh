#!/bin/bash
# Disposable local projects only. Run from macOS with Docker, Supabase CLI 3 and jq.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p supabase/.build
work="$(mktemp -d "$PWD/supabase/.build/cloud.XXXXXXXX")"
project="noyro-test-$(uuidgen | cut -c1-18 | tr '[:upper:]' '[:lower:]')"
cleanup() {
    (cd "$work" && supabase stop --project-id "$project" --no-backup >/dev/null 2>&1) || true
    rm -rf "$work"
}
trap cleanup EXIT

xcrun --sdk iphoneos swiftc -target arm64-apple-ios26.0 -swift-version 5 \
    -strict-concurrency=complete -warnings-as-errors -typecheck App/Cloud/*.swift Shared/Plan.swift
swiftc -swift-version 5 -strict-concurrency=complete -warnings-as-errors Shared/Plan.swift \
    App/Cloud/{CloudService,CloudAPI,CloudKeychain}.swift supabase/tests/CloudIntegration.swift -o "$work/test"

# SQL assertions use an empty database, separate from the Auth integration tests.
docker run --rm -i --network none -v "$PWD/supabase/migrations:/supabase/migrations:ro" \
    --user postgres -w / --entrypoint sh postgres:17-alpine -ec '
    initdb --locale=C -E UTF8 -D /tmp/data -A trust >/dev/null
    pg_ctl -D /tmp/data -o "-c listen_addresses=" -l /tmp/log -w start
    psql -X -U postgres -q -v ON_ERROR_STOP=1
' < supabase/tests/cloud.sql

mkdir -p "$work/supabase"
cp -R supabase/migrations "$work/supabase/"
cd "$work"
cat > supabase/config.toml <<TOML
project_id = "$project"
[api]
port = 59241
[db]
port = 59242
shadow_port = 59240
major_version = 17
[auth]
site_url = "http://127.0.0.1:59241"
[auth.email]
enabled = true
enable_confirmations = false
[analytics]
enabled = false
[studio]
enabled = false
[local_smtp]
enabled = false
[storage]
enabled = false
[db.seed]
enabled = false
TOML
# The CLI prints local credentials on startup. Never write those to logs.
supabase start -x realtime,storage-api,imgproxy,mailpit,postgres-meta,studio,edge-runtime,logflare,vector,supavisor \
    >/dev/null 2>&1 || { echo 'Local Supabase start failed. Check Docker and ports 59240–59242.' >&2; exit 1; }
key="$(supabase status -o json 2>/dev/null | jq -er '.PUBLISHABLE_KEY | select(startswith("sb_publishable_"))')"
NOYRO_LOCAL_KEY="$key" NOYRO_LOCAL_DB="supabase_db_$project" ./test
