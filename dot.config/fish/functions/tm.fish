# Usage examples:
#
# - tm                   # opens (or switches to) default session
# - tm ls                # list existing tmux sessions
# - tm ls-clients        # list clients attached to a tmux session
# - tm blog              # opens (or switches to) the 'blog' session
# - tm my pet project    # opens (...) the 'my-pet-project' session
#
# P.S. There is a Bash-version of the tm-helper in the ~/.config/bash/tm.sh file:
# load in .bashrc and use it similarly on the remote machines (where we do not
# want to install fish).
function tm --description="Simplified tmux session manager"
    switch "$argv[1]"
        case ls
            tmux list-sessions
            return
        case ls-clients
            # clients attached to the session (empty if detached or missing)
            tmux list-clients -t "="(_tm_session_name $argv[2..-1]) 2>/dev/null
            return
        # TODO: add `tm rm <session>` command at some point
        # case rm
        #     # ...
        #     # return
    end

    set session_name (_tm_session_name $argv)

    # create new session (detached - in case we're inside another tmux session now)
    if not tmux has-session -t $session_name
        tmux new-session -d -s $session_name
    end

    # find a way how to connect to the session: switch to existing or attach to newly created
    if set -q TMUX
        tmux switch-client -t $session_name
    else
        tmux attach-session -t $session_name
    end
end

# builds a session name (or falls back to a default <hostname> template)
function _tm_session_name
    set --local name

    if count $argv > /dev/null
        set name (string join '-' $argv)
    else
        # WARNING: hostname sometimes might be quite long (e.g., when using corporate VPN)
        set name (hostname -s | string lower)
    end

    # truncate prefix to 32 chars max
    if test (string length $name) -gt 30
        set name (string sub -l 28 $name)…
    end

    # tmux doesn't allow us to use dots (could appear in the hostname) in the session name
    string replace --all '.' '-' $name
end
