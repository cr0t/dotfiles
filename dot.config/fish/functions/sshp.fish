function sshp --description 'ssh without tmux auto-attach'
    ssh -t -o 'RemoteCommand=NO_TM=1 bash -i' $argv
end
