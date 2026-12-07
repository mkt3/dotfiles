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
  count = split($0, addresses, ",")
  for (i = 1; i <= count; i++) {
    addr = addresses[i]
    gsub(/[[:space:]]/, "", addr)
    sub(/\/.*/, "", addr)
    if (tolower(addr) in active) profile = FILENAME
  }
}
END {
  sub(/^.*\//, "", profile)
  sub(/\.conf$/, "", profile)
  print profile
}
