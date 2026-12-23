#!/bin/bash
# race_time.sh OUT BUSY ROUNDS LP... : seconds of the default LP method with the new (own=1) and the old (own=0) way of sharing the threads, in turn, beside BUSY busy
# programs. RUN: a program that runs brisk.exe (empty on Windows).
O=$1; busy=$2; R=$3; shift 3; cd "$(dirname "$0")"; : > "$O"; B=(); bad=0
for ((k = 0; k < busy; k++)); do (while :; do :; done) & B+=($!); done
for ((r = 1; r <= R; r++)); do for c in "$@"; do for own in 1 0; do
  BRISK_SXOWNSHARE=$own timeout -k 5 330 $RUN ./brisk.exe lp/$c.mps -timelimit 300 > run.tmp 2>&1; rc=$?; tr -d '\r' < run.tmp > run2.tmp
  st=$(sed -nE 's/^ *Status: *//p' run2.tmp | tail -1 | tr ' ' '-'); tm=$(sed -nE 's/^ *Time: *([0-9.]+).*/\1/p' run2.tmp | tail -1); ob=$(sed -nE 's/^ *Objective: *//p' run2.tmp | tail -1); [ $rc = 124 ] || [ $rc = 137 ] && st=DID-NOT-END
  [ "$st" = OPTIMAL ] || bad=$((bad + 1)); echo "time $c own=$own busy=$busy round=$r ${tm:-none} ${st:-none} $ob rc=$rc" | tee -a "$O"; done; done; done
[ $busy = 0 ] || { kill "${B[@]}"; wait "${B[@]}" 2>/dev/null; }
awk '$1=="time" && $6!="none" {split($3,o,"="); k=$2; if(!(k in s)){ord[++n]=k; s[k]=1} v[k,o[2]]=v[k,o[2]] " " $6; t[k,o[2]]+=$6; c[k,o[2]]++}
 END{for(i=1;i<=n;i++){k=ord[i]; if(!c[k,1]||!c[k,0]) continue; a=t[k,1]/c[k,1]; b=t[k,0]/c[k,0]; printf "mean %s new %.2f old %.2f ratio %.2f (new%s; old%s)\n",k,a,b,a/b,v[k,1],v[k,0]; g+=log(a/b); q++} if(q) printf "geometric mean new/old %.3f over %d LPs\n",exp(g/q),q}' "$O" > sum.tmp; tee -a "$O" < sum.tmp
echo "runs not optimal: $bad" | tee -a "$O"; [ $bad = 0 ]
