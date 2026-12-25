#!/usr/bin/env perl

use strict;
use warnings;
use File::Path;
use File::Basename;
use Getopt::Long;
use DBI;

my $build;
my $incremental;
my $outevents = 0;
my $pileup;
my $system;
my $runnumber;
my $overwrite;
my $test;
GetOptions("overwrite"=>\$overwrite, "build:s" => \$build, "events:i"=>\$outevents, "increment"=>\$incremental, "pileup:s" => \$pileup, "run:i" =>\$runnumber, "system:s"=>\$system, "test"=>\$test);
if ($#ARGV < 0)
{
    print "usage: run_all.pl <number of jobs>\n";
    print "parameters:\n";
    print "--overwrite : overwrite existing jobfiles\n";
    print "--build: <ana build>\n";
    print "--events: <events to process, default 0=all>\n";
    print "--increment : submit jobs while processing running\n";
    print "--pileup : collision rate (with unit kHz)\n";
    print "--run: <runnumber>\n";
    print "--system: <AuAu or OO>\n";
    print "--test : dryrun - create jobfiles\n";
    exit(1);
}

my $isbad = 0;
my $hostname = `hostname`;
chomp $hostname;
if ($hostname !~ /sphnxprod/)
{
    print "submit only from sphnxprod hosts\n";
    $isbad = 1;
}
if (! defined $runnumber)
{
    print "need runnumber with --run <runnumber>\n";
    $isbad = 1;
}
if (! defined $system)
{
    print "need system with --system <OO or AuAu>\n";
    $isbad = 1;
}

if (! defined $build)
{
    print "need build with --build <ana build>\n";
    $isbad = 1;
}
if (! -f "outdir.txt")
{
    print "could not find outdir.txt\n";
    $isbad = 1;
}
if ($isbad > 0)
{
    exit(1);
}

my $maxsubmit = $ARGV[0];

my $condorlistfile =  sprintf("condor.list");
if (-f $condorlistfile)
{
    unlink $condorlistfile;
}

if (! -f "outdir.txt")
{
    print "could not find outdir.txt\n";
    exit(1);
}
my $outdir = `cat outdir.txt`;
chomp $outdir;
$outdir =~ s|/([^/]+)$|/$system/$1|; #wedge the $system before the dst type
if (! -d $outdir)
{
  mkpath($outdir);
}

my %g4hithash = ();
my %seedhash = ();
my %truthhash = ();
my %trackhash = ();

my $outfilelike = sprintf("EPOS4_%s_200GeV_%s_bkg_EPOS4_%s_200GeV-",$system,$pileup,$system);

my $dbh = DBI->connect("dbi:ODBC:FileCatalog","phnxrc") || die $DBI::errstr;
$dbh->{LongReadLen}=2000; # full file paths need to fit in here
my $chkfile = $dbh->prepare("select lfn from files where lfn=?") || die $DBI::errstr;

my $getg4hitfiles = $dbh->prepare("select filename,segment from datasets where runnumber = $runnumber and dsttype = 'DST_TRKR_G4HIT' and filename like '%$outfilelike%'") || die $DBI::errstr;

my $getseedfiles = $dbh->prepare("select filename,segment from datasets where runnumber = $runnumber and dsttype = 'DST_TRACKSEEDS' and filename like '%$outfilelike%'");

my $gettrackfiles = $dbh->prepare("select filename,segment from datasets where runnumber = $runnumber and dsttype = 'DST_TRACKS' and filename like '%$outfilelike%'");

my $gettruthfiles = $dbh->prepare("select filename,segment from datasets where runnumber = $runnumber and dsttype = 'DST_TRUTH' and filename like '%$outfilelike%'");

my $nsubmit = 0;
$getg4hitfiles->execute() || die $DBI::errstr;
my $ncal = $getg4hitfiles->rows;
while (my @res = $getg4hitfiles->fetchrow_array())
{
	$g4hithash{sprintf("%06d",$res[1])} = $res[0];
}
$getg4hitfiles->finish();

$getseedfiles->execute() || die $DBI::errstr;
my $ncluster = $getseedfiles->rows;
while (my @res = $getseedfiles->fetchrow_array())
{
	$seedhash{sprintf("%06d",$res[1])} = $res[0];
}
$getseedfiles->finish();

$gettrackfiles->execute() || die $DBI::errstr;
my $ntracks = $gettrackfiles->rows;
while (my @res = $gettrackfiles->fetchrow_array())
{
    $trackhash{sprintf("%06d",$res[1])} = $res[0];
}
$gettrackfiles->finish();

$gettruthfiles->execute() || die $DBI::errstr;
my $ntruths = $gettruthfiles->rows;
while (my @res = $gettruthfiles->fetchrow_array())
{
    $truthhash{sprintf("%06d",$res[1])} = $res[0];
}
$gettruthfiles->finish();

#print "input files: $ncal, cluster: $ncluster\n";
foreach my $segment (sort { $a <=> $b } keys %trackhash)
{
    if (! exists $g4hithash{$segment})
    {
	next;
    }
    if (! exists $seedhash{$segment})
    {
	next;
    }
    if (! exists $truthhash{$segment})
    {
	next;
    }

    my $lfn = $trackhash{$segment};
#    print "found $lfn\n";
    if ($lfn =~ /(\S+)-(\d+)-(\d+).*\..*/ )
    {
	my $runnumber = int($2);
	my $segment = int($3);
	my $outfilename = sprintf("DST_TRUTH_RECO_%s%010d-%06d.root",$outfilelike,$runnumber,$segment);
	$chkfile->execute($outfilename);
	if ($chkfile->rows > 0)
	{
	    next;
	}
	my $tstflag="";
	if (defined $test)
	{
	    $tstflag="--test";
	}
	if (defined $overwrite)
	{
	    $tstflag = sprintf("%s --overwrite",$tstflag);
	}
	my $subcmd = sprintf("perl run_condor.pl %d %s %s %s %s %s %s %s %s %s %d %d %s", $outevents, $g4hithash{sprintf("%06d",$segment)}, $seedhash{sprintf("%06d",$segment)}, $trackhash{sprintf("%06d",$segment)}, $truthhash{sprintf("%06d",$segment)}, $outfilename, $outdir, $build, $pileup, $system, $runnumber, $segment, $tstflag);
	print "cmd: $subcmd\n";
	system($subcmd);
	my $exit_value  = $? >> 8;
	if ($exit_value != 0)
	{
	    if (! defined $incremental)
	    {
		print "error from run_condor.pl\n";
		exit($exit_value);
	    }
	}
	else
	{
	    $nsubmit++;
	}
	if (($maxsubmit != 0 && $nsubmit >= $maxsubmit) || $nsubmit >= 20000)
	{
	    print "maximum number of submissions $nsubmit reached, exiting\n";
	    last;
	}
    }
}

$chkfile->finish();
$dbh->disconnect;

my $jobfile = sprintf("condor.job");
if (-f $condorlistfile)
{
    if (defined $test)
    {
	print "would submit $jobfile\n";
    }
    else
    {
	system("condor_submit $jobfile");
    }
}
