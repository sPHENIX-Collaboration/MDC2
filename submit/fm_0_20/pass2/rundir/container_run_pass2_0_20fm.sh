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
# $2: input file
# $3: background listfile
# $4: output directory
# $5: build
# $6: pileuprate (in kHz)
# $7: pileupstring
# $8: run number
# $9: sequence
# $10: git commit id

echo Arguments:
echo arg1 \(output events\) : $1
echo arg2 \(input file\): $2
echo arg3 \(background listfile\): $3
echo arg4 \(output dir\): $4
echo arg5 \(build\): $5
echo arg6 \(pileuprate\): $6
echo arg7 \(pileupstring\): $7
echo arg8 \(runnumber\): $8
echo arg9 \(sequence\): $9
echo arg10 \(git commit id\): ${10}

anabuild=${5}

source /opt/sphenix/core/bin/sphenix_setup.sh -n $anabuild

cdbtag=MDC2_$anabuild
echo cdbtag: $cdbtag

echo 'here comes your environment'
printenv

if [[ ! -z "$_CONDOR_SCRATCH_DIR" && -d $_CONDOR_SCRATCH_DIR ]]
then
    cd $_CONDOR_SCRATCH_DIR # redundant but in case someone screw this up and we fill the home disk
    perl getinputfiles.pl --dd $2
    if [ $? -ne 0 ]
    then
	echo error from getinputfiles.pl -dd $2, exiting
	exit -1
    fi
else
    echo condor scratch NOT set
    exit -1
fi


runnumber=$(printf "%010d" $8)
sequence=$(printf "%06d" $9)

filename=timing

echo running root.exe -q -b Fun4All_G4_Pileup.C\($1,\"$2\",\"$3\",\"$4\",$6,\"$7\",\"$cdbtag\",\"${11}\"\)
root.exe -q -b  Fun4All_G4_Pileup.C\($1,\"$2\",\"$3\",\"$4\",$6,\"$7\",\"$cdbtag\",\"${11}\"\)

[[ -f copyscript.sh ]] && sh copyscript.sh

timedirname=/sphenix/sim/sim01/sphnxpro/mdc2/logs/fm_0_20/pass2/timing.run${8}/${7}

[ ! -d $timedirname ] &&  mkdir -p $timedirname

rootfilename=${timedirname}/${filename}-${runnumber}-${sequence}.root

[ -f jobtime.root ] && cp -v jobtime.root $rootfilename

echo "script done"
