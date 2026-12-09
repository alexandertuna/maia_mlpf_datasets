# maia_mlpf_datasets

Produce MLPF training datasets for the MAIA detector at a 10 TeV muon collider,
from a Pythia8 card to post-processed parquet files:

gen (k4Gen + Pythia8) → sim (ddsim) → digi + reco (k4run with MAIAConfig: tracking, calo, Pandora, truth links) → post-processing (particleflow)

All intermediate files after gen are EDM4hep.

Everything runs in the MuColl container:

```bash
/cvmfs/unpacked.cern.ch/ghcr.io/muoncollidersoft/mucoll-sim-ubuntu24:v3.2-amd64
```

## Setup

```bash
mkdir maia_mlpf && cd maia_mlpf
export MAIA_MLPF_CODE=$PWD
export MAIA_MLPF_REPO=$PWD/maia_mlpf_datasets
git clone https://github.com/alexandertuna/maia_mlpf_datasets.git
./maia_mlpf_datasets/setup/fetch_deps.sh
apptainer exec /cvmfs/unpacked.cern.ch/ghcr.io/muoncollidersoft/mucoll-sim-ubuntu24:v3.2-amd64 ./maia_mlpf_datasets/setup/build_deps.sh
apptainer exec /cvmfs/unpacked.cern.ch/ghcr.io/muoncollidersoft/mucoll-sim-ubuntu24:v3.2-amd64 ./maia_mlpf_datasets/setup/make_venv.sh
```

This puts the repo and its dependencies side by side:

```
maia_mlpf/
  maia_mlpf_datasets/  mucoll-benchmarks/  MAIAConfig/  particleflow/
  EvtGen/  HepPDT-2.06.01/  k4Gen/  LCContent/  k4GaudiPandora/  install/
```

The setup scripts can be run from any directory. They find everything through these environment variables,
whose defaults point to Alex's area, so export them in every new shell:

| Variable | Default | Contents |
|---|---|---|
| `MAIA_MLPF_CODE` | `/ceph/users/atuna/work/maia/maia_mlpf` | dependencies |
| `MAIA_MLPF_REPO` | `/ceph/users/atuna/work/maia/maia_mlpf/maia_mlpf_datasets` | this repo |
| `MAIA_MLPF_VENV` | `${MAIA_MLPF_REPO}/venv` | post-processing venv |

`scripts/go.sh` also reads `MAIA_MLPF_PROCESS`, the process to generate (see [Samples](#samples); default `ttbar`).

## Dependencies

| Dependency | Used for |
|---|---|
| [mucoll-benchmarks](https://github.com/MuonColliderSoft/mucoll-benchmarks) | ddsim steering (`simulation/steer_baseline.py`) |
| [MAIAConfig](https://github.com/jmduarte/MAIAConfig/tree/maia-v3.2-mlpf) | digi + reco steering: `alexandertuna/MAIAConfig` `AddMCTruthLink` (`--doCaloTruthLinks`, calo hit and cluster → MCParticle links) with the Pandora settings below, until they are in [MuonColliderSoft/MAIAConfig](https://github.com/MuonColliderSoft/MAIAConfig) and a container that runs its `main` |
| [particleflow](https://github.com/jmduarte/particleflow/tree/maia_track_dedx) | post-processing to parquet (`--detector maia`): [jpata/particleflow#601](https://github.com/jpata/particleflow/pull/601) (track dE/dx from the tracker hits) on `main`, until it is merged |
| [LCContent](https://github.com/jmduarte/LCContent/tree/maia-v05-01-01), [k4GaudiPandora](https://github.com/key4hep/k4GaudiPandora) | the container's LCContent 5.1.1 with the barrel muon fix of [LCContent#53](https://github.com/PandoraPFAOrg/LCContent/pull/53), and the container's k4GaudiPandora rebuilt against it, built into `install/` and loaded instead of the container's (whose k4GaudiPandora finds its LCContent by RPATH) |
| [HepPDT](https://lcgpackages.web.cern.ch/tarFiles/sources/), [EvtGen](https://gitlab.cern.ch/evtgen/evtgen), [k4Gen](https://github.com/HEP-FCC/k4Gen) | Pythia8 in Gaudi for gen; k4Gen is not in the v3.2 container, so `build_deps.sh` builds them into `install/` |

The MAIA_v0 geometry comes from the container's k4geo (`$k4geo_DIR`).
Pinned commits are in `setup/fetch_deps.sh`.

## Samples

Pythia8 cards in `config/gen`, all at 10 TeV:

| Process | Card | Physics | σ (Pythia 8.317) |
|---|---|---|---|
| `ttbar` | `p8_mumu_tt_ecm10000.cmd` | μ⁺μ⁻ → tt̄ (s-channel), multi-TeV jets | 2.7 fb |
| `vbf_hbb` | `p8_mumu_vbf_hbb_ecm10000.cmd` | μ⁺μ⁻ → H νν̄ (W⁺W⁻ fusion), H → bb̄: the main Higgs production at 10 TeV, jets of ~60 GeV | 480 fb |
| `qq` | `p8_mumu_qq_mqq1000_ecm10000.cmd` | μ⁺μ⁻ → γ*/Z → qq̄ (s-channel, q = d u s c b) with m(qq̄) > 1 TeV: two multi-TeV light- and b-quark jets | 9.0 fb |

`vbf_hbb` is the process of the muon collider benchmark
`mucoll-benchmarks/generation/signal/whizard/mumu_H_bb_10TeV.sin` (Whizard, no ISR), generated with Pythia8
like `ttbar`. `qq` is the `qq` of the other Key4hep detectors without top (in `ttbar`); its m(qq̄) > 1 TeV cut
removes the 40% of events that ISR returns to the Z, which leave less than 100 GeV in the detector.

## Running

One job (10 events) for one seed, from the directory where outputs should go. The process is `MAIA_MLPF_PROCESS`
(default `ttbar`):

```bash
export MAIA_MLPF_PROCESS=vbf_hbb
apptainer exec /cvmfs/unpacked.cern.ch/ghcr.io/muoncollidersoft/mucoll-sim-ubuntu24:v3.2-amd64 ${MAIA_MLPF_REPO}/scripts/go.sh 100000
```

The outputs and logs are named after the process, e.g. `vbf_hbb_reco_100000.edm4hep.root`, `log_rec_vbf_hbb_100000.txt`.

Steps can be switched off with `DO_GEN`, `DO_SIM`, `DO_REC`, `DO_POST`, `DO_CLEANUP` (default `true`),
e.g. `DO_GEN=false DO_SIM=false` to re-run reco on an existing `ttbar_sim_100000.edm4hep.root`.
Sim takes about 25 minutes per event; digi + reco about 1 minute per event.

Many jobs on condor (seeds 100000-100099), submitted from `condor/`. The jobs get the `MAIA_MLPF_*` variables
of the submitting shell (`getenv`), so `MAIA_MLPF_PROCESS` there picks the process:

```bash
cd ${MAIA_MLPF_REPO}/condor
mkdir -p logs
export MAIA_MLPF_PROCESS=vbf_hbb
condor_submit go_one_event.sub
```

Each per-job parquet file holds both views of its events, from which particleflow builds both datasets,
as for the other Key4hep detectors:

| TFDS dataset | Builder | Contents |
|---|---|---|
| `maia_edm_ttbar_pf` | `mlpf/heptfds/maia_pf_edm4hep/ttbar.py` | tracks and clusters, with targets assigned to them |
| `maia_edm_ttbar_full` | `mlpf/heptfds/maia_full/ttbar.py` | tracks, clusters, tracker and calorimeter hits, with per-element truth labels and one target table |

particleflow has builders for `ttbar` only so far; `vbf_hbb` and `qq` need `maia_edm_<process>_pf` and
`maia_edm_<process>_full` builders next to them. Both split the files, not the events: a sorted 90/10 train/test split, then ten configurations. So build them from
the per-job files (at least 100 of them for configurations 1-9 to have test files; with fewer, use configuration 10),
not from a merged file, e.g. from a particleflow checkout:

```bash
PYTHONPATH=. tfds build mlpf/heptfds/maia_full/ttbar.py --config 10 --manual_dir DIRECTORY_OF_PARQUET_FILES/ --data_dir tensorflow_datasets/
```

To merge the per-job parquet files into one file for analysis:

```bash
apptainer exec /cvmfs/unpacked.cern.ch/ghcr.io/muoncollidersoft/mucoll-sim-ubuntu24:v3.2-amd64 \
  ${MAIA_MLPF_REPO}/venv/bin/python ${MAIA_MLPF_REPO}/scripts/merge_parquet_files.py DIRECTORY_OF_PARQUET_FILES/ merged.parquet
```

## Pandora settings

The pinned MAIAConfig changes these Pandora settings of `MuonColliderSoft/MAIAConfig`
([MuonColliderSoft/MAIAConfig#58](https://github.com/MuonColliderSoft/MAIAConfig/pull/58) and the electron ID):

| Setting | MuonColliderSoft | Here | Why |
|---|---|---|---|
| `LCElectronId` `MaxProfileDiscrepancy` / `ProfileDiscrepancyForAutoId` / `MaxResidualEOverP` | 0.6 / 0.5 / 0.2 | 1.2 / 0.3 / 0.5 | the coil in front of the barrel ECAL leaves electron showers older and with part of their energy outside the track's cluster, so most barrel electrons became charged hadrons |
| `MuonReconstruction` `MinClusterOccupiedLayers` / `MinClusterLayerSpan` | 5 / 5 | 3 / 3 | the MAIA yoke barrel has 4 sensitive layers, so no barrel muon-system cluster could qualify |
| `MuonClusterAssociation` `ShouldEstimateEnergyLostInCoil` | true | false | the correction adds 10 GeV for a coil between HCAL and yoke, which MAIA does not have |
| `MuonBarrelBField` | 0.0001 | −0.936941 | the MAIA_v0 return field, which Pandora uses beyond the coil mid-point, where the MAIA barrel calorimeters are |

Together with LCContent#53 the muon changes let Pandora associate barrel muon-system clusters to tracks.

## Layout

- `config/gen`: Pythia8 card and k4Gen steering
- `scripts/`: `go.sh` (one job) and `merge_parquet_files.py`
- `condor/`: submit file
- `setup/`: fetch, build, and venv scripts
