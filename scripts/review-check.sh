#!/bin/zsh
set -euo pipefail
ROOT_DIR="${0:A:h:h}"
cd "$ROOT_DIR"
RUNNER="${BLITZCLEAN_QUIET_RUNNER:-$HOME/.local/share/jang-agent-workflow/quiet-run.mjs}"
if [[ -f "$RUNNER" ]]; then
    exec node "$RUNNER" -- ./scripts/check.sh
fi
exec ./scripts/check.sh
