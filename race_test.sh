#!/bin/bash
# race_test.sh OUT REPEATS ROUNDS : the solver's default LP method, many times: looks for solves that do not end or end wrongly, on a machine
# with 0, 2 and 4 other busy programs, then times two ways of sharing the threads. RUN: a program that runs brisk.exe (empty on Windows).
O=${1:-out.txt}; N=${2:-40}; R=${3:-5}; cd "$(dirname "$0")"; : > "$O"; bad=0; tot=0
one() { # LP own limit
  local a rc; a=$(BRISK_SXOWNSHARE=$2 timeout -k 5 $(($3 + 30)) $RUN ./brisk.exe lp/$1.mps -timelimit $3 2>&1); rc=$?; a=$(echo "$a" | tr -d '\r')
  st=$(echo "$a" | sed -nE 's/^ *Status: *//p' | tail -1); tm=$(echo "$a" | sed -nE 's/^ *Time: *([0-9.]+).*/\1/p' | tail -1); ob=$(echo "$a" | sed -nE 's/^ *Objective: *//p' | tail -1)
  [ $rc = 124 ] || [ $rc = 137 ] && st=DID-NOT-END; [ $rc = 0 ] || st="$st(exit $rc)"; }
declare -A ref
for f in lp/*.mps; do c=$(basename $f .mps); one $c 1 60; ref[$c]=$ob; echo "reference $c $st $ob $tm" | tee -a "$O"; done
for busy in 0 2 4; do B=(); for ((k = 0; k < busy; k++)); do (while :; do :; done) & B+=($!); done
  for c in maros-r7 stocfor3 qap12 cre-d; do mx=0; w=0; for ((i = 0; i < N; i++)); do one $c 1 60; tot=$((tot + 1))
      if [ "$st" != OPTIMAL ] || ! awk -v a="$ob" -v b="${ref[$c]}" 'BEGIN{d=a-b;if(d<0)d=-d;if(b<0)b=-b;exit !(d<=1e-6*(1+b))}'; then w=$((w + 1)); echo "WRONG $c busy=$busy run=$i $st $ob" | tee -a "$O"; fi
      mx=$(awk -v a="${tm:-0}" -v b=$mx 'BEGIN{print a>b?a:b}'); done; bad=$((bad + w)); echo "repeats $c busy=$busy runs=$N wrong=$w longest=${mx}s" | tee -a "$O"; done
  [ $busy = 0 ] || { kill "${B[@]}"; wait "${B[@]}" 2>/dev/null; }; done
for f in lp/*.mps; do c=$(basename $f .mps); for ((r = 1; r <= R; r++)); do for own in 1 0; do one $c $own 60; echo "time $c own=$own round=$r $tm $st" >> "$O"; done; done; done
awk '$1=="time"{k=$2; split($3,o,"="); v[k,o[2],++n[k,o[2]]]=$5; L[k]=1} END{for(k in L){for(w=0;w<2;w++){m=n[k,w]; for(i=1;i<=m;i++)a[i]=v[k,w,i]; for(i=1;i<=m;i++)for(j=i+1;j<=m;j++)if(a[j]<a[i]){t=a[i];a[i]=a[j];a[j]=t}; md[w]=a[int((m+1)/2)]}
  printf "median %s new=%.2f old=%.2f\n",k,md[1],md[0]; if(md[0]>0&&md[1]>0){s+=log(md[1]/md[0]);q++}} if(q)printf "geometric mean new/old %.3f over %d LPs\n",exp(s/q),q}' "$O" | tee -a "$O"
echo "solves $tot, wrong or not ended $bad" | tee -a "$O"; [ $bad = 0 ]
