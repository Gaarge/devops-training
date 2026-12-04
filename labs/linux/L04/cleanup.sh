#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname -- "${BASH_SOURCE[0]}")/../../../lib/phase.sh" L04 cleanup "$@"
