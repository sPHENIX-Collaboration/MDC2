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
# $1: number of output events
# $2: trkr seed input file
# $3: cluster input file
# $4: output file
# $5: output directory
# $6: jet trigger
# $7: build
# $8: run number
# $9: sequence
# $10: fm range
# $11: pileup
# $12: git commit id

echo Arguments:
echo arg1 \(output events\) : $1
echo arg2 \(trkr seed file\): $2
echo arg3 \(cluster file\): $3
echo arg4 \(output file\): $4
echo arg5 \(output dir\): $5
echo arg6 \(jet trigger\): $6
echo arg7 \(build\): $7
echo arg8 \(runnumber\): $8
echo arg9 \(sequence\): $9
echo arg10 \(fm range\): ${10}
echo arg11 \(pileup\): ${11}
echo arg12 \(git commit id\): ${12}

anabuild=${7}

source /opt/sphenix/core/bin/sphenix_setup.sh -n $anabuild

cdbtag=MDC2_$anabuild
echo cdbtag: $cdbtag

echo 'here comes your environment'
printenv

if [[ ! -z "$_CONDOR_SCRATCH_DIR" && -d $_CONDOR_SCRATCH_DIR ]]
then
    cd $_CONDOR_SCRATCH_DIR # redundant but in case someone screw this up and we fill the home disk
    echo $2 > inputfiles.list
    echo $3 >> inputfiles.list
    perl getinputfiles.pl -dd --filelist inputfiles.list
    if [ $? -ne 0 ]
    then
	echo error from getinputfiles.pl -dd --filelist inputfiles.list, cat inputfiles.list and exiting
	cat inputfiles.list
	exit -1
    fi
else
    echo condor scratch NOT set
    exit -1
fi


runnumber=$(printf "%010d" $8)
sequence=$(printf "%06d" $9)

filename=timing

echo running root.exe -q -b Fun4All_G4_sPHENIX_jobC.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$cdbtag\",\"${12}\"\)
root.exe -q -b  Fun4All_G4_sPHENIX_jobC.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$cdbtag\",\"${12}\"\)
status=$?
if [ "$status" -ne 0 ]; then
    exit "$status"
fi

[[ -f copyscript.sh ]] && sh copyscript.sh

timedirname=/sphenix/sim/sim01/sphnxpro/mdc2/logs/js_pp200_signal/pass4_jobC_embed/run${8}/${10}/${11}/${6}

[ ! -d $timedirname ] &&  mkdir -p $timedirname

rootfilename=${timedirname}/${filename}-${runnumber}-${sequence}.root

[ -f jobtime.root ] && cp -v jobtime.root $rootfilename

echo "script done"
