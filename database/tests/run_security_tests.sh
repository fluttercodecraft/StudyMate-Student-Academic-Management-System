#!/usr/bin/env bash
# Usage: database/tests/run_security_tests.sh [--live-drift] [--skip-007]
# Needs a PostgreSQL server (set PGHOST/PGPORT/PGUSER like psql). Creates and drops a scratch database.
set -euo pipefail
cd "$(dirname "$0")/.."
DB=studymate_sec_$$
DRIFT=0; SKIP007=0
for a in "$@"; do [ "$a" = --live-drift ] && DRIFT=1; [ "$a" = --skip-007 ] && SKIP007=1; done
createdb "$DB"; trap 'dropdb --if-exists "$DB"' EXIT
P="psql -q -v ON_ERROR_STOP=1 -d $DB"
$P -f tests/supabase_stub.sql
psql -q -d "$DB" -c "ALTER DATABASE \"$DB\" SET search_path = \"\$user\", public, extensions"
for f in 001_schema 002_functions 003_rls_policies 004_storage_policies 005_seed_data; do $P -f $f.sql; done
[ $DRIFT = 1 ] && $P -f tests/live_drift.sql
$P -f 006_qa_alignment_and_rls_hardening.sql
[ $SKIP007 = 0 ] && $P -f 007_security_hardening.sql
[ $SKIP007 = 0 ] && $P -f 008_quiz_and_material_access.sql
out=$(psql -q -d "$DB" -f tests/security_tests.sql 2>&1)
echo "$out" | grep -v '^$'
echo "$out" | grep -q FAIL && { echo "SECURITY TESTS FAILED"; exit 1; }
echo "$(echo "$out" | grep -c PASS) checks passed"
echo "ALL SECURITY TESTS PASSED"
