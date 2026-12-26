#!/usr/bin/env bash
# nexatect-look.sh : READ ONLY. Nothing on the server is written, moved or restarted.
# His word (27 Dec 2026 03:28 PKT): "YEH NEXATECT KO NIKAL DO IS SERVER MAIN SE YEH MERI PARENT
# COMPANY HAI AUR YEH ALAG PRODUCT HAI AUR YEH REVIVE HONA HAI AUR YEH SERVER 1 KE CADDY SERVER PE
# AYE GA YEH BAAT YAAD RAKHO".
# This look lists every place where nexatect still lives on this server (server 2), so the
# removal is written from facts, never guessed (his 0.1 percent doubt law and his 03:15 word:
# read-only first). Law file: docs/claude/NEXATECT-SEPARATE-SERVER1-LAW-27DEC.md
set -u
CF="${CADDYFILE:-/etc/caddy/Caddyfile}"
hide() { sed -E 's/[A-Za-z0-9._%+-]+@/***@/g'; }

echo "== 1. Caddyfile lines with nexatect (a copy is read, the file is not touched)"
if [ -r "$CF" ]; then
  T=$(mktemp -d); cp "$CF" "$T/Caddyfile"
  grep -n -i nexatect "$T/Caddyfile" | hide | sed 's/^/   /' || echo "   none"
  echo "   -- top-level blocks whose head names nexatect:"
  awk 'BEGIN{d=0} { line=$0; if (d==0 && line ~ /\{[ \t]*$/ && tolower(line) ~ /nexatect/) print "   " NR ": " line;
       n=gsub(/\{/,"{",line); m=gsub(/\}/,"}",line); d+=n-m }' "$T/Caddyfile" || true
  rm -rf "$T"
else
  echo "   Caddyfile not readable at $CF"
fi

echo "== 2. Caddy storage: certificates and ACME accounts that name nexatect"
for base in /var/lib/caddy/.local/share/caddy /root/.local/share/caddy; do
  [ -d "$base" ] || continue
  echo "   storage: $base"
  find "$base/certificates" -maxdepth 2 -type d -iname '*nexatect*' 2>/dev/null | sed 's/^/   cert folder: /'
  if [ -d "$base/acme" ]; then
    for f in $(find "$base/acme" -type f -name '*.json' 2>/dev/null); do
      if grep -qi nexatect "$f" 2>/dev/null; then
        echo "   ACME account file names nexatect: ${f#$base/}"
      fi
    done
    find "$base/acme" -maxdepth 4 -type d -iname '*nexatect*' 2>/dev/null | sed "s#^$base/#   ACME folder: #"
  fi
done

echo "== 3. DNS of nexatect names and the addresses of this server"
for n in nexatect.com www.nexatect.com mail.nexatect.com; do
  a=$(dig +short A "$n" 2>/dev/null | tr '\n' ' '); q=$(dig +short AAAA "$n" 2>/dev/null | tr '\n' ' ')
  mx=$(dig +short MX "$n" 2>/dev/null | tr '\n' ' ')
  echo "   $n  A: ${a:-none}  AAAA: ${q:-none}  MX: ${mx:-none}"
done
echo "   this server: $(hostname -I 2>/dev/null)"

echo "== 4. Config files that name nexatect (file names only, no contents)"
for d in /etc/caddy /etc/postfix /etc/dovecot /etc/opendkim /etc/systemd/system /etc/cron.d /etc/nginx; do
  [ -d "$d" ] && grep -rIl -i nexatect "$d" 2>/dev/null | sed 's/^/   /'
done
for d in /opt/*; do
  [ -d "$d" ] || continue
  find "$d" -maxdepth 2 -type f \( -name '.env' -o -name '*.env' -o -name '*.toml' -o -name '*.json' -o -name '*.yml' \) \
    -not -path '*/node_modules/*' -not -path '*/.git/*' 2>/dev/null | while read -r f; do
      grep -qi nexatect "$f" 2>/dev/null && echo "   $f"
    done
done

echo "== 5. Running programs and timers that name nexatect"
(command -v pm2 >/dev/null && pm2 jlist 2>/dev/null | tr ',' '\n' | grep -i '"name"' | grep -i nexatect | sed 's/^/   pm2 /') || true
systemctl list-units --all --no-legend 2>/dev/null | grep -i nexatect | sed 's/^/   unit /' || true
crontab -l 2>/dev/null | grep -i nexatect | hide | sed 's/^/   cron /' || true

echo "== 6. Mail on this server for nexatect (postfix maps)"
if command -v postconf >/dev/null; then
  for k in mydestination virtual_mailbox_domains virtual_alias_domains relay_domains; do
    v=$(postconf -h "$k" 2>/dev/null)
    echo "$v" | grep -qi nexatect && echo "   $k names nexatect"
  done
  echo "   (postfix checked)"
fi
echo "== done (nothing changed on the server)"
