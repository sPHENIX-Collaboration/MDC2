#include <GlobalVariables.C>

#include <G4_Magnet.C>
#include <G4_Production.C>
#include <SaveGitTags.C>
#include <Trkr_RecoInit.C>
#include <Trkr_Reco.C>
#include <Trkr_Clustering.C>

#include <ffamodules/FlagHandler.h>
#include <ffamodules/CDBInterface.h>

#include <fun4allutils/TimerStats.h>

#include <fun4all/Fun4AllDstInputManager.h>
#include <fun4all/Fun4AllDstOutputManager.h>
#include <fun4all/Fun4AllServer.h>
#include <fun4all/Fun4AllUtils.h>
#include <fun4all/SubsysReco.h>

#include <phool/PHRandomSeed.h>
#include <phool/recoConsts.h>

R__LOAD_LIBRARY(libffamodules.so)
R__LOAD_LIBRARY(libfun4all.so)
R__LOAD_LIBRARY(libfun4allutils.so)

//________________________________________________________________________________________________
int Fun4All_G4_sPHENIX_jobA(
  const int nEvents = 0,
  const int nSkipEvents = 0,
  const std::string &inputFile = "DST_TRKR_HIT_sHijing_OO_0_15fm_220kHz_bkg_0_15fm-0000000035-000000.root",
  const std::string &outputFile = "DST_TRACKSEEDS_sHijing_OO_0_15fm_220kHz_bkg_0_15fm-0000000035-000000.root",
  const std::string &outdir = ".",
  const std::string &cdbtag = "MDC2",
  const std::string &gitcommit = "none")
{

  // print inputs
  std::cout << "Fun4All_G4_sPHENIX_jobA - nEvents: " << nEvents << std::endl;
  std::cout << "Fun4All_G4_sPHENIX_jobA - nSkipEvents: " << nSkipEvents << std::endl;
  std::cout << "Fun4All_G4_sPHENIX_jobA - inputFile: " << inputFile << std::endl;
  std::cout << "Fun4All_G4_sPHENIX_jobA - outputFile: " << outputFile << std::endl;

  recoConsts *rc = recoConsts::instance();
  if (gitcommit != "none")
  {
    SaveGitTags(gitcommit);
  }
  else
  {
    SaveGitTags();
  }
  std::pair<int, int> runseg = Fun4AllUtils::GetRunSegment(inputFile);
  int runnumber = runseg.first;
  // int segment = runseg.second;

  //===============
  // conditions DB flags
  //===============
  Enable::CDB = true;
  // tag
  rc->set_StringFlag("CDB_GLOBALTAG", cdbtag);
  rc->set_uint64Flag("TIMESTAMP",runnumber);

  // set up production relatedstuff
  Enable::PRODUCTION = true;
  Enable::DSTOUT = true;
  DstOut::OutputDir = outdir;
  DstOut::OutputFile = outputFile;

// set pp tracking mode
  TRACKING::streaming_mode = true;

  // central tracking
  Enable::MVTX = true;
  Enable::INTT = true;
  Enable::TPC = true;
  Enable::TPC_ABSORBER = true;
  Enable::MICROMEGAS = true;
 
  // TPC configuration
  /* distortions - irrelevant, only matter when running from G4Hits */
  G4TPC::ENABLE_STATIC_DISTORTIONS = false;
  G4TPC::ENABLE_TIME_ORDERED_DISTORTIONS = false;

  /* distortion corrections */
  G4TPC::ENABLE_STATIC_CORRECTIONS = false;
  G4TPC::ENABLE_AVERAGE_CORRECTIONS = false;
  G4TPC::static_correction_filename = std::string(getenv("CALIBRATIONROOT")) + "/distortion_maps/distortion_corrections_empty.root";
  G4TPC::average_correction_filename = std::string(getenv("CALIBRATIONROOT")) + "/distortion_maps/distortion_corrections_empty.root";
  
  // tracking
  /* turn on special fit with silicium and TPOT alone */
  G4TRACKING::SC_CALIBMODE = true;
  
  // server
  auto *se = Fun4AllServer::instance();
  se->Verbosity(1);

  // make sure to printout random seeds for reproducibility
  PHRandomSeed::Verbosity(1);

  //------------------
  // New Flag Handling
  //------------------
  FlagHandler *flag = new FlagHandler();
  se->registerSubsystem(flag);

  MagnetFieldInit();
  TrackingInit();
  
  Mvtx_Clustering();
  Intt_Clustering();
  Micromegas_Clustering();
  
  // tracking
  Tracking_Reco_PolySeed();

  TimerStats *ts = new TimerStats();
  ts->OutFileName("jobtime.root");
  se->registerSubsystem(ts);

  // input manager
  auto *in = new Fun4AllDstInputManager("DSTin");
  in->fileopen(inputFile);
  se->registerInputManager(in);

  if (Enable::PRODUCTION)
  {
    Production_CreateOutputDir();
  }

  // output manager
  /* only save clusters, tracks and vertices */
  auto *out = new Fun4AllDstOutputManager("DSTOUT", outputFile);

  /* 
   * in principle one would not need to store the clusters and cluster crossing node, as they are already in the output from Job0
   * for JobC it should be enough to read the cluster file in sync with the track file 
   */
  out->AddNode("Sync");
  out->AddNode("EventHeader");
  out->AddNode("TRKR_CLUSTER");
  out->AddNode("TRKR_CLUSTERCROSSINGASSOC");
  out->AddNode("TRKR_CLUSTERHITASSOC");
  out->AddNode("SiliconTrackSeedContainer");
  out->AddNode("TpcTrackSeedContainer");
  out->AddNode("SvtxTrackSeedContainer");
  out->AddNode("SvtxTrackMap");
  out->AddNode("SvtxSiliconTrackMap");
  out->AddNode("TpcSeedTrackMap");
  out->AddNode("SvtxSiliconMMTrackMap");
  se->registerOutputManager(out);

  // skip events if any specified
  if( nSkipEvents > 0 )
  { se->skip( nSkipEvents ); }

  // process events
  se->run(nEvents);

  // terminate
  CDBInterface::instance()->Print();
  se->End();
  se->PrintTimer();
  delete se;
  if (Enable::PRODUCTION)
  {
    Production_MoveOutput();
  }
  std::cout << "All done" << std::endl;
  gSystem->Exit(0);
  return 0;
}
