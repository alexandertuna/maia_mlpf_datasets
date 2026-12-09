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

! mu+ mu- -> gamma*/Z -> q qbar (s-channel), q = d u s c b: the qq of the other Key4hep detectors. Top is left
! out, as the ttbar sample has it. With ISR, 40% of the events would return to the Z and leave less than
! 100 GeV in the detector (10-170 degrees), so m(q qbar) > 1 TeV: 0% of the events then (Pythia 8.317),
! ~200 visible particles each, as ttbar, and 9.0 fb.
WeakSingleBoson:ffbar2ffbar(s:gmZ) = on
23:onMode = off
23:onIfAny = 1 2 3 4 5
22:onMode = off
22:onIfAny = 1 2 3 4 5
PhaseSpace:mHatMin = 1000
