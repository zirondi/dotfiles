#!/usr/bin/env bash
# -------------------------------------------------------------------
# check-containers.sh — Find containers podman lists as running whose
# process is gone
# -------------------------------------------------------------------
# After a reboot, podman can keep the state of a container as "Up" while
# its process no longer exists (conmon killed). `podman ps` looks fine,
# but the service answers 502 and `podman exec` fails with "container
# is not running". Containers stopped on purpose are not listed.
#
# Usage:
#   ./check-containers.sh <ssh-host> [--fix]
#
# Options:
#   --fix   stop and start each dead container (data volumes untouched)
#
# Examples:
#   ./check-containers.sh hetzner
#   ./check-containers.sh hetzner --fix
# -------------------------------------------------------------------
set -euo pipefail

HOST="${1:?❌ Usage: ./check-containers.sh <ssh-host> [--fix]}"
FIX=false

case "${2:-}" in
  "") ;;
  --fix) FIX=true ;;
  *)
    echo "❌ Unknown option '$2'. Expected --fix."
    exit 1
    ;;
esac

echo "🔍 Checking containers on $HOST..."

DEAD="$(ssh "$HOST" '
  for c in $(podman ps --format "{{.Names}}"); do
    pid="$(podman inspect "$c" --format "{{.State.Pid}}")"
    [ -d "/proc/$pid" ] || echo "$c"
  done
')"

if [ -z "$DEAD" ]; then
  echo "✅ Every running container has a live process."
  exit 0
fi

echo "⚠️  Listed as running, but the process is gone:"
echo "$DEAD" | sed 's/^/   - /'

if ! $FIX; then
  echo "   Run './check-containers.sh $HOST --fix' to stop and start them."
  exit 1
fi

for c in $DEAD; do
  echo "   🔁 Restarting $c..."
  # `stop` fails on the stale state, but still leaves the container exited
  ssh "$HOST" "podman stop -t 5 '$c' >/dev/null 2>&1 || true; podman start '$c' >/dev/null"
done

echo "✅ Done. Run it again without --fix to confirm."
