#!/usr/bin/env bash
# READ ONLY (20 Dec 2026, P8 AW-BILL): where did the 75 GB disk go? Changes nothing, deletes nothing,
# prints only folder and file names with sizes (no file contents, no secret).
set -u
export LC_ALL=C
echo "== disk"; df -h / | tail -1
echo "== top folders on / (same disk only)"; du -xh -d1 / 2>/dev/null | sort -rh | head -12
for d in /opt /var /root /home /srv /tmp /usr; do
  [ -d "$d" ] || continue
  echo "== inside $d"; du -xh -d1 "$d" 2>/dev/null | sort -rh | sed -n '2,9p'
done
echo "== Rust build folders (target), rebuildable"
find / -xdev -maxdepth 5 -type d -name target -path '*/target' 2>/dev/null | while read -r t; do
  [ -f "$(dirname "$t")/Cargo.toml" ] && du -sh "$t" 2>/dev/null
done | sort -rh | head -15
echo "== system journal"; journalctl --disk-usage 2>/dev/null | tail -1
echo "== pm2 logs"; du -sh /root/.pm2/logs 2>/dev/null; ls -S /root/.pm2/logs 2>/dev/null | head -5 | while read -r f; do du -h "/root/.pm2/logs/$f"; done
echo "== /var/log biggest"; find /var/log -xdev -type f -size +100M -printf '%s %p\n' 2>/dev/null | sort -rn | head -8 | awk '{printf "%.1fG %s\n",$1/1073741824,$2}'
echo "== caches"; du -sh /var/cache/apt /root/.cargo/registry /root/.cache /root/.npm /root/.bun 2>/dev/null
echo "== docker"; command -v docker >/dev/null 2>&1 && docker system df 2>/dev/null | head -6 || echo "no docker"
echo "== biggest single files (over 1 GB)"; find / -xdev -type f -size +1G -printf '%s %p\n' 2>/dev/null | sort -rn | head -12 | awk '{printf "%.1fG %s\n",$1/1073741824,$2}'
echo "== deleted files still held open (space not given back)"
if command -v lsof >/dev/null 2>&1; then lsof -nP +L1 2>/dev/null | awk 'NR>1 && $7>104857600 {printf "%.1fG %s %s\n",$7/1073741824,$1,$NF}' | sort -rn | head -8; else echo "lsof missing"; fi
echo "== old backup copies (.bak files) count and size"; find / -xdev -name '*.bak*' -type f -printf '%s\n' 2>/dev/null | awk '{n++; s+=$1} END {printf "%d files, %.1fG\n", n, s/1073741824}'
echo "DONE (read only, nothing changed)"
