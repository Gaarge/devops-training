#!/usr/bin/env bash

phase_probe() {
    [[ -n $(primary ls-files --unmerged -- "$CONF") ]]
    [[ -s $PRIMARY/$DEBUG ]]
}

phase_repair() {
    resolve_merge
    primary revert --no-edit "$(<"$META/bad")"
}
