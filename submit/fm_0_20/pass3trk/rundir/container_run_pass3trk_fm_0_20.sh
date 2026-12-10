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
# $2: track g4hits input file
# $3: truth g4hits input file
# $4: output directory
# $5: build
# $6: pileupstring
# $7: run number
# $8: sequence
# $9: git commit id

echo Arguments:
echo arg1 \(output events\) : $1
echo arg2 \(track g4hits file\): $2
echo arg3 \(truth g4hits file\): $3
echo arg4 \(output dir\): $4
echo arg5 \(build\): $5
echo arg6 \(pileupstring\): $6
echo arg7 \(runnumber\): $7
echo arg8 \(sequence\): $8
echo arg9 \(git commit id\): $9

anabuild=${5}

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


runnumber=$(printf "%010d" $7)
sequence=$(printf "%06d" $8)

filename=timing

echo running root.exe -q -b Fun4All_G4_Pass3Trk.C\($1,\"$2\",\"$3\",\"$4\",\"$6\",\"$cdbtag\",\"$9\"\)
root.exe -q -b  Fun4All_G4_Pass3Trk.C\($1,\"$2\",\"$3\",\"$4\",\"$6\",\"$cdbtag\",\"$9\"\)

[[ -f copyscript.sh ]] && sh copyscript.sh

timedirname=/sphenix/sim/sim01/sphnxpro/mdc2/logs/fm_0_20/pass3trk/timing.run${7}/${6}

[ ! -d $timedirname ] &&  mkdir -p $timedirname

rootfilename=${timedirname}/${filename}-${runnumber}-${sequence}.root

[ -f jobtime.root ] && cp -v jobtime.root $rootfilename

echo "script done"
