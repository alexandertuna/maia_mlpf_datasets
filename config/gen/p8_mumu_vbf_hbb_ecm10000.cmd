Random:setSeed = on
Random:seed = 12345
Main:numberOfEvents = 10           ! number of events to generate
Main:timesAllowErrors = 5          ! how many aborts before run stops

! 2) Settings related to output in init(), next() and stat().
Init:showChangedSettings = on      ! list changed settings
Init:showChangedParticleData = off ! list changed particle data
Next:numberCount = 100             ! print message every n events
Next:numberShowInfo = 1            ! print event information n times
Next:numberShowProcess = 1         ! print process record n times
Next:numberShowEvent = 0           ! print event record n times

# --- 10 TeV muon collider ---
Beams:idA = 13          ! mu- beam
Beams:idB = -13         ! mu+ beam
Beams:eCM = 10000       ! 10 TeV CM energy (units are GeV)

PartonLevel:ISR = on
PartonLevel:FSR = on

! VBF Higgs, H -> b bbar: mu+ mu- -> H nu nubar through W+W- fusion, the dominant Higgs production at a
! 10 TeV muon collider (~0.8 pb; 480 fb with H -> b bbar in Pythia 8.317 with ISR). The same process as the
! muon collider benchmark mucoll-benchmarks/generation/signal/whizard/mumu_H_bb_10TeV.sin (Whizard, no ISR),
! whose cut M(nu nubar) > 150 GeV only removes s-channel ZH, which this process does not include.
HiggsSM:ff2Hff(t:WW) = on
25:m0 = 125.0
25:onMode = off
25:onIfAny = 5
