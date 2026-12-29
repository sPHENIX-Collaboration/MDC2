#!/bin/bash
export USER="$(id -u -n)"
export LOGNAME=${USER}
export HOME=/sphenix/u/${USER}

hostname
this_script=$(readlink -f "${BASH_SOURCE[0]}")
this_dir=$(dirname "$this_script")
echo rsyncing from "$this_dir"
echo running: "$this_script" "$@"
this_gitcommitid=$(git -C "$this_dir" rev-parse HEAD) || exit 1

if [[ -n "$_CONDOR_SCRATCH_DIR" && -d "$_CONDOR_SCRATCH_DIR" ]]
then
    cd "$_CONDOR_SCRATCH_DIR" || exit 1
    rsync -av "$this_dir/" . || exit 1
else
    echo condor scratch NOT set
    hostname
    exit 1
fi

container_script=container_$(basename "$this_script")
"./$container_script" "$@" "$this_gitcommitid"
status=$?
echo "wrapper script done"
exit "$status"
