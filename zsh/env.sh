#!/bin/bash

export EDITOR=nvim

export TZ='Asia/Jakarta'
export LANG='en_US.UTF-8'
export LC_ALL='en_US.UTF-8'

export USER_ID=$(id -u)
export GROUP_ID=$(id -g)

export DEVELOPMENT_TOOLS_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/dev-tools"
