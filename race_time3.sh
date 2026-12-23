#!/bin/bash
# race_time3.sh OUT BUSY ROUNDS LP... : seconds of the default LP method of two programs in turn, new/brisk.exe and old/brisk.exe, beside BUSY busy programs. RUN: a program
# that runs them (empty on Windows). BRISK_NTDBG: the measures of the free cores go to stderr, and their thread counts are counted for the last column.
O=$1; busy=$2; R=$3; shift 3; cd "$(dirname "$0")"; : > "$O"; B=(); bad=0; T=${LIMIT:-300}
for ((k = 0; k < busy; k++)); do (while :; do :; done) & B+=($!); done
for ((r = 1; r <= R; r++)); do for c in "$@"; do for p in new old; do
  BRISK_NTDBG=1 timeout -k 5 $((T + 30)) $RUN ./$p/brisk.exe lp/$c.mps -timelimit $T > run.tmp 2> err.tmp; rc=$?; tr -d '\r' < run.tmp > run2.tmp
  nt=$(tr -d '\r' < err.tmp | sed -nE 's/^threads: .*-> ([0-9]+)$/\1/p' | sort | uniq -c | awk '{printf "%s%dx%s", NR>1?",":"", $1, $2}')
  st=$(sed -nE 's/^ *Status: *//p' run2.tmp | tail -1 | tr ' ' '-'); tm=$(sed -nE 's/^ *Time: *([0-9.]+).*/\1/p' run2.tmp | tail -1); ob=$(sed -nE 's/^ *Objective: *//p' run2.tmp | tail -1); [ $rc = 124 ] || [ $rc = 137 ] && st=DID-NOT-END
  [ "$st" = OPTIMAL ] || bad=$((bad + 1)); echo "time $c $p busy=$busy round=$r ${tm:-none} ${st:-none} ${ob%% (*} rc=$rc threads=${nt:-same}" | tee -a "$O"; done; done; done
[ $busy = 0 ] || { kill "${B[@]}"; wait "${B[@]}" 2>/dev/null; }
awk '$1=="time" && $6!="none" {k=$2; if(!(k in s)){ord[++n]=k; s[k]=1} v[k,$3]=v[k,$3] " " $6; t[k,$3]+=$6; c[k,$3]++}
 END{for(i=1;i<=n;i++){k=ord[i]; if(!c[k,"new"]||!c[k,"old"]) continue; a=t[k,"new"]/c[k,"new"]; b=t[k,"old"]/c[k,"old"]; printf "mean %s new %.2f old %.2f ratio %.2f (new%s; old%s)\n",k,a,b,a/b,v[k,"new"],v[k,"old"]; g+=log(a/b); q++} if(q) printf "geometric mean new/old %.3f over %d LPs\n",exp(g/q),q}' "$O" > sum.tmp; tee -a "$O" < sum.tmp
echo "runs not optimal: $bad" | tee -a "$O"; [ $bad = 0 ]
