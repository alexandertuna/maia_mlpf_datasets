#!/usr/bin/env bash
set -eo pipefail

#
# Clone each dependency into CODE and check out its pinned commit.
# Run from anywhere; does not need the container.
#
# Usage:
#   ./setup/fetch_deps.sh
#   MAIA_MLPF_CODE=/some/other/dir ./setup/fetch_deps.sh
#

CODE=${MAIA_MLPF_CODE:-"/ceph/users/atuna/work/maia/maia_mlpf"}

#
# name, url, commit
#
DEPS=(
    # simulation/steer_baseline.py: the MAIA ddsim steering
    "mucoll-benchmarks   https://github.com/MuonColliderSoft/mucoll-benchmarks.git 31d5882835f46ab3d0bcac7b78fbea3e232dcf9d"
    # digi_reco_steer.py: the MAIA digitisation and reconstruction. Branch maia-v3.2-mlpf is
    # alexandertuna/MAIAConfig AddMCTruthLink (--doCaloTruthLinks, merged as MuonColliderSoft/MAIAConfig#56)
    # with the Pandora settings for the MAIA geometry (MuonColliderSoft/MAIAConfig#58) and the looser
    # electron ID. It stays on AddMCTruthLink because upstream main needs a newer k4ActsTracking than v3.2.
    "MAIAConfig          https://github.com/jmduarte/MAIAConfig.git          b8b602581a24a755b1335d704afabd5aef238096"
    # jpata/particleflow#609 (branch maia_vbf_qq_builders, on main with #601): post-processing of the v3.2
    # reco output (--detector maia) with track dE/dx from the tracker hits, writing both the track/cluster (_pf)
    # and the general (_full) views, and the TFDS builders of ttbar, vbf_hbb and qq. Move back to
    # jpata/particleflow once it is merged.
    "particleflow        https://github.com/jmduarte/particleflow.git        b7e85d06c5bc4d38c3b3573c2be3cbdb9d4d260d"
    # Branch maia-v05-01-01 is LCContent 5.1.1, the container's version, with the MuonReconstruction fix
    # of PandoraPFAOrg/LCContent#53. build_deps.sh installs it into install/
    "LCContent           https://github.com/jmduarte/LCContent.git           a3bd4a27867b19ee4037f5feaa86e6b23c48f546"
    # the container's k4GaudiPandora (spack spec commit), rebuilt against that LCContent: the container's
    # finds its own LCContent through an RPATH, which LD_LIBRARY_PATH cannot override
    "k4GaudiPandora      https://github.com/key4hep/k4GaudiPandora.git       316419d870b3a5f5dc848c979c15964a33e6568b"
    # EvtGen and k4Gen are not in the v3.2 container, so build_deps.sh builds them
    "EvtGen              https://gitlab.cern.ch/evtgen/evtgen.git            38c3c2134da0c8816f6ce048d17043362a20ce84"
    "k4Gen               https://github.com/HEP-FCC/k4Gen.git                468a6ef8fa5ae4c22b96dcf25caef1a5f57d2f91"
)

#
# HepPDT (needed by k4Gen) has no git repository, so fetch its release tarball
#
HEPPDT=HepPDT-2.06.01
HEPPDT_URL=https://lcgpackages.web.cern.ch/tarFiles/sources/${HEPPDT}.tar.gz
HEPPDT_SHA256=12a1b6ffdd626603fa3b4d70f44f6e95a36f8f3b6d4fd614bac14880467a2c2e

cd ${CODE}
for dep in "${DEPS[@]}"; do
    read -r NAME URL COMMIT <<< "${dep}"
    if [ -e ${NAME} ]; then
        echo "Error: ${CODE}/${NAME} already exists. Remove it first."
        exit 1
    fi
    echo "Fetching ${NAME} at ${COMMIT} ..."
    git clone --quiet ${URL} ${NAME}
    cd ${NAME}
    git -c advice.detachedHead=false checkout --quiet ${COMMIT}
    cd ..
done

if [ -e ${HEPPDT} ]; then
    echo "Error: ${CODE}/${HEPPDT} already exists. Remove it first."
    exit 1
fi
echo "Fetching ${HEPPDT} ..."
curl --silent --show-error --fail --location --output ${HEPPDT}.tar.gz ${HEPPDT_URL}
echo "${HEPPDT_SHA256}  ${HEPPDT}.tar.gz" | sha256sum --check --quiet
tar xzf ${HEPPDT}.tar.gz
rm ${HEPPDT}.tar.gz

echo "Done. Dependencies are in ${CODE}"
