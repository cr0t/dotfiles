# tmux helpers: `tm` session manager + auto-attach on SSH login.
#
# Shall be saved to and sourced from the end of ~/.bashrc:
#
#   [[ -r ~/.config/bash/tm.sh ]] && source ~/.config/bash/tm.sh
#
# Opt-outs for auto-attach (plain shell):
#
#   sshp host                 # ssh -t host 'NO_TM=1 bash -i'
#   ssh -t host bash --norc   # doesn't read ~/.bashrc at all
#   ssh host command          # non-interactive; auto-attach never runs
#   touch ~/.no_tm            # disable on this machine (rm to re-enable)

command -v tmux >/dev/null || return 0

# Tmux-safe session name from args (default: short hostname)
_tm_name() {
  local IFS=- # makes "$*" join args with dashes
  local name="${*:-$(hostname -s)}"
  name=${name,,}      # lowercase
  name=${name//./-}   # tmux disallows dots
  echo "${name:0:30}" # truncate
}

# Create session $1 unless it already exists
_tm_ensure() {
  tmux has-session -t "=$1" 2>/dev/null || tmux new-session -d -s "$1"
}

# tm: simple tmux session manager
#
#   tm            -> default session (hostname)
#   tm ls         -> list sessions
#   tm my project -> session 'my-project'
tm() {
  if [[ $1 == ls ]]; then
    tmux list-sessions
    return
  fi

  local name
  name=$(_tm_name "$@")
  _tm_ensure "$name"

  if [[ -n $TMUX ]]; then
    tmux switch-client -t "=$name"
  else
    tmux attach-session -t "=$name"
  fi
}

# Ask whether to join an already-attached session, with a countdown.
# Returns 0 = join (Enter/y), 1 = plain shell (n, or timeout).
_tm_confirm_join() {
  local session=$1 secs answer=
  local bold cyan yellow reset
  bold=$(tput bold 2>/dev/null)
  cyan=$(tput setaf 6 2>/dev/null)
  yellow=$(tput setaf 3 2>/dev/null)
  reset=$(tput sgr0 2>/dev/null)

  for ((secs = 5; secs > 0; secs--)); do
    printf "\r${cyan}'%s'${reset} already attached. ${bold}${yellow}Join?${reset} [${bold}Y${reset}/n] (%ss) " \
      "$session" "$secs"
    read -r -n1 -t 1 answer && break # a key was pressed
    answer=
  done
  echo

  ((secs == 0)) && return 1           # timed out
  [[ -z $answer || $answer =~ [yY] ]] # Enter or y
}

# Attach to this host's session (creating it if needed). On clean detach/exit,
# close the SSH connection too; if tmux fails, fall through to a normal shell.
_tm_auto_attach() {
  local session clients
  session=$(_tm_name)
  clients=$(tmux list-clients -t "=$session" 2>/dev/null | wc -l)

  if ((clients > 0)) && ! _tm_confirm_join "$session"; then
    return
  fi

  _tm_ensure "$session" && tmux attach-session -t "=$session" && exit
}

# Interactive SSH logins only; skipped inside tmux, with NO_TM, or ~/.no_tm
if [[ $- == *i* && -z $TMUX && -z $NO_TM && -n $SSH_CONNECTION && ! -e ~/.no_tm ]]; then
  _tm_auto_attach
fi
