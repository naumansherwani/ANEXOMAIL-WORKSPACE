W='"cam":[-190,130,22],"at":[30,1400,205],"lens":31,"trees":70000'; C='"cam":[96,800,9],"at":[158,1128,96],"lens":21,"trees":30000'; H='"cam":[150,955,16],"at":[190,1128,118],"lens":24,"trees":20000'
r(){ [ -f $1.png ] && return; J="{\"l\":\"$2\",$3,\"snow\":650,\"w\":1760,\"h\":990,\"s\":$4,\"o\":\"$1.exr\",\"png\":\"$1.png\",\"mask\":\"$1_m.png\"${5}}"; ../bv/bin/python sc.py "$J" 2>&1 | grep "RENDER\|Error:\|error:"; ../bv/bin/python post.py $1.exr "$J"; rm -f $1.exr; echo "$1 $(date +%H:%M:%S)"; }
r W_night night "$W" 40; r C_eve eve "$C" 36; r W_morn morn "$W" 32; r W_eve eve "$W" 36; r H_night night "$H" 40; r C_night night "$C" 40; r W_noon noon "$W" 32
echo ALLDONE
