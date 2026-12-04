#!/usr/bin/env bash
set -eo pipefail

#
# Build the dependencies in CODE which need compiling, and install them into CODE/install.
# HepPDT and EvtGen are only needed to build k4Gen, which the v3.2 container lacks.
# LCContent is the container's version with the PandoraPFAOrg/LCContent#53 fix applied, and
# k4GaudiPandora the container's version rebuilt against it.
# Run after fetch_deps.sh, inside the container, e.g.:
#
#   apptainer exec /cvmfs/unpacked.cern.ch/ghcr.io/muoncollidersoft/mucoll-sim-ubuntu24:v3.2-amd64 ./setup/build_deps.sh
#

CODE=${MAIA_MLPF_CODE:-"/ceph/users/atuna/work/maia/maia_mlpf"}
INSTALL=${CODE}/install
JOBS=4

#
# setup if necessary
#
if [ ! -f /opt/setup_mucoll.sh ]; then
    echo "Error: run this inside the container"
    exit 1
fi
if ! command -v ddsim >/dev/null 2>&1; then
    source /opt/setup_mucoll.sh
fi

cd ${CODE}

#
# HepPDT
#
echo "Building HepPDT ..."
cd HepPDT-2.06.01
./configure --prefix=${INSTALL}
make -j${JOBS}
make install
cd ${CODE}

#
# EvtGen
#
echo "Building EvtGen ..."
mkdir -p EvtGen/build
cd EvtGen/build
cmake .. \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX=${INSTALL} \
    -DEVTGEN_HEPMC3=ON \
    -DEVTGEN_PYTHIA=ON \
    -DEVTGEN_PHOTOS=OFF \
    -DEVTGEN_TAUOLA=OFF
make -j${JOBS} install
cd ${CODE}

#
# k4Gen
#
echo "Building k4Gen ..."
mkdir -p k4Gen/build
cd k4Gen/build
cmake .. \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX=${INSTALL} \
    -DCMAKE_PREFIX_PATH=${INSTALL} \
    -DBUILD_TESTING=OFF
make -j${JOBS} install
cd ${CODE}

#
# LCContent
# The container's 5.1.1, with the options of its spack build (.spack/spack-configure-args.txt). Its
# dependencies are found by RPATH in the container, not LD_LIBRARY_PATH, so record their paths.
#
echo "Building LCContent ..."
REPO=${MAIA_MLPF_REPO:-"${CODE}/maia_mlpf_datasets"}
cd LCContent
if ! git apply --reverse --check ${REPO}/setup/patches/LCContent-PR53-muon-coil-midpoint.patch 2>/dev/null; then
    git apply ${REPO}/setup/patches/LCContent-PR53-muon-coil-midpoint.patch
fi
mkdir -p build
cd build
cmake .. \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX=${INSTALL} \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=ON \
    -DCMAKE_CXX_STANDARD=23 \
    -DCMAKE_CXX_FLAGS=-Wno-error \
    -DPANDORA_MONITORING=ON \
    -DLCContent_BUILD_ML=OFF \
    -DBUILD_TESTING=OFF
make -j${JOBS} install
cd ${CODE}

#
# k4GaudiPandora
# The container's, built against the LCContent above with the options of its spack build. scripts/go.sh
# puts install/lib first in LD_LIBRARY_PATH, so Gaudi loads this plugin library, which loads that LCContent.
#
echo "Building k4GaudiPandora ..."
mkdir -p k4GaudiPandora/build
cd k4GaudiPandora/build
cmake .. \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX=${INSTALL} \
    -DLCContent_DIR=${INSTALL}/lib/cmake/LCContent \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=ON \
    -DCMAKE_CXX_STANDARD=23 \
    -DK4GAUDIPANDORA_USE_DDKALTEST=OFF \
    -DBUILD_TESTING=OFF
make -j${JOBS} install
cd ${CODE}

echo "Done. Built HepPDT, EvtGen, k4Gen, LCContent, and k4GaudiPandora into ${INSTALL}"
