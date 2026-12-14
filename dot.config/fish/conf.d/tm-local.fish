# Automatically attach to a tmux session in the first Alacritty window. Open
# other windows as usual and don't join the session.
if status is-interactive
    and test -z "$TMUX$NO_TM$SSH_CONNECTION"
    and set -q ALACRITTY_WINDOW_ID
    # We can replace the `set -q ...`-line above to start tmux both in Alacritty
    # and Rex or other terminals with `and begin ... end` block, for example:
    # and begin
    #     set -q ALACRITTY_WINDOW_ID
    #     or test "$TERM_PROGRAM" = rex
    # end
    and not test -e ~/.no_tm
    and command -q tmux
    and test (tm ls-clients | count) -eq 0
    tm
end
