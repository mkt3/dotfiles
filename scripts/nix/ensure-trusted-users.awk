function missing_users(setting,    users, count, i, has_root, has_user, missing) {
    count = split(substr(setting, index(setting, "=") + 1), users, " ")
    for (i = 1; i <= count; i++) {
        if (users[i] == "root") has_root = 1
        if (users[i] == user) has_user = 1
    }
    if (!has_root) missing = " root"
    if (!has_user && user != "root") missing = missing " " user
    return missing
}
/^[[:space:]]*trusted-users[[:space:]]*=/ {
    seen = 1
    match($0, /[[:space:]]*(#.*)?$/)
    suffix = substr($0, RSTART)
    setting = substr($0, 1, RSTART - 1)
    missing = missing_users(setting)
    if (missing != "") {
        if (suffix ~ /^#/) suffix = " " suffix
        $0 = setting missing suffix
    }
}
{ print }
END {
    if (!seen) print "trusted-users =" missing_users("")
}
