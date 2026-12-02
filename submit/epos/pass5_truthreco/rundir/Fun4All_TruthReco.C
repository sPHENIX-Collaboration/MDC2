#ifndef MACRO_FUN4ALLTRUTHRECO_C
#define MACRO_FUN4ALLTRUTHRECO_C

#include <GlobalVariables.C>

#include <G4_Production.C>
#include <Trkr_TruthTables.C>
#include <SaveGitTags.C>

#include <ffamodules/FlagHandler.h>
#include <ffamodules/CDBInterface.h>

#include <fun4all/SubsysReco.h>
#include <fun4all/Fun4AllDstInputManager.h>
#include <fun4all/Fun4AllDstOutputManager.h>
#include <fun4all/Fun4AllOutputManager.h>
#include <fun4all/Fun4AllServer.h>
#include <fun4all/Fun4AllUtils.h>

#include <phool/PHRandomSeed.h>
#include <phool/recoConsts.h>

R__LOAD_LIBRARY(libffamodules.so)
R__LOAD_LIBRARY(libfun4all.so)
R__LOAD_LIBRARY(libfun4allutils.so)

void Fun4All_TruthReco(
  const int nEvents = 0,
  const std::string &inputFile0 = "DST_TRKR_G4HIT_EPOS4_OO_200GeV_140kHz_bkg_EPOS4_OO_200GeV-0000000035-000000.root",
  const std::string &inputFile1 = "DST_TRACKSEEDS_EPOS4_OO_200GeV_140kHz_bkg_EPOS4_OO_200GeV-0000000035-000000.root",
  const std::string &inputFile2 = "DST_TRACKS_EPOS4_OO_200GeV_140kHz_bkg_EPOS4_OO_200GeV-0000000035-000000.root",
  const std::string &inputFile3 = "DST_TRUTH_EPOS4_OO_200GeV_140kHz_bkg_EPOS4_OO_200GeV-0000000035-000000.root",
  const std::string &outputFile = "DST_TRUTH_RECO_EPOS4_OO_200GeV_140kHz_bkg_EPOS4_OO_200GeV-0000000035-000000.root",
  const std::string &outdir = ".",
  const std::string &cdbtag = "MDC2",
  const std::string &gitcommit = "none")
{
  gSystem->Load("libg4dst.so");
  Fun4AllServer *se = Fun4AllServer::instance();
  se->Verbosity(1);

  // make sure to printout random seeds for reproducibility
  PHRandomSeed::Verbosity(1);

  recoConsts *rc = recoConsts::instance();

  if (gitcommit != "none")
  {
    SaveGitTags(gitcommit);
  }
  else
  {
    SaveGitTags();
  }
  std::pair<int, int> runseg = Fun4AllUtils::GetRunSegment(inputFile0);
  int runnumber = runseg.first;

  //===============
  // conditions DB flags
  //===============
  Enable::CDB = true;
  // tag
  rc->set_StringFlag("CDB_GLOBALTAG",cdbtag);
  // 64 bit timestamp
  rc->set_uint64Flag("TIMESTAMP",runnumber);


  // set up production relatedstuff
  Enable::PRODUCTION = true;
  Enable::DSTOUT = true;
  DstOut::OutputDir = outdir;
  DstOut::OutputFile = outputFile;

  FlagHandler *flag = new FlagHandler();
  se->registerSubsystem(flag);

  build_truthreco_tables();

  auto *in = new Fun4AllDstInputManager("DSTin");
  in->fileopen(inputFile0);
  se->registerInputManager(in);
  in = new Fun4AllDstInputManager("DSTinHit1");
  in->fileopen(inputFile1);
  se->registerInputManager(in);
  in = new Fun4AllDstInputManager("DSTin2");
  in->fileopen(inputFile2);
  se->registerInputManager(in);
  in = new Fun4AllDstInputManager("DSTin3");
  in->fileopen(inputFile3);
  se->registerInputManager(in);

  if (Enable::PRODUCTION)
  {
    Production_CreateOutputDir();
  }

  auto *out = new Fun4AllDstOutputManager("DSTOUT", outputFile);
  out->AddNode("Sync");
  out->AddNode("EventHeader");
  out->AddNode("PHG4ParticleSvtxMap");
  out->AddNode("SvtxPHG4ParticleMap");
  se->registerOutputManager(out);

  se->run(nEvents);
  // terminate
  CDBInterface::instance()->Print(); // print used DB files
  se->End();
  se->PrintTimer();
  std::cout << "All done" << std::endl;
  delete se;
  if (Enable::PRODUCTION)
  {
    Production_MoveOutput();
  }
  gSystem->Exit(0);
}

#endif
