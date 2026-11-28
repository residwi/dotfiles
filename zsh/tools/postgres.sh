#!/bin/bash

# HOMEBREW_PREFIX comes from `brew shellenv` in zprofile (/opt/homebrew, /usr/local or linuxbrew)
if [[ -n "${HOMEBREW_PREFIX:-}" ]]; then
  export PATH="$PATH:$HOMEBREW_PREFIX/opt/libpq/bin"
fi

export PGHOST=localhost
