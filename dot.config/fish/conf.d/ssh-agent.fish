# (almost) Automatically load and add SSH keys to the agent
switch (uname)
    case Linux
        # works in Archlinux (at least); first time ssh-ing in a session, user
        # gets requested with the passphrase prompt, but after success it will
        # be saved to agent's state (for the rest of the session)
        if not set -q SSH_AUTH_SOCK
            and test -S "$XDG_RUNTIME_DIR/ssh-agent.socket"
            set -gx SSH_AUTH_SOCK $XDG_RUNTIME_DIR/ssh-agent.socket
        end
    case Darwin
        ssh-add -l &>/dev/null
        or ssh-add --apple-load-keychain &>/dev/null
end
