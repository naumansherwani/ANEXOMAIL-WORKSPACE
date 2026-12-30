M='"cam":[258.9,728.5,24],"at":[122,1128,24],"sy":0.09,"lens":17,"trees":30000,"mig":1'; S='[373,367,360,352,343,333,322,309,294,276,254,227,195,155,100,30]'
for l in morn night; do E=""; [ $l = morn ] && E='"el":6,'; K=$(cat K_$l)
rm -rf spn_$l; mkdir spn_$l; J="{\"l\":\"$l\",$E$M,\"w\":1760,\"h\":990,\"s\":16,\"sw\":190,\"o\":\"spn_$l/t\",\"spr\":$S,\"lane\":[-3.8,3.8,-3.8,3.8,-3.8]}"
../bv/bin/python scm.py "$J" 2>&1 | grep "Error" -A3; ../bv/bin/python spr.py spn_$l/t $K 560; rm -f spn_$l/*.exr; du -ch spn_$l/*.webp | tail -1; echo $l $(date +%H:%M:%S); done; echo ALLDONE