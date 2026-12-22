#! /bin/bash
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
# $2: bbc g4hits embed file
# $3: calo g4hits embed file
# $4: track g4hits embed file
# $5: truth g4hits embed file
# $6: output directory
# $7: jettrigger
# $8: build
# $9: run number
# $10: sequence
# $11: fm range
# $12: pileup
# $13: git commit id

echo arg1 \(output events\) : $1
echo arg2 \(bbc g4hits embed file\): $2
echo arg3 \(calo g4hits embed file\): $3
echo arg4 \(track g4hits embed file\): $4
echo arg5 \(truth g4hits embed file\): $5
echo arg6 \(output dir\): $6
echo arg7 \(jettrigger\): $7
echo arg8 \(build\): $8
echo arg9 \(runnumber\): $9
echo arg10 \(sequence\): ${10}
echo arg11 \(fm range\): ${11}
echo arg12 \(pileup\): ${12}
echo arg13 \(git commit id\): ${13}
anabuild=${8}

source /opt/sphenix/core/bin/sphenix_setup.sh -n $anabuild

cdbtag=MDC2_$anabuild
echo cdbtag: $cdbtag

echo 'here comes your environment'
printenv


if [[ ! -z "$_CONDOR_SCRATCH_DIR" && -d $_CONDOR_SCRATCH_DIR ]]
then
    cd $_CONDOR_SCRATCH_DIR
    echo $2 > inputfiles.list
    echo $3 >> inputfiles.list
    echo $4 >> inputfiles.list
    echo $5 >> inputfiles.list
    getinputfiles.pl --dd --filelist inputfiles.list
    if [ $? -ne 0 ]
    then
        cat inputfiles.list
	echo error from getinputfiles.pl --dd --filelist inputfiles.list, exiting
	exit -1
    fi
else
 echo condor scratch NOT set
fi



runnumber=$(printf "%010d" $9)
sequence=$(printf "%06d" ${10})

echo running root.exe -q -b Fun4All_G4_Embed.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$6\",\"$7\",\"${11}\",\"${12}\",\"$cdbtag\",\"${13}\"\)
root.exe -q -b  Fun4All_G4_Embed.C\($1,\"$2\",\"$3\",\"$4\",\"$5\",\"$6\",\"$7\",\"${11}\",\"${12}\",\"$cdbtag\",\"${13}\"\)

[[ -f copyscript.sh ]] && sh copyscript.sh

echo "script done"
