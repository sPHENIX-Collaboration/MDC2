// these include guards are not really needed, but if we ever include this
// file somewhere they would be missed and we will have to refurbish all macros
#ifndef MACRO_FUN4ALLG4CALO_C
#define MACRO_FUN4ALLG4CALO_C

#include <GlobalVariables.C>

#include <Calo_Calib.C>
#include <G4_CEmc_Spacal.C>
#include <G4_HcalIn_ref.C>
#include <G4_HcalOut_ref.C>
#include <G4_Input.C>
#include <G4_Production.C>
#include <G4_RunSettings.C>
#include <SaveGitTags.C>

#include <ffamodules/CDBInterface.h>
#include <ffamodules/FlagHandler.h>
#include <ffamodules/HeadReco.h>

#include <fun4allutils/TimerStats.h>

#include <caloreco/CaloGeomMapping.h>
#include <caloreco/CaloTowerBuilder.h>
#include <caloreco/CaloTowerCalib.h>
#include <caloreco/CaloTowerStatus.h>
#include <caloreco/CaloWaveformProcessing.h>

#include <calowaveformsim/CaloWaveformSim.h>

#include <fun4all/Fun4AllDstOutputManager.h>
#include <fun4all/Fun4AllOutputManager.h>
#include <fun4all/Fun4AllRunNodeInputManager.h>
#include <fun4all/Fun4AllServer.h>
#include <fun4all/Fun4AllUtils.h>

#include <phool/PHRandomSeed.h>
#include <phool/recoConsts.h>

#include <TRandom3.h>

#include <format>

R__LOAD_LIBRARY(libfun4all.so)
R__LOAD_LIBRARY(libg4centrality.so)
R__LOAD_LIBRARY(libCaloWaveformSim.so)
R__LOAD_LIBRARY(libcalo_reco.so)
R__LOAD_LIBRARY(libffamodules.so)
R__LOAD_LIBRARY(libfun4allutils.so)

void Fun4All_G4_Calo(
  const int nEvents = 1,
  const std::string &inputFile0 = "DST_CALO_G4HIT_pythia8_Detroit_200kHz-0000000029-000000.root",
  const std::string &outputFile = "DST_CALO_CLUSTER_pythia8_Detroit_200kHz-0000000029-000000.root",
  const std::string &outdir = ".",
  const std::string &cdbtag = "MDC2",
  const std::string &gitcommit = "none")
{
  Fun4AllServer *se = Fun4AllServer::instance();
  se->Verbosity(1);  // set it to 1 if you want event printouts

  recoConsts *rc = recoConsts::instance();

  // Opt to print all random seed used for debugging reproducibility. Comment out to reduce stdout prints.
  PHRandomSeed::Verbosity(1);
  // By default every random number generator uses
  // PHRandomSeed() which reads /dev/urandom to get its seed
  // if the RANDOMSEED flag is set its value is taken as seed
  // You can either set this to a random value using PHRandomSeed()
  // which will make all seeds identical (not sure what the point of
  // this would be:
  //  rc->set_IntFlag("RANDOMSEED",PHRandomSeed());
  // or set it to a fixed value so you can debug your code
  //  rc->set_IntFlag("RANDOMSEED", 12345);
  // int seedValue = 491258969;
  // rc->set_IntFlag("RANDOMSEED", seedValue);

  if (gitcommit != "none")
  {
    SaveGitTags(gitcommit);
  }
  else
  {
    SaveGitTags();
  }
  std::pair<int, int> runseg = Fun4AllUtils::GetRunSegment(outputFile);
  int runnumber = runseg.first;
  rc->set_IntFlag("RUNNUMBER",runnumber);
  //  int segment = runseg.second;

  //===============
  // conditions DB flags
  //===============
  Enable::CDB = true;
  rc->set_StringFlag("CDB_GLOBALTAG", cdbtag);
  rc->set_uint64Flag("TIMESTAMP", runnumber);
  CDBInterface::instance()->Verbosity(1);

  RunSettings(runnumber);

  //===============
  // Input options
  //===============
  // verbosity setting (applies to all input managers)
  Input::VERBOSITY = 1;
  // First enable the input generators
  // Either:
  // read previously generated g4-hits files, in this case it opens a DST and skips
  // the simulations step completely. The G4Setup macro is only loaded to get information
  // about the number of layers used for the cell reco code
  Input::READHITS = true;

  INPUTREADHITS::filename[0] = inputFile0;

  //-----------------
  // Initialize the selected Input/Event generation
  //-----------------
  // This creates the input generator(s)
  InputInit();

  // register all input generators with Fun4All
  InputRegister();

  HeadReco *head = new HeadReco();
  se->registerSubsystem(head);

  // register the flag handling
  FlagHandler *flag = new FlagHandler();
  se->registerSubsystem(flag);

  // set up production relatedstuff
  Enable::PRODUCTION = true;

  //======================
  // Write the DST
  //======================

  Enable::DSTOUT = true;
  Enable::DSTOUT_COMPRESS = false;
  DstOut::OutputDir = outdir;
  DstOut::OutputFile = outputFile;

  Enable::CEMC_TOWERINFO = true;
  Enable::HCALIN_TOWERINFO = true;
  Enable::HCALOUT_TOWERINFO = true;

  CEMC_Towers();
  HCALInner_Towers();
  HCALOuter_Towers();

  Process_Calo_Calib();

  //--------------
  // Timing module is last to register
  //--------------
  TimerStats *ts = new TimerStats();
  ts->OutFileName("jobtime.root");
  se->registerSubsystem(ts);

  //--------------
  // Set up Input Managers
  //--------------

  InputManagers();
  TRandom3 randGen;
  // get seed
  unsigned int seed = PHRandomSeed();
  randGen.SetSeed(seed);

  std::pair<int, int> pedestalrun = getCaloPedestalRun(runnumber);
  int sequence = randGen.Integer(pedestalrun.second);

  std::string pedestalname = std::format("pedestal-{:08}-{:05}.root",pedestalrun.first, sequence);
  std::cout << "file: " << pedestalname << ", number of files: " << pedestalrun.second << std::endl;
  Fun4AllInputManager *hitsin = new Fun4AllNoSyncDstInputManager("DST2");
  hitsin->NoRunTTree(); // suppress error message about missing T1 TTree
  hitsin->AddFile(pedestalname);
  hitsin->Repeat();
  se->registerInputManager(hitsin);

  if (Enable::PRODUCTION)
  {
    Production_CreateOutputDir();
  }

  if (Enable::DSTOUT)
  {
    std::string FullOutFile = DstOut::OutputFile;
    Fun4AllDstOutputManager *out = new Fun4AllDstOutputManager("DSTOUT", FullOutFile);
    out->AddNode("Sync");
    out->AddNode("EventHeader");
    // Inner Hcal
    // this is what production macto gives us
    out->AddNode("CLUSTERINFO_HCALIN");
    out->AddNode("TOWERINFO_CALIB_HCALIN");
    out->AddNode("WAVEFORM_HCALIN");
    out->AddNode("TOWERS_HCALIN");

    // Outer Hcal
    out->AddNode("CLUSTERINFO_HCALOUT");
    out->AddNode("TOWERINFO_CALIB_HCALOUT");
    out->AddNode("WAVEFORM_HCALOUT");
    out->AddNode("TOWERS_HCALOUT");

    // CEmc
    out->AddNode("CLUSTERINFO_CEMC");
    out->AddNode("CLUSTER_POS_COR_CEMC");
    out->AddNode("TOWERINFO_CALIB_CEMC");
    out->AddNode("WAVEFORM_CEMC");
    out->AddNode("TOWERS_CEMC");
    se->registerOutputManager(out);
  }

  //-----------------
  // Event processing
  //-----------------
  // if we use a negative number of events we go back to the command line here
  if (nEvents < 0)
  {
    return;
  }
  se->run(nEvents);

  //-----
  // Exit
  //-----

  CDBInterface::instance()->Print();  // print used DB files
  se->End();
  se->PrintTimer();
  delete se;
  if (Enable::PRODUCTION)
  {
    Production_MoveOutput();
  }
  std::cout << "All done" << std::endl;
  gSystem->Exit(0);
}

#endif  // MACRO_FUN4ALLG4CALO_C
