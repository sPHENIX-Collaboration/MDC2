#ifndef MACRO_G4OUTPUTMANAGER_C
#define MACRO_G4OUTPUTMANAGER_C

#include <GlobalVariables.C>

#include <G4_Production.C>

#include <fun4all/Fun4AllDstOutputManager.h>
#include <fun4all/Fun4AllOutputManager.h>
#include <fun4all/Fun4AllServer.h>

namespace OUTPUTMANAGER
{
  set<string> outfiles;
}

void AddCommonNodes(Fun4AllOutputManager *out);

void CreateDstOutput(int runnumber, int segment, const string &jettrigger,
                     const string &fmrange, const string &pileup = "50kHz")
{
  auto se = Fun4AllServer::instance();

  string embedinto = "_sHijing_" + fmrange + "_" + pileup + "_bkg_0_20fm";
  char segrun[100];
  snprintf(segrun, 100, "%s-%010d-%06d", embedinto.c_str(), runnumber, segment);
  string FullOutFile =
      "DST_TRUTH_pythia8_" + jettrigger + string(segrun) + ".root";
  ;
  Fun4AllOutputManager *out =
      new Fun4AllDstOutputManager("TRUTHOUT", FullOutFile);
  AddCommonNodes(out);
  out->AddNode("PHHepMCGenEventMap");
  out->AddNode("G4HIT_BH_1");
  out->AddNode("G4TruthInfo");
  out->AddNode("TRKR_HITTRUTHASSOC");
  se->registerOutputManager(out);
  OUTPUTMANAGER::outfiles.insert(FullOutFile);

  FullOutFile = "DST_TRKR_HIT_pythia8_" + jettrigger + string(segrun) + ".root";
  ;
  out = new Fun4AllDstOutputManager("TRKROUT", FullOutFile);
  AddCommonNodes(out);
  out->AddNode("TRKR_HITSET");
  se->registerOutputManager(out);
  OUTPUTMANAGER::outfiles.insert(FullOutFile);
}

void AddCommonNodes(Fun4AllOutputManager *out)
{
  out->AddNode("Sync");
  out->AddNode("EventHeader");
  return;
}

void DstOutput_move()
{
  if (Enable::DSTOUT)
  {
    if (PRODUCTION::SaveOutputDir == ".")
    {
      cout << "not copying files to themselves" << endl;
      return;
    }
    string copyscript = "copyscript.pl";
    std::ifstream f(copyscript);
    bool scriptexists = f.good();
    f.close();
    std::ofstream flist("copyscript.sh");
    bool copyscriptexists = flist.good();
    for (auto iter = OUTPUTMANAGER::outfiles.begin(); iter != OUTPUTMANAGER::outfiles.end(); ++iter)
    {
      string mvcmd;
      if (scriptexists)
      {
        mvcmd = "perl " + copyscript + " -outdir " + PRODUCTION::SaveOutputDir + " " + *iter;
      }
      else
      {
	mvcmd = "cp " + *iter + " " + PRODUCTION::SaveOutputDir;
      }
      if (copyscriptexists)
      {
	flist << mvcmd << std::endl;
      }
      else
      {
        gSystem->Exec(mvcmd.c_str());
      }
    }
    flist.close();
  }
}

#endif
