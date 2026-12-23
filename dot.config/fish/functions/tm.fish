# Usage examples:
#
# - tm                   # opens (or switches to) the default (<hostname>) session
# - tm blog              # opens (or switches to) the 'blog' session
# - tm my pet project    # opens (or ...) the 'my-pet-project' session
# - tm auto              # join a detached session, pick one (fzf), or start a new one
# - tm ls                # list existing tmux sessions
# - tm rm <name>         # kill a session (even if it has attached clients)
# - tm rm                # kill all sessions without attached clients
# - tm rm --all          # kill all sessions (stops the tmux server)
#
# P.S. There is a Bash-version of the tm-helper in the ~/.config/bash/tm.sh file:
# load in .bashrc and use it similarly on the remote machines (where we do not
# want to install fish).
function tm --description="Simplified tmux session manager"
    set -l session_name

    switch "$argv[1]"
        case ls
            tmux list-sessions
            return
        case rm
            switch "$argv[2]"
                case --all
                    # everything, including the session you're in
                    tmux kill-server 2>/dev/null
                    return
                case ''
                    # only sessions without attached clients
                    for line in (tmux list-sessions -F '#{session_attached} #{session_name}' 2>/dev/null)
                        set -l parts (string split -m1 ' ' $line)
                        if test $parts[1] -eq 0
                            tmux kill-session -t "=$parts[2]"; and echo "killed $parts[2]"
                        end
                    end
                    return
                case '*'
                    # a specific session, attached or not
                    set -l target (_tm_session_name $argv[2..-1])
                    if not tmux has-session -t "=$target" 2>/dev/null
                        echo "tm: no such session: $target" >&2
                        return 1
                    end
                    tmux kill-session -t "=$target"
                    return
            end
        case auto
            set -l all (tmux list-sessions -F '#{session_attached} #{session_name}' 2>/dev/null)
            set -l detached

            for line in $all
                set -l parts (string split -m1 ' ' $line)
                test $parts[1] -eq 0; and set -a detached $parts[2]
            end

            _tm_debug_log "all=[$all] detached=[$detached]"

            if test (count $all) -eq 0
                # first ever session: default (hostname) name
                set session_name (_tm_session_name)
            else if test (count $all) -eq 1 -a (count $detached) -eq 1
                set session_name $detached[1]
            else
                set -l choice
                test (count $detached) -gt 0; and set choice (_tm_pick $detached)

                if test -n "$choice"
                    set session_name $choice
                else if not tmux has-session -t "="(_tm_session_name) 2>/dev/null
                    # no hostname session yet: create it
                    set session_name (_tm_session_name)
                else
                    set session_name (_tm_session_name (_tm_window_name $ALACRITTY_WINDOW_ID))
                end
            end
        case '*'
            set session_name (_tm_session_name $argv)
    end

    _tm_attach $session_name
end

function _tm_debug_log --description 'Log tm auto state and process chain'
    set -l chain
    set -l p $fish_pid

    while test -n "$p"; and test "$p" -gt 1
        set -a chain "$p:"(ps -o command= -p $p | string collect)
        set p (ps -o ppid= -p $p | string trim)
    end

    echo (date '+%F %T') "$argv win=$ALACRITTY_WINDOW_ID zed=$ZED_TERM" >>/tmp/tm-auto.log
    echo "    "(string join ' <- ' -- $chain) >>/tmp/tm-auto.log
end

# Builds a session name (or falls back to a default <hostname> template)
function _tm_session_name
    set -l name

    if count $argv > /dev/null
        set name (string join '-' $argv)
    else
        # WARNING: hostname sometimes might be quite long (e.g., when using corporate VPN)
        set name (string lower (string split -f1 . $hostname))
    end

    # truncate to 30 chars max
    if test (string length $name) -gt 30
        set name (string sub -l 28 $name)…
    end

    # tmux doesn't allow us to use dots (could appear in the hostname) in the session name
    string replace --all '.' '-' $name
end

# Human-friendly, stable name from a number: <adjective>-<noun>@<host>
function _tm_window_name
    set -l adjectives brave calm eager fuzzy gentle happy jolly keen lucky merry noble \
        proud quick quiet rapid shiny silent sunny swift tidy vivid warm wild witty \
        bold bright clever cosmic crisp daring fierce mellow nimble
    set -l nouns otter falcon panda tiger maple cedar river comet ember harbor lynx \
        meadow orbit pebble raven summit tundra willow badger beacon canyon dolphin \
        fjord glacier heron island juniper koala lagoon marmot nebula osprey quartz

    # no window id (non-Alacritty terminal, for example): fall back to the shell's PID
    set -l id $argv[1]
    test -n "$id"; or set id $fish_pid

    set -l crc (printf %s $id | cksum | string split ' ')[1]
    set -l na (count $adjectives)
    set -l nn (count $nouns)
    set -l a (math "$crc % $na + 1")
    set -l n (math "floor($crc / $na) % $nn + 1")

    echo $adjectives[$a]-$nouns[$n]@(string lower (string split -f1 . $hostname))
end

# Attaches to the session (creating it first if needed)
function _tm_attach --argument-names session_name
    # create detached, in case we're inside another tmux session now
    if not tmux has-session -t "=$session_name" 2>/dev/null
        tmux new-session -d -s $session_name
    end

    # switch to the existing session or attach to it
    if set -q TMUX
        tmux switch-client -t "=$session_name"
    else
        tmux attach-session -t "=$session_name"
    end
end

# Prints the chosen session (empty = start a new one)
function _tm_pick
    command -q fzf; or return
    printf '%s\n' $argv | fzf --height=67% --reverse --prompt='join tmux> ' \
        --header='Enter: join, Esc: new session' \
        --preview='tmux capture-pane -ep -t {}:' \
        --preview-window=right:60%
end
