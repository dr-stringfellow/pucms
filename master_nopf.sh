#!/bin/bash

echo "XXX"
hostname
echo "XXX"

source /cvmfs/cms.cern.ch/cmsset_default.sh
export SCRAM_ARCH=el9_amd64_gcc13

scram p CMSSW CMSSW_16_1_3
cd CMSSW_16_1_3/src/
eval `scram runtime -sh`
tar xaf ../../cmssw_v1.tgz
scram b -j 1

xrdcp root://cmsxrootd.fnal.gov//$1 .
ifile=`ls *root`

if [[ "$1" == *"/data/"* ]]; then
    dset=`echo $1 | sed -E 's|^/store/data/([^/]+)/([^/]+)/([^/]+)/([^/]+)/.*$|\2+\1_\4+\3|'`
    isdata=1
else
    dset=`echo $1 | sed -E 's|^/store/mc/([^/]+)/([^/]+)/([^/]+)/([^/]+)/.*$|\2+\1_\4+\3|'`
    isdata=0
fi
ofile=nano_${ifile}

cmsRun ${PWD}/CommonTools/PileupAlgos/test/runJMENano_PUMA_cfg.py inputFiles=file:${ifile} skip=0 maxEvents=-1 out=${ofile} data=${isdata}

mv ../../skim.py .

python3 skim.py ${ofile} sel_${ofile} "(HLT_IsoMu24 || HLT_Photon50EB_TightID_TightIso || HLT_PFMETNoMu120_PFMHTNoMu120_IDTight || HLT_PFMETNoMu120_PFMHTNoMu120_IDTight_PFHT60)"
mv sel_${ofile} ${ofile}

xrdcp -f ${ofile} root://eoscms.cern.ch//eos/cms/store/group/phys_jetmet/puma/v1_nopf_trigsel/${dset}/${ofile}

