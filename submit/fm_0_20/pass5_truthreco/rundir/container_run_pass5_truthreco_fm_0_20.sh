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
# $2: dst_trkr_g4hit
# $3: dst_trkr_cluster
# $4: dst_tracks
# $5: dst_truth
# $6: output file
# $7: output directory
# $8: build
# $9: pileupstring
# $10: run number
# $11: sequence
# $12: git commit id

echo Arguments:
echo arg1 \(output events\) : $1
echo arg2 \(dst_trkr_g4hit\): $2
echo arg3 \(dst_trkr_cluster\): $3
echo arg4 \(dst_tracks\): $4
echo arg5 \(dst_truth\): $5
echo arg6 \(output file\): $6
echo arg7 \(output dir\): $7
echo arg8 \(build\): $8
echo arg9 \(pileupstring\): $9
echo arg10 \(runnumber\): $10
echo arg11 \(sequence\): $11
echo arg12 \(git commit id\): ${12}

anabuild=${8}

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
    echo $4 >> inputfiles.list
    echo $5 >> inputfiles.list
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


runnumber=$(printf "%010d" ${10})
sequence=$(printf "%06d" ${11})

filename=timing

#echo running root.exe -q -b Fun4All_G4_Global.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$cdbtag\",\"${10}\"\)
#root.exe -q -b  Fun4All_G4_Global.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$cdbtag\",\"${10}\"\)

echo running root.exe -q -b Fun4All_TruthReco.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$6\",\"$7\",\"$cdbtag\"\"${12}\"\)
root.exe -q -b  Fun4All_TruthReco.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$6\",\"$7\",\"$cdbtag\"\"${12}\"\)

[[ -f copyscript.sh ]] && sh copyscript.sh

timedirname=/sphenix/sim/sim01/sphnxpro/mdc2/logs/fm_0_20/pass5_truthreco/timing.run${10}/${9}

[ ! -d $timedirname ] &&  mkdir -p $timedirname

rootfilename=${timedirname}/${filename}-${runnumber}-${sequence}.root

[ -f jobtime.root ] && cp -v jobtime.root $rootfilename

echo "script done"
