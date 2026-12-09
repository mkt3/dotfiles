{ print }
/^[[:space:]]*(extra-)?trusted-users[[:space:]]*=/ {
    sub(/#.*/, "")
    if ($0 ~ /^[[:space:]]*trusted-users/) {
        explicit_list = 1
        has_root = has_user = 0
    }
    sub(/^[^=]*=/, "")
    for (i = 1; i <= NF; i++) {
        if ($i == "root") has_root = 1
        if ($i == user) has_user = 1
    }
}
END {
    missing = (explicit_list && !has_root && user != "root") ? " root" : ""
    if (!has_user) missing = missing " " user
    if (missing != "") print "extra-trusted-users =" missing
}
