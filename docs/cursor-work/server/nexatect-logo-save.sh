#!/usr/bin/env bash
# nexatect-logo-save.sh : puts the Nexatect logo files on this server, in the Nexatect keep folder, apart from Anexomail.
# His word (31 Dec 2026 00:44 PKT): "NEXATECT KE CODES REPO MAIN SAVE KERO AUR MERE SERVER PE PULL KERWAO".
# The only write is /root/nexatect-keep/logo (folder 0700, files 0600). No website, port, Caddy line or service is touched.
set -uo pipefail
G=/opt/anexomail-web; S=docs/claude/nexatect-brand; K="${NEXATECT_KEEP:-/root/nexatect-keep}"; O="$K/logo"; umask 077
G="${NEXATECT_REPO:-$G}"; T="$(mktemp -d)" || exit 1; trap 'rm -rf "$T"' EXIT
git -C "$G" archive origin/main "$S" | tar -x -C "$T" || { echo "FAIL: logo files repo se nahi aayin, kuch nahi badla"; exit 1; }
( cd "$T/$S" && sha256sum --quiet -c SHA256SUMS ) || { echo "FAIL: ek file ka hash alag hai, kuch nahi badla"; exit 1; }
mkdir -p "$O" && chmod 700 "$K" "$O" || exit 1
cp "$T/$S"/* "$O"/ && chmod 600 "$O"/* || { echo "FAIL: copy nahi hui"; exit 1; }
( cd "$O" && sha256sum --quiet -c SHA256SUMS ) || { echo "FAIL: server par file ka hash alag hai"; exit 1; }
echo "NEXATECT LOGO: SAVED, $(wc -l < "$O/SHA256SUMS") files, hash sahi. Jagah: $O"
