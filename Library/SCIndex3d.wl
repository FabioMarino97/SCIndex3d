(* ::Package:: *)

(* ::Title:: *)
(*SCIndex3d*)


(*
   SCIndex3d.wl: the building blocks, the selection of the flux sectors and the expansion of the
   superconformal index of 3d N>=2 gauge theories. How the package is used, its conventions and the logic of
   its functions are described in MANUAL.md; the comments of this file explain the code.

   Copyright (c) 2026 Fabio Marino and Marcus Sperling. Released under the MIT License: see the file LICENSE.

   Sections of the file:
     0. Package data                       version, list of the symbols, cleaning before they are redefined
     1. Usage messages
     2. Groups and representations         group names, weights of the representations (LieART for the Dynkin
     labels), conjugation
     3. Building blocks of the index       Chir, the fields given by their representation, Vec, ClassicalTerm
     4. Fluxes                             multiplicities and generation of the fluxes
     5. The theory                         checks of the theory, of its fluxes and of its variables
     6. Monopoles and selection of the fluxes   the index read into rows, Delta, the charges of a bare
     monopole (MonopoleCharge), the smallest slope of Delta, GenerateFluxes, TheoryClass
     7. Expansion of the index             SingleFluxIndExpand, IndExpand, IndExpandLoad, HSLimit
     8. T-links                            TSUNint, TUNint, TUNbarint, and TLinkOrder for their order in a
     theory
     9. Quiver matrices                    QuiverIndex (matrices -> theory), QuiverIndexOrthogonalSectors and
     IndExpandSectors (so(N) nodes with chi gauged or generic), QuiverBuild (index -> matrices)
     10. Parallel kernels and end of the package

   Every symbol is defined in the context Global`: ParallelDo sends to the parallel kernels the definitions of
   the Global` symbols it meets, so the functions of the package reach them with no extra step.
   Internal symbols start with "sc".
*)


(* ::Section:: *)
(*0. Package data*)


SCIndex3d$Version = "3.0 (2026-12-03)";

(* Every symbol defined by the file. Before anything is defined they are unprotected and cleared, so that
   reloading the file starts from a blank slate. The list must be kept in sync with the definitions. *)
SCIndex3d$Symbols = {
  (* Public *)
  "SCIndex3d", "RepWeights", "Chir", "Vec", "ClassicalTerm", "Rep", "ChirRep", "HyperRep", "HalfHyperRep",
  "RFundN4", "RAdjN4",
  "WeylU", "WeylUSp", "WeylSOeven", "Mult",
  "GenerateFlux", "GenerateFluxesCombinations",
  "MonopoleCharge", "GenerateFluxes", "SelectFluxesRcharge", "CSMunitDressTest", "SelectFluxesCSMunitDress",
  "MaxFluxCheck",
  "TheoryClass",
  "SingleFluxIndExpand", "IndExpand", "IndExpandLoad", "HSLimit", "TSUNint", "TUNint", "TUNbarint",
    "TLinkOrder",
  "QuiverIndex", "QuiverIndexOrthogonalSectors", "IndExpandSectors", "QuiverBuild", "GlobalAbort",
  (* Internal *)
  "scFail", "scError", "scWarning", "scMessageText", "scTheoryQ", "scFluxQ", "scFreeSymbolQ", "scSymbolsOf",
    "scCheckVariables", "scCheckTheory", "scMonopole",
  "scIndexRows", "scChiralTerms", "scRootFluxes", "scFieldSigns", "scFlavourGroups", "scDeltaData",
    "scCanonicalRow",
  "scDeltaValues", "scDelta", "scSelectRcharge", "scMonomialParts", "scSumRules", "scMonopoleFromRows",
    "scMonopoleFromIndex",
  "scMonopoleRecord", "scDeltaSlope", "scBTypeQ", "scDeltaSlopeLP", "scM",
  "scRowsWithoutBackground", "scDressData", "scBareCharges", "scZeroModes", "scUncoverableQ", "scDressing",
    "scDressedDelta", "scNodePrices", "scTheoryClassDressed", "scRecordTLink", "scSectorTest",
    "scKeptProbes", "scMaxFluxOptionQ", "scSaveLock", "scSaveFolder",
  "scGroupNames", "scGroupQ", "scGroupType", "scGroupChi", "scUnitaryQ", "scConjugateRep",
  "scExceptionalData", "scExceptionalQ", "scExceptionalRankQ", "scInverseCartan", "scWeylOrbit",
    "scExceptionalRoots", "scExceptionalPositiveRoots", "scExceptionalWeights", "scWeightFlux",
    "scDominantFlux", "scWeylOrderOfRoots", "scExceptionalWeylOrder", "scWeylRecord", "scWeylResidue",
    "scComplexQ", "scCorootLatticeQ", "scDominantWeight", "scCorootVector", "scExceptionalReality",
    "scQuotientOrder", "scFluxLatticeQ", "scExceptionalClass", "scMagneticFactor",
  "scExplicitWeights", "scWithoutFrontEnd", "scRemoveLieARTFormat", "scLieARTContext", "scLoadLieART",
    "scLieART",
  "scDynkinWeights",
  "scFactor", "scFrobeniusSchur", "scFactorTerms", "scOMinusTwistedQ", "scOMinusSign", "scWeylOrder",
  "scOrthogonalCharacter", "scOrthogonalRules", "scOrthogonalYoung", "scTwistedTerms", "scYoungWeights",
    "scOMinusSignExponent", "scChargeWeights", "scChargeError",
  "scChirMonopole", "scVecMonopole", "scTLinkStub", "scTLinkTheory", "scTLinkFluxes", "scTLink",
  "scTLinkRecord",
  "scQuiverTypes", "scQuiverColumns", "scQuiverSpec", "scOneHotType", "scOneHotRow",
  "scLinks", "scDefaultCharges", "scSOForm", "scSOTheta",
    "scChiNodeText",
  "scNodeGroup", "scGroupNode", "scInert", "scGaugeFlux", "scIndexFunction",
  "scRecorder", "scSlot", "scReadIndex", "scPlacement", "scChiralQ"
};
Quiet[Unprotect @@ SCIndex3d$Symbols; ClearAll @@ SCIndex3d$Symbols];


(* ::Section:: *)
(*1. Usage messages*)


SCIndex3d::usage = "SCIndex3d.wl computes the superconformal index of 3d N>=2 gauge theories. The index " <>
  "is a function of the gauge fluxes written with Vec, ClassicalTerm, ChirRep, HyperRep, HalfHyperRep; it " <>
  "is expanded with SingleFluxIndExpand and IndExpand on an explicit list of fluxes.";

RepWeights::usage = "RepWeights[G,n,rep] gives the weights of the representation rep of the group G of " <>
  "rank n: \"F\", \"Fbar\" (fundamental, antifundamental), \"Adj\" (adjoint), \"S\", \"Sbar\" " <>
  "(symmetric), \"A\", \"Abar\" (antisymmetric), {\"Q\",q} (a charge q, defined under an abelian " <>
  "factor: on U(1) the weight q, on SO(2) the doublet of charges +-q; on U(n), SU(n) with n >= 2 only " <>
  "|q| <= 1, and on the other groups an error), " <>
  "{\"Dynkin\",{a1,...}} (Dynkin labels, computed with LieART; {\"Dynkin\",{a1,...},det} for U(n), times " <>
  "the power det of the determinant), {\"Weights\",{w1,...}} (explicit weights), and for SO(N) " <>
  "{\"Young\",{l1,...}} (the tensor representation of O(N) of Young diagram {l1,...}, at most N/2 rows; " <>
  "{\"Young\",{l1,...},1} times the determinant, which matters in the sector chi = -1). For the " <>
  "exceptional groups G2, F4, E6, E7, E8 (ranks 2, 4, 6, 7, 8) the weights are Dynkin labels; \"F\" " <>
  "is the 7, the 26, the 27, the 56, the 248 and \"Adj\" the 14, the 52, the 78, the 133, the 248. " <>
  "For the quotients E6/Z3 and E7/Z2 only the representations whose weights lie in the root lattice are " <>
  "accepted.";
Chir::usage = "Chir[z,M,R,x] gives the one-loop contribution of a chiral multiplet of fugacity z, flux M " <>
  "and R-charge R. Every matter field is a product of Chir over the weights of its representation.";
Vec::usage = "Vec[G,n,z,M,x] gives the one-loop contribution of the vector multiplet of the group G of " <>
  "rank n, with Cartans z[1],...,z[n] and flux M, including 1/|W|. Inside SingleFluxIndExpand the vector " <>
  "of an exceptional group keeps only the broken roots, and the residue is taken with the Weyl character " <>
  "formula.";
ClassicalTerm::usage = "ClassicalTerm[G,n,z,M,w,Mw,k] gives the Chern-Simons and FI contribution of a " <>
  "gauge node: CS level k, topological fugacity w, topological background flux Mw. For SO(N) w is the Z2 " <>
  "magnetic fugacity: it appears as w^(Total[M] mod 2), so w = 0 keeps only the even fluxes (Spin(N)). " <>
  "For the exceptional groups it is z[i]^(2 k M_i/(alpha_i, alpha_i)), without w and Mw; for E6/Z3 and " <>
  "E7/Z2 (k a multiple of 3 and 2) it is multiplied by w^q, q the class of M in Z3 or Z2, so w = 0 keeps " <>
  "the fluxes of E6 and E7.";
Rep::usage = "Rep[G,n,z,M,rep] is one factor of a matter field: the representation rep (see RepWeights) " <>
  "of the group G of rank n, with Cartan variable z and flux M. G can be a gauge or a flavour group.";
ChirRep::usage = "ChirRep[{Rep[...],...},u,R,x] gives a chiral multiplet of R-charge R and extra fugacity " <>
  "u in the tensor product of the representations of its factors.";
HyperRep::usage = "HyperRep[{Rep[...],...},u,R,x] gives a hypermultiplet: the chiral of ChirRep and the " <>
  "chiral in the conjugate representation, both with fugacity u and R-charge R.";
HalfHyperRep::usage = "HalfHyperRep[{Rep[...],...},u,R,x] gives a half-hypermultiplet in a pseudoreal " <>
  "representation (e.g. F x F of USp x SO): a single chiral. The product of the Frobenius-Schur " <>
  "indicators of the factors must be -1, otherwise the computation stops with an error.";
RFundN4::usage = "RFundN4 = 1/2 is the canonical R-charge of a fundamental chiral in N=4.";
RAdjN4::usage = "RAdjN4 = 1 is the canonical R-charge of the adjoint chiral in N=4.";

WeylU::usage = "WeylU[n] gives the order of the Weyl group of U(n) and SU(n).";
WeylUSp::usage = "WeylUSp[n] gives the order of the Weyl group of USp(2n) and SO(2n+1).";
WeylSOeven::usage = "WeylSOeven[n] gives the order of the Weyl group of SO(2n).";
Mult::usage = "Mult[G,M] gives the multiplicity |W(G)|/|W(H)| of the flux sector M, H being the subgroup " <>
  "left unbroken by M.";
GenerateFlux::usage = "GenerateFlux[G,rank,max] gives the inequivalent fluxes of the group G of rank " <>
  "rank, with entries bounded by max. For the exceptional groups a flux is the list of its Dynkin labels, " <>
  "and the inequivalent fluxes are the lists of integers in 0..max in the coroot lattice (all of them for " <>
  "G2, F4, E8); for the quotients E6/Z3, E7/Z2 all the lists of integers in 0..max.";
GenerateFluxesCombinations::usage = "GenerateFluxesCombinations[theory,max] gives all the combinations of " <>
  "the fluxes of the gauge nodes of theory, with entries bounded by max; " <>
  "GenerateFluxesCombinations[GList,rankList,max] the same for the groups GList of ranks rankList.";

MonopoleCharge::usage = "MonopoleCharge[theory,x,flux] gives the charges of the bare monopole of flux " <>
  "flux: <|\"Flux\",\"Delta\",\"GaugeCharges\",\"Charges\",\"Topological\",\"Sign\",\"Fugacity\"|>. Delta " <>
  "is its R-charge (its scaling dimension), GaugeCharges its charges under the Cartans of every gauge " <>
  "node (traceless for SU), Charges those under every other variable of the index (axial, flavour, " <>
  "topological fugacities), Topological its magnetic charge on every gauge node, Sign the sign of the " <>
  "sector, Fugacity its whole fugacity. MonopoleCharge[theory,x,{flux1,flux2,...}] gives the list of " <>
  "these associations.";
GenerateFluxes::usage = "GenerateFluxes[theory,x,ord] gives " <>
  "<|\"fluxes\",\"DeltaSlope\",\"MaxFlux\",\"time\"|>: all the fluxes whose bare monopole has R-charge <= " <>
  "ord, that is SelectFluxesRcharge applied to all the combinations of fluxes up to MaxFlux. DeltaSlope, " <>
  "the smallest slope of the R-charge Delta of the bare monopoles, min Delta(m)/||m|| (||m|| the largest " <>
  "absolute value of an entry), is computed exactly; the fluxes have entries up to MaxFlux = Floor[(ord + " <>
  "B)/DeltaSlope], B accounting for the flavour fluxes. With DeltaSlope <= 0 a theory without " <>
  "Chern-Simons levels is bad and gives an error, a Chern-Simons-matter theory needs the option " <>
  "\"MaxFlux\" -> max, which fixes the largest entry.";
SelectFluxesRcharge::usage = "SelectFluxesRcharge[theory,x,fluxes,ord] keeps the fluxes of the list " <>
  "fluxes whose bare monopole has R-charge <= ord. Gives <|\"time\",\"selectedFluxes\"|>.";
CSMunitDressTest::usage = "CSMunitDressTest[flux,CSlevels] gives Sum[CSlevels[[a]] Total[flux[[a]]]], the " <>
  "charge of the bare monopole under the overall U(1) of a unitary CSM quiver with no flavours, which " <>
  "must vanish for the monopole to be dressable.";
MaxFluxCheck::usage = "MaxFluxCheck[theory,x,ord,maxFlux] checks the option \"MaxFlux\" -> maxFlux of " <>
  "GenerateFluxes: it expands the next shell of fluxes, those with largest entry maxFlux + 1 and whose " <>
  "bare monopole has R-charge <= ord, and gives <|\"checked\", \"contributingFluxes\", \"time\"|>. " <>
  "With no contributing flux, maxFlux is enough up to x^ord.";
SelectFluxesCSMunitDress::usage = "SelectFluxesCSMunitDress[theory,fluxes] keeps the fluxes passing " <>
  "CSMunitDressTest with the CS levels theory[\"CS\"]. It applies only to unitary CSM quivers with no " <>
  "flavours (every gauge group U, every field neutral under the overall U(1)), and gives an error " <>
  "otherwise. Gives <|\"time\",\"selectedFluxes\"|>.";
TheoryClass::usage = "TheoryClass[theory,x] gives " <>
  "<|\"Class\",\"DeltaMin\",\"Flux\",\"BadNodes\",\"UglyNodes\",\"DeltaSlope\"|>: DeltaMin, the " <>
  "smallest R-charge of a gauge-invariant monopole of nonzero flux, and a flux realising it; bad if " <>
  "DeltaMin < 1/2, ugly if DeltaMin = 1/2, good otherwise; the gauge nodes where a flux on that node " <>
  "alone gives R-charge < 1/2 (BadNodes) or 1/2 (UglyNodes); DeltaSlope, the slope of the R-charge of the " <>
  "bare monopoles, as in GenerateFluxes. Only the sectors that the index keeps count (a Spin(N) node has " <>
  "no odd total flux), and the background fluxes of the index are set to 0. With " <>
  "Chern-Simons levels, or a gauge charge induced by a chiral matter content, the bare monopoles are not " <>
  "gauge invariant, and the R-charge is the one of the dressed monopoles: the bare one plus the smallest " <>
  "R-charge of a product of zero modes that cancels the gauge charges. Option \"MaxFlux\" (Automatic): " <>
  "the largest entry of the fluxes, when no bound can be certified (then 2, with a warning). An index " <>
  "with T-links is not classified (every key Missing[\"TLinks\"]).";

SingleFluxIndExpand::usage = "SingleFluxIndExpand[theory,x,flux,ord] expands the index of theory in the " <>
  "flux sector flux up to order ord in the R-symmetry fugacity x and extracts the gauge residues; the " <>
  "Mult factor is not included. Option \"Print\" -> True prints the progress; \"PrintWarnings\" -> False " <>
  "leaves the warnings to the caller. Gives <|\"time\",\"indExp\",\"warnings\"|>.";
IndExpand::usage = "IndExpand[theory,x,fluxes,ord,maxtime] sums SingleFluxIndExpand over the list of flux " <>
  "sectors fluxes, weighting each by Mult, in parallel. Sectors taking longer than maxtime seconds are " <>
  "set to zero. Option \"Save\" -> <|\"Folder\" -> folder, \"FileName\" -> filename|> writes the results " <>
  "to folder/filename.m after every contributing sector. Gives " <>
  "<|\"time\",\"indExp\",\"contributingFluxes\"|>.";
IndExpandLoad::usage = "IndExpandLoad[file,x,ord] or IndExpandLoad[<|\"Folder\" -> folder, \"FileName\" " <>
  "-> filename|>,x,ord] reads a file written by IndExpand and gives " <>
  "<|\"time\",\"indExp\",\"contributingFluxes\"|>.";
HSLimit::usage = "HSLimit[index,{x,t},{h,c},branch,ord] gives the Hilbert series limit on the branch " <>
  "\"HB\", \"CB\", \"m_HB\", \"m_CB\", \"CSM_A\", \"CSM_B\" of the index, given as the association of " <>
  "IndExpand or as its expansion, up to the order ord (up to the order of the index if it is smaller, " <>
  "with a warning). Option \"AxialPower\" (default 1/4).";
TLinkOrder::usage = "TLinkOrder[theory,x,ord] gives the function of the gauge fluxes that sets, from " <>
  "outside the expansion, the order of the T-links of the index of the theory: written in the index as " <>
  "TUNint[..., linkOrder[gaugeFluxes], ...], with linkOrder = TLinkOrder[theory, x, ord] set once the " <>
  "theory is defined. In every flux sector it gives ord, or ord - Delta when Delta, the R-charge of the " <>
  "bare monopole without the links, is negative.";
TSUNint::usage = "TSUNint[f,y,Mf,My,t,x,ord,parallelBool] gives " <>
  "<|\"time\",\"indExp\",\"contributingFluxes\"|>: the index of the T[SU(N)] link, summed over the " <>
  "internal fluxes whose bare monopole has R-charge <= ord, the background fluxes Mf included, and the " <>
  "internal fluxes whose sector is not zero. Option \"MaxFlux\" -> max sums all the combinations of " <>
  "internal fluxes with entries up to max instead.";
TUNint::usage = "TUNint[f,y,Mf,My,t,x,ord,parallelBool] gives " <>
  "<|\"time\",\"indExp\",\"contributingFluxes\"|>: the index of the T[U(N)] link, summed over the " <>
  "internal fluxes whose bare monopole has R-charge <= ord, the background fluxes Mf included, and the " <>
  "internal fluxes whose sector is not zero. Option \"MaxFlux\" -> max sums all the combinations of " <>
  "internal fluxes with entries up to max instead.";
TUNbarint::usage = "TUNbarint[f,y,Mf,My,t,x,ord,parallelBool] gives " <>
  "<|\"time\",\"indExp\",\"contributingFluxes\"|>: the index of the conjugate T[U(N)] link, summed over " <>
  "the internal fluxes whose bare monopole has R-charge <= ord, the background fluxes Mf included, and " <>
  "the internal fluxes whose sector is not zero. Option \"MaxFlux\" -> max sums all the combinations of " <>
  "internal fluxes with entries up to max instead.";

QuiverIndex::usage = "QuiverIndex[{Quiver,Charges}] gives the theory of the quiver matrices of " <>
  "QuiverPlot.wl (Quiver alone uses the default charges): " <>
  "<|\"Index\",\"Groups\",\"Ranks\",\"Cartans\",\"CS\",\"Fugacities\"|>. Options for the names of the " <>
  "variables: \"RFugacity\" (x), \"AxialFugacity\" (t), \"TopologicalFugacity\" (w, as w[a]), " <>
  "\"GaugeCartans\" (z1, z2, ...: a list or a prefix string), \"FlavourCartans\" (fk: a list or a prefix " <>
  "string); they must be symbols with no value, each used once. theory[\"Index\"] shows the index written " <>
  "out.";
QuiverIndexOrthogonalSectors::usage = "QuiverIndexOrthogonalSectors[{Quiver,Charges}] gives the sectors " <>
  "of a quiver whose so(N) gauge nodes have the charge conjugation chi gauged (O(N), theta 5, 6, 12) or " <>
  "generic (theta 7, 8, 11), which QuiverIndex refuses: a list of {weight, theory}, one per combination " <>
  "of the sectors chi = +1 and chi = -1 of these nodes. The weight of a sector is 1/2 for chi gauged, (1 " <>
  "+ chi[a])/2 or (1 - chi[a])/2 for chi generic (option \"ChiFugacity\" -> chi); the other options are " <>
  "those of QuiverIndex.";
IndExpandSectors::usage = "IndExpandSectors[sectors,x,ord,maxtime] gives the index of the sectors of " <>
  "QuiverIndexOrthogonalSectors: the sum of their weights times their indices, each expanded by IndExpand " <>
  "on the fluxes of GenerateFluxes. Option \"MaxFlux\" -> max is passed to GenerateFluxes (for a " <>
  "Chern-Simons-matter theory).";
QuiverBuild::usage = "QuiverBuild[theory] or QuiverBuild[index] gives the matrices {Quiver,Charges} of " <>
  "the index, to draw it with QuiverPlot. A field the matrices cannot encode (charged under more than two " <>
  "nodes, with a charge {\"Q\",q} with |q| != 1, or in a representation other than F, Fbar and Adj) gives " <>
  "an error and $Failed. Option \"AxialFugacity\" (default t, or the one of the theory).";
GlobalAbort::usage = "GlobalAbort[] aborts the computation on every kernel.";


(* ::Section:: *)
(*2. Groups and representations*)


(* Two kinds of errors. scFail prints the error and gives $Failed: the public functions use it for a wrong
   input, and return its value. scError prints the error and aborts the whole computation: the blocks of the
   index use it, since they are evaluated inside a product, often on a parallel kernel, where a $Failed would
   only spoil the result; GlobalAbort is shared with the parallel kernels (section 10), so an error met on a
   parallel kernel stops the whole computation, not only that kernel. *)
scFail[text__] := (Print["ERROR: " <> scMessageText[text]]; $Failed);
scError[text__] := (Print["ERROR: " <> scMessageText[text]]; GlobalAbort[]);
(* A warning: the computation goes on *)
scWarning[text__] := Print["WARNING: " <> scMessageText[text]];
(* The text of a message as one string, so that the front end breaks its lines at the spaces and not between
   its pieces: the strings as they are, any other expression in InputForm, with its characters (not their
   escapes) *)
scMessageText[parts___] := StringJoin[Map[If[StringQ[#], #,
  ToString[#, InputForm, CharacterEncoding -> "Unicode"]] &, {parts}]];

(* The group names the blocks accept, and the test that a name is one of them. "G2", "F4", "E6", "E7" and
   "E8" are the exceptional groups, E6 and E7 in their simply connected form; "E6/Z3" and "E7/Z2" are their
   quotients by the centre (subsection "Exceptional groups" below). *)
scGroupNames = {"U", "SU", "USp", "SOeven[\[Chi]=+1]", "SOeven[\[Chi]=-1]", "SOodd[\[Chi]=+1]",
  "SOodd[\[Chi]=-1]", "G2", "F4", "E6", "E7", "E8", "E6/Z3", "E7/Z2"};
scGroupQ[G_] := MemberQ[scGroupNames, G];

(* The type of a group name, without the chi label or the quotient: "SOeven[\[Chi]=+1]" -> "SOeven",
   "SOodd[\[Chi]=-1]" -> "SOodd", "E6/Z3" -> "E6", "E7/Z2" -> "E7"; the other names are their own type. The
   blocks dispatch on the type, so a quotient behaves as its group except where the lattice of the fluxes, the
   magnetic symmetry and the allowed representations enter. *)
scGroupType[G_String] := Which[StringStartsQ[G, "SOeven"], "SOeven", StringStartsQ[G, "SOodd"], "SOodd",
  StringStartsQ[G, "E6/"], "E6", StringStartsQ[G, "E7/"], "E7",
  True, G];

(* The chi of a group name: -1 for the names of the twisted sector ("...=-1]"), +1 for all the others *)
scGroupChi[G_String] := If[StringContainsQ[G, "=-1"], -1, 1];

(* U and SU are the unitary groups; they and E6, whose 27 is complex, are the groups whose fundamental is not
   its own conjugate (scComplexQ: used for conjugation and for the reading of links) *)
scUnitaryQ[G_] := MemberQ[{"U", "SU"}, scGroupType[G]];
scComplexQ[G_] := scUnitaryQ[G] || scGroupType[G] === "E6";


(* The weights of the representation rep of the group G of rank n, as integer vectors of length n in the basis
   e_i of the Cartan torus (for the exceptional groups: in the basis of the fundamental weights, as Dynkin
   labels), listed with their multiplicity (a zero weight appears as many times as it occurs).
     e      the basis vectors e_1, ..., e_n
     zero   the zero weight
     pmpm   the weights +-e_i +- e_j with i < j (the four signs for every pair)
     pm     the weights +-e_i
     wrong  the error for a representation the group does not have (a delayed assignment: it is evaluated only
     when a Switch below reaches it) *)
(* A quotient E6/Z3 or E7/Z2: the weights of E6 or E7, which must lie in the root lattice (Inverse[cartan]
   times every weight a list of integers), the condition for a representation of the quotient: the adjoint is
   one, the 27 and the 56 are not *)
RepWeights[G_String /; scExceptionalQ[G] && scQuotientOrder[G] > 1, n_, rep_] := Module[
  {weights = RepWeights[scGroupType[G], n, rep]},
  If[!ListQ[weights], Return[weights]];
  If[!AllTrue[Flatten[weights . scInverseCartan[G]], IntegerQ],
    Return[scError["the representation ", rep, " of ", scGroupType[G], " is not a representation of ", G,
      ": its weights are not all in the root lattice (the centre acts on it); use the adjoint, or ",
      scGroupType[G], " instead of ", G]]];
  weights
];
RepWeights[G_, n_, rep_] := Module[{type = scGroupType[G], e = IdentityMatrix[n], zero = ConstantArray[0, n],
  pmpm, pm, wrong, i, j, s1, s2, s},
  pmpm = Flatten[Table[s1*e[[i]] + s2*e[[j]], {i, 1, n}, {j, i + 1, n}, {s1, {1, -1}}, {s2, {1, -1}}], 3];
  pm = Flatten[Table[s*e[[i]], {i, 1, n}, {s, {1, -1}}], 1];
  wrong := scError["the representation ", rep, " of ", G,
    " is not known: give a named representation (\"F\", \"Fbar\", \"Adj\", \"S\", \"A\", ...), " <>
    "{\"Dynkin\", labels}, {\"Weights\", weights}, {\"Young\", lambda} for SO(N) or {\"Q\", q} for " <>
    "U(1) and SO(2)"];
  (* An exceptional group has a fixed rank *)
  If[!scExceptionalRankQ[G, n], Return[$Failed]];
  (* The general forms, for every group: explicit weights, Dynkin labels (computed by LieART, with the power
     of the determinant for U(n)), and the conjugate of one of these (the weights with the opposite sign) *)
  Switch[rep,
    {"Weights", _List}, Return[scExplicitWeights[G, n, rep[[2]]]],
    {"Dynkin", _List}, Return[scDynkinWeights[G, n, rep[[2]], 0]],
    {"Dynkin", _List, _}, Return[scDynkinWeights[G, n, rep[[2]], rep[[3]]]],
    {"Conjugate", _}, Return[-RepWeights[G, n, rep[[2]]]],
    {"Young", _List} | {"Young", _List, _}, Return[scYoungWeights[G, n, rep]],
    {"Q", _}, Return[scChargeWeights[G, n, rep[[2]]]]
  ];
  (* The named representations: one Switch per type of group, then one case per representation *)
  Switch[type,
    (* U(n), SU(n): the adjoint of SU(n) is the one of U(n) without one of its n zero weights (Rest drops the
       first, e_1 - e_1); the constraint z[1]...z[n] = 1 of SU(n) is imposed by SingleFluxIndExpand *)
    "U" | "SU", Switch[rep,
      "F", e,
      "Fbar", -e,
      "Adj", If[type == "SU", Rest, Identity][Flatten[Table[e[[i]] - e[[j]], {i, 1, n}, {j, 1, n}], 1]],
      "S", Flatten[Table[e[[i]] + e[[j]], {i, 1, n}, {j, i, n}], 1],
      "Sbar", -Flatten[Table[e[[i]] + e[[j]], {i, 1, n}, {j, i, n}], 1],
      "A", Flatten[Table[e[[i]] + e[[j]], {i, 1, n}, {j, i + 1, n}], 1],
      "Abar", -Flatten[Table[e[[i]] + e[[j]], {i, 1, n}, {j, i + 1, n}], 1],
      _, wrong],
    (* USp(2n): the adjoint is the symmetric *)
    "USp", Switch[rep,
      "F" | "Fbar", pm,
      "Adj" | "S", Join[pmpm, 2*pm, ConstantArray[zero, n]],
      "A", Join[pmpm, ConstantArray[zero, n - 1]],
      _, wrong],
    (* SO(2n): the adjoint is the antisymmetric *)
    "SOeven", Switch[rep,
      "F" | "Fbar", pm,
      "Adj" | "A", Join[pmpm, ConstantArray[zero, n]],
      "S", Join[pmpm, 2*pm, ConstantArray[zero, n - 1]],
      _, wrong],
    (* SO(2n+1): as SO(2n), plus the weights from the zero weight of the vector *)
    "SOodd", Switch[rep,
      "F" | "Fbar", Join[pm, {zero}],
      "Adj" | "A", Join[pmpm, pm, ConstantArray[zero, n]],
      "S", Join[pmpm, 2*pm, pm, ConstantArray[zero, n]],
      _, wrong],
    (* G2, F4, E6, E7, E8: the fundamental is the 7, the 26, the 27, the 56, the 248 (the adjoint, the
       smallest representation of E8), and the adjoint the 14, the 52, the 78, the 133, the 248
       (scExceptionalWeights); "Fbar" has the opposite weights for E6, whose 27 is complex, and the same
       weights for the others *)
    "G2" | "F4" | "E6" | "E7" | "E8", Switch[rep,
      "F", scExceptionalWeights[G, "F"],
      "Fbar", If[scComplexQ[G], -scExceptionalWeights[G, "F"], scExceptionalWeights[G, "F"]],
      "Adj", scExceptionalWeights[G, "Adj"],
      _, wrong],
    _, scError["the group name ", G, " is not known: use one of ", StringRiffle[scGroupNames, ", "]]
  ]
];

(* The charge q, {"Q", q}. A charge is defined under an abelian factor: on U(1) the weight is q; on U(n) and
   SU(n) with n >= 2 the weights q e_i are a representation only for |q| <= 1 (the fundamental, its conjugate,
   n singlets), since the representation of highest weight q e_1 is the symmetric power; on SO(2) it is the
   doublet of charges +q and -q, {"Young", {|q|}}, which also has the twisted sector of O(2). A charge q on a
   non-abelian node would be a non-simply-laced edge of the quiver, which has no Lagrangian: the index is not
   defined, and the computation stops (scChargeError). *)
scChargeError[G_, n_, q_] := scError["the charge {\"Q\", ", q, "} of ", G, " of rank ", n, " is not a " <>
  "representation: a charge is defined under an abelian factor, U(1) or SO(2). A link of charge q on a " <>
  "non-abelian node is a non-simply-laced edge, which has no Lagrangian, so its index is not defined. Put " <>
  "the charge on a U(1) or SO(2) factor of the field, and give the non-abelian factor a representation " <>
  "(\"F\", ...; for U(n) the fundamental times a power of the determinant is " <>
  "{\"Dynkin\", {1, 0, ...}, det})"];
scChargeWeights[G_, n_, q_] := Switch[scGroupType[G],
  "U" | "SU", If[n == 1 || (NumericQ[q] && Abs[q] <= 1), q*IdentityMatrix[n], scChargeError[G, n, q]],
  "SOeven", If[n == 1, scYoungWeights[G, n, {"Young", {Abs[q]}}], scChargeError[G, n, q]],
  _, scChargeError[G, n, q]
];

(* The conjugate representation, used by HyperRep. A representation given by its weights or its Dynkin labels
   becomes {"Conjugate", rep}, whose weights RepWeights gives with the opposite sign, for every group (a
   spinor of SO(4k+2) is complex too); the conjugate of {"Conjugate", rep} is rep. For the named
   representations: for U, SU and E6 every one is exchanged with its conjugate (a charge q with -q); those of
   USp, SO, G2, F4, E7 and E8 are real or pseudoreal, so they are their own conjugate. *)
scConjugateRep[G_, rep : {"Weights" | "Dynkin", ___}] := {"Conjugate", rep};
scConjugateRep[G_, {"Conjugate", rep_}] := rep;
scConjugateRep[G_, rep_] := If[scComplexQ[G],
  Switch[rep, "F", "Fbar", "Fbar", "F", "S", "Sbar", "Sbar", "S", "A", "Abar", "Abar", "A", {"Q", _},
    {"Q", -rep[[2]]}, _, rep],
  rep];


(* ::Subsection:: *)
(*Exceptional groups*)


(* An exceptional group is described by its Cartan matrix, in the convention of LieART:
     cartan[[i, j]] = <alpha_i, alpha_j^vee> = 2 (alpha_i, alpha_j)/(alpha_j, alpha_j),
   so that row i holds the Dynkin labels of the simple root alpha_i. For G2 the first simple root is the short
   one, as in LieART, whose representation {1, 0} is the 7 and {0, 1} the 14.
   The bases of the package for these groups:
     weights   in the basis of the fundamental weights: a weight is the list of its Dynkin labels, as LieART
               gives them, and its fugacity is z[1]^lambda_1 ... z[n]^lambda_n;
     fluxes    in the basis of the fundamental coweights: a flux m is the list of its Dynkin labels c_j =
               alpha_j(m), so a flux is dominant when its entries are >= 0 (as for USp, whose fluxes are
               non-negative too);
     pairing   the flux seen by a weight lambda is lambda(m) = lambda . Inverse[cartan] . c (scWeightFlux;
               for the classical groups lambda . m);
     lattice   G2, F4, E6, E7, E8 are simply connected, so a flux lies in the coroot lattice: m = Sum n_j
               alpha_j^vee with integer n = Inverse[cartan] . c (scCorootLatticeQ), and then every weight
               sees an integer flux. For G2, F4 and E8, whose Cartan matrices have determinant 1, every list
               of integers is a flux; for E6 and E7 (determinants 3 and 2) only one list in 3, in 2, is;
     quotients E6/Z3 and E7/Z2 have the same data, and the "Quotient" order 3 and 2. Their fluxes are all the
               lists of integers, the coweight lattice (scFluxLatticeQ); the class of a flux in the coweight
               lattice modulo the coroot lattice, Z3 or Z2 (scExceptionalClass), is its charge under the
               magnetic symmetry, whose fugacity w enters the classical term as w^class (scMagneticFactor).
               The matter must have its weights in the root lattice, so that it is a representation of the
               quotient (RepWeights stops otherwise), and the Chern-Simons level must be a multiple of 3 and
               of 2 (ClassicalTerm stops otherwise), so that the bare monopoles have charges in the root
               lattice.
   The data of every group:
     "Rank"          the rank
     "Cartan"        the Cartan matrix
     "RootLengths"   (alpha_i, alpha_i) for the simple roots, the long roots having length^2 2 (the
                     normalisation of the Chern-Simons level in ClassicalTerm)
     "F"             {highest weight, dimension} of the fundamental, the smallest representation: the 7 of
                     G2, the 26 of F4 (alpha_3, alpha_4 short, as in LieART), the 27 of E6, the 56 of E7 and
                     the adjoint 248 of E8 (for E6, E7, E8 alpha_1, ..., alpha_(n-1) form a chain and alpha_n
                     is attached to alpha_3, as in LieART) *)
scExceptionalData = <|
  "G2" -> <|"Rank" -> 2, "Cartan" -> {{2, -1}, {-3, 2}}, "RootLengths" -> {2/3, 2}, "F" -> {{1, 0}, 7}|>,
  "F4" -> <|"Rank" -> 4, "Cartan" -> {{2, -1, 0, 0}, {-1, 2, -2, 0}, {0, -1, 2, -1}, {0, 0, -1, 2}},
    "RootLengths" -> {2, 2, 1, 1}, "F" -> {{0, 0, 0, 1}, 26}|>,
  "E6" -> <|"Rank" -> 6, "Cartan" -> {{2, -1, 0, 0, 0, 0}, {-1, 2, -1, 0, 0, 0}, {0, -1, 2, -1, 0, -1},
    {0, 0, -1, 2, -1, 0}, {0, 0, 0, -1, 2, 0}, {0, 0, -1, 0, 0, 2}},
    "RootLengths" -> ConstantArray[2, 6], "F" -> {{1, 0, 0, 0, 0, 0}, 27}|>,
  "E7" -> <|"Rank" -> 7, "Cartan" -> {{2, -1, 0, 0, 0, 0, 0}, {-1, 2, -1, 0, 0, 0, 0},
    {0, -1, 2, -1, 0, 0, -1}, {0, 0, -1, 2, -1, 0, 0}, {0, 0, 0, -1, 2, -1, 0}, {0, 0, 0, 0, -1, 2, 0},
    {0, 0, -1, 0, 0, 0, 2}}, "RootLengths" -> ConstantArray[2, 7], "F" -> {{0, 0, 0, 0, 0, 1, 0}, 56}|>,
  "E8" -> <|"Rank" -> 8, "Cartan" -> {{2, -1, 0, 0, 0, 0, 0, 0}, {-1, 2, -1, 0, 0, 0, 0, 0},
    {0, -1, 2, -1, 0, 0, 0, -1}, {0, 0, -1, 2, -1, 0, 0, 0}, {0, 0, 0, -1, 2, -1, 0, 0},
    {0, 0, 0, 0, -1, 2, -1, 0}, {0, 0, 0, 0, 0, -1, 2, 0}, {0, 0, -1, 0, 0, 0, 0, 2}},
    "RootLengths" -> ConstantArray[2, 8], "F" -> {{0, 0, 0, 0, 0, 0, 1, 0}, 248}|>
|>;
scExceptionalData = Join[scExceptionalData, <|
  "E6/Z3" -> Append[scExceptionalData["E6"], "Quotient" -> 3],
  "E7/Z2" -> Append[scExceptionalData["E7"], "Quotient" -> 2]|>];
scExceptionalQ[G_] := StringQ[G] && KeyExistsQ[scExceptionalData, G];

(* The order of the quotient by the centre: 3 for E6/Z3, 2 for E7/Z2, 1 for the simply connected groups and
   for the classical groups *)
scQuotientOrder[G_] := If[scExceptionalQ[G] && KeyExistsQ[scExceptionalData[G], "Quotient"],
  scExceptionalData[G]["Quotient"], 1];

(* The rank of an exceptional group is fixed: True for a classical group or the right rank, an error otherwise
   *)
scExceptionalRankQ[G_, n_] := Which[
  !scExceptionalQ[G] || n === scExceptionalData[G]["Rank"], True,
  True, scError["the group ", G, " has rank ", scExceptionalData[G]["Rank"], ", not ", n, ": give the rank ",
    scExceptionalData[G]["Rank"]]; False
];

(* The inverse of the Cartan matrix: the row of a weight times it gives the weight in the basis of the simple
   roots, and the pairing of a weight with a flux (scWeightFlux) *)
scInverseCartan[G_] := scInverseCartan[G] = Inverse[scExceptionalData[G]["Cartan"]];

(* The flux lambda(m) seen by the weight lambda in the flux sector M of the group G: lambda . M for the
   classical groups, lambda . Inverse[cartan] . M for an exceptional group *)
scWeightFlux[G_, weight_, M_] := If[scExceptionalQ[G], weight . scInverseCartan[G] . M, weight . M];

(* Whether the flux c (Dynkin labels) of an exceptional group lies in its coroot lattice, the flux lattice of
   the simply connected group: Inverse[cartan] . c is a list of integers *)
scCorootLatticeQ[G_, c_] := AllTrue[scInverseCartan[G] . c, IntegerQ];

(* Whether c is a flux of the exceptional group G: in the coroot lattice for a simply connected group, any
   list of integers (the coweight lattice) for a quotient *)
scFluxLatticeQ[G_, c_] := If[scQuotientOrder[G] > 1, VectorQ[c, IntegerQ], scCorootLatticeQ[G, c]];

(* The class of the flux c of a quotient in the coweight lattice modulo the coroot lattice, an integer in
   0..N-1 for Z_N: N times the flux seen by the highest weight of "F" (the 27 or the 56, which generates the
   weight lattice modulo the root lattice), modulo N. It is 0 exactly for the fluxes of the simply connected
   group. *)
scExceptionalClass[G_, c_] := With[{N = scQuotientOrder[G]},
  Mod[N*scExceptionalData[G]["F"][[1]] . scInverseCartan[G] . c, N]];

(* The magnetic factor of the classical term: w^class for a quotient, so that w = 0 keeps only the fluxes of
   the simply connected group and a symbol keeps the fugacity of the magnetic Z_N; 1 for the other groups *)
scMagneticFactor[G_, M_, w_] := If[scQuotientOrder[G] > 1,
  With[{q = scExceptionalClass[G, M]}, If[q == 0, 1, w^q]], 1];

(* The Weyl orbit of a weight given by its Dynkin labels: the weights reached by the simple reflections s_i,
   which subtract from a weight its i-th label times the simple root alpha_i (row i of the Cartan matrix),
   until no new weight appears *)
scWeylOrbit[cartan_, weight_] := Module[{orbit = {weight}, new = {weight}, i},
  While[new =!= {},
    new = Complement[Union @@ Table[Map[# - #[[i]]*cartan[[i]] &, new], {i, 1, Length[cartan]}], orbit];
    orbit = Union[orbit, new]
  ];
  orbit
];

(* The roots, the Weyl orbits of the simple roots (for G2: the 6 short and the 6 long roots; 48 for F4, 240
   for E8), and the positive roots, those whose coordinates in the basis of the simple roots (the row times
   Inverse[cartan]) are >= 0. Both are stored. *)
scExceptionalRoots[G_] := scExceptionalRoots[G] = With[{cartan = scExceptionalData[G]["Cartan"]},
  Union @@ Map[scWeylOrbit[cartan, #] &, cartan]];
scExceptionalPositiveRoots[G_] := scExceptionalPositiveRoots[G] = Select[scExceptionalRoots[G],
  AllTrue[# . scInverseCartan[G], NonNegative] &];

(* The coroot of the root alpha as the vector k with v . k = <v, alpha^vee> = 2 (v, alpha)/(alpha, alpha) for
   a weight v in Dynkin labels: (v, alpha) = Sum_j v_j a_j (alpha_j, alpha_j)/2, a being alpha in the basis of
   the simple roots *)
scCorootVector[G_, alpha_] := With[
  {weighted = (alpha . scInverseCartan[G])*scExceptionalData[G]["RootLengths"]},
  2*weighted/(alpha . weighted)];

(* The dominant weight of the Weyl orbit of a weight in Dynkin labels: a simple reflection s_i where the i-th
   label is negative, until all are >= 0 *)
scDominantWeight[G_, weight_] := Module[{v = weight, cartan = scExceptionalData[G]["Cartan"], i},
  While[(i = SelectFirst[Range[Length[v]], v[[#]] < 0 &, None]) =!= None, v = v - v[[i]]*cartan[[i]]];
  v
];

(* The Frobenius-Schur indicator of the irreducible representation with highest weight lambda: 0 when it is
   not its own conjugate, whose highest weight is the dominant weight of the orbit of -lambda (for E6 the
   diagram symmetry exchanges the 27 and the 27bar; the other exceptional groups have -1 in their Weyl group);
   otherwise (-1)^<lambda, 2 rho^vee>, 2 rho^vee being the sum of the positive coroots: +1 for a real
   representation, -1 for a pseudoreal one (the 56 and the 912 of E7). Every representation of G2, F4 and E8
   is real. *)
scExceptionalReality[G_, lambda_] := If[scDominantWeight[G, -lambda] =!= lambda, 0,
  (-1)^(lambda . Total[Map[scCorootVector[G, #] &, scExceptionalPositiveRoots[G]]])];

(* The named representations of an exceptional group, with their multiplicities:
     "F"     the Weyl orbit of the highest weight, and the zero weight as many times as needed to reach the
             dimension (for the 7 of G2: the 6 short roots and one zero weight; for the 26 of F4: the 24
             short roots and two zero weights; for the 248 of E8: the adjoint)
     "Adj"   the roots and rank zero weights
   Both are stored. *)
scExceptionalWeights[G_, "F"] := scExceptionalWeights[G, "F"] = With[{data = scExceptionalData[G]},
  Module[{orbit = scWeylOrbit[data["Cartan"], data["F"][[1]]]},
    Join[orbit, ConstantArray[ConstantArray[0, data["Rank"]], data["F"][[2]] - Length[orbit]]]]];
scExceptionalWeights[G_, "Adj"] := scExceptionalWeights[G, "Adj"] = Join[scExceptionalRoots[G],
  ConstantArray[ConstantArray[0, scExceptionalData[G]["Rank"]], scExceptionalData[G]["Rank"]]];

(* The order of the Weyl group of the root system with positive roots "positive", from their heights (the sum
   of their coordinates in the basis of the simple roots). If n_k positive roots have height k, the exponents
   of the Weyl group form the partition dual to n_1 >= n_2 >= ... (Kostant), so the exponent e appears n_e -
   n_(e+1) times, and the order is the product of e + 1 over the exponents. It holds for a root system with
   several components too, whose exponents are those of its components, and it needs no list of the elements
   of the group (696729600 for E8). For G2: n = {2, 1, 1, 1, 1}, exponents 1 and 5, order 2 * 6 = 12. *)
scWeylOrderOfRoots[G_, positive_List] := Module[{heights, highest, k},
  heights = Map[Total[# . scInverseCartan[G]] &, positive];
  highest = Max[Append[heights, 0]];
  Times @@ Table[(k + 1)^(Count[heights, k] - Count[heights, k + 1]), {k, 1, highest}]
];

(* The dominant flux of the Weyl orbit of the flux M (Dynkin labels): while an entry c_i is negative, the
   simple reflection s_i(m) = m - alpha_i(m) alpha_i^vee subtracts c_i times column i of the Cartan matrix *)
scDominantFlux[G_, M_] := Module[{c = M, cartan = scExceptionalData[G]["Cartan"], i},
  While[(i = SelectFirst[Range[Length[c]], c[[#]] < 0 &, None]) =!= None,
    c = c - c[[i]]*cartan[[All, i]]];
  c
];

(* The order of the Weyl group of the subgroup left unbroken by the dominant flux M: the positive roots alpha
   with alpha(M) = 0 are those of the simple roots alpha_i with c_i = 0, a root system of its own. For M = 0
   it is the order of the Weyl group of G (12 for G2, 1152 for F4, 696729600 for E8). *)
scExceptionalWeylOrder[G_, M_] := scWeylOrderOfRoots[G,
  Select[scExceptionalPositiveRoots[G], scWeightFlux[G, #, M] == 0 &]];

(* The residue of an exceptional gauge node by the Weyl character formula, instead of the constant term with
   the Haar measure, which has a factor 1 - z^alpha per root (240 for E8) and is not expanded. In the
   flux sector M the unbroken roots are the roots Delta_M with alpha(M) = 0, with Weyl group W_M, and the rest
   of the integrand g is invariant under W_M. The Weyl integration formula and the denominator formula
     (1/|W|) CT[Prod_(Delta_M) (1 - z^alpha) g] = (1/Mult) CT[Prod_(Delta_M^+) (1 - z^alpha) g],
     Prod_(Delta_M^+) (1 - z^alpha) = Sum_(w in W_M) sign(w) z^(rho_M - w rho_M),
   with Mult = |W|/|W_M| and rho_M half the sum of the positive roots Delta_M^+, give the residue as a sum
   over the monomials g_mu z^mu of g: Sum_mu g_mu s(mu), with s(mu) = sign(w) if mu + rho_M = w rho_M for
   some w in W_M, and 0 otherwise. Inside SingleFluxIndExpand the vector multiplet of an exceptional node is
   1/Mult times the factors of the broken roots (Vec, which records {G, z, M} in scWeylRecord), and this
   function takes the sum.
     positive   Delta_M^+, the positive roots with alpha(M) = 0 (M need not be dominant)
     coroots    the vectors k_alpha with v . k_alpha = <v, alpha^vee> (scCorootVector)
     norm       the inner product of two weights in Dynkin labels, (omega_i, omega_j) =
                Inverse[cartan][[j, i]] (alpha_i, alpha_i)/2: s(mu) = 0 unless the length of mu + rho_M is
                the one of rho_M, which discards most monomials at once
     sign       s(mu): v = mu + rho_M is reflected, s_alpha(v) = v - <v, alpha^vee> alpha, by a positive root
                with <v, alpha^vee> < 0 while there is one (each reflection changes the sign, and v grows in
                the order of Delta_M^+, so the loop ends); then s(mu) is the sign if v = rho_M, 0 otherwise
   The terms of the expanded expression are grouped by their exponents of z[1], ..., z[n], so that s is
   computed once per exponent. *)
scWeylResidue[expr_, G_, z_, M_] := Module[{rank = scExceptionalData[G]["Rank"], lengths, zs, positive, rhoM,
  coroots, norm, target, sign, terms, groups, a},
  lengths = scExceptionalData[G]["RootLengths"];
  zs = Table[z[a], {a, 1, rank}];
  positive = Select[scExceptionalPositiveRoots[G], scWeightFlux[G, #, M] == 0 &];
  rhoM = If[positive === {}, ConstantArray[0, rank], Total[positive]/2];
  coroots = Map[scCorootVector[G, #] &, positive];
  norm = DiagonalMatrix[lengths/2] . Transpose[scInverseCartan[G]];
  target = rhoM . norm . rhoM;
  sign = Function[mu, Module[{v = mu + rhoM, s = 1, j},
    If[v . norm . v != target, 0,
      While[(j = SelectFirst[Range[Length[positive]], v . coroots[[#]] < 0 &, None]) =!= None,
        v = v - (v . coroots[[j]])*positive[[j]]; s = -s];
      If[v == rhoM, s, 0]]]];
  terms = Expand[expr];
  If[terms === 0, Return[0]];
  terms = If[Head[terms] === Plus, List @@ terms, {terms}];
  groups = GroupBy[terms, Exponent[#, zs] &, Total];
  Total[KeyValueMap[Function[{mu, sum}, sign[mu]*(sum /. Thread[zs -> 1])], groups]]
];


(* ::Subsection:: *)
(*Representations given by their weights or their Dynkin labels*)


(* A representation given by its weights: a list of vectors of length n (the rank of the group), in the basis
   e_i of RepWeights; their entries may be half-integers (the spinors of SO). The list is returned as it is.
   *)
scExplicitWeights[G_, n_, weights_List] := If[
  MatrixQ[weights, NumericQ] && Length[First[weights]] == n,
  weights,
  scError["the weights of {\"Weights\", weights} for ", G, " of rank ", n,
    " must be a list of vectors of length ", n, ": give one list of ", n, " numbers per weight"]
];

(* LieART is loaded the first time a representation is given by Dynkin labels, on every kernel that needs it
   (the parallel kernels load it on their own). It must not change the session, and it would in two ways:
     - it writes CommonDefaultFormatTypes -> {"Output" -> TraditionalForm} on the notebook, which turns every
     output of the notebook to TraditionalForm, with its fonts;
     - it puts its context first on $ContextPath, where its symbols C and D (the series of algebras) would
     hide System`C and System`D.
   So LieART never sees a front end: its loading, the search of its context and every call to its functions
   run inside scWithoutFrontEnd, where $FrontEnd is Null, $Notebooks is False, and SetOptions,
   FrontEndExecute, FrontEndTokenExecute and Print have no definition (inside the Block they do nothing).
   LieART cannot reach the notebook in any way, neither at once nor through a request that the front end would
   execute later, and a loading started by the first use of one of its symbols happens inside the protection
   too. $ContextPath is restored after the loading, and the functions of LieART are called by their full
   names, built by scLieART. As a last protection, scRemoveLieARTFormat removes the setting of LieART from the
   notebook after every call, and when SCIndex3d is loaded (a notebook saved after an earlier loading of
   LieART may keep it).
   scLieARTContext finds the context of LieART: the first of the known ones where WeightSystem has a
   definition (LieART`LieART` for LieART 2.1, LieART` before). *)
SetAttributes[scWithoutFrontEnd, HoldAll];
scWithoutFrontEnd[expr_] := Block[
  {$FrontEnd = Null, $Notebooks = False, SetOptions, FrontEndExecute, FrontEndTokenExecute, Print},
  expr
];
scRemoveLieARTFormat[] := If[$Notebooks === True,
  With[{notebook = Quiet[EvaluationNotebook[]]},
    If[Head[notebook] === NotebookObject && MatchQ[Lookup[Options[notebook], CommonDefaultFormatTypes, None],
      {"Output" -> TraditionalForm}],
      SetOptions[notebook, CommonDefaultFormatTypes -> Inherited]]]];
scLieARTContext[] := scWithoutFrontEnd[SelectFirst[{"LieART`LieART`", "LieART`"},
  Names[# <> "WeightSystem"] =!= {} && DownValues[Evaluate[Symbol[# <> "WeightSystem"]]] =!= {} &, None]];
scLoadLieART[] := Module[{context = scLieARTContext[], path},
  If[context =!= None, Return[context]];
  (* The loading, without a front end, and the context path as it was *)
  path = $ContextPath;
  scWithoutFrontEnd[Quiet[Needs["LieART`"]]];
  $ContextPath = path;
  scRemoveLieARTFormat[];
  context = scLieARTContext[];
  If[context === None, scError["the representations given by Dynkin labels need LieART, which could not " <>
    "be loaded: install LieART (Needs[\"LieART`\"] must find it), or give the representation with " <>
    "{\"Weights\", weights}"]];
  context
];
(* A symbol of LieART. LieART names the series of the classical algebras A, B, C, D: C and D are the symbols
   System`C and System`D, which exist before LieART is loaded, so LieART uses them; the other names are in the
   context of LieART *)
scLieART[name_String] := With[{context = scLoadLieART[]},
  If[MemberQ[{"C", "D"}, name], Symbol["System`" <> name], Symbol[context <> name]]];

(* The weights of the representation of Dynkin labels "labels" of the group G of rank n, in the basis e_i of
   RepWeights, with their multiplicity. The result is stored (the second definition is a memo), so LieART
   computes every representation once per kernel.
     class, rank   the series of the algebra of G (A for U and SU, C for USp, B for SO(2n+1), D for SO(2n))
     and its rank, which is the number of Dynkin labels; for an exceptional group, the algebra of LieART with
     its name (G2, F4, E6, E7, E8)
     weights       the weight system of the irreducible representation, computed by LieART without a front end
     (WeightSystem lists every weight as many times as its multiplicity), in the orthogonal basis of LieART,
     which is the basis e_i for B, C and D; for an exceptional group, as Dynkin labels (the basis of
     RepWeights for these groups), after checking that the Cartan matrix of LieART is the one of the package
   For U(n) and SU(n) LieART gives the weights in the traceless plane of R^n: adding (number of boxes)/n times
   (1, ..., 1) turns them into the weights of the Young diagram, which are integers. For SU(n) the shift
   changes nothing, because z[1]...z[n] = 1 and the fluxes sum to zero; for U(n) the representation is the
   Young diagram times the power "det" of the determinant, which adds det to every entry. U(1) has no Dynkin
   label: its weight is {det}, the charge. *)
scDynkinWeights[G_, n_, labels_List, det_] := scDynkinWeights[G, n, labels, det] = Module[
  {type = scGroupType[G], class, rank, weights, boxes, k, irrep},
  {class, rank} = Switch[type, "U" | "SU", {"A", n - 1}, "USp", {"C", n}, "SOodd", {"B", n}, "SOeven",
    {"D", n}, "G2" | "F4" | "E6" | "E7" | "E8", {type, scExceptionalData[G]["Rank"]},
    _, {None, None}];
  If[!scExceptionalRankQ[G, n], Return[$Failed]];
  (* The checks: a group with Dynkin labels, as many labels as the rank, non-negative integers, an integer
     power of the determinant for U only *)
  Which[
    class === None, Return[scError["the group name ", G, " is not known: use one of ",
      StringRiffle[scGroupNames, ", "]]],
    type == "SOeven" && n < 2,
      Return[scError["SO(2) has no Dynkin labels: give its representations with {\"Weights\", ...}"]],
    Length[labels] != rank || !AllTrue[labels, IntegerQ[#] && # >= 0 &],
    Return[scError["the Dynkin labels ", labels, " do not fit ", G, " of rank ", n, ": give ", rank,
      " non-negative integers"]],
    !IntegerQ[det] || (det != 0 && type != "U"),
    Return[scError["the power of the determinant in {\"Dynkin\", labels, det} exists only for U(n), and " <>
      "is an integer: remove it, or use the group \"U\" with an integer power"]]
  ];
  (* U(1) and SU(1): no labels *)
  If[rank == 0, Return[{{If[type == "U", det, 0]}}]];
  (* The weight system from LieART, without a front end: in its orthogonal basis for a classical group, as
     Dynkin labels for an exceptional one; then the setting of LieART is removed from the notebook if it got
     there anyway *)
  weights = scWithoutFrontEnd[
    irrep = scLieART["Irrep"][scLieART[class]] @@ labels;
    If[scExceptionalQ[G],
      List @@@ scLieART["WeightSystem"][irrep],
      List @@@ scLieART["OrthogonalBasis"][scLieART["WeightSystem"][irrep]]]];
  If[scExceptionalQ[G] && scWithoutFrontEnd[scLieART["CartanMatrix"][scLieART[class]]] =!=
    scExceptionalData[G]["Cartan"],
    Return[scError["the Cartan matrix of ", G, " in LieART is not the one of the package, ",
      scExceptionalData[G]["Cartan"], ": the Dynkin labels would not match; check the version of LieART"]]];
  scRemoveLieARTFormat[];
  (* U(n), SU(n): the weights of the Young diagram, times the power of the determinant *)
  If[class == "A",
    boxes = Sum[k*labels[[k]], {k, 1, rank}];
    weights = Map[# + boxes/n + det &, weights]
  ];
  weights
];


(* ::Section:: *)
(*3. Building blocks of the index*)


(* ::Subsection:: *)
(*Chiral multiplet*)


(* The one-loop contribution of one chiral multiplet with fugacity z (the product of the gauge, flavour and
   axial fugacities of one weight), flux M (the flux seen by that weight) and R-charge R: the prefactor (z
   x^(R-1))^(-|M|/2) times a ratio of q-Pochhammer symbols in x^2. Every matter block is a product of Chir. *)
Chir[z_, M_, R_, x_] := (z*x^(R - 1))^(-Abs[M]/2)*((QPochhammer[(-1)^M*z^(-1)*x^(2 - R + Abs[M]),
  x^2])/(QPochhammer[(-1)^M*z*x^(R + Abs[M]), x^2]));


(* ::Subsection:: *)
(*Fields given by their representation*)


(* A factor of a field is written Rep[G, n, z, M, rep]; inside the code it is the list {G, n, z, M, rep}. A
   list is also accepted as input and left as it is. *)
scFactor[Rep[args___]] := {args};
scFactor[factor_List] := factor;

(* The terms of a factor: one pair {monomial, flux} per weight rho of its representation, with monomial
   z[1]^rho_1 ... z[n]^rho_n and flux rho.M (rho . Inverse[cartan] . M for an exceptional group,
   scWeightFlux). A field is a product of Chir over the combinations of these terms.
   In the twisted sector of O(N) (chi = -1) the terms are the eigenvalues of the holonomy instead of weights:
     vector of O(2n)^-     z_i^(+-1) with flux +-M_i for i < n, and +1, -1 with flux 0 (the n-th Cartan is
     fixed)
     vector of O(2n+1)^-   z_i^(+-1) with flux +-M_i for every i, and -1 with flux 0
     adjoint               the antisymmetric square of the vector: the products of the pairs of its terms
     other tensor reps     the eigenvalues given by the character of the representation (scTwistedTerms) *)
scFactorTerms[{G_, n_, z_, M_, rep_}] := Module[{vector, i, s},
  (* chi = +1 (every group but the twisted O(N)): monomial and flux of every weight *)
  If[scGroupChi[G] == 1,
    Return[Map[{Product[z[i]^#[[i]], {i, 1, n}], scWeightFlux[G, #, M]} &, RepWeights[G, n, rep]]]
  ];
  (* chi = -1: the vector and the adjoint are written directly; every other representation is a tensor
     representation of O(N), whose terms come from its character (scTwistedTerms) *)
  If[!MemberQ[{"F", "Fbar", "Adj", "A"}, rep], Return[scTwistedTerms[{G, n, z, M, rep}]]];
  vector = If[scGroupType[G] == "SOeven",
    Join[Flatten[Table[{z[i]^s, s*M[[i]]}, {i, 1, n - 1}, {s, {1, -1}}], 1], {{1, 0}, {-1, 0}}],
    Join[Flatten[Table[{z[i]^s, s*M[[i]]}, {i, 1, n}, {s, {1, -1}}], 1], {{-1, 0}}]
  ];
  (* The vector, or the products of the pairs of its terms for the adjoint *)
  Switch[rep,
    "F" | "Fbar", vector,
    "Adj" | "A", Map[{#[[1, 1]]*#[[2, 1]], #[[1, 2]] + #[[2, 2]]} &, Subsets[vector, {2}]]
  ]
];

(* The sign of a chiral in a tensor representation of O(N)^- other than the vector. Its terms with a negative
   eigenvalue, -z^a with flux phi, come in pairs (-z^a, phi), (-z^-a, -phi), since the representation is real;
   the prefactor (-z^a)^(-|phi|/2) of each of them gives (-1)^(-|phi|/2) once PowerExpand is applied. The
   sign (-1)^((1/2) Sum |phi|) over these terms cancels these factors, so that the bare monopole has the sign
   +1 for every representation: the eigenvalues of a pair are combined before the power is taken. For the
   adjoint it is (-1)^(m_1+...+m_n), or (-1)^(m_1+...+m_(n-1)) for O(2n)^- whose n-th flux is fixed; for the
   vector the negative eigenvalues have flux 0, and there is no sign. scOMinusTwistedQ tells the factors that
   need it, scOMinusSignExponent gives the exponent of -1, scOMinusSign the sign *)
scOMinusTwistedQ[{G_, n_, z_, M_, rep_}] := scGroupChi[G] == -1 && !MemberQ[{"F", "Fbar"}, rep];
scOMinusSignExponent[{G_, n_, z_, M_, rep_}] := (1/2)*Total[Map[Abs[#[[2]]] &,
  Select[scFactorTerms[{G, n, z, M, rep}], TrueQ[(#[[1]] /. z[_] -> 1) < 0] &]]];
scOMinusSign[factor_List] := (-1)^scOMinusSignExponent[factor];

(* The tensor representations of O(N) (Koike, Terada; the references are in MANUAL.md). The irreducible
   representation of Young diagram lambda, with at most N/2 rows, has the character
     o_lambda = Det[h_(lambda_i - i + j) - h_(lambda_i - i - j)],  i, j = 1 ... length of lambda,
   h_k being the complete symmetric polynomials of the eigenvalues of the group element, h_0 = 1 and h_k = 0
   for k < 0. scOrthogonalCharacter evaluates it on a list of eigenvalues. *)
scOrthogonalCharacter[lambda_List, eigenvalues_List] := Module[{lam = Select[lambda, # > 0 &], l, top, h, e,
  k, i, j, hk},
  l = Length[lam];
  If[l == 0, Return[1]];
  top = lam[[1]] + l;
  (* h_0 ... h_top, the coefficients of Product 1/(1 - e y) over the eigenvalues e *)
  h = Join[{1}, ConstantArray[0, top]];
  Do[h = Table[Expand[Sum[e^i*h[[k - i + 1]], {i, 0, k}]], {k, 0, top}], {e, eigenvalues}];
  hk[k_] := If[0 <= k <= top, h[[k + 1]], 0];
  Expand[Det[Table[hk[lam[[i]] - i + j] - hk[lam[[i]] - i - j], {i, 1, l}, {j, 1, l}]]]
];

(* The eigenvalues of a group element on the representation {lambda, det} of O(N), as rules {a, b, c}: c
   eigenvalues (-1)^b y^a, y^a = y_1^a_1 ... y_r^a_r. The element is a point of the Cartan torus of SO(N)
   (twisted False: eigenvalues y_i^(+-1), and 1 for N odd) or of the twisted sector (twisted True: for O(2n)
   y_i^(+-1) with i < n, 1 and -1; for O(2n+1) y_i^(+-1) and -1), where det = 1 multiplies the character by
   the determinant, -1. The character is a polynomial in the y_i and in the sign s, whose powers are taken
   mod 2; every coefficient is a multiplicity, so it is not negative. The result is stored. *)
scOrthogonalRules[type_String, n_Integer, lambda_List, det_Integer, twisted_] :=
  scOrthogonalRules[type, n, lambda, det, twisted] = Module[{r, y, s, eigenvalues, character, monomials,
    rules, i},
  r = If[type == "SOeven" && TrueQ[twisted], n - 1, n];
  eigenvalues = Join[Array[y, r], 1/Array[y, r],
    Which[!TrueQ[twisted], If[type == "SOodd", {1}, {}], type == "SOeven", {1, s}, True, {s}]];
  character = Expand[scOrthogonalCharacter[lambda, eigenvalues]*If[TrueQ[twisted], s^Mod[det, 2], 1]];
  (* Every monomial: its powers of the y_i, its power of s mod 2 and its coefficient; the monomials with the
     same powers are then summed *)
  monomials = If[Head[character] === Plus, List @@ character, {character}];
  rules = Map[{Table[Exponent[#, y[i]], {i, 1, r}], Mod[Exponent[#, s], 2],
    # /. Join[Thread[Array[y, r] -> 1], {s -> 1}]} &, monomials];
  rules = Map[{#[[1, 1]], #[[1, 2]], Total[#[[All, 3]]]} &, GatherBy[rules, #[[1 ;; 2]] &]];
  rules = Select[rules, #[[3]] =!= 0 &];
  If[AnyTrue[rules[[All, 3]], !IntegerQ[#] || # < 0 &],
    Return[scError["the character of the representation ", lambda, " of O(N) has a coefficient that is " <>
      "not a multiplicity"]]];
  rules
];

(* The Young diagram {lambda, det} of a representation of an so(N) factor, for the twisted sector: "F" (the
   vector, {1}), "Adj" or "A" (the antisymmetric, {1, 1}), "S" (the symmetric traceless, {2}), {"Young",
   lambda} and {"Young", lambda, det}, and the Dynkin labels of a tensor representation: for SO(2n+1) the
   last label even, for SO(2n) the last two equal (an irreducible representation of SO(2n) with lambda_n !=
   0 is not one of O(2n): the one of O(2n) with n rows restricts to the pair lambda_n, -lambda_n, and is given
   by {"Young", lambda}). Spinors and explicit weights have no twisted sector: the holonomy of O(N)^- is not
   determined by the weights. *)
scOrthogonalYoung[G_, n_, rep_] := Module[{type = scGroupType[G], a, lam, i},
  Switch[rep,
    "F" | "Fbar", {{1}, 0},
    "Adj" | "A", {{1, 1}, 0},
    "S", {{2}, 0},
    {"Conjugate", _}, scOrthogonalYoung[G, n, rep[[2]]],
    {"Q", _}, If[type == "SOeven" && n == 1, scOrthogonalYoung[G, n, {"Young", {Abs[rep[[2]]]}}],
      scChargeError[G, n, rep[[2]]]],
    {"Young", _List} | {"Young", _List, _}, Module[{lambda = rep[[2]],
      det = If[Length[rep] == 3, rep[[3]], 0]},
      If[!ListQ[lambda] || !AllTrue[lambda, IntegerQ[#] && # >= 0 &] || !OrderedQ[Reverse[lambda]] ||
        !IntegerQ[det],
        Return[scError["the Young diagram ", rep, " of ", G, " is not valid: give {\"Young\", {l1, l2, " <>
          "...}} with non-increasing non-negative integers, or {\"Young\", {l1, l2, ...}, det} with det " <>
          "an integer"]]];
      If[Count[lambda, _?Positive] > n,
        Return[scError["the Young diagram ", lambda, " has more than ", n, " rows: a tensor " <>
          "representation of ", G, " of rank ", n, " is given by a diagram with at most ", n, " rows, " <>
          "and {\"Young\", lambda, 1} multiplies it by the determinant"]]];
      {Select[lambda, # > 0 &], Mod[det, 2]}],
    {"Dynkin", _List}, (
      a = rep[[2]];
      Which[
        Length[a] != n || !AllTrue[a, IntegerQ[#] && # >= 0 &] || (type == "SOeven" && n < 2),
          Return[scError["the Dynkin labels ", a, " do not fit ", G, " of rank ", n, ": give ", n,
            " non-negative integers (SO(2) has none: use {\"Young\", {k}})"]],
        type == "SOodd" && OddQ[a[[n]]],
          Return[scError["the Dynkin labels ", a, " of ", G, " are those of a spinor, which is not a " <>
            "representation of O(N) and has no sector chi = -1"]],
        type == "SOeven" && OddQ[a[[n - 1]] + a[[n]]],
          Return[scError["the Dynkin labels ", a, " of ", G, " are those of a spinor, which is not a " <>
            "representation of O(N) and has no sector chi = -1"]],
        type == "SOeven" && a[[n - 1]] != a[[n]],
          Return[scError["the Dynkin labels ", a, " of ", G, " are those of an irreducible representation " <>
            "of SO(2n) that is not one of O(2n): give the representation of O(2n) as {\"Young\", lambda}, " <>
            "which restricts to the pair of SO(2n) with lambda_n and -lambda_n"]]];
      (* The highest weight in the basis e_i: lambda_i = a_i + ... + a_(n-1) + a_n/2 for SO(2n+1), and
         lambda_(n-1) = a_n, lambda_n = 0, lambda_i = lambda_(i+1) + a_i for SO(2n) *)
      lam = If[type == "SOodd", Table[Total[Take[a, {i, n - 1}]] + a[[n]]/2, {i, 1, n}],
        Append[Reverse[FoldList[Plus, a[[n]], Reverse[Take[a, n - 2]]]], 0]];
      {Select[lam, # > 0 &], 0}),
    _, scError["the representation ", rep, " of ", G, " has no sector chi = -1 here: give a tensor " <>
      "representation of O(N), \"F\", \"Adj\", \"S\", {\"Young\", lambda} or the Dynkin labels of a " <>
      "tensor representation (explicit weights do not determine the holonomy of O(N)^-, and spinors are " <>
      "not representations of O(N))"]
  ]
];

(* The terms {monomial, flux} of a factor of O(N)^- (chi = -1) in a tensor representation: the eigenvalues
   (-1)^b z^a of scOrthogonalRules, each with flux a.M, M being the flux without its fixed n-th entry for
   O(2n)^- *)
scTwistedTerms[{G_, n_, z_, M_, rep_}] := Module[{type = scGroupType[G], young, r, flux, i},
  young = scOrthogonalYoung[G, n, rep];
  r = If[type == "SOeven", n - 1, n];
  flux = Take[M, r];
  Flatten[Map[ConstantArray[{(-1)^#[[2]]*Product[z[i]^#[[1, i]], {i, 1, r}], #[[1]] . flux}, #[[3]]] &,
    scOrthogonalRules[type, n, young[[1]], young[[2]], True]], 1]
];

(* The weights of {"Young", lambda} and {"Young", lambda, det} for an so(N) factor (the determinant does not
   act on SO(N)): the exponents of the character on the Cartan torus, with their multiplicity *)
scYoungWeights[G_, n_, rep_] := Module[{type = scGroupType[G], young},
  If[!MemberQ[{"SOeven", "SOodd"}, type],
    Return[scError["{\"Young\", lambda} is a representation of SO(N) and O(N): for ", G, " give a named " <>
      "representation, {\"Dynkin\", labels} or {\"Weights\", weights}"]]];
  young = scOrthogonalYoung[G, n, rep];
  Flatten[Map[ConstantArray[#[[1]], #[[3]]] &, scOrthogonalRules[type, n, young[[1]], 0, False]], 1]
];

(* A chiral multiplet in the tensor product of the representations of its factors. Tuples takes one term from
   each factor; the weight of the product representation has as monomial the product of the monomials and as
   flux the sum of the fluxes, and gives one Chir with fugacity u times that monomial. *)
ChirRep[factors_List, u_, R_, x_] := Module[{fs = Map[scFactor, factors], twisted, term},
  (* The factors of O(N)^- in a representation other than the vector: their sign; in a tensor product they
     are not implemented *)
  twisted = Select[fs, scOMinusTwistedQ];
  If[twisted =!= {} && Length[fs] > 1,
    Return[scError["a representation of O(N)^- other than the vector in a tensor product is not " <>
    "implemented: give it alone, in a ChirRep of its own"]]];
  (* The sign times one Chir per combination of terms *)
  (Times @@ Map[scOMinusSign, twisted])* Product[Chir[u*(Times @@ term[[All, 1]]), Total[term[[All, 2]]], R,
    x], {term, Tuples[Map[scFactorTerms, fs]]}]
];

(* A hypermultiplet: the chiral of ChirRep times the chiral in the conjugate representation (every factor
   conjugated), with the same fugacity and R-charge *)
HyperRep[factors_List, u_, R_, x_] := Module[{fs = Map[scFactor, factors]},
  ChirRep[fs, u, R, x]*ChirRep[Map[ReplacePart[#, 5 -> scConjugateRep[#[[1]], #[[5]]]] &, fs], u, R, x]
];

(* The Frobenius-Schur indicator of a factor {G, n, z, M, rep}: +1 for a real representation, -1 for a
   pseudoreal one, 0 for a complex one, Missing for a representation given by Dynkin labels or weights, which
   is not checked. For an exceptional group the named representations and those given by Dynkin labels have
   the indicator of scExceptionalReality (the 27 of E6 is complex, the 56 of E7 pseudoreal); every
   representation of G2, F4 and E8 is real, also given by weights, while the weights of E6 and E7 are not
   checked. The fundamental of USp is pseudoreal, all the named representations of SO are real; for U and SU
   only the adjoint is real, with two exceptions of SU: SU(2) is USp(2), so its fundamental is pseudoreal and
   its symmetric (the adjoint) and antisymmetric (trivial) are real, and the antisymmetric of SU(4) is the
   vector of SO(6), real. *)
scFrobeniusSchur[{G_, n_, z_, M_, rep_}] := Which[
  MatchQ[rep, {"Q", 0}], 1,
  scExceptionalQ[G], With[{F = scExceptionalData[G]["F"][[1]]}, Which[
    MemberQ[{"F", "Fbar"}, rep], scExceptionalReality[G, F],
    rep === "Adj", 1,
    MatchQ[rep, {"Dynkin", _List}], scExceptionalReality[G, rep[[2]]],
    MatchQ[rep, {"Conjugate", {"Dynkin", _List}}], scExceptionalReality[G, rep[[2, 2]]],
    MemberQ[{"G2", "F4", "E8"}, G], 1,
    True, Missing["NotChecked"]]],
  MatchQ[rep, {"Young", __} | {"Conjugate", {"Young", __}}], 1,
  MemberQ[{"SOeven", "SOodd"}, scGroupType[G]] && MatchQ[rep, {"Q", _}], 1,
  !StringQ[rep], If[MatchQ[rep, {"Q", _}], 0, Missing["NotChecked"]],
  rep == "Adj", 1,
  scGroupType[G] == "USp", If[MemberQ[{"F", "Fbar"}, rep], -1, 1],
  MemberQ[{"SOeven", "SOodd"}, scGroupType[G]], 1,
  scGroupType[G] == "SU" && n == 2, If[MemberQ[{"F", "Fbar"}, rep], -1, 1],
  scGroupType[G] == "SU" && n == 4 && MemberQ[{"A", "Abar"}, rep], 1,
  True, 0
];

(* A half-hypermultiplet: a single chiral, in a pseudoreal representation. The product of the Frobenius-Schur
   indicators of its factors must be -1 (a factor given by Dynkin labels or weights is not checked): otherwise
   there is no half-hypermultiplet, and the computation stops. *)
HalfHyperRep[factors_List, u_, R_, x_] := Module[{indicators = Map[scFrobeniusSchur[scFactor[#]] &, factors]},
  If[FreeQ[indicators, _Missing] && Times @@ indicators =!= -1,
    scError["a half-hypermultiplet needs a pseudoreal representation, and ",
    Map[scFactor[#][[{1, 5}]] &, factors], " is not (its Frobenius-Schur indicator is ", Times @@ indicators,
    "): use HyperRep for a full hypermultiplet, or a pseudoreal representation such as F x F of USp x SO"]];
  ChirRep[factors, u, R, x]
];


(* ::Subsection:: *)
(*Vector multiplet and classical term*)


(* The order of the Weyl group of a gauge node, which divides the vector multiplet. SO(2n+1) has the Weyl
   group of USp(2n). For O(2n)^- the holonomy leaves SO(2n-1) unbroken, whose Weyl group has the order of the
   one of USp(2n-2). For the exceptional groups it comes from their roots (12, 1152, 51840, 2903040,
   696729600). *)
scWeylOrder[G_, n_] := Switch[scGroupType[G],
  "U" | "SU", WeylU[n],
  "USp" | "SOodd", WeylUSp[n],
  "SOeven", If[scGroupChi[G] == 1, WeylSOeven[n], WeylUSp[n - 1]],
  "G2" | "F4" | "E6" | "E7" | "E8", scExceptionalWeylOrder[G, ConstantArray[0, n]]
];

(* The vector multiplet: 1/|W| times x^(-|alpha.M|/2) (1 - (-1)^(alpha.M) x^|alpha.M| z^alpha) over the roots
   alpha. The roots are the terms of the adjoint whose monomial is not a number: a zero weight (or, in the
   twisted sector, a product of the eigenvalues +1 and -1) gives a numerical monomial and contributes 1. SU(n)
   uses the adjoint of U(n), with its n Cartans; the constraint on them is imposed by SingleFluxIndExpand.
   For an exceptional group inside SingleFluxIndExpand (where scWeylRecord is a list) the factors of the
   unbroken roots, 1 - z^alpha with alpha.M = 0, are left out and 1/|W| becomes 1/Mult: the node records {G,
   z, M} in scWeylRecord, and its residue is taken by scWeylResidue with the Weyl character formula. Elsewhere
   the vector multiplet is the whole one, as for the classical groups. A flux of an exceptional group outside
   the lattice of its fluxes (scFluxLatticeQ: the coroot lattice, smaller than the lattice of the Dynkin
   labels for E6 and E7, which is the one of E6/Z3 and E7/Z2) stops the computation. *)
Vec[G_, n_, z_, M_, x_] := Module[{term, weyl}, If[!scGroupQ[G],
  scError["the group name ", G, " is not known: use one of ", StringRiffle[scGroupNames, ", "]],
  If[scExceptionalQ[G] && VectorQ[M, IntegerQ] && Length[M] == n && !scFluxLatticeQ[G, M],
    scError["the flux ", M, " of ", G, " is not in its coroot lattice, the fluxes of the simply connected " <>
    "group: Inverse[cartan] . M must be a list of integers (GenerateFlux gives only such fluxes; the " <>
    "quotients E6/Z3 and E7/Z2 have all the lists of integers)"]];
  weyl = scExceptionalQ[G] && ListQ[scWeylRecord] && scExceptionalRankQ[G, n];
  If[weyl, AppendTo[scWeylRecord, {G, z, M}]];
  If[weyl, 1/Mult[G, M], 1/scWeylOrder[G, n]]*Product[
    Which[
      NumericQ[term[[1]]], 1,
      weyl && term[[2]] == 0, 1,
      True, x^(-Abs[term[[2]]]/2)*(1 - (-1)^term[[2]]*x^Abs[term[[2]]]*term[[1]])],
    {term, scFactorTerms[{If[G == "SU", "U", G], n, z, M, "Adj"}]}]
]];

(* The classical term of a gauge node: z_i^(k M_i + Mw) w^(M_i) for U and SU, z_i^(2 k M_i) for USp, z_i^(k
   M_i) for SO times the magnetic factor, which is 1 for an even total flux and w for an odd one (so w = +-1
   fixes the magnetic Z2, a symbol keeps it as a fugacity and w = 0 keeps only the even fluxes).
   G2: the Chern-Simons term is the weight k (M, .), the inner product normalised with the long roots of
   length^2 2 (as for USp, where it gives 2 k M_i, and for U, SU and SO). Its i-th Dynkin label is k (M,
   alpha_i^vee) = k c_i 2/(alpha_i, alpha_i), so z[1]^(3 k c_1) z[2]^(k c_2). With this normalisation, where
   the fundamental of SU(N) has Dynkin index 1/2, the 7 has index 1 and the adjoint 4, the dual Coxeter
   number. G2 has no topological symmetry (no U(1) centre): w and Mw do not enter. The same holds for the
   other exceptional groups (z[i]^(k c_i) for the long roots, z[i]^(2 k c_i) for the short ones of F4): the
   26 of F4 has index 3, its adjoint 9, the adjoint of E8 30. The quotients E6/Z3 and E7/Z2 have a magnetic
   Z3, Z2 instead, with the factor w^class (scMagneticFactor: w = 0 keeps the fluxes of E6, E7), and a level
   that is a multiple of 3, 2; Mw does not enter. *)
ClassicalTerm[G_, n_, z_, M_, w_, Mw_, k_] := Module[{i}, Switch[scGroupType[G],
  "U" | "SU", Product[z[i]^(k*M[[i]] + Mw)*w^M[[i]], {i, 1, n}],
  "USp", Product[z[i]^(2*k*M[[i]]), {i, 1, n}],
  "SOeven" | "SOodd", Product[z[i]^(k*M[[i]]), {i, 1, Length[M]}]*If[EvenQ[Total[M]], 1, w],
  "G2" | "F4" | "E6" | "E7" | "E8", Which[
    !scExceptionalRankQ[G, n], $Failed,
    scQuotientOrder[G] > 1 && NumericQ[k] && !IntegerQ[k/scQuotientOrder[G]],
    scError["the Chern-Simons level of ", G, " must be a multiple of ", scQuotientOrder[G], ", and ", k,
      " is not: the bare monopoles would have charges outside the root lattice"],
    True, Product[z[i]^(k*M[[i]]*2/scExceptionalData[G]["RootLengths"][[i]]), {i, 1, n}]*
      scMagneticFactor[G, M, w]],
  _, scError["the group name ", G, " is not known: use one of ", StringRiffle[scGroupNames, ", "]]
]];


(* ::Subsection:: *)
(*Canonical R-charges*)


RFundN4 = 1/2;  (* Fundamental chiral in N=4 *)
RAdjN4 = 1;     (* Adjoint chiral in N=4 *)


(* ::Section:: *)
(*4. Fluxes*)


(* A flux M breaks the gauge group G to a subgroup H; Mult[G, M] = |W(G)|/|W(H)| weights the flux sector.
   GenerateFlux enumerates the inequivalent fluxes of one group, GenerateFluxesCombinations takes the
   Cartesian product over the gauge nodes. *)

(* The orders of the Weyl groups of U(n), USp(2n) (and SO(2n+1), which has the same Weyl group) and SO(2n) *)
WeylU[n_] := If[n > 1, n!, 1];
WeylUSp[n_] := If[n >= 1, n!*2^n, 1];
WeylSOeven[n_] := If[n >= 1, n!*2^(n - 1), 1];

(* The multiplicity |W(G)|/|W(H)| of the flux sector M of the group G, H being the subgroup left unbroken by
   M: the Weyl group of G divided by the product of the Weyl groups of the blocks of equal entries (blocks:
   U(k) for k equal entries) and of the block of the zero entries, which keeps a group of the type of G. The
   entries of USp, SO(2n+1) and SO(2n) are compared in absolute value, since their Weyl groups change their
   signs (all of them for USp and SO(2n+1), an even number for SO(2n)): a flux such as {1, -1} is the same
   sector as {1, 1}. In the twisted sector of O(2n) the n-th entry is fixed to 0 and the Weyl group is that of
   USp(2n-2), acting on the other entries. For an exceptional group the flux is first brought to the dominant
   one of its Weyl orbit (scDominantFlux): the unbroken Weyl group is generated by the simple reflections
   whose entry is 0 (scExceptionalWeylOrder); for G2 the multiplicity is 12, 6 or 1. *)
Mult[G_, M_] := Module[{blocks, nonzero = DeleteCases[M, 0], zeros = Count[M, 0]},
  blocks[list_] := Times @@ Map[WeylU, Values[Counts[list]]];
  Switch[G,
    "U" | "SU", WeylU[Length[M]]/blocks[M],
    "USp" | "SOodd[\[Chi]=+1]" | "SOodd[\[Chi]=-1]", WeylUSp[Length[M]]/(blocks[Abs[nonzero]]*WeylUSp[zeros]),
    "SOeven[\[Chi]=+1]", WeylSOeven[Length[M]]/(blocks[Abs[nonzero]]*WeylSOeven[zeros]),
    "SOeven[\[Chi]=-1]", Mult["USp", Most[M]],
    "G2" | "F4" | "E6" | "E7" | "E8" | "E6/Z3" | "E7/Z2", If[scExceptionalRankQ[G, Length[M]],
      scExceptionalWeylOrder[G, 0*M]/scExceptionalWeylOrder[G, scDominantFlux[G, M]], $Failed],
    _, scError["the group name ", G, " is not known: use one of ", StringRiffle[scGroupNames, ", "]]
  ]
];

(* The inequivalent fluxes of a gauge group G of rank "rank" with entries bounded by max: the tuples of
   entries in decreasing order (decreasingTuples), so that the fluxes related by a Weyl reflection coincide.
   The range of the entries depends on the Weyl group: -max..max for U and SU (whose entries sum to zero),
   0..max for USp and SO(2n+1); for SO(2n), whose Weyl group changes an even number of signs, 0..max with both
   signs of the last entry; for the twisted sector of O(2n) the last entry is 0 and the others are those of
   USp(2n-2). For an exceptional group the entries are the Dynkin labels of the flux, and the dominant fluxes,
   one per Weyl orbit, are the lists of entries in 0..max, in any order, that lie in the lattice of the fluxes
   (scFluxLatticeQ): the coroot lattice, which holds all of them for G2, F4, E8, one in 3 for E6, one in 2 for
   E7; all of them for E6/Z3 and E7/Z2. *)
GenerateFlux[G_, rank_, max_] := Module[{decreasingTuples, nonnegative = Range[0, max]},
  decreasingTuples[range_, r_] := Sort[DeleteDuplicates[Map[ReverseSort, Tuples[range, r]]]];
  If[!scExceptionalRankQ[G, rank], Return[$Failed]];
  Switch[G,
    "U", decreasingTuples[Range[-max, max], rank],
    "SU", Select[decreasingTuples[Range[-max, max], rank], Total[#] == 0 &],
    "USp" | "SOodd[\[Chi]=+1]" | "SOodd[\[Chi]=-1]", decreasingTuples[nonnegative, rank],
    "SOeven[\[Chi]=+1]", With[{fluxes = decreasingTuples[nonnegative, rank]},
      Sort[DeleteDuplicates[Map[ReverseSort, Join[fluxes, Map[Append[Most[#], -Last[#]] &, fluxes]]]]]],
    "SOeven[\[Chi]=-1]", Map[Append[#, 0] &, decreasingTuples[nonnegative, rank - 1]],
    "G2" | "F4" | "E6" | "E7" | "E8" | "E6/Z3" | "E7/Z2",
    Select[Tuples[nonnegative, rank], scFluxLatticeQ[G, #] &],
    _, scError["the group name ", G, " is not known: use one of ", StringRiffle[scGroupNames, ", "]]
  ]
];

(* All the combinations of the fluxes of the gauge groups GList of ranks rankList, with entries bounded by
   max: the Cartesian product (Tuples) of the fluxes of every node. The second form takes the groups and the
   ranks of a theory. *)
GenerateFluxesCombinations[GList_List, rankList_List, max_] := Module[{n, i},
  n = Length[rankList];
  If[Length[GList] != n,
    Return[scFail["the lists of groups and of ranks must have the same length: give one rank per group"]]];
  Tuples[Table[GenerateFlux[GList[[i]], rankList[[i]], max], {i, 1, n}]]
];
GenerateFluxesCombinations[theory_Association, max_] := GenerateFluxesCombinations[theory["Groups"],
  theory["Ranks"], max];


(* ::Section:: *)
(*5. The theory*)


(* scTheoryQ checks that a theory is an Association with the keys "Index", "Groups", "Ranks" and "Cartans"
   (the optional keys "CS" and "Fugacities" are used where they are needed), and that the groups, the ranks
   and the Cartan variables are lists of the same length, one entry per gauge node. It prints what is wrong
   and gives False. *)
scTheoryQ[theory_] := Which[
  !AssociationQ[theory] || !SubsetQ[Keys[theory], {"Index", "Groups", "Ranks", "Cartans"}],
  scFail["the theory must be an Association with the keys \"Index\", \"Groups\", \"Ranks\", \"Cartans\": " <>
    "build it as <|\"Index\" -> index, \"Groups\" -> groups, \"Ranks\" -> ranks, \"Cartans\" -> " <>
    "cartans|>, or with QuiverIndex"]; False,
  !ListQ[theory["Groups"]] || !ListQ[theory["Ranks"]] || !ListQ[theory["Cartans"]]
    || Length[theory["Groups"]] != Length[theory["Ranks"]]
    || Length[theory["Cartans"]] != Length[theory["Ranks"]],
  scFail["the \"Groups\", \"Ranks\" and \"Cartans\" of the theory must be lists of the same length: give " <>
    "one entry per gauge node in each"]; False,
  True, True
];
(* scFluxQ checks that a flux has one list per gauge node, each of the length of the rank of its node, and
   with entries summing to 0 on an SU(n) node (a numerical sum that is not 0 is not a flux of SU(n)) *)
scFluxQ[theory_, flux_] := ListQ[flux] && Length[flux] == Length[theory["Ranks"]] &&
  AllTrue[Range[Length[flux]], ListQ[flux[[#]]] && Length[flux[[#]]] == theory["Ranks"][[#]] &&
    (theory["Groups"][[#]] =!= "SU" || !TrueQ[Total[flux[[#]]] != 0]) &];


(* ::Subsection:: *)
(*The variables of the index*)


(* A variable of the index (a fugacity or a Cartan variable) must be a symbol with no value and no definition,
   so that x, t, z[i], w[a] stay as they are, and must not be a protected symbol such as E or Pi. A variable
   that had a value reaches these checks already replaced by it, so it is not a symbol (a Cartan variable, x),
   or it is the head of w[a] (a topological fugacity w with a value gives 2[1]). *)
scFreeSymbolQ[s_] := MatchQ[s, _Symbol] && !MemberQ[Attributes[s],
  Protected] && OwnValues[s] === {} && DownValues[s] === {};
scSymbolsOf[e_] := DeleteDuplicates[Cases[{e}, s_Symbol /; Context[s] =!= "System`", Infinity,
  Heads -> True]];

(* The check: roles is a list of {name of the role, its variables}; the topological fugacities may also be
   numbers (+1, -1, 0 for SO nodes) or expressions such as y[1]/y[2]. Every problem is printed; the result is
   True or False. *)
scCheckVariables[roles_List] := Module[{errors = {}, symbolRoles, all, repeated, role, v},
  Do[
    Module[{name = role[[1]], vars = role[[2]], v},
      If[name === "the topological fugacities",
        (* Numbers are allowed; an expression must not have a numeric head (w with a value) *)
        If[!FreeQ[vars, h_[___] /; NumericQ[h]],
          AppendTo[errors, "the topological fugacities " <> ToString[vars,
            InputForm] <> " contain a variable with a value: clear it, or use another symbol"]],
        Do[
          If[!scFreeSymbolQ[v], AppendTo[errors,
            name <> ": " <> ToString[v,
            InputForm] <>
            " is not a symbol with no value and no definition: clear it, or use another symbol"]],
          {v, vars}]
      ]
    ],
    {role, roles}];
  (* The symbols of every role, and those used in more than one role or twice as Cartan variables *)
  symbolRoles = Flatten[Map[Function[role,
      Map[{#, role[[1]]} &, If[role[[1]] === "the topological fugacities", scSymbolsOf[role[[2]]],
        Select[role[[2]], MatchQ[#, _Symbol] &]]]], roles], 1];
  all = symbolRoles[[All, 1]];
  repeated = Select[DeleteDuplicates[all], Count[all, #] > 1 &];
  Do[
    With[{where = DeleteDuplicates[Cases[symbolRoles, {v, r_} :> r]]},
      (* A topological fugacity may use the same symbol for several nodes (w[1], w[2]) *)
      If[where =!= {"the topological fugacities"},
        AppendTo[errors, ToString[v, InputForm] <> " is used for more than one role (" <> StringRiffle[where,
          ", "] <> "): use a different symbol for each"]]],
    {v, repeated}];
  Scan[scFail, errors];
  errors === {}
];

(* The variables of a theory expanded in x. The index is read once (as by QuiverBuild) to find what it really
   uses: the R-symmetry fugacity of its blocks, which must be x; the Cartan variables of its Vec calls, which
   must be those of the theory; the flavour Cartan variables; the symbols of the fugacities of the fields and
   of the topological fugacities. The fugacities declared under "Fugacities" are checked too. *)
scCheckTheory[theory_,
  x_] := Module[{fugacities, calls, indexX, indexCartans, factors, flavourCartans, axial, topological,
  ok = True},
  fugacities = Lookup[theory, "Fugacities", <||>];
  calls = scReadIndex[theory["Index"]];
  indexX = DeleteDuplicates[Join[
    Cases[calls, {"Vec", {_, _, _, _, xx_}} :> xx],
    Cases[calls, {"Chiral" | "Hyper" | "HalfHyper", {_, _, _, xx_}} :> xx]]];
  If[indexX =!= {} && indexX =!= {x},
    scFail["the index is written with the R-symmetry fugacity ",
      StringRiffle[Map[ToString[#, InputForm] &, indexX], ", "], ", not with ", x,
      ": call the function with the R-symmetry fugacity of the index"]; ok = False];
  If[KeyExistsQ[fugacities, "R"] && fugacities["R"] =!= x,
    scFail["the theory declares the R-symmetry fugacity ", fugacities["R"], ", not ", x,
      ": call the function with ", fugacities["R"]]; ok = False];
  indexCartans = DeleteDuplicates[Cases[calls, {"Vec", {_, _, z_, _, _}} :> z]];
  If[Sort[indexCartans] =!= Sort[theory["Cartans"]],
    scFail["the Cartan variables of the theory, ", theory["Cartans"],
      ", are not those of the Vec calls of the index, ", indexCartans,
      ": set \"Cartans\" to the variables of the index"]; ok = False];
  (* Flavour Cartan variables: those of the factors of rank > 0 that are not gauge *)
  factors = Select[Flatten[Cases[calls,
    {"Chiral" | "Hyper" | "HalfHyper", {fs_List, __}} :> Map[scFactor, fs]], 1], #[[2]] =!= 0 &];
  flavourCartans = DeleteDuplicates[Select[factors[[All, 3]], !MemberQ[indexCartans, #] &]];
  (* The axial fugacity: the declared one, or the symbols of the fugacities of the fields *)
  axial = If[KeyExistsQ[fugacities, "Axial"], {fugacities["Axial"]},
    scSymbolsOf[Cases[calls, {"Chiral" | "Hyper" | "HalfHyper", {_, u_, _, _}} :> u]]];
  topological = DeleteCases[If[KeyExistsQ[fugacities, "Topological"], fugacities["Topological"],
    Cases[calls, {"ClassicalTerm", {_, _, _, _, w_, _, _}} :> w]], None];
  ok && scCheckVariables[{
    {"the R-symmetry fugacity", {x}},
    {"the axial fugacity", axial},
    {"the gauge Cartan variables", theory["Cartans"]},
    {"the flavour Cartan variables", flavourCartans},
    {"the topological fugacities", topological}}]
];


(* ::Section:: *)
(*6. Monopoles and selection of the fluxes*)


(* ::Subsection:: *)
(*Reading the index into rows*)


(* The bare monopole of flux m sees every block of the index only through its one-loop prefactor (Borokhov,
   Kapustin, Wu; Gaiotto, Witten; Imamura, Yokoyama: the references are in MANUAL.md):
     a chiral term with fugacity monomial z, flux phi = rho.m + b and R-charge R    z^(-|phi|/2) x^((1 -
     R)|phi|/2)
     a root alpha of a vector multiplet                                              x^(-|alpha.m|/2)
     the classical term of a gauge node                                              ClassicalTerm itself
   scIndexRows reads the index once (scReadIndex) and keeps what these formulas need, with every flux written
   as a linear expression in the symbols scM[a, i], the i-th entry of the flux of the gauge node a:
     "Variables"       the symbols scM[a, i], node after node
     "Chirals"         one {phi, monomial, R} per term of every chiral: per combination of the terms of its
     factors (scChiralTerms), the conjugate chiral of a hyper included
     "Roots"           the flux alpha.m of every root of every vector multiplet
     "Classical"       the arguments {G, n, z, M, w, Mw, k} of every ClassicalTerm, M in the symbols
     "Signs"           the exponents e of the signs (-1)^e of the representations of O(N)^- other than the
     vector (scOMinusSign)
     "FlavourGroups"   {G, n, z} of every flavour group (a Cartan variable that is not one of a gauge node)
   The result is None when the index contains Chir written by hand (its weights are not known) or a flux the
   reading cannot follow (a marker left in the calls). *)
scIndexRows[theory_] := Module[{ranks, calls, variables, symbolic, fields, a, i, field, call},
  ranks = theory["Ranks"];
  calls = scReadIndex[theory["Index"]];
  variables = Flatten[Table[scM[a, i], {a, 1, Length[ranks]}, {i, 1, ranks[[a]]}]];
  (* The flux marker scSlot[a] of the gauge node a becomes the vector of its symbols *)
  symbolic = calls /. scSlot[node_Integer] /;
    node <= Length[ranks] :> Table[scM[node, i], {i, 1, ranks[[node]]}];
  If[!FreeQ[symbolic, scSlot] || MemberQ[symbolic[[All, 1]], "Chir"], Return[None]];
  fields = Cases[symbolic, {"Chiral" | "Hyper" | "HalfHyper", _}];
  <|
    "Variables" -> variables,
    "Chirals" -> Flatten[Table[scChiralTerms[field], {field, fields}], 1],
    "Roots" -> Flatten[Table[scRootFluxes[call[[2]]], {call, Cases[symbolic, {"Vec", _}]}], 1],
    "Classical" -> Cases[symbolic, {"ClassicalTerm", arguments_} :> arguments],
    "Signs" -> Flatten[Table[scFieldSigns[field], {field, fields}], 1],
    "FlavourGroups" -> scFlavourGroups[calls, theory["Cartans"]]
  |>
];

(* The terms of a field {kind, {factors, u, R, x}}: for every combination of a term of each factor, the flux
   (the sum of the fluxes), the monomial (u times the product of the monomials) and the R-charge; a hyper has
   the terms of its chiral and of the conjugate chiral *)
scChiralTerms[{kind_, {factors_List, u_, R_, _}}] := Module[{chiral, conjugate, chiralFactors},
  chiral = Map[scFactor, factors];
  conjugate = Map[ReplacePart[#, 5 -> scConjugateRep[#[[1]], #[[5]]]] &, chiral];
  Flatten[Table[
    Map[{Total[#[[All, 2]]], u*(Times @@ #[[All, 1]]), R} &, Tuples[Map[scFactorTerms, chiralFactors]]],
    {chiralFactors, If[kind === "Hyper", {chiral, conjugate}, {chiral}]}], 1]
];

(* The fluxes alpha.m of the roots of a vector multiplet, from the arguments of its Vec call: the terms of the
   adjoint whose monomial is not a number *)
scRootFluxes[{G_, n_, z_, M_, _}] := Module[{term},
  Table[term[[2]], {term,
  Select[scFactorTerms[{If[G == "SU", "U", G], n, z, M, "Adj"}], !NumericQ[#[[1]]] &]}]];

(* The sign of a chiral or half-hyper with a factor of O(N)^- in a representation other than the vector
   (ChirRep multiplies it by scOMinusSign), as the exponent of -1; a hyper has the sign twice, which gives
   1 *)
scFieldSigns[{kind_, {factors_List, __}}] := Module[{factor}, If[kind === "Hyper", {},
  Table[scOMinusSignExponent[factor], {factor, Select[Map[scFactor, factors], scOMinusTwistedQ]}]]];

(* The flavour groups {G, n, z} of the recorded calls: the factors whose Cartan variable is not one of a gauge
   node, of rank > 0 *)
scFlavourGroups[calls_, gaugeCartans_] := DeleteDuplicatesBy[
  Select[Map[scFactor, Flatten[Cases[calls,
    {"Chiral" | "Hyper" | "HalfHyper", {factors_List, __}} :> factors], 1]],
    !MemberQ[gaugeCartans, #[[3]]] && #[[2]] =!= 0 &][[All, 1 ;; 3]],
  Last];


(* ::Subsection:: *)
(*The R-charge of the bare monopoles as a function of the flux*)


(* The R-charge of the bare monopole of flux m:
     Delta(m) = Sum_chiral terms (1 - R)/2 |phi| - (1/2) Sum_roots |alpha.m|
   scDeltaData writes every term as a row: its weight w on the flattened gauge flux (all the entries of node
   1, then of node 2, ...), its constant b (the flux of the flavour factors) and its coefficient c, (1 - R)/2
   or -1/2 for a root.
   Then Delta(m) = c . Abs[W . m + b] for any list of fluxes at once (scDeltaValues). CoefficientArrays splits
   every flux into its constant and its row. The rows equal up to their sign (|w.m + b| = |-w.m - b|) are
   merged by adding their coefficients, the roots apart from the matter (scDeltaSlopeLP uses the roots of the
   gauge groups), and the rows whose coefficients add up to 0 (a chiral with R = 1) are dropped. None as for
   scIndexRows. *)
scDeltaData[theory_] := Module[{rows, terms, constants, weights, keys, merged, phi, term},
  rows = scIndexRows[theory];
  If[rows === None, Return[None]];
  terms = Join[
    Table[{phi, -1/2, True}, {phi, rows["Roots"]}],
    Table[{term[[1]], (1 - term[[3]])/2, False}, {term, rows["Chirals"]}]];
  If[terms === {}, Return[<|"Variables" -> rows["Variables"], "W" -> {}, "b" -> {}, "c" -> {},
    "Root" -> {}|>]];
  If[!AllTrue[terms[[All, 2]], NumericQ],
    Return[scError["the R-charges of the fields must be numbers: give numeric R-charges, such as 1/2 or " <>
    "RFundN4"]]];
  (* Constants and rows of the linear expressions *)
  {constants, weights} = Normal /@ CoefficientArrays[terms[[All, 1]], rows["Variables"]];
  If[!MatrixQ[weights], weights = ConstantArray[0, {Length[terms], Length[rows["Variables"]]}]];
  (* The key of a row: {w, b} with the sign that makes its first nonzero entry positive, and whether it is a
     root *)
  keys = MapThread[{scCanonicalRow[Append[#1, #2]], #3} &, {weights, constants, terms[[All, 3]]}];
  merged = Select[
    Map[Function[key, {key, Total[terms[[Flatten[Position[keys, key, {1}]], 2]]]}], DeleteDuplicates[keys]],
    #[[2]] != 0 &];
  <|
    "Variables" -> rows["Variables"],
    "W" -> Map[Most[#[[1, 1]]] &, merged],
    "b" -> Map[Last[#[[1, 1]]] &, merged],
    "c" -> Map[#[[2]] &, merged],
    "Root" -> Map[#[[1, 2]] &, merged]
  |>
];

(* A row {w, b} with the sign that makes its first nonzero entry positive *)
scCanonicalRow[v_] := With[{first = SelectFirst[v, # != 0 &, 0]}, If[first < 0, -v, v]];

(* Delta for a list of fluxes: every flux is flattened in the order of the variables *)
scDeltaValues[data_, fluxes_List] := If[data["W"] === {},
  ConstantArray[0, Length[fluxes]],
  Abs[Map[Flatten, fluxes] . Transpose[data["W"]] + ConstantArray[data["b"], Length[fluxes]]] . data["c"]
];

(* Delta for a list of fluxes, from the data when there are, from the monopole fugacity (scMonopole) otherwise
   *)
scDelta[theory_, x_, data_, fluxes_List] := If[data === None,
  Map[Exponent[scMonopole[theory, x, #], x] &, fluxes],
  scDeltaValues[data, fluxes]
];


(* ::Subsection:: *)
(*The charges of a bare monopole*)


(* MonopoleCharge gives, for one flux or for a list of fluxes, the association of scMonopoleRecord:
     "Flux"           the flux
     "Delta"          the R-charge of the bare monopole (its scaling dimension), the exponent of x
     "GaugeCharges"   its charges under the Cartans of every gauge node (CS terms and charges induced by the
     matter), traceless for SU(n), whose Cartans satisfy z[1]...z[n] = 1; for the exceptional groups the
     Dynkin labels of the charge, as the weights
     "Charges"        its charges under every other variable of the index: the axial fugacity, the Cartan
     variables of the flavour groups (traceless for SU), the topological fugacities
     "Topological"    its magnetic charge on every gauge node: the total flux for U and SU, its parity for SO
     (the magnetic Z2), its class for E6/Z3 and E7/Z2 (the magnetic Z3, Z2), None for USp and the other
     exceptional groups
     "Sign"           the sign of the sector: a magnetic fugacity fixed to -1 (the Z2 of SO), and the numbers
     in the fugacities of the fields (the representations of O(N)^- give +1)
     "Fugacity"       the whole fugacity of the bare monopole, as it enters the index
   A sector that the index projects out (an odd flux of a Spin(N) node, whose topological fugacity is 0) has
   the values Missing["AbsentSector"].
   The charges come from scIndexRows (scMonopoleFromRows); for an index with Chir written by hand, from the
   monopole fugacity of scMonopole (scMonopoleFromIndex), with a warning. *)
MonopoleCharge[theory_Association, x_,
  fluxes_List] := Module[{singleQ, list, rows, flavourGroups, parts, records},
  If[!scTheoryQ[theory] || !scCheckTheory[theory, x], Return[$Failed]];
  (* One flux, or a list of fluxes *)
  singleQ = scFluxQ[theory, fluxes];
  list = If[singleQ, {fluxes}, fluxes];
  If[!AllTrue[list, scFluxQ[theory, #] &],
    Return[scFail["the flux does not fit the theory: give a flux, or a list of fluxes, with one list per " <>
      "gauge node of length its rank (summing to 0 for SU(n)), such as {{1, 0}, {1}} for U(2) x U(1)"]]];
  rows = scIndexRows[theory];
  records = If[rows =!= None,
    (* The monomial of every chiral term, split once into its number and its powers *)
    parts = Map[scMonomialParts, rows["Chirals"][[All, 2]]];
    Map[scMonopoleRecord[theory, x, rows["FlavourGroups"], #, scMonopoleFromRows[rows, parts, #]] &, list],
    scWarning["the index contains Chir written by hand, so the charges are read from the fugacity of the " <>
      "monopole, which is slower: write the chirals with ChirRep for the direct computation"];
    flavourGroups = scFlavourGroups[scReadIndex[theory["Index"]], theory["Cartans"]];
    Map[scMonopoleRecord[theory, x, flavourGroups, #, scMonopoleFromIndex[theory, x, #]] &, list]
  ];
  If[singleQ, First[records], records]
];

(* A monomial as {its number, the rules base -> exponent of its powers}: z1[1]^2 t^-1 (-1) -> {-1, {z1[1] ->
   2, t -> -1}} *)
scMonomialParts[monomial_] := Module[{factors = If[Head[monomial] === Times, List @@ monomial, {monomial}],
  factor},
  If[!FreeQ[factors, Plus],
    Return[scError["the fugacity of every field must be a monomial, and ", monomial,
    " is not: write each term as a field of its own"]]];
  {
    Times @@ Select[factors, NumericQ],
    Table[If[Head[factor] === Power, factor[[1]] -> factor[[2]], factor -> 1],
      {factor, Select[factors, !NumericQ[#] &]}]
  }
];

(* Rules base -> exponent with equal bases merged by adding their exponents *)
scSumRules[rules_List] := Module[{bases = rules[[All, 1]], exponents = rules[[All, 2]], base},
  Table[base -> Total[exponents[[Flatten[Position[bases, base, {1}]]]]], {base, DeleteDuplicates[bases]}]
];

(* {Delta, exponents, sign} of the bare monopole of flux "flux", from the rows of the index:
     absPhi      |phi| of every chiral term, its flux evaluated at the flux of the monopole
     Delta       Sum (1 - R)/2 |phi| - (1/2) Sum |alpha.m|
     exponents   every chiral term multiplies the fugacity by monomial^(-|phi|/2): its powers give -|phi|/2
     times their exponents, its number gives number^(-|phi|/2) to the sign; the classical terms, evaluated,
     add their powers (CS charges, topological fugacities) and their number (0 for a projected sector)
     sign        those numbers times the signs of the representations of O(N)^- other than the vector,
     which cancel their negative eigenvalues *)
scMonopoleFromRows[rows_, parts_,
  flux_] := Module[{values, absPhi, delta, classical, exponents, sign, term, k, power, exponent},
  values = Thread[rows["Variables"] -> Flatten[flux]];
  absPhi = Abs[rows["Chirals"][[All, 1]] /. values];
  delta = ((1 - rows["Chirals"][[All, 3]])/2) . absPhi - (1/2)*Total[Abs[rows["Roots"] /. values]];
  classical = scMonomialParts[Times @@ Table[
    ClassicalTerm[term[[1]], term[[2]], term[[3]], term[[4]] /. values, term[[5]], term[[6]], term[[7]]],
    {term, rows["Classical"]}]];
  exponents = scSumRules[Join[
    Flatten[Table[power[[1]] -> -absPhi[[k]]/2*power[[2]], {k, 1, Length[parts]}, {power, parts[[k, 2]]}]],
    classical[[2]]]];
  sign = Product[parts[[k, 1]]^(-absPhi[[k]]/2),
    {k, 1, Length[parts]}]* Times @@ Table[(-1)^(exponent /. values),
    {exponent, rows["Signs"]}]*classical[[1]];
  {delta, exponents, sign}
];

(* {Delta, exponents, sign} from the fugacity of the monopole computed by scMonopole: its power of x, the
   powers of the other bases, its number *)
scMonopoleFromIndex[theory_, x_, flux_] := Module[{fugacity = scMonopole[theory, x, flux], parts},
  If[fugacity === 0, Return[{0, {}, 0}]];
  parts = scMonomialParts[fugacity];
  {Lookup[Association @@ scSumRules[parts[[2]]], x, 0], Select[parts[[2]], #[[1]] =!= x &], parts[[1]]}
];

(* The association of MonopoleCharge from {Delta, exponents, sign}:
     gauge   the exponents of the Cartans z[i] of every gauge node (0 when absent), minus their mean for SU(n)
     others  the exponents of every other base, minus their mean on the Cartans of every SU(n) flavour group
     *)
scMonopoleRecord[theory_, x_, flavourGroups_, flux_, {delta_, exponents_, sign_}] := Module[
  {exponentOf, cartans = theory["Cartans"], gaugeBases, gauge, others, topological, a, i, group, rule},
  If[sign === 0,
    Return[<|"Flux" -> flux, "Delta" -> Missing["AbsentSector"], "GaugeCharges" -> Missing["AbsentSector"],
      "Charges" -> Missing["AbsentSector"], "Topological" -> Missing["AbsentSector"], "Sign" -> 0,
        "Fugacity" -> 0|>]];
  exponentOf[base_] := Lookup[Association @@ exponents, base, 0];
  (* The gauge charges *)
  gaugeBases = Flatten[Table[cartans[[a]][i], {a, 1, Length[cartans]}, {i, 1, theory["Ranks"][[a]]}]];
  gauge = Table[
    With[{q = Table[exponentOf[cartans[[a]][i]], {i, 1, theory["Ranks"][[a]]}]},
      If[theory["Groups"][[a]] == "SU", q - Mean[q], q]],
    {a, 1, Length[cartans]}];
  (* The other charges, traceless on every SU(n) flavour group *)
  others = Select[exponents, !MemberQ[gaugeBases, #[[1]]] &];
  Do[
    If[group[[1]] == "SU",
      With[{bases = Table[group[[3]][i], {i, 1, group[[2]]}]},
        With[{mean = Mean[Map[exponentOf, bases]]},
          others = Table[If[MemberQ[bases, rule[[1]]], rule[[1]] -> rule[[2]] - mean, rule],
            {rule, others}]]]],
    {group, flavourGroups}];
  (* The magnetic charges *)
  topological = Table[
    Switch[scGroupType[theory["Groups"][[a]]],
      "U" | "SU", Total[flux[[a]]],
      "SOeven" | "SOodd", Mod[Total[flux[[a]]], 2],
      "E6" | "E7", If[scQuotientOrder[theory["Groups"][[a]]] > 1,
        scExceptionalClass[theory["Groups"][[a]], flux[[a]]], None],
      _, None],
    {a, 1, Length[cartans]}];
  <|
    "Flux" -> flux,
    "Delta" -> delta,
    "GaugeCharges" -> gauge,
    "Charges" -> Association @@ others,
    "Topological" -> topological,
    "Sign" -> sign,
    "Fugacity" -> sign*x^delta*(Times @@ Table[rule[[1]]^rule[[2]], {rule, exponents}])
  |>
];

(* The fugacity of the bare monopole, by evaluating the index with Chir and Vec replaced by their prefactors
   (the T-links, non-Lagrangian, give 1): used for the indices with Chir written by hand *)
scChirMonopole[z_, M_, R_, x_] := z^(-Abs[M]/2)*x^((1 - R)*Abs[M]/2);
scVecMonopole[G_, n_, z_, M_,
  x_] := x^(-(1/2)*Total[Map[Abs[#[[2]]] &,
  Select[scFactorTerms[{If[G == "SU", "U", G], n, z, M, "Adj"}], !NumericQ[#[[1]]] &]]]);
scTLinkStub[___] := <|"time" -> 0, "indExp" -> 1, "contributingFluxes" -> {}|>;
scMonopole[theory_, x_, flux_] := PowerExpand[
  Block[{Chir = scChirMonopole, Vec = scVecMonopole, TSUNint = scTLinkStub, TUNint = scTLinkStub,
    TUNbarint = scTLinkStub},
    theory["Index"][flux]
  ]
];


(* ::Subsection:: *)
(*The smallest slope of Delta*)


(* The smallest slope of Delta, DeltaSlope = min Delta0(m)/||m||, Delta0 being Delta with b = 0 and ||m|| the
   largest absolute value of an entry of m: how much, at least, the R-charge of a bare monopole grows per unit
   of flux. Delta0 is homogeneous of degree 1, so Delta(m) >= DeltaSlope ||m|| - B, with B = Sum |c| |b| the
   largest change that the flavour fluxes can make; the fluxes with Delta <= ord have ||m|| <= (ord +
   B)/DeltaSlope. The slope is computed exactly, in one of two ways:
     - when every row is a hyperplane w.m = 0 of the form m_i = 0 or m_i = +-m_j, no gauge node is SU(n)
     with n >= 3 and none is exceptional, the regions where Delta0 is linear have edges along the vectors
     with entries in {-1, 0, 1}, and the slope is the minimum of Delta0 over the nonzero fluxes with entries
     in {-1, 0, 1} (GenerateFluxesCombinations with max 1, which are reduced by the Weyl groups as Delta0 is);
     - by linear programming otherwise (scDeltaSlopeLP: exotic weights, SU(n) with n >= 3, exceptional
     groups).
   Without data (Chir written by hand) the slope is the minimum over the same fluxes computed with scMonopole,
   with a warning, since it is exact only for the classical weights. *)
scDeltaSlope[theory_, x_, data_] := Module[{probe, classicalQ},
  probe = DeleteCases[GenerateFluxesCombinations[theory, 1], f_ /; Total[Abs[Flatten[f]]] == 0];
  If[probe === {}, Return[Infinity]];
  If[data === None,
    scWarning["the index contains Chir written by hand: the smallest slope of Delta is computed on the " <>
      "fluxes with ", "entries in {-1, 0, 1}, ",
      "which is exact only for the classical representations: write the chirals with ChirRep for the " <>
      "exact slope"];
    (* A flux whose sector the index projects out (its monopole fugacity is 0) is replaced by its smallest
       multiple whose sector is kept, as in scKeptProbes, with its R-charge divided by the multiple *)
    Return[Min[Map[Function[f, With[{k = SelectFirst[{1, 2, 3, 6}, scMonopole[theory, x, #*f] =!= 0 &, None]},
      If[k === None, Infinity, Exponent[scMonopole[theory, x, k*f], x]/k]]], probe]]]
  ];
  classicalQ = AllTrue[data["W"], scBTypeQ] && NoneTrue[Transpose[{theory["Groups"], theory["Ranks"]}],
    #[[1]] == "SU" && #[[2]] >= 3 &] && NoneTrue[theory["Groups"], scExceptionalQ];
  If[classicalQ,
    Min[scDeltaValues[Append[data, "b" -> 0*data["b"]], probe]],
    scDeltaSlopeLP[theory, data]
  ]
];

(* A row of the classical form: at most two nonzero entries, of the same absolute value *)
scBTypeQ[w_] := With[{nonzero = Select[w, # != 0 &]},
  Length[nonzero] <= 1 || (Length[nonzero] == 2 && Abs[nonzero[[1]]] == Abs[nonzero[[2]]])];

(* The smallest slope of Delta by linear programming. Delta0 and ||m|| are invariant under the Weyl group of
   every gauge node and under m -> -m, so the minimum can be looked for in the product D of the dominant Weyl
   chambers, with the largest entry equal to 1 at the first entry of some node a (for a U node whose largest
   absolute value is at its last, negative entry, -m reordered brings it to the first). The entries of an
   exceptional node are the Dynkin labels of its flux, all >= 0 on D and with no order among them, so its
   largest entry can be any of them: such a node gives one minimisation per entry, set to 1 (the dominant flux
   of -m has the same labels, exchanged for E6 by the symmetry of its diagram, and the same largest entry). On
   D every root alpha has a fixed sign, the one of alpha.p at an interior point p of D, so -(1/2) Sum
   |alpha.m| is linear; the matter terms with c > 0 are convex and become the variables t_r >= +-w_r.m; a
   matter term with c < 0 (a chiral with R > 1) is concave and becomes |w.m| = yp + ym with w.m = yp - ym and
   a binary variable bb that lets only one of yp, ym be nonzero. One minimisation per node a (per entry for an
   exceptional node), by Minimize, which is exact with exact data; the slope is the smallest of the minima.
     p           (n, n-1, ..., 1) on every node; (n-1, ..., 1, 0) for SOeven[chi=-1], whose last entry is 0;
     (1, ..., 1) for an exceptional node, where every simple root is 1
     dominance   the inequalities of the dominant chambers: decreasing entries, the last >= 0 for USp and
     SO(2n+1), m_(n-1) >= |m_n| for SO(2n), m_n = 0 for SO(2n)^-, the entries summing to 0 for SU; all the
     entries >= 0 for an exceptional node *)
scDeltaSlopeLP[theory_, data_] := Module[
  {groups = theory["Groups"], ranks = theory["Ranks"], m = data["Variables"], node, p, linear, convex,
    concave, dominance, t, yp, ym, bb, objective, constraints, variables, values, i, a, r, k},
  node[a_] := Table[scM[a, i], {i, 1, ranks[[a]]}];
  p = Flatten[Table[Which[
    scExceptionalQ[groups[[a]]], ConstantArray[1, ranks[[a]]],
    groups[[a]] == "SOeven[\[Chi]=-1]", Append[Range[ranks[[a]] - 1, 1, -1], 0],
    True, Range[ranks[[a]], 1, -1]], {a, 1, Length[ranks]}]];
  (* The rows: roots (linear on D), matter with c > 0 (convex), matter with c < 0 (concave) *)
  linear = Total[MapThread[If[#3, #2*Sign[#1 . p]*(#1 . m), 0] &, {data["W"], data["c"], data["Root"]}]];
  convex = Select[Transpose[{data["W"], data["c"], data["Root"]}], !#[[3]] && #[[2]] > 0 &];
  concave = Select[Transpose[{data["W"], data["c"], data["Root"]}], !#[[3]] && #[[2]] < 0 &];
  dominance = Flatten[Table[
    With[{v = node[a], n = ranks[[a]], type = scGroupType[groups[[a]]], chi = scGroupChi[groups[[a]]]},
      If[scExceptionalQ[groups[[a]]],
        (* Exceptional: the Dynkin labels of the flux are >= 0 *)
        Map[# >= 0 &, v],
        Join[
          Table[v[[i]] >= v[[i + 1]], {i, 1, If[type == "SOeven", n - 2, n - 1]}],
          Switch[type,
            "U", {},
            "SU", {Total[v] == 0},
            "USp" | "SOodd", {v[[n]] >= 0},
            "SOeven", If[chi == -1, {v[[n]] == 0, If[n >= 2, v[[n - 1]] >= 0, Nothing]},
              If[n >= 2, {v[[n - 1]] >= v[[n]], v[[n - 1]] >= -v[[n]]}, {}]]
          ]
        ]
      ]
    ],
    {a, 1, Length[ranks]}]];
  objective = linear + Sum[convex[[r, 2]]*t[r],
    {r, 1, Length[convex]}] + Sum[concave[[k, 2]]*(yp[k] + ym[k]), {k, 1, Length[concave]}];
  constraints = Join[
    Map[-1 <= # <= 1 &, m],
    Flatten[Table[{t[r] >= convex[[r, 1]] . m, t[r] >= -convex[[r, 1]] . m}, {r, 1, Length[convex]}]],
    Flatten[Table[
      With[{w = concave[[k, 1]], bound = Total[Abs[concave[[k, 1]]]]},
        {w . m == yp[k] - ym[k], yp[k] >= 0, ym[k] >= 0, yp[k] <= bound*bb[k], ym[k] <= bound*(1 - bb[k]),
          0 <= bb[k] <= 1, Element[bb[k], Integers]}],
      {k, 1, Length[concave]}]],
    dominance
  ];
  variables = Join[m, Array[t, Length[convex]], Array[yp, Length[concave]], Array[ym, Length[concave]],
    Array[bb, Length[concave]]];
  (* One minimisation per gauge node, with the first entry of its flux equal to 1; for an exceptional node
     one per entry; none for O(2)^-, whose flux is 0 *)
  values = Flatten[Table[
    Map[First[Minimize[{objective, And @@ Append[constraints, # == 1]}, variables]] &,
      Which[scExceptionalQ[groups[[a]]], node[a],
        groups[[a]] == "SOeven[\[Chi]=-1]" && ranks[[a]] == 1, {},
        True, {First[node[a]]}]],
    {a, 1, Length[ranks]}]];
  Min[values]
];


(* ::Subsection:: *)
(*Generation and selection of the fluxes*)


(* All the fluxes whose bare monopole has R-charge <= ord. With "MaxFlux" -> Automatic, the smallest slope of
   Delta and the bound B give the largest entry max = Floor[(ord + B)/DeltaSlope]; with "MaxFlux" -> max that
   largest entry is used as it is (the slope is then not computed). GenerateFluxesCombinations gives the
   fluxes with entries up to max, and the vectorized Delta keeps those with Delta <= ord. With a slope <= 0 no
   largest entry follows from Delta:
     - without Chern-Simons levels the theory is bad (infinitely many fluxes would pass) and is refused;
     - with Chern-Simons levels the sectors of the monopoles with Delta <= 0 contribute only once dressed, at
     an order that grows with the flux, which Delta does not see: the largest entry must be given with
     "MaxFlux". *)
(* The option "MaxFlux" of GenerateFluxes, TheoryClass and IndExpandSectors: Automatic or a non-negative
   integer; any other value prints an error *)
scMaxFluxOptionQ[max_] := If[max === Automatic || (IntegerQ[max] && max >= 0), True,
  scFail["the option \"MaxFlux\" must be Automatic or a non-negative integer, not ", max]; False];
Options[GenerateFluxes] = {"MaxFlux" -> Automatic};
GenerateFluxes[theory_Association, x_, ord_, OptionsPattern[]] := Module[
  {start = AbsoluteTime[], maxOption = OptionValue["MaxFlux"], csQ, data, slope, bound, max, fluxes},
  If[!scTheoryQ[theory] || !scCheckTheory[theory, x], Return[$Failed]];
  If[!scMaxFluxOptionQ[maxOption], Return[$Failed]];
  csQ = AnyTrue[Lookup[theory, "CS", {}], !TrueQ[# == 0] &];
  data = scDeltaData[theory];
  If[IntegerQ[maxOption] && maxOption >= 0,
    (* The largest entry given by the user *)
    slope = Missing["NotComputed"];
    max = maxOption,
    (* The largest entry from the smallest slope of Delta *)
    slope = scDeltaSlope[theory, x, data];
    If[!(slope > 0),
      Return[If[csQ,
        scFail["the theory has Chern-Simons levels, so the R-charge of a bare monopole can be <= 0 (the " <>
          "smallest slope of Delta is ", slope,
          ") and GenerateFluxes cannot find the largest entry of the fluxes by itself: give it with the " <>
          "option \"MaxFlux\", for instance GenerateFluxes[theory, x, ord, \"MaxFlux\" -> ord], and check " <>
          "that a larger value does not change the index"],
        scFail["the theory is bad: a bare monopole has R-charge <= 0 (the smallest slope of Delta is ",
          slope, "), so infinitely many flux sectors contribute and the index cannot be expanded: check " <>
          "the R-charges and the matter of the theory (TheoryClass gives the bad nodes)"]
      ]]];
    bound = If[data === None || data["c"] === {}, 0, Abs[data["c"]] . Abs[data["b"]]];
    max = If[slope === Infinity, 0, Floor[(ord + bound)/slope]]
  ];
  (* All the combinations up to max, and among them the selection of SelectFluxesRcharge *)
  fluxes = GenerateFluxesCombinations[theory, max];
  <|
    "fluxes" -> scSelectRcharge[theory, x, data, fluxes, ord],
    "DeltaSlope" -> slope,
    "MaxFlux" -> max,
    "time" -> AbsoluteTime[] - start
  |>
];

(* The selection by the R-charge: the fluxes of a list whose bare monopole has R-charge <= ord, the index of a
   sector starting at x^Delta. scSelectRcharge is the selection itself, on the data of the index already read:
   GenerateFluxes applies it to all the combinations up to its largest entry, SelectFluxesRcharge to a given
   list. *)
scSelectRcharge[theory_, x_, data_, fluxes_List, ord_] := Pick[fluxes,
  Map[# <= ord &, scDelta[theory, x, data, fluxes]]];
SelectFluxesRcharge[theory_Association, x_, fluxes_List, ord_] := Module[{start = AbsoluteTime[], selected},
  If[!scTheoryQ[theory] || !scCheckTheory[theory, x], Return[$Failed]];
  If[!AllTrue[fluxes, scFluxQ[theory, #] &],
    Return[scFail["some fluxes do not fit the theory: give every flux with one list per gauge node, of " <>
    "length its rank and summing to 0 for SU(n), such as {{1, 0}, {1}} for U(2) x U(1)"]]];
  selected = scSelectRcharge[theory, x, scDeltaData[theory], fluxes, ord];
  <|"time" -> AbsoluteTime[] - start, "selectedFluxes" -> selected|>
];

(* The test for the dressability of a monopole in a unitary CSM quiver with no flavours: the overall U(1),
   which acts with charge 1 on the fundamental of every node, leaves every bifundamental and every adjoint
   neutral, so no dressing can screen a charge under it, and the charge of the bare monopole under it, the sum
   over the nodes of the CS level times the total flux, must vanish. SelectFluxesCSMunitDress keeps the fluxes
   that pass it, after checking that the theory is such a quiver: every gauge group is U and every row of the
   matter (the gauge part of every weight) has entries summing to 0, that is the matter is neutral under the
   overall U(1). *)
CSMunitDressTest[flux_List, CSlevels_List] := Module[{a},
  Sum[CSlevels[[a]]*Total[flux[[a]]], {a, 1, Length[CSlevels]}]];
SelectFluxesCSMunitDress[theory_Association, fluxes_List] := Module[{start = AbsoluteTime[], csLevels, data},
  If[!scTheoryQ[theory], Return[$Failed]];
  If[!AllTrue[fluxes, scFluxQ[theory, #] &],
    Return[scFail["some fluxes do not fit the theory: give every flux with one list per gauge node, of " <>
    "length its rank, such as {{1, 0}, {1}} for U(2) x U(1)"]]];
  data = scDeltaData[theory];
  If[!AllTrue[theory["Groups"],
    # == "U" &] || data === None || !AllTrue[Pick[data["W"], data["Root"], False], Total[#] == 0 &],
    Return[scFail["SelectFluxesCSMunitDress applies only to unitary CSM quivers with no flavours (every " <>
      "gauge group U, every field a bifundamental or an adjoint): for this theory use the fluxes without " <>
      "this selection"]]];
  csLevels = Lookup[theory, "CS", ConstantArray[0, Length[theory["Groups"]]]];
  <|"time" -> AbsoluteTime[] - start,
    "selectedFluxes" -> Select[fluxes, CSMunitDressTest[#, csLevels] == 0 &]|>
];

(* The check of the largest flux of a Chern-Simons theory, where GenerateFluxes cannot find it by itself and
   takes it from the option "MaxFlux": the next shell of fluxes, those whose largest entry is maxFlux + 1 and
   whose bare monopole has R-charge <= ord, is expanded, and the fluxes whose sector does not vanish up to
   x^ord are given. If there are none, the fluxes up to maxFlux are enough at this order, as long as the
   sectors start later and later as the fluxes grow *)
MaxFluxCheck[theory_Association, x_, ord_, maxFlux_Integer?NonNegative] := Module[
  {start = AbsoluteTime[], shell, contributing},
  If[!scTheoryQ[theory] || !scCheckTheory[theory, x], Return[$Failed]];
  shell = Select[GenerateFluxesCombinations[theory, maxFlux + 1], Max[Abs[Flatten[#]]] == maxFlux + 1 &];
  shell = scSelectRcharge[theory, x, scDeltaData[theory], shell, ord];
  contributing = Select[shell,
    Normal[SingleFluxIndExpand[theory, x, #, ord, "PrintWarnings" -> False]["indExp"]] =!= 0 &];
  <|"checked" -> Length[shell], "contributingFluxes" -> contributing, "time" -> AbsoluteTime[] - start|>
];
MaxFluxCheck[theory_Association, x_, ord_, maxFlux_] := scFail["the largest entry maxFlux of MaxFluxCheck " <>
  "must be a non-negative integer, not ", maxFlux];

(* Good, ugly or bad, from DeltaMin, the smallest R-charge of a gauge-invariant monopole operator of nonzero
   integer flux: bad if DeltaMin < 1/2, ugly if DeltaMin = 1/2, good otherwise (for N=4 these are Delta <= 0,
   1/2 and >= 1). The class is a property of the theory, not of a sector of its background symmetries: the
   background fluxes of the index (flavour fluxes of the factors, topological fluxes Mw of ClassicalTerm) are
   set to 0 (scRowsWithoutBackground, and b = 0 in the data of Delta).
     - When the bare monopoles of the probe fluxes (entries in {-1, 0, 1}) carry no gauge charge, the
     monopoles need no dressing and DeltaMin is the smallest R-charge of the bare monopoles, exact: d, the
     minimum over the probe fluxes, bounds it from above, and every flux with Delta <= d has ||m|| <=
     d/DeltaSlope, so the minimum is over the fluxes with entries up to Floor[d/DeltaSlope]. For a slope of
     Delta <= 0 some monopole has Delta <= 0 and the theory is bad.
     - With Chern-Simons levels, or a gauge charge induced by a chiral matter content, the bare monopoles
     carry gauge charges: scTheoryClassDressed classifies the dressed monopoles.
   Only the sectors that the index keeps count: a zero topological fugacity projects out the sectors of odd
   total flux of a Spin(N) node (and those of nonzero class of E6/Z3, E7/Z2 with w = 0), whose monopoles do
   not exist; a probe flux of such a sector is replaced by its smallest multiple whose sector is kept
   (scKeptProbes), 2 for Spin(N).
   BadNodes are the gauge nodes where a flux on that node alone, with entries in {-1, 0, 1}, gives an R-charge
   < 1/2, UglyNodes the other gauge nodes where it gives 1/2. An index with T-links is not classified: the
   links are not Lagrangian, the reading of the index does not see them, and every key is Missing["TLinks"].
   An index with Chir written by hand cannot be dressed (the weights of its chirals are not known), nor its
   background fluxes removed: its bare monopoles are classified, with a warning. *)

(* The test of the sectors that the index keeps, a function of the flux: False for a sector projected out by
   a zero topological fugacity (scMagneticFactor and the magnetic factor of SO in ClassicalTerm). From the
   rows of the index only the numbers of the classical terms matter, so they are evaluated without
   Chern-Simons levels and background fluxes; for an index with Chir written by hand the monopole fugacity of
   scMonopole is 0 in such a sector. *)
scSectorTest[theory_, x_, rows_] := Which[
  rows === None, Function[f, scMonopole[theory, x, f] =!= 0],
  !MemberQ[rows["Classical"][[All, 5]], 0], Function[f, True],
  True, Function[f, With[{values = Thread[rows["Variables"] -> Flatten[f]]},
    (Times @@ Map[ClassicalTerm[#[[1]], #[[2]], #[[3]], #[[4]] /. values, #[[5]], 0, 0] &,
      rows["Classical"]]) =!= 0]]
];

(* The probe fluxes of the sectors that the index keeps: a probe flux whose sector is projected out is
   replaced by its smallest multiple, 2, 3 or 6 times it, whose sector is kept (2 for Spin(N), 3 for E6/Z3, 6
   for both on two nodes), so that every direction of the fluxes keeps a representative *)
scKeptProbes[probe_, keptQ_] := DeleteCases[Map[Function[f, If[TrueQ[keptQ[f]], f,
  SelectFirst[Map[#*f &, {2, 3, 6}], TrueQ[keptQ[#]] &, None]]], probe], None];

Options[TheoryClass] = {"MaxFlux" -> Automatic};
TheoryClass[theory_Association, x_, OptionsPattern[]] := Module[
  {data, slope, probe, probes, keptQ, deltas, candidates, candidateDeltas, deltaMin, flux, support, badNodes,
    uglyNodes, charged, rows, dress},
  If[!scTheoryQ[theory] || !scCheckTheory[theory, x], Return[$Failed]];
  If[!scMaxFluxOptionQ[OptionValue["MaxFlux"]], Return[$Failed]];
  If[MemberQ[scReadIndex[theory["Index"]][[All, 1]], "TLink"],
    scWarning["the index contains T-links, which are not Lagrangian: TheoryClass does not see their " <>
      "contribution to the monopoles, so it does not classify the theory"];
    Return[AssociationThread[{"Class", "DeltaMin", "Flux", "BadNodes", "UglyNodes", "DeltaSlope"},
      ConstantArray[Missing["TLinks"], 6]]]];
  probe = DeleteCases[GenerateFluxesCombinations[theory, 1], f_ /; Total[Abs[Flatten[f]]] == 0];
  If[probe === {}, Return[<|"Class" -> "good", "DeltaMin" -> Infinity, "Flux" -> None, "BadNodes" -> {},
    "UglyNodes" -> {}, "DeltaSlope" -> Infinity|>]];
  (* The data of Delta and the rows of the index without background fluxes *)
  data = scDeltaData[theory];
  If[data =!= None, data = Append[data, "b" -> 0*data["b"]]];
  slope = scDeltaSlope[theory, x, data];
  rows = scIndexRows[theory];
  If[rows =!= None, rows = scRowsWithoutBackground[rows]; dress = scDressData[theory, rows]];
  (* The probe fluxes of the sectors that the index keeps: a zero topological fugacity (Spin(N)) projects out
     some sectors, whose monopoles do not exist *)
  keptQ = scSectorTest[theory, x, rows];
  probes = scKeptProbes[probe, keptQ];
  If[probes === {}, Return[<|"Class" -> "good", "DeltaMin" -> Infinity, "Flux" -> None, "BadNodes" -> {},
    "UglyNodes" -> {}, "DeltaSlope" -> slope|>]];
  (* A bare monopole of a probe flux with a gauge charge (from the Chern-Simons terms, or induced by a chiral
     matter content) is not gauge invariant: then the monopoles are dressed *)
  charged = AnyTrue[Lookup[theory, "CS", {}], !TrueQ[# == 0] &] || If[rows =!= None,
    AnyTrue[probes, Function[f, With[{b0 = scBareCharges[theory, x, rows, dress, f]},
      b0 =!= None && AnyTrue[b0[[2]], # != 0 &]]]],
    AnyTrue[Select[MonopoleCharge[theory, x, probes], ListQ[#["GaugeCharges"]] &],
      Total[Abs[Flatten[#["GaugeCharges"]]]] != 0 &]];
  If[charged,
    If[rows =!= None,
      Return[scTheoryClassDressed[theory, x, data, slope, rows, dress, probe, probes,
        OptionValue["MaxFlux"]]]];
    scWarning["the bare monopoles carry gauge charges, but the index contains Chir written by hand, so " <>
      "their dressing is not computed: the class is the one of the bare monopoles. Write the chirals with " <>
      "ChirRep to classify the dressed monopoles"]
  ];
  deltas = scDelta[theory, x, data, probes];
  (* The exact minimum over the nonzero integer fluxes of the sectors that the index keeps *)
  {candidates, candidateDeltas} = If[slope > 0 && Min[deltas]/slope > 1,
    With[{c = Complement[Select[DeleteCases[GenerateFluxesCombinations[theory, Floor[Min[deltas]/slope]],
      f_ /; Total[Abs[Flatten[f]]] == 0], keptQ], probes]},
      {Join[probes, c], Join[deltas, If[c === {}, {}, scDelta[theory, x, data, c]]]}],
    {probes, deltas}];
  deltaMin = Min[candidateDeltas];
  flux = candidates[[First[FirstPosition[candidateDeltas, deltaMin]]]];
  (* The gauge nodes where each probe flux is nonzero *)
  support = Map[Function[f, Select[Range[Length[f]], Function[a, AnyTrue[f[[a]], # != 0 &]]]], probes];
  badNodes = Union @@ MapThread[If[#1 < 1/2 && Length[#2] == 1, #2, {}] &, {deltas, support}];
  uglyNodes = Complement[Union @@ MapThread[If[#1 == 1/2 && Length[#2] == 1, #2, {}] &, {deltas, support}],
    badNodes];
  <|
    "Class" -> Which[!(slope > 0) || deltaMin < 1/2, "bad", deltaMin == 1/2, "ugly", True, "good"],
    "DeltaMin" -> deltaMin,
    "Flux" -> flux,
    "BadNodes" -> badNodes,
    "UglyNodes" -> uglyNodes,
    "DeltaSlope" -> slope
  |>
];


(* ::Subsection:: *)
(*The dressed monopoles*)


(* The bare monopole of flux m with gauge charges q is not gauge invariant. The gauge-invariant operators of
   its sector multiply it by the chirals that are massless in the monopole background, the terms with phi =
   rho.m + b = 0 (the zero modes), in a product whose weights cancel q. The dressed R-charge of the sector is
   Delta(m) plus the smallest R-charge of such a product (scDressing):
     minimise Sum_r R_r n_r   with   Sum_r n_r rho_r = -q,   n_r >= 0 integers,
   over the zero modes r of weight rho_r != 0; Infinity when no product cancels q, and then the sector has no
   gauge-invariant chiral operator. Weight zero is necessary for the invariance under the group left unbroken
   by the flux, so the dressed R-charge is a lower bound of the R-charge of the gauge-invariant chiral
   operators of the sector, exact when the flux breaks the gauge group to its maximal torus. *)

(* The rows of the index (scIndexRows) without background fluxes: the constant part of the flux of every
   chiral term (the flux of its flavour factors) and the topological flux Mw of every ClassicalTerm set to
   0 *)
scRowsWithoutBackground[rows_] := With[{zero = Thread[rows["Variables"] -> 0]},
  Join[rows, <|
    "Chirals" -> Map[{#[[1]] - (#[[1]] /. zero), #[[2]], #[[3]]} &, rows["Chirals"]],
    "Classical" -> Map[ReplacePart[#, 6 -> 0] &, rows["Classical"]]|>]];

(* The chiral terms read once:
     "W", "b"     phi = W.m + b of every chiral term, m the flattened gauge flux
     "Weights"    its gauge weight: the exponents of the gauge Cartans in its monomial, flattened as m,
     traceless on the SU nodes (as the gauge charges of MonopoleCharge)
     "R"          its R-charge
     "Parts"      its monomial split by scMonomialParts, for scMonopoleFromRows *)
scDressData[theory_, rows_] := Module[{ranks = theory["Ranks"], cartans = theory["Cartans"],
  groups = theory["Groups"], bases, parts, weights, constants, phiRows, starts, a},
  If[rows["Chirals"] === {},
    Return[<|"W" -> {}, "b" -> {}, "Weights" -> {}, "R" -> {}, "Parts" -> {}|>]];
  bases = Flatten[Table[cartans[[a]][i], {a, 1, Length[cartans]}, {i, 1, ranks[[a]]}]];
  parts = Map[scMonomialParts, rows["Chirals"][[All, 2]]];
  weights = Map[Lookup[Association[scSumRules[#[[2]]]], bases, 0] &, parts];
  starts = Most[Prepend[Accumulate[ranks], 0]];
  Do[If[groups[[a]] == "SU",
    weights[[All, starts[[a]] + Range[ranks[[a]]]]] =
      Map[# - Mean[#] &, weights[[All, starts[[a]] + Range[ranks[[a]]]]]]],
    {a, 1, Length[ranks]}];
  {constants, phiRows} = Normal /@ CoefficientArrays[rows["Chirals"][[All, 1]], rows["Variables"]];
  If[!MatrixQ[phiRows], phiRows = ConstantArray[0, {Length[rows["Chirals"]], Length[rows["Variables"]]}]];
  <|"W" -> phiRows, "b" -> constants, "Weights" -> weights, "R" -> rows["Chirals"][[All, 3]],
    "Parts" -> parts|>
];

(* {Delta, q} of the bare monopole of flux "flux", q its flattened gauge charges; None for a sector that the
   index projects out *)
scBareCharges[theory_, x_, rows_, dress_, flux_] := With[{record = scMonopoleRecord[theory, x,
  rows["FlavourGroups"], flux, scMonopoleFromRows[rows, dress["Parts"], flux]]},
  If[NumericQ[record["Delta"]], {record["Delta"], Flatten[record["GaugeCharges"]]}, None]];

(* The zero modes of the flux: {weight, R} of the chiral terms with phi = 0, weight != 0 and R >= 0, the
   equal weights merged with the smallest R *)
scZeroModes[dress_, flux_] := Module[{phi, modes},
  If[dress["R"] === {}, Return[{}]];
  phi = dress["W"] . Flatten[flux] + dress["b"];
  modes = Select[Transpose[{dress["Weights"], dress["R"], phi}],
    #[[3]] == 0 && #[[2]] >= 0 && AnyTrue[#[[1]], Function[c, c != 0]] &];
  Map[{#[[1, 1]], Min[#[[All, 2]]]} &, GatherBy[modes[[All, 1 ;; 2]], First]]
];

(* Whether an entry of q is charged under no zero mode, so that no product of zero modes cancels q *)
scUncoverableQ[modes_, q_] := modes === {} ||
  AnyTrue[Range[Length[q]], Function[j, q[[j]] != 0 && AllTrue[modes[[All, 1, j]], # == 0 &]]];

(* The smallest R-charge of a product of zero modes that cancels the gauge charges q; Infinity when there is
   none, or when it is surely >= cap: every zero mode of weight rho costs at least gamma ||rho||_1, gamma the
   smallest R/||rho||_1, so the product costs at least gamma ||q||_1 *)
scDressing[dress_, flux_, q_, cap_] := Module[{modes, gamma, n, vars, solution},
  If[AllTrue[q, # == 0 &], Return[0]];
  modes = scZeroModes[dress, flux];
  If[scUncoverableQ[modes, q], Return[Infinity]];
  gamma = Min[Map[#[[2]]/Total[Abs[#[[1]]]] &, modes]];
  If[gamma*Total[Abs[q]] >= cap, Return[Infinity]];
  vars = Array[n, Length[modes]];
  solution = Quiet[Minimize[{modes[[All, 2]] . vars,
    (And @@ Thread[Transpose[modes[[All, 1]]] . vars == -q]) && (And @@ Thread[vars >= 0]) &&
      Element[vars, Integers]}, vars]];
  If[ListQ[solution] && NumericQ[First[solution]], First[solution], Infinity]
];

(* The dressed R-charge of the sector of "flux": Infinity when the sector is projected out or has no dressing,
   or when it is surely >= cap *)
scDressedDelta[theory_, x_, rows_, dress_, flux_, cap_ : Infinity] := Module[
  {bare = scBareCharges[theory, x, rows, dress, flux]},
  If[bare === None, Return[Infinity]];
  bare[[1]] + scDressing[dress, flux, bare[[2]], cap - bare[[1]]]
];

(* Prices pi_a >= 0 of the gauge nodes such that every chiral term of weight rho != 0 and R >= 0 has
   Sum_a pi_a ||rho_a||_1 <= R, rho_a the part of rho on the node a: then a product of zero modes that
   cancels q costs at least Sum_a pi_a ||q_a||_1. Among them the ones that maximise Sum_a |k_a| pi_a, k_a the
   Chern-Simons levels, by linear programming (each price at most the largest R, so that a node that no chiral
   touches has a finite price) *)
scNodePrices[dress_, ranks_, cs_] := Module[{letters, p, vars, cap, solution},
  letters = Select[Transpose[{dress["Weights"], dress["R"]}],
    #[[2]] >= 0 && AnyTrue[#[[1]], Function[c, c != 0]] &];
  If[letters === {}, Return[ConstantArray[0, Length[ranks]]]];
  vars = Array[p, Length[ranks]];
  cap = Max[letters[[All, 2]]];
  solution = Quiet[Maximize[{Abs[cs] . vars, And @@ Join[Thread[0 <= vars <= cap],
    Map[Function[l, Map[Total[Abs[#]] &, TakeList[l[[1]], ranks]] . vars <= l[[2]]], letters]]}, vars]];
  If[ListQ[solution] && AllTrue[vars /. solution[[2]], NumericQ], vars /. solution[[2]],
    ConstantArray[0, Length[ranks]]]
];

(* The classification of a theory whose bare monopoles carry gauge charges: DeltaMin is the smallest dressed
   R-charge over the nonzero fluxes with entries up to max, looked for in the order of Delta, which the
   dressing can only increase. probe are the probe fluxes (entries in {-1, 0, 1}), probes those of the sectors
   that the index keeps (scKeptProbes). With d the smallest dressed R-charge of probes, max is:
     - the largest entry given by the option "MaxFlux", when it is an integer;
     - otherwise Floor[d/s] for a slope s > 0 such that s ||m|| bounds the dressed R-charge from below, which
     makes DeltaMin exact. The slopes used:
       the slope of Delta, DeltaSlope, when it is > 0, since the dressing only adds to Delta;
       the slopes of two lower bounds Delta(m) + cost(m), homogeneous of degree 1 in m: cost =
       gamma_m ||q||_1, gamma_m the smallest R/||rho||_1 of the zero modes of m, and cost = Sum_a pi_a
       ||q_a||_1 with the prices of scNodePrices; both are Infinity when the zero modes cannot cancel q.
       The minimum of such a bound over ||m|| = 1 is the one over probe when the hyperplanes where it changes
       are of the form m_i = 0 or m_i = +-m_j: classical weights of the chirals (as in scDeltaSlope) and a
       matter content that induces no gauge charge (every chiral term with its opposite), so that q is set by
       the Chern-Simons levels;
     - 2 when there is no such slope, with a warning. *)
scTheoryClassDressed[theory_, x_, data_, slope_, rows_, dress_, probe_, probes_, maxOption_] := Module[
  {ranks = theory["Ranks"], values, d, probeBare, classicalQ, keys, nonChiralQ, prices, rowsAll, lowerBound,
    bounds, slope0, max, best, bestFlux, candidates, bare, value, support, badNodes, uglyNodes, i},
  (* The dressed R-charges of the probe fluxes of the sectors that the index keeps: exact on the fluxes on
     one node (for BadNodes and UglyNodes), the others in the order of Delta and only when they can be
     smaller than the smallest so far *)
  support = Map[Function[f, Select[Range[Length[f]], Function[a, AnyTrue[f[[a]], # != 0 &]]]], probes];
  values = ConstantArray[Infinity, Length[probes]];
  Do[If[Length[support[[i]]] == 1, values[[i]] = scDressedDelta[theory, x, rows, dress, probes[[i]]]],
    {i, 1, Length[probes]}];
  d = Min[values];
  probeBare = scDelta[theory, x, data, probes];
  Do[
    If[probeBare[[i]] >= d, Break[]];
    If[Length[support[[i]]] != 1,
      values[[i]] = scDressedDelta[theory, x, rows, dress, probes[[i]], d]; d = Min[d, values[[i]]]],
    {i, Ordering[probeBare]}];
  (* The largest entry of the fluxes *)
  bounds = {};
  If[d < Infinity && slope > 0, AppendTo[bounds, Floor[d/slope]]];
  classicalQ = AllTrue[Join[data["W"], dress["W"]], scBTypeQ] &&
    NoneTrue[Transpose[{theory["Groups"], ranks}], #[[1]] == "SU" && #[[2]] >= 3 &] &&
    NoneTrue[theory["Groups"], scExceptionalQ];
  keys = Transpose[{dress["Weights"], dress["W"], dress["b"]}];
  nonChiralQ = Sort[keys] === Sort[-keys];
  If[d < Infinity && classicalQ && nonChiralQ,
    prices = scNodePrices[dress, ranks, Lookup[theory, "CS", ConstantArray[0, Length[ranks]]]];
    (* A lower bound of the dressed R-charge of the flux f, with the cost of the dressing bounded by cost. It
       is a function of every flux, also of a sector that the index projects out, since the kept multiples of
       that flux lie in its direction: the topological fugacities are set to 1 (rowsAll), and every probe
       flux is used *)
    rowsAll = Join[rows, <|"Classical" -> Map[ReplacePart[#, 5 -> 1] &, rows["Classical"]]|>];
    lowerBound[f_, cost_] := With[{b0 = scBareCharges[theory, x, rowsAll, dress, f]},
      Which[b0 === None, Infinity, AllTrue[b0[[2]], # == 0 &], b0[[1]],
        True, With[{modes = scZeroModes[dress, f]},
          If[scUncoverableQ[modes, b0[[2]]], Infinity, b0[[1]] + cost[modes, b0[[2]]]]]]];
    slope0 = Max[
      Min[Map[lowerBound[#, Function[{modes, q},
        Min[Map[#[[2]]/Total[Abs[#[[1]]]] &, modes]]*Total[Abs[q]]]] &, probe]],
      Min[Map[lowerBound[#, Function[{modes, q},
        prices . Map[Total[Abs[#]] &, TakeList[q, ranks]]]] &, probe]]];
    If[slope0 > 0, AppendTo[bounds, Floor[d/slope0]]]];
  max = Which[
    IntegerQ[maxOption] && maxOption >= 0, maxOption,
    bounds =!= {}, Min[bounds],
    True,
    scWarning["TheoryClass cannot prove a lower bound of the R-charge of the dressed monopoles that grows " <>
      "with the flux, so it looks only at the fluxes with entries up to 2: the class is likely right, but " <>
      "not certified. Give a larger \"MaxFlux\" to check more"];
    2];
  (* The smallest dressed R-charge, the fluxes taken in the order of Delta *)
  best = d;
  bestFlux = If[d < Infinity, probes[[First[Ordering[values, 1]]]], None];
  candidates = DeleteCases[GenerateFluxesCombinations[theory, max], f_ /; Total[Abs[Flatten[f]]] == 0];
  bare = If[candidates === {}, {}, scDelta[theory, x, data, candidates]];
  Do[
    If[bare[[i]] >= best, Break[]];
    value = scDressedDelta[theory, x, rows, dress, candidates[[i]], best];
    If[value < best, best = value; bestFlux = candidates[[i]]],
    {i, Ordering[bare]}];
  (* The nodes, from the probe fluxes on one node *)
  badNodes = Union @@ MapThread[If[#1 < 1/2 && Length[#2] == 1, #2, {}] &, {values, support}];
  uglyNodes = Complement[Union @@ MapThread[If[#1 == 1/2 && Length[#2] == 1, #2, {}] &, {values, support}],
    badNodes];
  <|
    "Class" -> Which[best < 1/2, "bad", best == 1/2, "ugly", True, "good"],
    "DeltaMin" -> best,
    "Flux" -> bestFlux,
    "BadNodes" -> badNodes,
    "UglyNodes" -> uglyNodes,
    "DeltaSlope" -> slope
  |>
];


(* ::Section:: *)
(*7. Expansion of the index*)


(* Expand the index of the "theory" in a single flux sector "fluxes" up to the order "ord" in the R-symmetry
   fugacity "x": every q-Pochhammer symbol is expanded, then the integrand is series-expanded in x and the
   residues (the constant term in the Cartans) are taken node by node. The Mult factor is not included. For
   SU(n) the last Cartan is fixed by z[1]...z[n] = 1. For an exceptional node whose vector multiplet is
   written with Vec, the residue is the sum of scWeylResidue (Weyl character formula), Vec leaving out the
   factors of the unbroken roots (scWeylRecord); the result is the same as with the Haar measure. Option
   "Print" -> True prints the progress. *)
Options[SingleFluxIndExpand] = {"Print" -> False, "PrintWarnings" -> True};
SingleFluxIndExpand[theory_Association, x_, fluxes_List, ord_, OptionsPattern[]] :=
Module[{indexFunction, groupList, rankList, cartanList, printBool, n, QPochExp, expTime, ind, tmp, resTime,
  time, indExp, i, j, k, lead, den, base, rawLead, numArgs, denArgs, links, weylNodes, weylNode, others,
  exactLead, warnings = {}},
  (****************************************)
  (**** Initial definitions and checks ****)
  (****************************************)
  If[!scTheoryQ[theory] || !scCheckTheory[theory, x], Return[$Failed]];
  If[!scFluxQ[theory, fluxes],
    Return[scFail["the flux does not fit the theory: give one list per gauge node, of length its rank, " <>
    "summing to 0 for SU(n), such as {{1, 0}, {1}} for U(2) x U(1)"]]];
  indexFunction = theory["Index"];
  groupList = theory["Groups"];
  rankList = theory["Ranks"];
  cartanList = theory["Cartans"];
  printBool = TrueQ[OptionValue["Print"]];
  (* Number of gauge nodes *)
  n = Length[rankList];
  (* QPochhammer expansion *)
  QPochExp[a_, y_, l_, ordQPoch_] := Series[QPochhammer[a, y^l], {y, 0, ordQPoch}] // Normal;
  (****************************************)
  (*********** Index expansion ************)
  (****************************************)
  (* Index expansion *)
  expTime = AbsoluteTiming[
    (* While the index is built, every T-link records the order of its expansion and its lowest power of x,
       and every vector multiplet of an exceptional group records {G, z, M} (its residue by the Weyl
       formula) *)
    Block[{scTLinkRecord = {}, scWeylRecord = {}}, ind = indexFunction @@ {fluxes}; links = scTLinkRecord;
      weylNodes = scWeylRecord];
    (* SU(n): the last Cartan is fixed by z[1]...z[n]=1 *)
    ind = ind /. Flatten[Table[If[groupList[[i]] == "SU",
      {cartanList[[i]][rankList[[i]]] -> 1/Product[cartanList[[i]][k], {k, 1, rankList[[i]] - 1}]}, {}],
      {i, 1, n}]];
    ind = Normal[ind] /. {x -> x^2} // PowerExpand;
    (* Rational R-charges: x -> x^den makes every power of x an integer, den being the least common multiple
       of the denominators of the exponents (1 for integer and half-integer R-charges: nothing changes) *)
    den = Cases[ind, Power[x, e_] :> e, {0, Infinity}];
    den = If[den =!= {} && AllTrue[den, MatchQ[#, _Integer | _Rational] &], LCM @@ Map[Denominator, den], 1];
    If[den > 1, ind = PowerExpand[ind /. {x -> x^den}]];
    base = 4*den;
    If[printBool, Print["Applying the QPochExpansion to every single QPochhammer in the index ..."]];
    (* The rest of the integrand starts at x^lead (in the rescaled variable): the QPochhammers are needed up
       to x^(2 ord den - lead), since a term x^p of theirs contributes at x^(p + lead) or higher. lead is the
       sum of the lowest powers of the factors without the QPochhammers. It is used as it is when the
       QPochhammers are factors of the integrand and the other factors are polynomials in powers of x, as
       all the blocks of the package are: a sector whose bare monopole starts at x^Delta then needs the
       QPochhammers only up to the order ord - Delta. Otherwise only a negative lead is used, and with a
       lead that is not numeric nothing changes *)
    lead = Total[Map[Exponent[#, x, Min] &,
      If[Head[#] === Times, List @@ #, {#}] &[ind /. QPochhammer[__] -> 1]]];
    others = Select[If[Head[ind] === Times, List @@ ind, {ind}],
      !MatchQ[#, QPochhammer[__] | Power[QPochhammer[__], _]] &];
    exactLead = FreeQ[others, QPochhammer] && Cases[others, e_ /; !FreeQ[e, x] && !MatchQ[e,
      x | Power[x, _?NumericQ] | _Plus | _Times | Power[_, _Integer?Positive]], {1, Infinity}] === {};
    (* The QPochhammers whose argument has a negative power of x. In a numerator (a chiral of R-charge > 2)
       the factors 1 - a x^(base j) with a negative power lower the leading power, and enter lead; in a
       denominator (a chiral of R-charge < 0) the expansion in x is not valid *)
    denArgs = Cases[ind, Power[QPochhammer[a_, _], e_ /; e < 0] :> a, {0, Infinity}];
    numArgs = Cases[ind /. Power[QPochhammer[__], e_ /; e < 0] -> 1, QPochhammer[a_, _] :> a, {0, Infinity}];
    lead = lead + Total[Map[Function[a, With[{p = Exponent[a, x, Min]},
      If[NumericQ[p] && p < 0, Sum[p + base*j, {j, 0, Ceiling[-p/base] - 1}], 0]]], numArgs]];
    If[AnyTrue[Map[Exponent[#, x, Min] &, denArgs], NumericQ[#] && # < 0 &],
      AppendTo[warnings, "a chiral has a negative R-charge in this flux background, so the expansion in " <>
        "powers of x is not valid: check the R-charges of the fields"]];
    rawLead = lead;
    lead = Which[!NumericQ[lead], 0, exactLead, Floor[lead], True, Min[0, Floor[lead]]];
    (* A T-link expanded up to x^L, with lowest power x^b, in an integrand whose other factors start at
       x^rest: the link is needed up to x^(ord - rest) *)
    If[NumericQ[rawLead], Scan[Function[link, With[{rest = rawLead/(2*den) - link[[2]]},
      If[NumericQ[rest] && link[[1]] + rest < ord,
        AppendTo[warnings, "a T-link is expanded to a lower order than its flux sector needs, the rest " <>
          "of the integrand starting at a negative power of x: write its order as " <>
          "linkOrder[gaugeFluxes], with linkOrder = TLinkOrder[theory, x, ord]"]]]], links]];
    tmp = ind /. QPochhammer[a_, x^base] :> QPochExp[a, x, base, Max[0, 2*ord*den - lead]];
    If[printBool, Print["Expanding the non-integrated index ..."]];
    tmp = Series[tmp, {x, 0, 2*ord*den}];
  ][[1]];
  If[printBool, Print["Time for the index expansion: ", expTime, "s"]];
  (* Residues *)
  If[printBool, Print["Taking the residues ..."]];
  resTime = Table[
    With[{residueTime = AbsoluteTiming[
      weylNode = SelectFirst[weylNodes, #[[2]] === cartanList[[i]] &, None];
      If[weylNode === None,
        Do[tmp = Coefficient[tmp, cartanList[[i]][j], 0], {j, 1, rankList[[i]]}],
        tmp = scWeylResidue[Normal[tmp], weylNode[[1]], weylNode[[2]], weylNode[[3]]]]][[1]]},
      If[printBool, Print["Residue ", i, ": ", residueTime, "s"]];
      residueTime],
    {i, 1, n}];
  (* Result *)
  indExp = Series[Normal[tmp] /. {x -> x^(1/(2*den))}, {x, 0, ord}] // ExpandAll;
  time = expTime + Total[resTime];
  If[printBool, Print["Total evaluation time: ", time]];
  (****************************************)
  (**************** Output ****************)
  (****************************************)
  (* The warnings are printed here, or left to the caller (IndExpand prints each of them once) *)
  warnings = DeleteDuplicates[warnings];
  If[TrueQ[OptionValue["PrintWarnings"]], Scan[scWarning, warnings]];
  <|"time" -> time, "indExp" -> indExp, "warnings" -> warnings|>
];


(* The folder of the option "Save" as an absolute path: a leading ~ is the home directory, and a relative
   folder is taken from the directory of the session, Directory[] *)
scSaveFolder[folder_String] := ExpandFileName[StringReplace[folder,
  RegularExpression["^~(?=/|$)"] -> $HomeDirectory]];

(* Expand the index of the "theory" summed over the list of flux sectors "fluxes", each weighted by Mult, up
   to the order "ord" in "x", in parallel. A sector that takes longer than "maxtime" seconds is set to zero.
   SAVING: with the option "Save" -> <|"Folder" -> folder, "FileName" -> filename|> the folder is created if
   it does not exist, and after every contributing sector the list of the results is written with
   Put[allResults, folder <> "/" <> filename <> ".m"]. Without the option nothing is saved. The file is
   written by the parallel kernels: the folder is made absolute first (a relative folder is taken from the
   directory of the session, Directory[], which the parallel kernels do not share), and the writing is a
   critical section (the lock scSaveLock), so that two kernels never write the file at the same time. *)
Options[IndExpand] = {"Save" -> None};
IndExpand[theory_Association, x_, fluxes_List, ord_, maxtime_, OptionsPattern[]] :=
Module[{save, saveOn, saveFolder, saveName, time, tmp, tmpIndExp, tmpTime, allResults, contributingFluxes,
  indExp, i, tmpWarnings, allWarnings},
  (****************************************)
  (**** Initial definitions and checks ****)
  (****************************************)
  If[!scTheoryQ[theory] || !scCheckTheory[theory, x], Return[$Failed]];
  If[!AllTrue[fluxes, scFluxQ[theory, #] &],
    Return[scFail["some fluxes do not fit the theory: give every flux with one list per gauge node, of " <>
    "length its rank and summing to 0 for SU(n), such as {{1, 0}, {1}} for U(2) x U(1)"]]];
  (* Saving: "Save" -> <|"Folder" -> folder, "FileName" -> filename|>, or None *)
  save = OptionValue["Save"];
  saveOn = AssociationQ[save];
  {saveFolder, saveName} = If[saveOn, {Lookup[save, "Folder", None], Lookup[save, "FileName", None]},
    {None, None}];
  If[saveOn && !(StringQ[saveFolder] && StringQ[saveName]),
    Return[scFail["\"Save\" must be <|\"Folder\" -> folder, \"FileName\" -> filename|>, with two strings"]]];
  (* The folder as an absolute path, created if it does not exist *)
  If[saveOn, saveFolder = scSaveFolder[saveFolder]];
  If[saveOn && Not[DirectoryQ[saveFolder]], CreateDirectory[saveFolder]];
  (****************************************)
  (*********** Index expansion ************)
  (****************************************)
  (* Index expansion, residues and summation over fluxes *)
  contributingFluxes = {};
  allResults = {};
  allWarnings = {};
  (* To properly manage variables and write on the file inside the ParallelDo *)
  SetSharedVariable[contributingFluxes, allResults, allWarnings];
  time = Monitor[
    AbsoluteTiming[
      (* saveBool, folder and filename are written into the body sent to the subkernels: a local variable of
         Module would have no value there *)
      With[{saveBool = saveOn, folder = saveFolder, filename = saveName},
        ParallelDo[
          TimeConstrained[
            (* The multiplicity weights the expansion of the sector, not its time *)
            tmp = SingleFluxIndExpand[theory, x, fluxes[[i]], ord, "PrintWarnings" -> False];
            tmpIndExp = (Times @@ MapThread[Mult, {theory["Groups"], fluxes[[i]]}])*tmp["indExp"];
            tmpTime = tmp["time"];
            tmpWarnings = tmp["warnings"],
            maxtime,
            tmpIndExp = 0;
            tmpWarnings = {};
            Print["The computation for the flux ", fluxes[[i]],
              " exceeded the maximum time and has been aborted"]
          ];
          (* The warnings of the sector *)
          If[tmpWarnings =!= {}, AppendTo[allWarnings, tmpWarnings]];
          (* If the result is non zero, save it in filename.m *)
          If[Not[Normal[tmpIndExp] === 0],
            AppendTo[allResults, {tmpTime, fluxes[[i]], tmpIndExp}];
            If[saveBool, CriticalSection[{scSaveLock}, Put[allResults, folder <> "/" <> filename <> ".m"]]];
          ];
          (* If the result is non zero, save the flux *)
          If[Not[Normal[tmpIndExp] === 0], AppendTo[contributingFluxes, fluxes[[i]]]],
          {i, 1, Length[fluxes]}]
      ]
    ][[1]],
    Column[{Style["Index expansion [in progress...]", 12]}, Center]
  ];
  (* The warnings of the sectors, each printed once with the number of sectors *)
  Scan[scWarning[#[[1]], " (in ", #[[2]], " flux sectors)"] &, Tally[Flatten[allWarnings]]];
  (* Result *)
  indExp = Sum[allResults[[i, 3]], {i, 1, Length[allResults]}];
  indExp = Series[indExp, {x, 0, ord}] // ExpandAll;
  (****************************************)
  (**************** Output ****************)
  (****************************************)
  Return[<|"time" -> time, "indExp" -> indExp, "contributingFluxes" -> Sort[contributingFluxes]|>];
];


(* Read a file written by IndExpand: Get gives the list of the records {time, flux, expansion}; the times are
   added, the expansions summed and re-expanded, the fluxes sorted. The first form builds the path from the
   association of the option "Save" of IndExpand, as IndExpand does. *)
IndExpandLoad[save_Association, x_, ord_] := If[StringQ[Lookup[save, "Folder", None]] &&
  StringQ[Lookup[save, "FileName", None]],
  IndExpandLoad[scSaveFolder[save["Folder"]] <> "/" <> save["FileName"] <> ".m", x, ord],
  scFail["the file must be given as <|\"Folder\" -> folder, \"FileName\" -> filename|>, with two strings, " <>
    "as in the option \"Save\" of IndExpand, or as the path of the file"]];
IndExpandLoad[file_String, x_, ord_] := Module[{records},
  If[!FileExistsQ[file],
    Return[scFail["the file ", file,
    " does not exist: give the path of a file saved by IndExpand with the option \"Save\""]]];
  records = Get[file];
  <|
    "time" -> Total[records[[All, 1]]],
    "indExp" -> If[records === {}, 0, ExpandAll[Series[Total[records[[All, 3]]], {x, 0, ord}]]],
    "contributingFluxes" -> Sort[records[[All, 2]]]
  |>
];


(* The Hilbert series limit of an expanded index, given as the association of IndExpand or as its expansion: x
   is replaced by (h c)^(1/2) and t by (h/c)^p, or by (c/h)^p for the mirror branches; the Higgs branch keeps
   the c^0 term and expands in h, the Coulomb branch keeps the h^0 term and expands in c. A term x^n t^m of
   the index survives only when its two powers of h and c are n/2 +- m p with the vanishing one equal to 0, so
   it gives the power n of the variable of the series: the series is reliable up to the order of the index,
   and is cut there when ord is larger.
     expansion        the expansion of the index
     indexOrder       the largest power of x it knows: (nmax - 1)/den for SeriesData[x, 0, coefficients, nmin,
     nmax, den], Infinity for an expression without O[x]
     order            the order of the series: the smaller of ord and indexOrder, with a warning when ord is
     larger
     higgsQ, mirrorQ  which of the two limits, and whether t is inverted
     small, big       the variable set to zero and the variable of the series
   The variables x, t, h, c are checked first, as in the other functions: symbols with no value, each in one
   role. *)
Options[HSLimit] = {"AxialPower" -> 1/4};
HSLimit[index_, {x_, t_}, {h_, c_}, branch_, ord_, OptionsPattern[]] := Module[
  {expansion, indexOrder, order, higgsQ, mirrorQ, p, expr, small, big},
  (* The variables and the branch *)
  If[!scCheckVariables[{{"the R-symmetry fugacity", {x}}, {"the axial fugacity", {t}},
    {"the variables of the Hilbert series", {h, c}}}],
    Return[$Failed]];
  If[!MemberQ[{"HB", "CB", "m_HB", "m_CB", "CSM_A", "CSM_B"}, branch],
    Return[scFail["the branch ", branch,
      " is not known: use \"HB\", \"CB\", \"m_HB\", \"m_CB\", \"CSM_A\" or \"CSM_B\""]]];
  (* The expansion and the order up to which the series is reliable *)
  expansion = If[AssociationQ[index], index["indExp"], index];
  If[expansion =!= 0 && FreeQ[expansion, x],
    Return[scFail["the index is not written with the R-symmetry fugacity ", x,
    ": give the R-symmetry fugacity of the index"]]];
  indexOrder = If[Head[expansion] === SeriesData && expansion[[1]] === x,
    (expansion[[5]] - 1)/expansion[[6]], Infinity];
  If[ord > indexOrder,
    scWarning["the index is known up to ", x, "^", indexOrder,
      ", so the Hilbert series is reliable up to the order ", indexOrder, ", not ", ord,
      ": expand the index to a higher order for more terms"]];
  order = Min[ord, indexOrder];
  (* The limit *)
  higgsQ = MemberQ[{"HB", "m_HB", "CSM_A"}, branch];
  mirrorQ = MemberQ[{"m_HB", "m_CB", "CSM_A", "CSM_B"}, branch];
  p = OptionValue["AxialPower"];
  expr = Expand[PowerExpand[Normal[expansion] /. {x :> h^(1/2)*c^(1/2),
    t :> If[mirrorQ, c^p*h^(-p), h^p*c^(-p)]}]];
  {small, big} = If[higgsQ, {c, h}, {h, c}];
  If[expr =!= 0 && Exponent[expr, small, Min] < 0,
    scWarning["the index has negative powers of ", small, " (the lowest is ", small, "^",
      Exponent[expr, small, Min], "), so the limit on the branch ", branch, " diverges: only the ", small,
      "^0 term is kept. Check the axial fugacity (in an N=4 theory the hypers carry t and the adjoint " <>
      "chirals t^-2), the branch (\"HB\" and \"CB\", or \"m_HB\" and \"m_CB\" on the mirror side), the " <>
      "option \"AxialPower\", and that the theory has no free sector"]];
  ExpandAll[Series[Coefficient[expr, small, 0], {big, 0, order}]]
];


(* ::Section:: *)
(*8. T-links*)


(* Index of the T[SU(N)] theory, U(1) - U(2) - ... - U(N-1) - [SU(N)], integrated over its gauge group. f are
   the SU(N) Cartans of the Higgs branch symmetry, y those of the Coulomb branch symmetry, Mf and My their
   background fluxes. T[U(N)] adds the mixed CS term f_i^(My_N) y_N^(Mf_i), its conjugate the inverse
   (mixedSign = 0, +1, -1). The internal fluxes are chosen by scTLinkFluxes; the option "MaxFlux" -> max sums
   all the combinations with entries up to max instead. The result is <|"time", "indExp",
   "contributingFluxes"|>, the last being the internal fluxes whose sector is not zero. *)
Options[TSUNint] = {"MaxFlux" -> Automatic};
Options[TUNint] = {"MaxFlux" -> Automatic};
Options[TUNbarint] = {"MaxFlux" -> Automatic};
TSUNint[f_, y_, Mf_, My_, t_, x_, ord_, parallelBool_, OptionsPattern[]] := scTLink[f, y, Mf, My, t, x, ord,
  parallelBool, 0, OptionValue["MaxFlux"]];
TUNint[f_, y_, Mf_, My_, t_, x_, ord_, parallelBool_, OptionsPattern[]] := scTLink[f, y, Mf, My, t, x, ord,
  parallelBool, 1, OptionValue["MaxFlux"]];
TUNbarint[f_, y_, Mf_, My_, t_, x_, ord_, parallelBool_, OptionsPattern[]] := scTLink[f, y, Mf, My, t, x,
  ord, parallelBool, -1, OptionValue["MaxFlux"]];

(* The T[SU(N)] link as a theory: its index function, the gauge groups U(1), ..., U(N-1) and their Cartan
   variables. The two replacements at the end of the integrand make the input y^-1 work. *)
scTLinkTheory[f_, y_, Mf_, My_, t_, x_, mixedSign_] := Module[{n = Length[Mf], cartan, cartans, a, k},
  cartans = Table[Subscript[cartan, a], {a, 1, n - 1}];
  <|
    "Index" -> Function[{M}, PowerExpand[
      (
        Product[Vec["U", a, cartans[[a]], M[[a]], x], {a, 1, n - 1}]*
        Product[ChirRep[{Rep["U", a, cartans[[a]], M[[a]], "Adj"]}, t^2, RAdjN4, x], {a, 1, n - 1}]*
        Product[(y[a]/y[a + 1])^Total[M[[a]]], {a, 1, n - 1}]*
        Product[cartans[[a]][k]^(My[[a]] - My[[a + 1]]), {a, 1, n - 1}, {k, 1, a}]*
        Product[HyperRep[{Rep["U", a, cartans[[a]], M[[a]], "F"],
          Rep["U", a + 1, cartans[[a + 1]], M[[a + 1]], "Fbar"]}, t^-1, RFundN4, x], {a, 1, n - 2}]*
        HyperRep[{Rep["U", n - 1, cartans[[n - 1]], M[[n - 1]], "F"], Rep["SU", n, f, Mf, "Fbar"]}, t^-1,
          RFundN4, x]*
        Product[f[a]^(mixedSign*My[[n]]), {a, 1, n}]*Product[y[n]^(mixedSign*Mf[[a]]), {a, 1, n}]
      ) /. {(1/h_)[j_] :> 1/h[j]} /. {Power[h_, p_][j_] :> h[j]^p}
    ]],
    "Groups" -> ConstantArray["U", n - 1],
    "Ranks" -> Range[n - 1],
    "Cartans" -> cartans
  |>
];

(* The internal fluxes of the T[SU(N)] link. With maxFlux Automatic, those whose bare monopole has R-charge <=
   ord, as GenerateFluxes would give them (the theory of the link is not checked, so that its variables may be
   those of the theory around it). The background fluxes Mf enter the hypers charged under SU(N) as flavour
   fluxes and lower the R-charge of the bare monopoles by at most B = Sum |c| |b|: the internal fluxes can
   then have entries larger than ord, up to Floor[(ord + B)/DeltaSlope], and taking the entries only up to ord
   would lose sectors. With an integer maxFlux, all the combinations with entries up to it. The expansion of
   the link is cut at x^ord: the theory around it must give an ord large enough for the rest of its
   integrand, which may start at a negative power of x. *)
scTLinkFluxes[theory_, x_, ord_, maxFlux_] := Module[{data, slope, fluxes},
  If[!(maxFlux === Automatic || (IntegerQ[maxFlux] && maxFlux >= 0)),
    Return[scError["the option \"MaxFlux\" of a T-link must be Automatic or a non-negative integer, not ",
      maxFlux]]];
  If[IntegerQ[maxFlux], Return[GenerateFluxesCombinations[theory, maxFlux]]];
  data = scDeltaData[theory];
  slope = If[data === None, None, scDeltaSlope[theory, x, data]];
  If[!(NumericQ[slope] && slope > 0), Return[GenerateFluxesCombinations[theory, ord]]];
  fluxes = GenerateFluxesCombinations[theory, Floor[(ord + Abs[data["c"]] . Abs[data["b"]])/slope]];
  Pick[fluxes, Map[# <= ord &, scDeltaValues[data, fluxes]]]
];

(* The link: every internal sector weighted by its multiplicity, expanded up to x^ord, with its residues (the
   constant term in the Cartans of the link); the index is their sum *)
scTLink[f_, y_, Mf_, My_, t_, x_, ord_, parallelBool_, mixedSign_,
  maxFlux_] := Module[{n = Length[Mf], theory, cartans, fluxes, sector, results, time, i, a, j},
  If[Length[Mf] != Length[My],
    Return[scError["the T[U(N)] link must be connected to two nodes of the same rank: give background " <>
    "fluxes Mf and My of the same length N"]]];
  theory = scTLinkTheory[f, y, Mf, My, t, x, mixedSign];
  cartans = theory["Cartans"];
  fluxes = scTLinkFluxes[theory, x, ord, maxFlux];
  sector[flux_] := Module[{value = Normal[Series[(Times @@ Map[Mult["U", #] &,
    flux])*theory["Index"][flux] // PowerExpand, {x, 0, ord}]]},
    Do[value = Coefficient[value, cartans[[a]][j], 0], {a, 1, n - 1}, {j, 1, a}];
    {flux, Expand[value]}
  ];
  time = AbsoluteTiming[
    results = If[parallelBool, ParallelTable[sector[fluxes[[i]]], {i, 1, Length[fluxes]}],
      Table[sector[fluxes[[i]]], {i, 1, Length[fluxes]}]]
  ][[1]];
  (* Inside SingleFluxIndExpand the link records the order of its expansion and its lowest power of x, for
     the check of the order (scTLinkRecord is a list only there) *)
  If[ListQ[scTLinkRecord],
    AppendTo[scTLinkRecord, {ord, Exponent[Expand[Total[results[[All, 2]]]], x, Min]}]];
  <|
    "time" -> time,
    "indExp" -> ExpandAll[Series[Total[results[[All, 2]]], {x, 0, ord}]],
    "contributingFluxes" -> Sort[Select[results, #[[2]] =!= 0 &][[All, 1]]]
  |>
];

(* The order up to which the T-links of the index of a theory are expanded, set from outside the expansion:
   TLinkOrder[theory, x, ord] gives a function of the gauge fluxes, written in the index as the order of the
   link, TUNint[..., linkOrder[gaugeFluxes], ...], with linkOrder = TLinkOrder[theory, x, ord] set once the
   theory is defined. In a flux sector a term of the integrand is x^a (the rest of the integrand, a >=
   Delta_rest) times x^b (the link), so the link is needed up to x^(ord - Delta_rest): the function gives ord,
   or ord - Delta_rest when Delta_rest, the R-charge of the bare monopole without the links, is negative.
   Delta_rest comes from the reading of the index, which does not see the links (and so does not evaluate
   linkOrder, not yet defined then: on fluxes that are not numbers the function gives ord). *)
TLinkOrder[theory_Association, x_, ord_] := Module[{data},
  If[!scTheoryQ[theory] || !scCheckTheory[theory, x], Return[$Failed]];
  data = scDeltaData[theory];
  If[data === None, scWarning["the index contains Chir written by hand: the T-links are expanded up to ", x,
    "^", ord]; Return[ord &]];
  Function[{flux}, If[AllTrue[Flatten[{flux}], NumericQ], ord + Max[0, -First[scDeltaValues[data, {flux}]]],
    ord]]
];


(* ::Section:: *)
(*9. Quiver matrices*)


(* The quiver matrices are those of QuiverPlot.wl (their format is described in MANUAL.md). The code below
   reads them through: the one-hot group type of a row (scOneHotType, and scOneHotRow to write it back), the
   canonical list of the links (scLinks), the default charges of a link (scDefaultCharges), the global forms
   of so(N) (scSOForm, scSOTheta) and the correspondence between a node of the matrices and a group name
   (scNodeGroup, scGroupNode). *)

(* The group types of the one-hot columns, in their order; scOneHotType reads the type of a row (the position
   of its largest entry; all zeros is U), scOneHotRow writes the columns of a type *)
scQuiverTypes = {"U", "SU", "SO", "Sp", "E"};
(* The columns of a row after the adjacency: the signed rank, the CS level, theta and the one-hot columns. The
   type E is an exceptional group, G2, F4, E6, E7 or E8 according to the rank of the node, and theta = 1
   makes a gauge E6 or E7 node the quotient E6/Z3 or E7/Z2 *)
scQuiverColumns = 3 + Length[scQuiverTypes];
(* The matrices of a quiver given as Quiver or as {Quiver, Charges}: {Quiver, Charges}, with no charges in the
   first case, or $Failed with a message for a matrix that is not n x (n+8) *)
scQuiverSpec[spec_] := Module[{qv, ch},
  {qv, ch} = Which[
    MatrixQ[spec] && MemberQ[{7, scQuiverColumns}, Length[First[spec]] - Length[spec]], {spec, {}},
    ListQ[spec] && Length[spec] == 2, spec,
    True, {None, {}}];
  Which[
    !MatrixQ[qv], scFail["the quiver must be the matrix Quiver, or the pair {Quiver, Charges}"],
    Length[First[qv]] == Length[qv] + 7,
    scFail["the matrix Quiver is written in the earlier format, with n+7 columns: the matrices now have " <>
      "n+8 columns, the last one for the exceptional groups; append a 0 to every row"],
    Length[First[qv]] != Length[qv] + scQuiverColumns,
    scFail["the matrix Quiver has dimensions ", Dimensions[qv], ", but it needs one row of n+8 entries " <>
      "per node: the n adjacency entries, the signed rank, the CS level, theta and the group type"],
    True, {qv, ch}]
];
scOneHotType[row_List] := If[Max[Abs[row]] == 0, "U", scQuiverTypes[[First[FirstPosition[row, Max[row]]]]]];
scOneHotRow[type_String] := Map[Boole[# == type] &, scQuiverTypes];

(* The canonical list of the links, one {tail, head, dir, halfQ} per link, in the order of QuiverEdgeList of
   QuiverPlot.wl: i = 1..n, j = i..n, and inside a pair the i -> j chirals before the j -> i ones. dir is 0
   for a hyper and on the diagonal, +1 and -1 for the chirals of the two directions; halfQ marks a half link.
   A symmetric pair of entries is read as hypers, an asymmetric one as chirals. *)
scLinks[A_] := Module[{n = Length[A], out = {}, specs, i, j, h},
  (* A multiplicity m gives Floor[m] full links and, if a half is left over, one half link *)
  specs[m_] := Join[ConstantArray[False, Floor[m]], If[FractionalPart[m] > 0, {True}, {}]];
  Do[
    Which[
      i == j, Do[AppendTo[out, {i, i, 0, h}], {h, specs[A[[i, i]]]}],
      A[[i, j]] == 0 && A[[j, i]] == 0, Null,
      A[[i, j]] == A[[j, i]], Do[AppendTo[out, {i, j, 0, h}], {h, specs[A[[i, j]]]}],
      True,
      Do[AppendTo[out, {i, j, 1, h}], {h, specs[A[[i, j]]]}];
      Do[AppendTo[out, {j, i, -1, h}], {h, specs[A[[j, i]]]}]
    ],
    {i, 1, n}, {j, i, n}];
  out
];

(* Default {R, axial} of a link: 1 and -2 for an adjoint chiral, 1/2 and +1 for everything else *)
scDefaultCharges[{i_, j_, dir_, half_}] := If[i == j && half, {1, -2}, {1/2, 1}];

(* The explanation of the error of QuiverIndex for the gauge node a of type so(N) whose chi is gauged (the
   group is O(N)) or generic (the group is SO(N), with the fugacity chi of the charge conjugation): its two
   sectors and their combination *)
scChiNodeText[a_, N_, theta_] := Module[{zeta, chi, plus, minus, zetaText},
  {zeta, chi} = scSOForm[theta];
  plus = scSOTheta[{zeta, 1}];
  minus = scSOTheta[{zeta, -1}];
  zetaText = If[zeta === "Generic", "\[Zeta] generic", "\[Zeta] = " <> If[zeta === 1, "+1", "-1"]];
  If[chi === "Gauged",
    "The gauge node " <> ToString[a] <> " has \[Theta] = " <> ToString[theta] <> ": its group is O(" <>
      ToString[N] <> ") (charge conjugation gauged, " <> zetaText <>
      "), whose index is the average of the indices of the sector \[Chi] = +1 (\[Theta] = " <>
      ToString[plus] <> ") and of the sector \[Chi] = -1 (\[Theta] = " <> ToString[minus] <> ").",
    "The gauge node " <> ToString[a] <> " has \[Theta] = " <> ToString[theta] <> ": its group is SO(" <>
      ToString[N] <> ") with the fugacity \[Chi] of the charge conjugation (" <> zetaText <>
      "), and its index is (1 + \[Chi])/2 times the index of the sector \[Chi] = +1 (\[Theta] = " <>
      ToString[plus] <> ") plus (1 - \[Chi])/2 times that of the sector \[Chi] = -1 (\[Theta] = " <>
      ToString[minus] <> ")."]
];

(* The global form of an so(N) gauge node: scSOForm maps theta to the pair {zeta, chi} of the magnetic Z2 and
   of charge conjugation, each +1, -1, "Generic" or "Gauged" (the table of MANUAL.md); scSOTheta is its
   inverse, with theta 9 or 10 when the pair is not in the table. *)
scSOForm[theta_] := Switch[theta,
  0, {"Gauged", 1}, 1, {1, 1}, 2, {-1, 1}, 3, {1, -1}, 4, {-1, -1}, 5, {1, "Gauged"}, 6, {-1, "Gauged"},
  7, {1, "Generic"}, 8, {-1, "Generic"}, 9, {"Generic", 1}, 10, {"Generic", -1}, 11, {"Generic", "Generic"},
  12, {"Generic", "Gauged"}, _, {"Generic", 1}];
scSOTheta[form_] := SelectFirst[Range[0, 12], scSOForm[#] === form &, If[form[[2]] === -1, 10, 9]];

(* A node of the matrices (type, printed rank N, chi) as a group name and the rank of the blocks
   (scNodeGroup), and back (scGroupNode): U(N), SU(N) and USp(2N) keep N, SO(2n) and SO(2n+1) have rank n,
   an exceptional node of rank 2, 4, 6, 7, 8 is G2, F4, E6, E7, E8 (QuiverIndex makes a gauge E6 or E7 node
   with theta = 1 the quotient E6/Z3 or E7/Z2; scGroupNode gives E for both, theta is set by QuiverBuild) *)
scNodeGroup[type_, N_, chi_] := Module[{label = If[chi === -1, "[\[Chi]=-1]", "[\[Chi]=+1]"]},
  Switch[type,
    "U", {"U", N}, "SU", {"SU", N}, "Sp", {"USp", N},
    "SO", If[EvenQ[N], {"SOeven" <> label, N/2}, {"SOodd" <> label, (N - 1)/2}],
    "E", Switch[N, 2, {"G2", 2}, 4, {"F4", 4}, 6, {"E6", 6}, 7, {"E7", 7}, 8, {"E8", 8}]]
];
scGroupNode[G_, n_] := Switch[scGroupType[G],
  "U", {"U", n}, "SU", {"SU", n}, "USp", {"Sp", n}, "SOeven", {"SO", 2*n}, "SOodd", {"SO", 2*n + 1},
  "G2" | "F4" | "E6" | "E7" | "E8", {"E", n}];


(* ::Subsection:: *)
(*From the matrices to the index: QuiverIndex*)


(* QuiverIndex: the theory of {Quiver, Charges}.
     1. the options give the names of the variables; the one-hot type, signed rank, CS level and theta of
     every row are read from the matrix;
     2. every node becomes <|"Group", "Rank", "Cartan", "Flux", "W", "CS"|>: a gauge node has the flux of its
     position among the gauge nodes, a flavour node the zero flux and a Cartan variable named after the first
     gauge node it is attached to (a "b" is appended when two flavour nodes would get the same name);
     3. the names are checked (scCheckVariables);
     4. every link of scLinks becomes a block with its charges {R, axial}: an adjoint is ChirRep or HyperRep
     of "Adj", a symmetric pair HyperRep or HalfHyperRep of F times Fbar (F when the second group is USp, SO,
     G2, F4, E7 or E8), a chiral ChirRep of F times Fbar (or F);
     5. the blocks are built with inert heads and put in the index function by scIndexFunction. *)
Options[QuiverIndex] = {"RFugacity" -> x, "AxialFugacity" -> t, "TopologicalFugacity" -> w,
  "GaugeCartans" -> Automatic, "FlavourCartans" -> Automatic};
QuiverIndex[spec_, OptionsPattern[]] := Module[
  {xR, tA, wT, gaugeNames, flavourNames, qv, ch, n, A, signedRank, cs, theta, types, gauge, gaugeNodes,
    flavourNodes, gaugeCartan, flavourCartan, topological, nodes, links, charges, nodeRep, headRep, blocks,
    usedNames, i, a, chiNodes, badHalves, exceptional, quotients, badLinks, badCS},
  {xR, tA, wT, gaugeNames,
    flavourNames} = OptionValue[{"RFugacity", "AxialFugacity", "TopologicalFugacity", "GaugeCartans",
    "FlavourCartans"}];
  qv = scQuiverSpec[spec];
  If[qv === $Failed, Return[$Failed]];
  {qv, ch} = qv;
  n = Length[qv];
  A = qv[[All, 1 ;; n]];
  signedRank = qv[[All, n + 1]];
  cs = qv[[All, n + 2]];
  theta = qv[[All, n + 3]];
  types = Map[scOneHotType, qv[[All, n + 4 ;; n + scQuiverColumns]]];
  (* Exceptional nodes: the ranks 2, 4, 6, 7, 8 are G2, F4, E6, E7, E8, and any other rank is no exceptional
     group; a gauge E6 or E7 node with theta = 1 is the quotient E6/Z3 or E7/Z2, and any other theta of a
     gauge exceptional node is refused (the values above 1 are reserved for fixed values of the magnetic
     fugacity) *)
  exceptional = Select[Range[n], types[[#]] == "E" && signedRank[[#]] > 0 && theta[[#]] =!= 0 &&
    !(MemberQ[{6, 7}, signedRank[[#]]] && theta[[#]] === 1) &];
  If[exceptional =!= {},
    Return[scFail["the gauge nodes ", exceptional, " are exceptional with theta ", theta[[exceptional]],
      ": theta is 0 for the simply connected groups, and 1 for the quotients E6/Z3 and E7/Z2 (ranks 6 " <>
      "and 7)"]]];
  exceptional = Select[Range[n], types[[#]] == "E" && !MemberQ[{2, 4, 6, 7, 8}, Abs[signedRank[[#]]]] &];
  If[exceptional =!= {},
    Return[scFail["the nodes ", exceptional, " are exceptional, but no exceptional group has the ranks ",
      Abs[signedRank[[exceptional]]], ": the rank of an exceptional node is 2 for G2, 4 for F4, 6 for E6, " <>
      "7 for E7 and 8 for E8"]]];
  gauge = Map[# > 0 &, signedRank];
  gaugeNodes = Flatten[Position[gauge, True]];
  flavourNodes = Flatten[Position[gauge, False]];
  If[ListQ[gaugeNames] && Length[gaugeNames] != Length[gaugeNodes],
    Return[scFail["\"GaugeCartans\" must have one variable per gauge node: give a list as long as the " <>
    "number of gauge nodes, or a prefix string"]]];
  If[ListQ[flavourNames] && Length[flavourNames] != Length[flavourNodes],
    Return[scFail["\"FlavourCartans\" must have one variable per flavour node: give a list as long as the " <>
    "number of flavour nodes, or a prefix string"]]];
  If[ListQ[wT] && Length[wT] != Length[gaugeNodes],
    Return[scFail["\"TopologicalFugacity\" must have one fugacity per gauge node: give a list as long as " <>
    "the number of gauge nodes, or one symbol w for w[1], w[2], ..."]]];

  (* The names of the variables: Cartan of the gauge node a, Cartan of the b-th flavour node (k = the first
     gauge node it is attached to), topological fugacity of the gauge node a *)
  gaugeCartan[a_] := Which[ListQ[gaugeNames], gaugeNames[[a]], StringQ[gaugeNames],
    Symbol[gaugeNames <> ToString[a]], True, Symbol["z" <> ToString[a]]];
  flavourCartan[b_, k_] := Which[ListQ[flavourNames], flavourNames[[b]], StringQ[flavourNames],
    flavourNames <> ToString[k], True, "f" <> ToString[k]];
  topological[a_] := If[ListQ[wT], wT[[a]], wT[a]];

  (* Every node: <|"Group", "Rank", "Cartan", "Flux", "W", "CS"|> *)
  nodes = {};
  usedNames = {};
  Do[
    If[gauge[[i]],
      (* Gauge node: its position a among the gauge nodes *)
      Module[{a = First[FirstPosition[gaugeNodes, i]], form, group},
        form = If[types[[i]] == "SO", scSOForm[theta[[i]]], {"Generic", 1}];
        group = scNodeGroup[types[[i]], signedRank[[i]], If[IntegerQ[form[[2]]], form[[2]], 1]];
        (* E6/Z3 and E7/Z2: theta = 1 *)
        If[types[[i]] == "E" && theta[[i]] === 1, group = {group[[1]] <> If[group[[2]] == 6, "/Z3", "/Z2"],
          group[[2]]}];
        AppendTo[nodes, <|"Group" -> group[[1]], "Rank" -> group[[2]], "Cartan" -> gaugeCartan[a],
          "Flux" -> {"Gauge", a},
          "W" -> Which[types[[i]] == "E" && theta[[i]] === 1, topological[a],
            MemberQ[{"SU", "Sp", "E"}, types[[i]]], None,
            types[[i]] != "SO" || form[[1]] === "Generic", topological[a], form[[1]] === "Gauged", 0, True,
            form[[1]]],
          "CS" -> cs[[i]]|>]
      ],
      (* Flavour node: its position b among the flavour nodes, and the first gauge node it is attached to *)
      Module[{b = First[FirstPosition[flavourNodes, i]],
        group = scNodeGroup[types[[i]], -signedRank[[i]], 1], neighbours, k, name},
        neighbours = Select[gaugeNodes, A[[i, #]] != 0 || A[[#, i]] != 0 &];
        k = If[neighbours === {}, i, First[FirstPosition[gaugeNodes, First[neighbours]]]];
        name = flavourCartan[b, k];
        (* Two flavour nodes on the same gauge node: a "b" is appended to the second name *)
        If[StringQ[name], While[MemberQ[usedNames, name], name = name <> "b"]; AppendTo[usedNames, name];
          name = Symbol[name]];
        AppendTo[nodes, <|"Group" -> group[[1]], "Rank" -> group[[2]], "Cartan" -> name,
          "Flux" -> ConstantArray[0, group[[2]]]|>]
      ]
    ],
    {i, 1, n}];

  (* The names must be free symbols, each used in one role only *)
  If[!scCheckVariables[{
      {"the R-symmetry fugacity", {xR}},
      {"the axial fugacity", {tA}},
      {"the gauge Cartan variables", Map[#["Cartan"] &, nodes[[gaugeNodes]]]},
      {"the flavour Cartan variables", Map[#["Cartan"] &, nodes[[flavourNodes]]]},
      {"the topological fugacities", DeleteCases[Map[#["W"] &, nodes[[gaugeNodes]]], None]}}],
    Return[$Failed]];

  (* The links and their charges {R, axial} *)
  (* An so(N) gauge node with chi gauged (O(N)) or generic: its index combines the sectors chi = +1 and chi =
     -1, which are two theories, not one *)
  chiNodes = Select[gaugeNodes,
    types[[#]] == "SO" && MemberQ[{"Gauged", "Generic"}, scSOForm[theta[[#]]][[2]]] &];
  If[chiNodes =!= {}, Return[scFail[StringReplace[StringRiffle[Map[scChiNodeText[#, signedRank[[#]],
    theta[[#]]] &, chiNodes], " "], StartOfString ~~ "The" -> "the"],
    " QuiverIndex builds one sector at a time: QuiverIndexOrthogonalSectors gives the theories of the " <>
    "sectors", If[Length[chiNodes] > 1, " (every combination of the sectors of the nodes)", ""],
    " with their weights, and IndExpandSectors combines their indices."]]];
  links = scLinks[A];
  (* A quotient E6/Z3 or E7/Z2 has only the adjoints on its node: a link to it would be in the 27 or the 56,
     on which the centre acts; its Chern-Simons level is a multiple of 3 or 2 *)
  quotients = Select[gaugeNodes, scQuotientOrder[nodes[[#]]["Group"]] > 1 &];
  badLinks = Select[links, #[[1]] != #[[2]] && (MemberQ[quotients, #[[1]]] || MemberQ[quotients, #[[2]]]) &];
  If[badLinks =!= {}, Return[scFail["the links ", badLinks[[All, 1 ;; 2]], " end on the quotients ",
    Map[nodes[[#]]["Group"] &, Intersection[quotients, Flatten[badLinks[[All, 1 ;; 2]]]]],
    ": a link is in the 27 or the 56, which are not representations of the quotient; give the node " <>
    "theta = 0 (E6, E7), or only adjoints"]]];
  badCS = Select[quotients, NumericQ[cs[[#]]] && !IntegerQ[cs[[#]]/scQuotientOrder[nodes[[#]]["Group"]]] &];
  If[badCS =!= {}, Return[scFail["the Chern-Simons levels ", cs[[badCS]], " of the quotients ",
    Map[nodes[[#]]["Group"] &, badCS], " are not multiples of 3 for E6/Z3, of 2 for E7/Z2"]]];
  (* A half link between two nodes is a half-hypermultiplet in F x F, which must be pseudoreal: the
     fundamentals of the two nodes must have opposite reality (USp, SU(2) or E7 with SO, G2, F4 or E8); an
     asymmetric half entry, half a chiral, has no meaning *)
  badHalves = Select[links,
    #[[4]] && #[[1]] != #[[2]] && (#[[3]] != 0 || scFrobeniusSchur[{nodes[[#[[1]]]]["Group"],
    nodes[[#[[1]]]]["Rank"], 0, 0, "F"}]*scFrobeniusSchur[{nodes[[#[[2]]]]["Group"], nodes[[#[[2]]]]["Rank"],
    0, 0, "F"}] != -1) &];
  If[badHalves =!= {}, Return[scFail["the half links ", badHalves[[All, 1 ;; 2]],
    " are not half-hypermultiplets: a half link needs F x F pseudoreal (USp, SU(2) or E7 with SO, G2, " <>
    "F4 or E8), and a chiral cannot be half; write a full link (entry 1) for a hypermultiplet, an integer " <>
    "for chirals"]]];
  If[!(ch === {} || ch === Automatic || (MatrixQ[ch] && Length[First[ch]] >= 4)),
    Return[scFail["the charge matrix must have one row {tail, head, w, R, axials} per link, with at least " <>
      "the four columns tail, head, w, R"]]];
  charges = If[ch === {} || ch === Automatic, Map[scDefaultCharges, links],
    Map[{#[[4]], If[Length[#] >= 5, #[[5]], 0]} &, ch]];
  If[Length[charges] != Length[links],
    Return[scFail["the charge matrix must have one row per link (", Length[links],
    " links): give one row {tail, head, w, R, axials} per link, in the order of QuiverEdgeList"]]];
  (* The charges are read row by row: a row whose tail, head or weight is not the one of its link (as in
     QuiverChargeCheck) gives a warning, since its charges go to that link all the same *)
  If[MatrixQ[ch],
    With[{mismatches = Select[Range[Length[links]], ch[[#, 1]] =!= links[[#, 1]] ||
      ch[[#, 2]] =!= links[[#, 2]] || !TrueQ[ch[[#, 3]] == If[links[[#, 4]], 1/2, 1]] &]},
      If[mismatches =!= {},
        scWarning["the rows ", mismatches, " of the charge matrix do not have the tail, head and weight " <>
          "of their links, ", Map[{#[[1]], #[[2]], If[#[[4]], 1/2, 1]} &, links[[mismatches]]],
          ", in the order of QuiverEdgeList: the charges are read row by row, so they may belong to other " <>
          "links. Write the rows in the order of QuiverEdgeList[Quiver]"]]]];

  (* The blocks of the index, with inert heads (scInert) and the flux of the gauge node a written
     scGaugeFlux[a]: they are evaluated only when the index is applied to the gauge fluxes *)
  nodeRep[i_, rep_] := Rep[nodes[[i]]["Group"], nodes[[i]]["Rank"], nodes[[i]]["Cartan"],
    If[gauge[[i]], scGaugeFlux[First[FirstPosition[gaugeNodes, i]]], nodes[[i]]["Flux"]], rep];
  headRep[j_] := If[scComplexQ[nodes[[j]]["Group"]], "Fbar", "F"];
  blocks = Join[
    (* Vector multiplets *)
    Table[With[{node = nodes[[gaugeNodes[[a]]]]},
      scInert["Vec"][node["Group"], node["Rank"], node["Cartan"], scGaugeFlux[a], xR]],
      {a, 1, Length[gaugeNodes]}],
    (* Classical terms *)
    Table[With[{node = nodes[[gaugeNodes[[a]]]]},
      scInert["ClassicalTerm"][node["Group"], node["Rank"], node["Cartan"], scGaugeFlux[a],
      Replace[node["W"], None -> 1], 0, node["CS"]]], {a, 1, Length[gaugeNodes]}],
    (* One field per link *)
    MapThread[
      Function[{link, charge},
        Module[{i = link[[1]], j = link[[2]], dir = link[[3]], half = link[[4]], u = tA^charge[[2]],
          R = charge[[1]]},
          Which[
            i == j, scInert[If[half, "ChirRep", "HyperRep"]][{nodeRep[i, "Adj"]}, u, R, xR],
            dir == 0, scInert[If[half, "HalfHyperRep", "HyperRep"]][{nodeRep[i, "F"],
              nodeRep[j, headRep[j]]}, u, R, xR],
            True, scInert["ChirRep"][{nodeRep[i, "F"], nodeRep[j, headRep[j]]}, u, R, xR]
          ]
        ]
      ],
      {links, charges}]
  ];

  (* The theory *)
  <|
    "Index" -> scIndexFunction[blocks],
    "Groups" -> Map[#["Group"] &, nodes[[gaugeNodes]]],
    "Ranks" -> Map[#["Rank"] &, nodes[[gaugeNodes]]],
    "Cartans" -> Map[#["Cartan"] &, nodes[[gaugeNodes]]],
    "CS" -> Map[#["CS"] &, nodes[[gaugeNodes]]],
    "Fugacities" -> <|"R" -> xR, "Axial" -> tA, "Topological" -> Map[#["W"] &, nodes[[gaugeNodes]]],
      "Flavour" -> Map[#["Cartan"] &, nodes[[flavourNodes]]]|>
  |>
];

(* The index function of a list of inert blocks, written out as an index by hand:
     Function[{gaugeFluxes}, PowerExpand[Vec[..., gaugeFluxes[[1]], x] * ClassicalTerm[...] * ChirRep[...] *
     ...]]
   The product is built inside Hold, where the inert heads become the blocks and scGaugeFlux[a] becomes
   gaugeFluxes[[a]]; the body of a Function is not evaluated, so the blocks wait for the fluxes. *)
scIndexFunction[blocks_List] := Module[{held},
  held = Hold @@ {Inactive[PowerExpand][Inactive[Times] @@ blocks]};
  held = held /. {
    scInert["Vec"] -> Vec, scInert["ClassicalTerm"] -> ClassicalTerm, scInert["ChirRep"] -> ChirRep,
    scInert["HyperRep"] -> HyperRep, scInert["HalfHyperRep"] -> HalfHyperRep,
    scGaugeFlux[a_] :> gaugeFluxes[[a]], Inactive[Times] -> Times, Inactive[PowerExpand] -> PowerExpand};
  (* Hold[{gaugeFluxes}, body] with the head Hold replaced by Function: no rule puts the body inside the
     Function, so its parameter keeps its name (a rule would rename it, to protect the scope, and the body
     would not see it) *)
  Function @@ Join[Hold[{gaugeFluxes}], held]
];


(* The sectors of a quiver whose so(N) gauge nodes have chi gauged (O(N), theta 5, 6, 12) or generic (SO(N)
   with the fugacity chi of the charge conjugation, theta 7, 8, 11), which QuiverIndex refuses: a list of
   {weight, theory}, one per combination of the chi of these nodes (2^k sectors for k nodes). Every such node
   takes the theta of chi = +1 and of chi = -1 with the same zeta (1 and 3 for zeta = +1, 2 and 4 for zeta =
   -1, 9 and 10 for zeta generic), with the weights 1/2 and 1/2 for chi gauged, (1 + chi[a])/2 and (1 -
   chi[a])/2 for chi generic, chi[a] being the fugacity of the charge conjugation of the gauge node a (chi
   given by the option "ChiFugacity"); the other options are those of QuiverIndex. *)
Options[QuiverIndexOrthogonalSectors] = Join[Options[QuiverIndex], {"ChiFugacity" -> \[Chi]}];
QuiverIndexOrthogonalSectors[spec_,
  opts : OptionsPattern[]] := Module[{qv, ch, n, theta, chiNodes, choices, fixed, combination, node, k},
  qv = scQuiverSpec[spec];
  If[qv === $Failed, Return[$Failed]];
  {qv, ch} = qv;
  n = Length[qv];
  theta = qv[[All, n + 3]];
  chiNodes = Select[Range[n],
    qv[[#, n + 1]] > 0 && scOneHotType[qv[[#, n + 4 ;; n + scQuiverColumns]]] == "SO"
    && MemberQ[{"Gauged", "Generic"}, scSOForm[theta[[#]]][[2]]] &];
  (* For every such node the two sectors: their theta and their weight *)
  choices = Table[
    With[{zeta = scSOForm[theta[[node]]][[1]], gauged = scSOForm[theta[[node]]][[2]] === "Gauged",
      chi = OptionValue["ChiFugacity"][node]},
      {{scSOTheta[{zeta, 1}], If[gauged, 1/2, (1 + chi)/2]},
        {scSOTheta[{zeta, -1}], If[gauged, 1/2, (1 - chi)/2]}}],
    {node, chiNodes}];
  (* One theory per combination of the sectors, with the product of their weights *)
  Table[
    fixed = qv;
    Do[fixed[[chiNodes[[k]], n + 3]] = combination[[k, 1]], {k, 1, Length[chiNodes]}];
    {Times @@ combination[[All, 2]],
      QuiverIndex[If[ch === {}, fixed, {fixed, ch}], Sequence @@ FilterRules[{opts}, Options[QuiverIndex]]]},
    {combination, Tuples[choices]}]
];

(* The index of a list of sectors {weight, theory}, as given by QuiverIndexOrthogonalSectors: the sum of the
   weights times the indices of the sectors, each expanded by IndExpand on the fluxes of GenerateFluxes
   ("MaxFlux" -> max is passed to GenerateFluxes, as needed for a Chern-Simons-matter theory), expanded so
   that the weights multiply out *)
Options[IndExpandSectors] = {"MaxFlux" -> Automatic};
IndExpandSectors[sectors_List, x_, ord_, maxtime_, OptionsPattern[]] := Module[
  {max = OptionValue["MaxFlux"], terms},
  If[!scMaxFluxOptionQ[max], Return[$Failed]];
  (* The weight times the index of every sector; $Failed for a sector that is not a theory, or whose fluxes
     or expansion fail (their functions print the error) *)
  terms = Map[Function[sector, With[{generated = If[ListQ[sector] && Length[sector] == 2,
    GenerateFluxes[sector[[2]], x, ord, "MaxFlux" -> max], $Failed]},
    If[!AssociationQ[generated], $Failed,
      With[{expansion = IndExpand[sector[[2]], x, generated["fluxes"], ord, maxtime]},
        If[AssociationQ[expansion], sector[[1]]*expansion["indExp"], $Failed]]]]], sectors];
  If[MemberQ[terms, $Failed],
    Return[scFail["the index of the sectors ", Flatten[Position[terms, $Failed, {1}]], " could not be " <>
      "computed: give the sectors of QuiverIndexOrthogonalSectors, a list of {weight, theory}"]]];
  ExpandAll[Total[terms]]
];


(* ::Subsection:: *)
(*From the index to the matrices: QuiverBuild*)


(* The index is evaluated once with every block replaced by a recorder, which writes down its arguments and
   returns 1 (Chir too, which only a field written by hand calls here, since ChirRep is recorded before it
   calls Chir), on the flux list {scSlot[1], scSlot[2], ...}: Vec[G, n, z, scSlot[a], x] says that the node of
   Cartan z receives gaugeFluxes[[a]]. A node is its Cartan variable: the gauge nodes are those of the Vec
   calls, every other Cartan variable of a field is a flavour node. *)
scRecorder[name_][args___] := (Sow[{name, {args}}, "scCall"]; 1);
(* A T-link is recorded as {"TLink", {}}, without its arguments, and gives the stub of its expansion *)
scRecordTLink[___] := (Sow[{"TLink", {}}, "scCall"]; scTLinkStub[]);
scReadIndex[index_] := Module[{calls, a},
  calls = Reap[
    Quiet[
      Block[{Vec = scRecorder["Vec"], ClassicalTerm = scRecorder["ClassicalTerm"],
        ChirRep = scRecorder["Chiral"], HyperRep = scRecorder["Hyper"],
        HalfHyperRep = scRecorder["HalfHyper"], Chir = scRecorder["Chir"], TSUNint = scRecordTLink,
        TUNint = scRecordTLink, TUNbarint = scRecordTLink},
        index[Table[scSlot[a], {a, 1, 64}]]
      ]
    ],
    "scCall"][[2]];
  (* Calls made while Product tries a symbolic iterator hold an unevaluated Part: they are dropped *)
  Select[Flatten[calls, 1], FreeQ[#, _Part] &]
];

(* Whether the factors {node, group, rep} a and b form a chiral from the node of a to the node of b: F at a,
   and Fbar at b (F if b is USp, SO, G2, F4, E7 or E8) *)
scChiralQ[a_, b_] := a[[3]] === "F" && b[[3]] === If[scComplexQ[b[[2]]], "Fbar", "F"];

(* Where a field {kind, factors, axial, R} goes in Quiver: {"Adjoint", node, weight}, {"Hyper", i, j},
   {"Half", i, j}, {"Chiral", tail, head}, or None when the matrix cannot encode it *)
scPlacement[{kind_, factors_, axial_, R_}, positionOf_] := Module[{fs},
  (* Every factor as {node, group, rep}, with F and Fbar of USp, SO, G2, F4, E7 and E8 written F, and a
     charge q of U written F or Fbar *)
  fs = Map[{positionOf[#[[3]]], #[[1]], Which[
        !scComplexQ[#[[1]]] && MatchQ[#[[5]], "F" | "Fbar"], "F",
        MatchQ[#[[5]], {"Q", 1 | -1}], If[#[[5, 2]] > 0, "F", "Fbar"],
        True, #[[5]]
      ]} &, factors];
  Which[
    Length[fs] == 1 && fs[[1, 3]] === "Adj", {"Adjoint", fs[[1, 1]], If[kind === "Hyper", 1, 1/2]},
    Length[fs] == 2 && fs[[1, 1]] != fs[[2, 1]] && AllTrue[fs[[All, 3]], MatchQ[#, "F" | "Fbar"] &],
    Module[{forward = scChiralQ[fs[[1]], fs[[2]]], backward = scChiralQ[fs[[2]], fs[[1]]]},
      Which[
        kind === "Hyper", If[forward || backward, {"Hyper", fs[[1, 1]], fs[[2, 1]]}, None],
        (* A half-hypermultiplet in a pseudoreal F x F is a half link, also with SU(2), whose F and Fbar are
           the same representation *)
        kind === "HalfHyper" && Times @@ Map[scFrobeniusSchur[ReplacePart[#, 5 -> "F"]] &, factors] === -1,
        {"Half", fs[[1, 1]], fs[[2, 1]]},
        forward && backward, {"Half", fs[[1, 1]], fs[[2, 1]]},
        forward, {"Chiral", fs[[1, 1]], fs[[2, 1]]},
        backward, {"Chiral", fs[[2, 1]], fs[[1, 1]]},
        True, None
      ]
    ],
    True, None
  ]
];

(* QuiverBuild[theory] reads the index of the theory, with the axial fugacity of its "Fugacities" when it has
   them; QuiverBuild[index] reads an index function. Option "AxialFugacity" (default t). *)
Options[QuiverBuild] = {"AxialFugacity" -> t};
QuiverBuild[theory_Association, opts : OptionsPattern[]] :=
  QuiverBuild[theory["Index"], opts,
    "AxialFugacity" -> Lookup[Lookup[theory, "Fugacities", <||>], "Axial", t]];
QuiverBuild[index_, OptionsPattern[]] := Module[
  {axialFugacity, calls, vecs, gaugeCartans, csLevel, topFugacity, fields, flavours, nodes, ng, nn,
    positionOf, placements, undrawable, multi, higher, other, A, keys, charges, rows, k, link, v},
  axialFugacity = OptionValue["AxialFugacity"];
  calls = scReadIndex[index];
  (* Gauge nodes: the Vec calls, ordered as the flux list *)
  vecs = DeleteDuplicatesBy[Cases[calls, {"Vec", {G_, n_, z_, M_, _}} :> {G, n, z, M}], #[[3]] &];
  If[vecs === {}, Return[scFail["the index has no Vec call, so QuiverBuild finds no gauge node: write " <>
    "every gauge node of the index with Vec"]]];
  vecs = SortBy[vecs, If[MatchQ[#[[4]], scSlot[_]], #[[4, 1]], Infinity] &];
  gaugeCartans = vecs[[All, 3]];
  (* CS level and topological fugacity of every gauge node, by Cartan variable *)
  csLevel = Association @@ Cases[calls, {"ClassicalTerm", {_, _, z_, _, _, _, k_}} :> (z -> k)];
  topFugacity = Association @@ Cases[calls, {"ClassicalTerm", {_, _, z_, _, w_, _, _}} :> (z -> w)];
  (* Fields {kind, factors, axial, R}; a factor of rank 0 has no weight, so the field contributes 1: no field
     *)
  fields = Cases[calls, {kind : ("Chiral" | "Hyper" | "HalfHyper"), {factors_List, u_, R_, _}} :> {kind,
    Map[scFactor, factors], Exponent[u, axialFugacity], R}];
  fields = Select[fields, AllTrue[#[[2]], Function[f, f[[2]] =!= 0]] &];
  (* Flavour nodes: the other Cartan variables of the factors *)
  flavours = DeleteDuplicatesBy[Select[Flatten[fields[[All, 2]], 1], !MemberQ[gaugeCartans, #[[3]]] &],
    #[[3]] &];
  nodes = Join[vecs[[All, 1 ;; 3]], flavours[[All, 1 ;; 3]]];
  ng = Length[vecs];
  nn = Length[nodes];
  positionOf = AssociationThread[nodes[[All, 3]] -> Range[nn]];

  (* The place of every field in Quiver; a field the matrices cannot hold (placement None) stops QuiverBuild,
     with one error per kind of field, before any matrix is built:
       multi    fields charged under more than two nodes (trivalent links and beyond)
       higher   fields with a charge {"Q", q} with |q| != 1
       other    the remaining ones: a representation other than F, Fbar and Adj, or two factors that do not
       form a link (the same node twice, F with F of two U nodes, ...)
     every field is shown as {kind, {{group, Cartan variable, representation}, ...}} *)
  placements = Map[scPlacement[#, positionOf] &, fields];
  undrawable = Extract[fields, Position[placements, None, {1}]];
  If[undrawable =!= {},
    multi = Select[undrawable, Length[#[[2]]] > 2 &];
    higher = Select[undrawable,
      Length[#[[2]]] <= 2 && AnyTrue[#[[2]][[All, 5]], MatchQ[#, {"Q", q_ /; Abs[q] != 1}] &] &];
    other = Select[undrawable, !MemberQ[multi, #] && !MemberQ[higher, #] &];
    If[multi =!= {},
      scFail["QuiverBuild cannot write fields charged under more than two nodes: ",
        Map[{#[[1]], #[[2]][[All, {1, 3, 5}]]} &, multi],
        "; a quiver link joins at most two nodes, so this theory has no quiver matrices"]];
    If[higher =!= {},
      scFail["QuiverBuild cannot write charges {\"Q\", q} with |q| != 1: ",
        Map[{#[[1]], #[[2]][[All, {1, 3, 5}]]} &, higher],
        "; a quiver link carries charge 1, so this theory has no quiver matrices"]];
    If[other =!= {},
      scFail["QuiverBuild cannot write these fields in the matrix Quiver (their representations are not " <>
        "F, Fbar ", "or Adj, or they do not form a link between two nodes): ",
        Map[{#[[1]], #[[2]][[All, {1, 3, 5}]]} &, other], "; write the matrices of the quiver by hand"]];
    Return[$Failed]
  ];

  (* Adjacency, and for every drawn field its key in the canonical list with its charges {R, axial} *)
  A = ConstantArray[0, {nn, nn}];
  keys = {};
  Do[
    With[{p = placements[[k]], q = {fields[[k, 4]], fields[[k, 3]]}},
      Switch[p[[1]],
        "Adjoint", A[[p[[2]], p[[2]]]] += p[[3]]; AppendTo[keys, {{p[[2]], p[[2]], 0, p[[3]] == 1/2}, q}],
        "Hyper", A[[p[[2]], p[[3]]]] += 1; A[[p[[3]], p[[2]]]] += 1;
          AppendTo[keys, {{Min[p[[2 ;; 3]]], Max[p[[2 ;; 3]]], 0, False}, q}],
        "Half", A[[p[[2]], p[[3]]]] += 1/2; A[[p[[3]], p[[2]]]] += 1/2;
          AppendTo[keys, {{Min[p[[2 ;; 3]]], Max[p[[2 ;; 3]]], 0, True}, q}],
        "Chiral", A[[p[[2]], p[[3]]]] += 1;
          AppendTo[keys, {{p[[2]], p[[3]], If[p[[2]] < p[[3]], 1, -1], False}, q}]
      ]
    ],
    {k, 1, Length[fields]}];

  (* The charges of the canonical links: the first unused field with the same key *)
  charges = {};
  Do[
    Module[{k = First[FirstPosition[keys[[All, 1]], link, {0}, {1}]]},
      If[k == 0,
        scWarning["no single field matches the link ", link, ", which gets the default charges"];
        AppendTo[charges, Join[link[[1 ;; 2]], {If[link[[4]], 1/2, 1]}, scDefaultCharges[link]]],
        AppendTo[charges, Join[link[[1 ;; 2]], {If[link[[4]], 1/2, 1]}, keys[[k, 2]]]];
        keys = Delete[keys, k]
      ]
    ],
    {link, scLinks[A]}];

  (* The rows of Quiver: adjacency, signed rank, CS level, theta, one-hot type *)
  rows = Table[
    Module[{typeRank = scGroupNode[nodes[[v, 1]], nodes[[v, 2]]], k = 0, theta = 0, w},
      If[v <= ng,
        k = Lookup[csLevel, Key[nodes[[v, 3]]], 0];
        If[typeRank[[1]] == "SO",
          (* zeta: +1 or -1 fixed, 0 gauged (Spin(N)), a symbol generic, no ClassicalTerm +1 *)
          w = Lookup[topFugacity, Key[nodes[[v, 3]]], 1];
          theta = scSOTheta[{Which[NumericQ[w] && w == 1, 1, NumericQ[w] && w == -1, -1,
            NumericQ[w] && w == 0, "Gauged", True, "Generic"], scGroupChi[nodes[[v, 1]]]}]
        ];
        (* E6/Z3 and E7/Z2: theta = 1, unless the magnetic fugacity is 0, which keeps only the fluxes of E6,
           E7 *)
        If[scQuotientOrder[nodes[[v, 1]]] > 1,
          w = Lookup[topFugacity, Key[nodes[[v, 3]]], 1];
          theta = If[NumericQ[w] && w == 0, 0, 1]]
      ];
      Join[A[[v]], {If[v <= ng, 1, -1]*typeRank[[2]], k, theta}, scOneHotRow[typeRank[[1]]]]
    ],
    {v, 1, nn}];
  {rows, charges}
];


(* ::Section:: *)
(*10. Parallel kernels and end of the package*)


(* Aborts globally, even for a parallelised computation. SetSharedFunction launches the parallel kernels, to
   which ParallelDo sends the definitions of this file automatically. *)
SetSharedFunction[GlobalAbort];
GlobalAbort[] := Abort[];

(* The setting that an earlier loading of LieART may have left on the notebook *)
scRemoveLieARTFormat[];
(* The load message, as the one of QuiverPlot.wl: version, number of symbols defined by the file, context *)
Print["SCIndex3d v", SCIndex3d$Version, " loaded (", Length[SCIndex3d$Symbols], " symbols) in the context ",
  Context[], "."];
