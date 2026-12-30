# the way in (31 Dec): sign.png is the welcome sign with the real logo, scm.py the bridge, the gate, the trucks and the owners' cars, spr.py the light of the moving ones
M='"cam":[258.9,728.5,24],"at":[122,1128,24],"sy":0.09,"lens":17,"trees":30000,"mig":1'; S='[373,367,360,352,343,333,322,309,294,276,254,227,195,155,100,30]'
for l in morn night; do E=""; [ $l = morn ] && E='"el":6,'
J="{\"l\":\"$l\",$E$M,\"snow\":650,\"w\":1760,\"h\":990,\"s\":34,\"o\":\"M_$l.exr\",\"png\":\"M_$l.png\",\"mask\":\"M_${l}_m.png\"}"
../bv/bin/python scm.py "$J" 2>&1 | grep "RENDER\|Error:"; K=$(../bv/bin/python post.py M_$l.exr "$J" | tee /dev/stderr | awk '{print $2}'); rm -f M_$l.exr
[ -f sp_$l/t.json ] && { echo $l has moving ones; continue; }; mkdir -p sp_$l; J="{\"l\":\"$l\",$E$M,\"w\":1760,\"h\":990,\"s\":16,\"sw\":190,\"o\":\"sp_$l/t\",\"spr\":$S,\"lane\":[-3.8,3.8,-3.8,3.8,-3.8]}"
../bv/bin/python scm.py "$J" 2>&1 | grep "Error" -A3; ../bv/bin/python spr.py sp_$l/t $K 560; rm -f sp_$l/*.exr; du -ch sp_$l/*.webp | tail -1; echo $l $(date +%H:%M:%S); done

W='"cam":[-190,130,22],"at":[30,1400,205],"lens":31,"trees":70000'; C='"cam":[96,800,9],"at":[158,1128,96],"lens":21,"trees":30000'
r(){ J="{\"l\":\"$2\",$3,\"snow\":650,\"w\":1760,\"h\":990,\"s\":$4,\"o\":\"$1.exr\",\"png\":\"$1.png\",\"mask\":\"$1_m.png\"}"; ../bv/bin/python scm.py "$J" 2>&1 | grep "Error"; ../bv/bin/python post.py $1.exr "$J"; rm -f $1.exr; echo "$1 $(date +%H:%M:%S)"; }
r W_night night "$W" 34; r W_morn morn "$W" 28; r C_eve eve "$C" 32; r C_night night "$C" 34; r W_eve eve "$W" 32; r W_noon noon "$W" 28; echo ALLDONE
