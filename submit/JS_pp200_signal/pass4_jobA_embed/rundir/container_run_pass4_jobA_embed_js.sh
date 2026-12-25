#!/bin/bash
export USER="$(id -u -n)"
export LOGNAME=${USER}
export HOME=/sphenix/u/${USER}

hostname
# Arguments retain the embedding submission layout; the wrapper appends the commit.
echo arg1 \(events\): "$1"
echo arg2 \(trkr input file\): "$2"
echo arg3 \(output file\): "$3"
echo arg4 \(output dir\): "$4"
echo arg5 \(jet trigger\): "$5"
echo arg6 \(build\): "$6"
echo arg7 \(runnumber\): "$7"
echo arg8 \(sequence\): "$8"
echo arg9 \(fm range\): "${9}"
echo arg10 \(pileup\): "${10}"
echo arg11 \(git commit id\): "${11}"

anabuild=${6}
source /opt/sphenix/core/bin/sphenix_setup.sh -n "$anabuild"
cdbtag=MDC2_$anabuild
echo cdbtag: "$cdbtag"
echo 'here comes your environment'
printenv

if [[ -n "$_CONDOR_SCRATCH_DIR" && -d "$_CONDOR_SCRATCH_DIR" ]]
then
    cd "$_CONDOR_SCRATCH_DIR" || exit 1
    printf '%s\n' "$2" > inputfiles.list
    if ! perl getinputfiles.pl --dd --filelist inputfiles.list
    then
        cat inputfiles.list
        echo error from perl getinputfiles.pl --dd --filelist inputfiles.list, exiting
        exit 1
    fi
else
    echo condor scratch NOT set
    exit 1
fi

runnumber=$(printf "%010d" "$7")
sequence=$(printf "%06d" "$8")
macro="Fun4All_G4_sPHENIX_jobA.C($1,\"$2\",\"$3\",\"$4\",\"$cdbtag\",\"${11}\")"
echo running root.exe -q -b "$macro"
root.exe -q -b "$macro"
status=$?
if [ "$status" -ne 0 ]; then
    exit "$status"
fi

[[ -f copyscript.sh ]] && sh copyscript.sh

timedirname=/sphenix/sim/sim01/sphnxpro/mdc2/logs/js_pp200_signal/pass4_jobA_embed/run${7}/${9}/${10}/${5}
mkdir -p "$timedirname" || exit 1
rootfilename=${timedirname}/timing-${runnumber}-${sequence}.root
if [[ -f jobtime.root ]]; then
    cp -v jobtime.root "$rootfilename" || exit 1
fi

echo "script done"
