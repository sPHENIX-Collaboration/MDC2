#!/usr/bin/env perl

use strict;
use warnings;
use Getopt::Long;
use File::Path;
use File::Basename;

my $memory = sprintf("12000MB");
my $overwrite;
my $test;
GetOptions("overwrite"=>\$overwrite, "memory:s"=>\$memory, "test"=>\$test);
if ($#ARGV < 10)
{
    print "usage: run_condor.pl <events> <particle> <ptmin> <ptmax> <trk embedfile> <bbc embedfile> <calo embedfile> <truth embedfile> <outdir> <runnumber> <sequence>\n";
    print "options:\n";
    print "--overwrite : overwrite existing jobfiles\n";
    print "--memory: memory requirement\n";
    print "-test: testmode - no condor submission\n";
    exit(-2);
}

my $localdir=`pwd`;
chomp $localdir;
my $baseprio = 62;
my $rundir = sprintf("%s/../rundir",$localdir);
my $executable = sprintf("%s/run_embed_single.sh",$rundir);
my $batchname = basename($executable);
my $nevents = $ARGV[0];
my $particle = $ARGV[1];
my $ptmin = $ARGV[2];
my $ptmax = $ARGV[3];
my $infile0 = $ARGV[4];
my $infile1 = $ARGV[5];
my $infile2 = $ARGV[6];
my $infile3 = $ARGV[7];
my $dstoutdir = $ARGV[8];
my $runnumber = $ARGV[9];
my $sequence = $ARGV[10];
if ($sequence < 100)
{
    $baseprio = 90;
}
my $condorlistfile = sprintf("condor.list");
my $suffix = sprintf("%s_%d_%dMeV-%010d-%05d",$particle,$ptmin,$ptmax,$runnumber,$sequence);
my $logdir = sprintf("%s/log/run%d/%s",$localdir,$runnumber,$particle);
mkpath($logdir);
my $condorlogdir = sprintf("/tmp/single_particle/pass2_embed/run%d/%s",$runnumber,$particle);
if (! -d $condorlogdir)
{
  mkpath($condorlogdir);
}
my $jobfile = sprintf("%s/condor_%s.job",$logdir,$suffix);
if (-f $jobfile)
{
    if (defined $overwrite)
    {
	print "overwriting $jobfile\n";
    }
    else
    {
	print "jobfile $jobfile exists, possible overlapping names\n";
	exit(1);
    }
}
my $condorlogfile = sprintf("%s/condor_%s.log",$condorlogdir,$suffix);
if (-f $condorlogfile)
{
    unlink $condorlogfile;
}
my $errfile = sprintf("%s/condor_%s.err",$logdir,$suffix);
my $outfile = sprintf("%s/condor_%s.out",$logdir,$suffix);
print "job: $jobfile\n";
open(F,">$jobfile");
print F "Universe 	= vanilla\n";
print F "Executable 	= $executable\n";
print F "Arguments       = \"$nevents $particle $ptmin $ptmax $infile0 $infile1 $infile2 $infile3 $dstoutdir $particle $runnumber $sequence\"\n";
print F "Output  	= $outfile\n";
print F "Error 		= $errfile\n";
print F "Log  		= $condorlogfile\n";
print F "Initialdir  	= $rundir\n";
print F "PeriodicHold    = (NumJobStarts>=1 && JobStatus == 1 && !(ON_EVICT_CHECK_RequestMemory_REQUIREMENTS))\n";
#print F "accounting_group = group_sphenix.prod\n";
print F "accounting_group = group_sphenix.mdc2\n";
print F "accounting_group_user = sphnxpro\n";
print F "Requirements = (CPU_Type == \"mdc2\")\n";
#print F "request_memory = 11000MB\n";
print F "batch_name = \"$batchname\"\n";
print F "request_memory = $memory\n";
print F "retry_request_memory_increase = RequestMemory + 2000\n";
print F "retry_request_memory_max = 16000MB\n";
print F "Priority = $baseprio\n";
print F "job_lease_duration = 3600\n";
print F "Queue 1\n";
close(F);
#if (defined $test)
#{
#    print "would submit $jobfile\n";
#}
#else
#{
#    system("condor_submit $jobfile");
#}

open(F,">>$condorlistfile");
print F "$executable, $nevents, $particle, $ptmin, $ptmax, $infile0,  $infile1, $infile2, $infile3, $dstoutdir, $runnumber, $sequence, $outfile, $errfile, $condorlogfile, $rundir, $baseprio, $memory, $batchname\n";
close(F);
