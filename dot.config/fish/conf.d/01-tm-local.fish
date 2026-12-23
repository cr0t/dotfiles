# Auto-start tmux in every Alacritty window: join a detached session, pick one,
# or start a new one (see `tm auto`). Opt out: NO_TM=1, or `touch ~/.no_tm`.
if status is-interactive
    and test -z "$TMUX$NO_TM$SSH_CONNECTION"
    and set -q ALACRITTY_WINDOW_ID
    and not set -q ZED_TERM
    and not test -e ~/.no_tm
    and command -q tmux
    exec fish -c 'tm auto; or env NO_TM=1 fish'
end
