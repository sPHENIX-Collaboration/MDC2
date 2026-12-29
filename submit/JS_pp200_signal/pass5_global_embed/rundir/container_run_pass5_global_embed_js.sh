#!/usr/bin/bash
export USER="$(id -u -n)"
export LOGNAME=${USER}
export HOME=/sphenix/u/${USER}

hostname

this_script=$BASH_SOURCE
this_script=`readlink -f $this_script`
this_dir=`dirname $this_script`
echo running: $this_script $*

# arguments
# $1: number of events
# $2: tracks input file
# $3: mbd_epd input file
# $4: output file
# $5: output dir
# $6: build
# $7: run number
# $8: sequence
# $9: fm range
# $10: pileup
# $11: git commit id (appended by the wrapper)

echo arg1 \(events\) : $1
echo arg2 \(tracks file\): $2
echo arg3 \(mbd/epd file\): $3
echo arg4 \(output file\): $4
echo arg5 \(output dir\): $5
echo arg6 \(build\): $6
echo arg7 \(runnumber\): $7
echo arg8 \(sequence\): $8
echo cdbtag: $cdbtag
echo arg9 \(fm range\): ${9}
echo arg10 \(pileup\): ${10}
echo arg11 :  \(git commit id\): ${11}

anabuild=${6}
source /opt/sphenix/core/bin/sphenix_setup.sh -n $anabuild


cdbtag=MDC2_$anabuild
echo cdbtag: $cdbtag


echo 'here comes your environment'
printenv

if [[ ! -z "$_CONDOR_SCRATCH_DIR" && -d $_CONDOR_SCRATCH_DIR ]]
then
    cd "$_CONDOR_SCRATCH_DIR" || exit 1
    printf '%s\n' "$2" "$3" > inputfiles.list
    perl getinputfiles.pl -dd --filelist inputfiles.list
    if [ $? -ne 0 ]
    then
        cat inputfiles.list
	echo error from perl getinputfiles.pl -dd --filelist inputfiles.list, exiting
	exit -1
    fi
else
    echo condor scratch NOT set
    hostname
    exit -1
fi

runnumber=$(printf "%010d" $7)
sequence=$(printf "%06d" $8)

echo running root.exe -q -b Fun4All_G4_Global.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$cdbtag\",\"${11}\"\)
root.exe -q -b  Fun4All_G4_Global.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$cdbtag\",\"${11}\"\)
status=$?
if [ "$status" -ne 0 ]; then
    echo "container script failed with $status"
    exit "$status"
fi

[[ -f copyscript.sh ]] && sh copyscript.sh

echo "script done"
