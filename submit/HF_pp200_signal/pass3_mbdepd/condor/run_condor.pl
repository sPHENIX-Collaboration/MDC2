#!/usr/bin/env perl

use strict;
use warnings;
use Getopt::Long;
use File::Path;
use File::Basename;

my $memory = sprintf("2048MB");
my $overwrite;
my $test;
GetOptions("overwrite"=>\$overwrite, "memory:s"=>\$memory, "test"=>\$test);
if ($#ARGV < 6)
{
    print "usage: run_condor.pl <events> <mbd infile> <truth infile> <outfile> <outdir> <runnumber> <sequence>\n";
    print "options:\n";
    print "--overwrite : overwrite existing jobfiles\n";
    print "--memory: memory requirement\n";
    print "-test: testmode - no condor submission\n";
    exit(-2);
}

my $localdir=`pwd`;
chomp $localdir;
my $baseprio = 53;
my $rundir = sprintf("%s/../rundir",$localdir);
my $executable = sprintf("%s/run_pass3_mbdepd_hf.sh",$rundir);
my $batchname = basename($executable);
my $nevents = $ARGV[0];
my $quarkfilter = $ARGV[1];
my $infile0 = $ARGV[2];
my $infile1 = $ARGV[3];
my $dstoutfile = $ARGV[4];
my $dstoutdir = $ARGV[5];
my $runnumber = $ARGV[6];
my $sequence = $ARGV[7];
if ($sequence < 100)
{
    $baseprio = 90;
}
my $condorlistfile = sprintf("condor.list");
my $suffix = sprintf("%s-%010d-%06d",$quarkfilter,$runnumber,$sequence);
if ($sequence < 100000)
{
    $suffix = sprintf("%s-%010d-%05d",$quarkfilter,$runnumber,$sequence);
}
my $logdir = sprintf("%s/log/run%d/%s",$localdir,$runnumber,$quarkfilter);
mkpath($logdir);
my $condorlogdir = sprintf("/tmp/HF_pp200_signal/pass3_mbdepd/run%d/%s",$runnumber,$quarkfilter);
mkpath($condorlogdir);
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
print F "Arguments       = \"$nevents $infile0 $infile1 $dstoutfile $dstoutdir $runnumber $sequence\"\n";
print F "Output  	= $outfile\n";
print F "Error 		= $errfile\n";
print F "Log  		= $condorlogfile\n";
print F "Initialdir  	= $rundir\n";
print F "PeriodicHold    = (NumJobStarts>=1 && JobStatus == 1 && !(ON_EVICT_CHECK_RequestMemory_REQUIREMENTS))\n";
print F "accounting_group = group_sphenix.mdc2\n";
print F "accounting_group_user = sphnxpro\n";
print F "Requirements = (CPU_Type == \"mdc2\")\n";
#print F "accounting_group = group_sphenix.prod\n";
#print F "request_memory = 4096MB\n";
print F "batch_name = \"$batchname\"\n";
print F "request_memory = $memory\n";
print F "retry_request_memory_increase = RequestMemory + 2000\n";
print F "retry_request_memory_max = 6048MB\n";
print F "Priority = $baseprio\n";
#print F "concurrency_limits = PHENIX_100\n";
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
print F "$executable, $nevents, $infile0, $infile1, $dstoutfile, $dstoutdir, $runnumber, $sequence, $outfile, $errfile, $condorlogfile, $rundir, $baseprio, $memory, $batchname\n";
close(F);
