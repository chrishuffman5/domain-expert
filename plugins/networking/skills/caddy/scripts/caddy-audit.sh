#!/bin/sh
# Read-only Caddy audit for Linux hosts and the official container image.
#   sudo sh caddy-audit.sh
#   docker exec -i <container> sh -s < caddy-audit.sh
# Optional environment: ADMIN_PORT (default 2019), DATA_DIR (Caddy data directory).
# Makes no network requests, changes nothing, prints no file contents.
# Exit: 0 no warnings, 1 warnings, 2 usage error.
set -u

warns=0
ok()   { printf 'ok    %s\n' "$1"; }
info() { printf 'info  %s\n' "$1"; }
warn() { printf 'WARN  %s\n' "$1"; warns=$((warns + 1)); }

ADMIN_PORT=${ADMIN_PORT:-2019}
case $ADMIN_PORT in
  ''|*[!0-9]*) echo 'ADMIN_PORT must be a number' >&2; exit 2 ;;
esac

# 1. Binary and non-standard modules
if command -v caddy >/dev/null 2>&1; then
  info "version: $(caddy version 2>/dev/null)"
  info 'non-standard modules (vet and pin each one):'
  caddy list-modules --packages --versions --skip-standard 2>/dev/null | sed 's/^/        /'
else
  info 'caddy is not on PATH; module check skipped'
fi

# 2. Admin listener, read from the kernel socket tables (state 0A = LISTEN)
hexport=$(printf '%04X' "$ADMIN_PORT")
addrs=$(cat /proc/net/tcp /proc/net/tcp6 2>/dev/null |
  awk -v p="$hexport" '$4 == "0A" { split($2, a, ":"); if (a[2] == p) print a[1] }' | sort -u)
if [ -z "$addrs" ]; then
  info "nothing listens on TCP $ADMIN_PORT (admin off, unix socket, or another port)"
fi
for a in $addrs; do
  case $a in
    ??????7F|00000000000000000000000001000000|0000000000000000FFFF0000??????7F)
      ok "port $ADMIN_PORT listens on loopback" ;;
    00000000|00000000000000000000000000000000)
      warn "port $ADMIN_PORT listens on ALL interfaces; the admin API has no authentication" ;;
    *)
      warn "port $ADMIN_PORT listens on a non-loopback address; the admin API has no authentication" ;;
  esac
done

# 3. Data directory: present, persistent, private
if [ -z "${DATA_DIR:-}" ]; then
  if [ -n "${XDG_DATA_HOME:-}" ]; then
    DATA_DIR=$XDG_DATA_HOME/caddy
  elif [ -d /var/lib/caddy/.local/share/caddy ]; then
    DATA_DIR=/var/lib/caddy/.local/share/caddy
  else
    DATA_DIR=${HOME:-/root}/.local/share/caddy
  fi
fi

if [ ! -d "$DATA_DIR" ]; then
  warn "data directory $DATA_DIR not found; set DATA_DIR if the service user's home differs"
else
  info "data directory: $DATA_DIR"
  if [ -f /.dockerenv ] || [ -f /run/.containerenv ]; then
    # Longest mount point that contains DATA_DIR
    mnt=$(awk -v d="$DATA_DIR" '{ m = $5
      if (m == "/" || d == m || index(d, m "/") == 1) if (length(m) > length(b)) b = m }
      END { print b }' /proc/self/mountinfo)
    if [ "$mnt" = / ]; then
      warn 'data directory is on the container layer; keys and certificates are lost on recreate'
    else
      ok "data directory is on a mount ($mnt); confirm it is a named volume, not an anonymous one"
    fi
  fi
  if [ -r "$DATA_DIR" ] && [ -x "$DATA_DIR" ]; then
    loose=$(find "$DATA_DIR" -type f \( -perm -040 -o -perm -020 -o -perm -004 -o -perm -002 \) 2>/dev/null | wc -l)
    if [ "$loose" -gt 0 ]; then
      warn "$loose stored file(s) are accessible to group or others; Caddy writes 0600"
    else
      ok 'no stored file is accessible to group or others'
    fi
  else
    info 'cannot read the data directory; rerun as root or the service user'
  fi
fi

printf '\n%s warning(s)\n' "$warns"
[ "$warns" -eq 0 ]
