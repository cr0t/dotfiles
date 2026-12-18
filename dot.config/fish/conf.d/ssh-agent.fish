# Automatically load and add to SSH agent keys we need
switch (uname)
    case Linux
        # echo "Hi, Tux!"
    case Darwin
        ssh-add -l &>/dev/null
        or ssh-add --apple-load-keychain &>/dev/null
end
