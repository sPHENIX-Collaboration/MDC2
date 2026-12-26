#!/usr/bin/env perl

use strict;
use warnings;
use FindBin qw($RealBin);
use IO::Handle;

sub dir_is_empty;

my $submitdir = "/sphenix/u/sphnxpro/MDC2/submit";

my $hostname = `hostname -s`;
chomp $hostname;
my $tagfile = sprintf("%s/rsynclogs_%s.run",$RealBin,$hostname);
if (-f $tagfile)
{
    exit 0;
}
my $tagfiletouch = sprintf("touch %s",$tagfile);
system($tagfiletouch);

# Only replace the log after the running-instance check has passed.
my $logfile = sprintf("%s/rsync_condorlogs_%s.log",$RealBin,$hostname);
open STDOUT, '>', $logfile or die "Cannot open $logfile: $!";
open STDERR, '>&', \*STDOUT or die "Cannot redirect stderr: $!";
STDOUT->autoflush(1);

my %condorlogs = ();
my @fmrange = ();
push(@fmrange,"ampt");
push(@fmrange,"epos");
#push(@fmrange,"cosmic");
#push(@fmrange,"fm_0_488");
push(@fmrange,"fm_0_20");
push(@fmrange,"Herwig");
#push(@fmrange,"HF_pp200_signal");
push(@fmrange,"JS_pp200_signal");
push(@fmrange,"OO_0_15fm");
#push(@fmrange,"pAu_0_10fm");
#push(@fmrange,"pythia8_pp_mb");
#push(@fmrange,"rawdata");
push(@fmrange,"single_particle");

my @passes = ();
#push(@passes,"caloreco");
#push(@passes,"eventcombine");
#push(@passes,"job0");
push(@passes,"pass0");
push(@passes,"pass1");
push(@passes,"pass1_double");
push(@passes,"pass1_hepmc");
push(@passes,"pass2");
push(@passes,"pass2calo_nopileup");
push(@passes,"pass2_double_nopileup");
push(@passes,"pass2_embed");
push(@passes,"pass2_embed_oo");
push(@passes,"pass2_embed_nopileup");
push(@passes,"pass2_embed_nopileup_oo");
push(@passes,"pass2_pi0_embed");
push(@passes,"pass2_nopileup");
push(@passes,"pass2jet_nopileup");
push(@passes,"pass2jet_double_nopileup");
push(@passes,"pass3_nopileup");
push(@passes,"pass3_bbcepd");
push(@passes,"pass3_bbcepd_embed");
push(@passes,"pass3calo");
push(@passes,"pass3calo_embed");
push(@passes,"pass3calo_embed_oo");
push(@passes,"pass3calo_embed_nopileup");
push(@passes,"pass3calo_embed_nopileup_oo");
push(@passes,"pass3distort");
push(@passes,"pass3global");
push(@passes,"pass3global_embed");
push(@passes,"pass3_global_nopileup");
push(@passes,"pass3_global_double_nopileup");
push(@passes,"pass3jet_embed");
push(@passes,"pass3jet_embed_oo");
push(@passes,"pass3jet_embed_nopileup");
push(@passes,"pass3jet_embed_nopileup_oo");
push(@passes,"pass3jet_nopileup");
push(@passes,"pass3_jobA_nopileup");
push(@passes,"pass3_jobC_nopileup");
push(@passes,"pass3_mbdepd");
push(@passes,"pass3_mbdepd_embed");
push(@passes,"pass3_mbdepd_embed_oo");
push(@passes,"pass3_mbdepd_embed_nopileup");
push(@passes,"pass3_mbdepd_embed_nopileup_oo");
push(@passes,"pass3trk");
push(@passes,"pass3trk_embed");
push(@passes,"pass3trk_embed_oo");
push(@passes,"pass3trk_embed_nopileup");
push(@passes,"pass4_global_nopileup");
push(@passes,"pass4_global_embed_nopileup");
push(@passes,"pass4_global_embed_nopileup_oo");
push(@passes,"pass4_jobA");
push(@passes,"pass4_jobA_embed");
push(@passes,"pass4_jobA_embed_nopileup");
push(@passes,"pass4_jobA_embed_oo");
push(@passes,"pass4_jobC_embed");
push(@passes,"pass4_jobC_embed_oo");
push(@passes,"pass4_jobC");
push(@passes,"pass4jet");
push(@passes,"pass4jet_embed");
push(@passes,"pass4jet_nopileup");
push(@passes,"pass4trk");
push(@passes,"pass4trk_embed");
push(@passes,"pass4_truthreco_nopileup");
push(@passes,"pass5_global");
push(@passes,"pass5_global_embed");
push(@passes,"pass5_global_embed_oo");
push(@passes,"pass5_truthreco");
push(@passes,"pass5_truthreco_embed");
push(@passes,"pass5_truthreco_embed_oo");
#push(@passes,"newtracking");
#push(@passes,"pass5compress");
#push(@passes,"pass5trk");
#push(@passes,"run2auaucalocalib");
#push(@passes,"run2auaueventcombine");
#push(@passes,"run2ppcalocalib");
#push(@passes,"run2ppeventcombine");
#push(@passes,"run2ppjetskimmer");
#push(@passes,"run2ppwaveformfitting");
#push(@passes,"run3auaucalocalib");
#push(@passes,"run3auaueventcombine");
#push(@passes,"run3auauwaveformfitting");
#push(@passes,"run3ppcalocalib");
#push(@passes,"run3ppeventcombine");
#push(@passes,"run3ppwaveformfitting");
#push(@passes,"run3auaucalocalib");
#push(@passes,"run3ooeventcombine");
#push(@passes,"run3oowaveformfitting");
#push(@passes,"run3cosmicseventcombine");
#push(@passes,"striptruth");
#push(@passes,"waveformfitting");


foreach my $fm (sort @fmrange)
{
#    if ($fm eq "rawdata")
#    {
#	$submitdir = "/sphenix/u/sphnxpro/MDC2";
#    }
    
    foreach my $pass (sort @passes)
    {
	$condorlogs{sprintf("/tmp/%s/%s",$fm,$pass)} = sprintf("%s/%s/%s/condor/log",$submitdir,$fm,$pass);
    }
}

foreach my $condorlogdir (sort keys %condorlogs)
{
    print "checking $condorlogdir and $condorlogs{$condorlogdir}\n";
    if (-d $condorlogdir && -d $condorlogs{$condorlogdir})
    {
	if (&dir_is_empty($condorlogdir) == 1)
	{
	    my $rsynccmd = sprintf("rsync -av %s/ %s",$condorlogdir, $condorlogs{$condorlogdir});
	    print "cmd: $rsynccmd\n";
	    system($rsynccmd);
	}
	else
	{
	    print "$condorlogdir is empty\n";
	}
    }
}
print "all done\n";
unlink $tagfile;

sub dir_is_empty
{
    my $dirname = $_[0];
    my $iret = 0;
    if (! -d $dirname)
    {
	print "$dirname is not a directory, check this!!!!\n";
	return $iret;
    }
    opendir my $dir, $dirname or die $!;
    if( grep ! /^\.\.?$/, readdir $dir )
    {
	$iret = 1;
    }
    closedir($dir);
    return $iret;
}
