#!/bin/bash

# gpg-agent serves SSH on Unix even without enable-ssh-support; that option only makes it set SSH_AUTH_SOCK itself
export SSH_AUTH_SOCK=$(gpgconf --list-dirs agent-ssh-socket)
export GPG_TTY=$(tty)
# Start the agent if needed and send pinentry prompts to this terminal
gpg-connect-agent updatestartuptty /bye >/dev/null
