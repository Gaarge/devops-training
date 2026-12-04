#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname -- "${BASH_SOURCE[0]}")/../../../lib/phase.sh" D01 cleanup "$@"
