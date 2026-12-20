#!/usr/bin/env bash
# READ ONLY. Lists the old .bak copies by folder (count, size, oldest, newest). Deletes and changes nothing.
set -u
echo "== .bak files by folder (biggest first)"
find / -xdev -type f -name '*.bak*' -printf '%h\t%s\t%T@\n' 2>/dev/null | awk -F'\t' '{c[$1]++;s[$1]+=$2;if(!($1 in mn)||$3<mn[$1])mn[$1]=$3;if($3>mx[$1])mx[$1]=$3}END{for(d in c)printf "%d\t%d\t%.1f\t%s\t%s\t%s\n",s[d],c[d],s[d]/1048576,strftime("%Y-%m-%d",mn[d]),strftime("%Y-%m-%d",mx[d]),d}' | sort -rn | head -25 | awk -F'\t' '{printf "%8s MB  %6s files  %s .. %s  %s\n",$3,$2,$4,$5,$6}'
echo "== total"
find / -xdev -type f -name '*.bak*' -printf '%s\n' 2>/dev/null | awk '{n++;s+=$1}END{printf "%d files, %.1f GB\n",n,s/1073741824}'
echo "DONE (read only, nothing changed)"
