function has_active_address(value,    addresses, count, i, addr) {
  count = split(value, addresses, ",")
  for (i = 1; i <= count; i++) {
    addr = addresses[i]
    gsub(/[[:space:]]/, "", addr)
    sub(/\/.*/, "", addr)
    if (tolower(addr) in active) return 1
  }
  return 0
}

FILENAME == "-" {
  if ($1 == "inet" || $1 == "inet6") {
    sub(/%.*/, "", $2)
    active[tolower($2)] = 1
  }
  next
}
/^[[:space:]]*Address[[:space:]]*=/ {
  sub(/^[^=]*=/, "")
  sub(/#.*/, "")
  if (has_active_address($0)) matches[FILENAME] = 1
}
END {
  for (file in matches) {
    if (profile != "") {
      print "VPN"
      exit
    }
    profile = file
  }
  sub(/^.*\//, "", profile)
  sub(/\.conf$/, "", profile)
  print profile
}
