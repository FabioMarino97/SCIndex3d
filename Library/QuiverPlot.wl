(* ::Package:: *)

(* ::Title:: *)
(*QuiverPlot*)


(*
   QuiverPlot.wl: draws a quiver gauge theory from its matrices {Quiver, Charges}. The format of the matrices,
   the drawing conventions and the options are described in MANUAL.md; the comments of this file explain the
   code.

   Copyright (c) 2026 Fabio Marino and Marcus Sperling. Released under the MIT License: see the file LICENSE.

   Sections of the file:
     1. Package data          version, context, list of the symbols, cleaning before they are redefined
     2. Notes for the code    the parts of the format of the matrices that the code relies on
     3. Usage messages
     4. Failure messages
     5. Helpers               primitives, self-loops, links
     6. Layout                the coordinates of the nodes
     7. Validation            QuiverCheck
     8. Charges               QuiverEdgeList, QuiverCharges, QuiverChargeCheck
     9. Drawing               QuiverPlot, in steps: options, labels, geometry, primitives, extent
     10. Load report

   Every symbol is defined in the context Global` and left unprotected, so that it can be inspected and
   redefined from a notebook; the internal ones start with "q". The file clears its own symbols before
   defining them, so Get always redefines the code from scratch.
*)


(* ::Section:: *)
(*1. Package data*)


QuiverPlot$Version = "2.0 (2026-12-03)";

(* The context the file is loaded in, printed by the load message *)
QuiverPlot$Context = Context[];


(*
   Every symbol defined by the file. Keep this list in sync when adding or renaming a definition: it drives
   the cleaning below. It must not contain names of SCIndex3d.wl or QuiverEditor.wl (QuiverBuild, QuiverIndex,
   ...): clearing them here would clear the functions of that package.
*)


QuiverPlot$Symbols = {
  (* Public *)
  "QuiverData", "QuiverPlot", "QuiverCheck", "QuiverEdgeList", "QuiverCharges", "QuiverChargeCheck",
  (* Constants *)
  "qDCols", "qTypes", "qExceptional", "qNodeR", "qLoopRc", "qLoopHa", "qLoopHb", "qLoopIn", "qFormCaptions",
  "qArrowheadSize",
  (* Helpers *)
  "qNZ", "qLinkedQ", "qSpecs", "qTag", "qTextBox", "qNum", "qFmt", "qNorm", "qStyleList", "qGapDirs",
  "qPrefDir", "qSide", "qAlign", "qLoop", "qLoopSpecs", "qEdgeList", "qOneHotType",
  (* Layout *)
  "qGraph", "qLinLayout", "qLegLayout", "qCycleLayout", "qLayout",
  (* Validation *)
  "qIssues", "qReport", "qHalfQ", "qReality",
  (* Drawing *)
  "qPlotStyle", "qSOFormQ", "qNodeText", "qNodeDisplay", "qNodeCaption", "qNodeLabel", "qGeometry",
  "qChargeRows", "qChargeLabels", "qPairChargeLabel", "qNodePrimitives", "qBorderPoint", "qLinkPrimitives",
  "qLoopLayout", "qLoopPrimitives", "qCaptionPrimitives", "qExtent"};


(*
   Clean any previous definition, attribute, option and usage message, so that reloading always starts from a
   blank slate. Strings are used on purpose: ClearAll on a string does not create the symbol if it does not
   exist yet.
*)


Quiet[
  Unprotect @@ QuiverPlot$Symbols;
  ClearAll @@ QuiverPlot$Symbols;
];


(* Columns of node decorations, group types of the one-hot block, radius of a node in plot units. The last
   type, E, is an exceptional group: the one whose rank is the rank of the node (qExceptional) *)
qDCols = 8;
qTypes = {"U", "SU", "SO", "Sp", "E"};
qExceptional = <|2 -> "G2", 4 -> "F4", 6 -> "E6", 7 -> "E7", 8 -> "E8"|>;
qNodeR = 0.56;


(* ::Section:: *)
(*2. Notes for the code*)


(*
   The parts of the format of the matrices (MANUAL.md) that the code relies on:
     - Quiver is n x (n+8): the adjacency A in the columns 1..n, then the signed rank, the CS level, theta and
     the five one-hot columns {U, SU, SO, Sp, E} (all zero means U). E is an exceptional group, G2, F4, E6, E7
     or E8 according to the rank of the node, 2, 4, 6, 7 or 8. QuiverData splits a row into these pieces.
     - A[[i,j]] counts chirals from i to j, in units where 1 is a link and 1/2 half a link; a symmetric pair
     of entries is a hyper (qLinkedQ, qSpecs read it). On the diagonal 1/2 is an adjoint chiral and 1 an
     adjoint hyper.
     - Charges has one row {tail, head, w, R, a1, ...} per link, in the order of qEdgeList (i = 1..n, j =
     i..n, the i -> j links before the j -> i ones), the same as scLinks of SCIndex3d.wl.
     - theta is meaningful only on an so(N) gauge node (qSOFormQ; qFormCaptions holds its captions) and on
     an E6 or E7 gauge node, where 1 is the quotient by the centre.
   The definitions pattern on qv and ch instead of Quiver and Charges, because a pattern name must be a symbol
   with no value when the definition is made, and Quiver and Charges are the names the user gives to the
   matrices.
*)


(* ::Section:: *)
(*3. Usage messages*)


QuiverData::usage =
  "QuiverData[Quiver] parses the n x (n+8) augmented quiver matrix Quiver and returns an Association with " <>
    "keys \"n\", \"A\", \"Rank\", \"Gauge\", \"CS\", \"Theta\" and \"Type\". It does not validate; " <>
    "QuiverCheck does that.";

QuiverPlot::usage =
  "QuiverPlot[Quiver] draws the quiver encoded by the n x (n+8) augmented matrix Quiver: circles for " <>
    "gauge nodes, squares for flavour nodes, one line per link, and a caption carrying the global form of " <>
    "so(N) gauge nodes. \"Notation\" picks between \"N=4\", where a hyper is a plain line and an adjoint " <>
    "chiral is not drawn, and \"N=2\", where a hyper is two opposite arrows and adjoints are self-loops. " <>
    "Half-integer entries of A are half-hypermultiplets. \"Charges\" -> Charges prints the charges of the " <>
    "links.";

QuiverCheck::usage =
  "QuiverCheck[Quiver] validates the quiver matrix Quiver and returns an Association with \"OK\", " <>
    "\"Drawable\", \"Fatal\" and \"Warnings\". Fatal problems make the matrix undrawable; warnings are " <>
    "values sitting where they mean nothing. Use \"Messages\" -> False to get the Association without " <>
    "printing.";

QuiverEdgeList::usage =
  "QuiverEdgeList[Quiver] returns the canonical list of links of Quiver, one {tail, head, dir, halfQ} " <>
    "each, ordered i = 1..n, j = i..n and, inside a pair, the i -> j links before the j -> i ones. Row e " <>
    "of a charge matrix refers to link e of this list, whatever notation the drawing uses.";

QuiverCharges::usage =
  "QuiverCharges[Charges] parses the E x (4+q) charge matrix Charges = [tail | head | w | R | axial " <>
    "charges] into an Association with keys \"E\", \"q\" (number of axial columns), \"Tail\", \"Head\", " <>
    "\"Weight\", \"R\" and \"Axial\".";

QuiverChargeCheck::usage =
  "QuiverChargeCheck[Quiver, Charges] tests whether Charges describes the quiver Quiver: same number of " <>
    "links, same endpoints, same weights. Returns \"OK\", \"Mismatches\" and the expected link list.";


(* ::Section:: *)
(*4. Failure messages*)


QuiverPlot::badmat = "The matrix has dimensions `1`, but QuiverPlot needs one row of n+8 entries per node " <>
  "(n the number of nodes): the n adjacency entries, the signed rank, the Chern-Simons level, theta and " <>
  "the group type {U, SU, SO, Sp, E}.";
QuiverPlot::oldmat = "The matrix has dimensions `1`: it is written in the earlier format, with n+7 " <>
  "columns. The matrices now have n+8 columns, the last one for the exceptional groups: append a 0 to " <>
  "every row.";
QuiverPlot::excrank = "The nodes `1` are exceptional, but no exceptional group has their rank: the rank " <>
  "of an exceptional node is 2 for G2, 4 for F4, 6 for E6, 7 for E7 and 8 for E8.";
QuiverPlot::optfn = "An argument is not an option rule. A pure function on the right of -> must be " <>
  "parenthesized, since & binds more loosely than ->: write \"ChargeStyle\" -> (f &), not \"ChargeStyle\" " <>
  "-> f &.";
QuiverPlot::badchg = "The charge matrix has dimensions `1`, but it needs one row of 4+q entries per link: " <>
  "tail, head, w, R and the q >= 0 axial charges.";
QuiverPlot::chgmis = "The charge matrix has `2` rows, but the quiver has `1` links: give one row per " <>
  "link, in the order of QuiverEdgeList.";
QuiverPlot::chgends = "The rows `1` of the charge matrix do not have the tail, head and weight of their " <>
  "links in the order of QuiverEdgeList: the labels are drawn row by row, so they may sit on other links " <>
  "(QuiverChargeCheck gives the details).";
QuiverPlot::chiral4 = "A is not symmetric on the pairs `1`, so those links are chirals, which have no N=4 " <>
  "reading: they are drawn with arrows. Draw the quiver with \"Notation\" -> \"N=2\", or make A symmetric " <>
  "there for hypermultiplets.";
QuiverPlot::adjneg = "The adjacency entries at `1` are not non-negative integers or halves: write every " <>
  "entry as a number of links, an integer, or a half for a half link.";
QuiverPlot::rank0 = "The nodes `1` have a rank that is 0 or not an integer: give every node a nonzero " <>
  "integer rank, positive for a gauge node and negative for a flavour node.";
QuiverPlot::fdec = "The flavour nodes `1` have a Chern-Simons level or a theta, which only gauge nodes " <>
  "have: they are ignored; set them to 0.";
QuiverPlot::theta = "The nodes `1` have a theta that means nothing: theta is the global form of an so(N) " <>
  "gauge node, an integer from 0 to 12, or of an E6 or E7 gauge node, where 1 is the quotient by the " <>
  "centre; it is ignored on the other nodes or out of range; set it to 0 there.";
QuiverPlot::onehot = "The nodes `1` have a group-type block that is not a single 1 among 0s: write " <>
  "{1,0,0,0,0} for U, {0,1,0,0,0} for SU, {0,0,1,0,0} for SO, {0,0,0,1,0} for Sp and {0,0,0,0,1} for an " <>
  "exceptional group.";
QuiverPlot::isol = "The flavour nodes `1` have no link, so they do nothing: link them to a gauge node, or " <>
  "remove them.";
QuiverPlot::halfpair = "The half links `1` are not half-hypermultiplets: a half-hypermultiplet is in F x " <>
  "F, which must be pseudoreal, one node real (SO, G2, F4, E8) and the other pseudoreal (Sp, SU(2), E7). " <>
  "They are drawn, but QuiverIndex refuses them: write a full link (entry 1) for a hypermultiplet.";
QuiverPlot::halfchiral = "The asymmetric half entries `1` would be half a chiral, which has no meaning. " <>
  "They are drawn, but QuiverIndex refuses them: write an integer number of chirals.";
QuiverPlot::quotient = "The gauge nodes `1` are E6/Z3 or E7/Z2 (theta = 1) with a link, in the 27 or the " <>
  "56, which are not representations of the quotient, or with a Chern-Simons level that is not a multiple " <>
  "of 3 or 2. They are drawn, but QuiverIndex refuses them: give the node theta = 0, or only adjoints and " <>
  "a level multiple of 3 (E6/Z3) or 2 (E7/Z2).";


(* ::Section:: *)
(*5. Helpers*)


(* ::Subsection:: *)
(*5.1 Primitives*)


(* A value that is not identically zero; symbolic values count as nonzero *)
qNZ[x_] := !TrueQ[x == 0];

(* Whether the nodes i and j are linked, in either direction *)
qLinkedQ[A_, i_, j_] := qNZ[A[[i, j]]] || qNZ[A[[j, i]]];

(* The links of a multiplicity m: Floor[m] full ones (False) and, if a half is left over, one half one (True)
   *)
qSpecs[m_] := Join[ConstantArray[False, Floor[m]], If[TrueQ[FractionalPart[m] > 0], {True}, {}]];

(* A tag in the middle of a link, on a white patch; the spaces are the padding *)
qTag[x_, fontSize_] := Style[Row[{" ", x, " "}], fontSize, Background -> White];

(* Two opposite corners of the box a label occupies, in plot units. Font sizes are in printer's points and a
   plot unit is scale of them, so a label of size size is size/scale units tall; 0.55 em per character is a
   slightly generous width. The alignment is the one given to Inset: Left puts the anchor on the left edge, so
   the text runs to the right of it, and so on. *)
qTextBox[text_, size_, p_, alignment_, scale_] := Module[{lines, w, h, xSpan, ySpan},
  (* A column has one line per row, as wide as its widest row *)
  lines = If[Head[text] === Column, First[text], {text}];
  w = 0.55*size*Max[Map[StringLength[ToString[#]] &, lines]]/scale;
  h = 1.25*size*Length[lines]/scale;
  xSpan = Switch[alignment[[1]], Left, {0, w}, Right, {-w, 0}, _, {-w/2, w/2}];
  ySpan = Switch[alignment[[2]], Bottom, {0, h}, Top, {-h, 0}, _, {-h/2, h/2}];
  {p + {xSpan[[1]], ySpan[[1]]}, p + {xSpan[[2]], ySpan[[2]]}}
];

(* A rational prints flat: a built-up fraction is two lines tall, which pushes the label back over the link *)
qNum[x_] := If[Head[x] === Rational, Row[{Numerator[x], "/", Denominator[x]}], x];

(* The label of a charge row: the chosen columns, a single value bare, several in parentheses *)
qFmt[row_List, columns_] := Module[{values = qNum /@ If[columns === All, row, row[[columns]]]},
  If[Length[values] === 1, First[values], Row[{"(", Row[Riffle[values, ", "]], ")"}]]
];

(* A style specification as a list of directives *)
qNorm[x_] := Which[
  x === Automatic || x === None, {},
  Head[x] === Directive, List @@ x,
  Head[x] === List, x,
  True, {x}
];

(* A fixed directive is used as it stands; anything else is a function of the charge row, and is not called
   for a link that carries no charge data *)
qStyleList[spec_, row_] := Which[
  spec === Automatic || spec === None, {},
  ColorQ[spec] || MemberQ[{Bold, Italic, Plain, Underlined},
    spec] || Head[spec] === Directive || Head[spec] === List,
    qNorm[spec],
  row === None, {},
  True, qNorm[spec[row]]
];

(* Free directions around a node c, given the points of its neighbours: the bisectors of the gaps between
   links, ordered first by whether the gap is wide enough for tol, then by how far one turns clockwise from
   the reference direction ref to reach them. Ordering by width alone lets ties be settled by whichever vertex
   came first in the matrix, which makes neighbouring nodes lean opposite ways. *)
qGapDirs[c_, neighbourPoints_, tol_, ref_] := Module[{refAngle, angles, gaps, key},
  If[neighbourPoints === {}, Return[{ref, -ref}]];
  refAngle = ArcTan @@ ref;
  angles = Sort[Map[ArcTan @@ (# - c) &, neighbourPoints]];
  (* Every gap as {width, starting angle} *)
  gaps = If[Length[angles] === 1,
    {{2*Pi, angles[[1]]}},
    Table[{Mod[angles[[Mod[l, Length[angles]] + 1]] - angles[[l]], 2*Pi], angles[[l]]}, {l, Length[angles]}]];
  key[gap_] := {If[gap[[1]]/2 >= tol, 0, 1], Mod[refAngle - (gap[[2]] + gap[[1]]/2), 2*Pi]};
  Map[{Cos[#], Sin[#]} &, Map[#[[2]] + #[[1]]/2 &, SortBy[gaps, key]]]
];

(* A preferred direction when it is clear enough of the node's links, the first free gap otherwise:
   consistency across a row of nodes beats a private optimum *)
qPrefDir[c_, neighbourPoints_, preferred_, tol_, gapDirs_] := Module[{separation, clear},
  separation[d_] := If[neighbourPoints === {}, Pi,
    Min[Map[Abs[Mod[ArcTan @@ (# - c) - ArcTan @@ d, 2*Pi, -Pi]] &, neighbourPoints]]];
  clear = Select[preferred, separation[#] >= tol &];
  If[clear =!= {}, First[clear], First[gapDirs]]
];

(* Which side of a link its label goes on: away from the centre of the quiver (w is the position relative to
   the centre, v the normal of the link). When the centre lies on the link's own line the dot product
   vanishes, and the sign of v, which records only the order of the endpoints in the matrix, would scatter the
   labels. *)
qSide[w_, v_] := Which[
  Abs[w . v] > 10.^-8, Sign[w . v],
  Abs[v[[2]]] > 10.^-8, Sign[v[[2]]],
  True, Sign[v[[1]]]
];

(* Pinning an EDGE of the label to the anchor, not its centre, keeps a tall label wholly on one side instead
   of creeping back over the link *)
qAlign[d_] := {
  Which[d[[1]] > 0.4, Left, d[[1]] < -0.4, Right, True, Center],
  Which[d[[2]] > 0.4, Bottom, d[[2]] < -0.4, Top, True, Center]
};


(* ::Subsection:: *)
(*5.2 Self-loops*)


(* Sizes of the loops, in plot units: the circle of an adjoint chiral, the oval of the adjoint hypers, and the
   inner oval of the N=2 hyper relative to the outer one *)
qLoopRc = 0.225;
qLoopHa = 0.320;
qLoopHb = 0.260;
qLoopIn = 0.58;

(* A self-loop, drawn as an oval: sa is the semi-axis along the direction d and sb the one across it. The oval
   is centred at c and its parameter starts at Pi, the point nearest the node, so c - sa d is where it meets
   the node.
   With an arrow (an adjoint chiral is a chiral like any other) the curve stops just short of its own anchor
   to leave room for the head; rev runs it the other way round. *)
qLoop[c_, sa_, sb_, d_, arrow_, rev_] := Module[{u, v, points},
  u = Normalize[d];
  v = {-u[[2]], u[[1]]};
  (* Without an arrow the oval is a CLOSED curve, with no end points, so a thick "AdjointStyle" leaves no end
     caps sticking out of it *)
  If[!arrow, Return[JoinedCurve[{Line[Table[c + sa*Cos[t]*u + sb*Sin[t]*v,
    {t, 0., 2*Pi - 2*Pi/64, 2*Pi/64}]]}, CurveClosed -> True]]];
  points = Table[c + sa*Cos[t]*u + sb*Sin[t]*v, {t, Pi + 0.34, 3*Pi - 0.18, (2*Pi - 0.52)/56}];
  Arrow[If[rev, Reverse[points], points]]
];

(* The loops of a node with adjoint content m (A[[i,i]], in hypers): Floor[m] adjoint hypers and, if a half is
   left over, one adjoint chiral. ONE loop per kind, with the number of hypers written beside it when it is
   more than one. The chiral is drawn only in N=2 (n2), and hangs from a different point of the node
   (chiralDir) than the hypers (hyperDir). Each loop is {direction, anchor distance R, {sa, sb}, kind,
   multiplicity}. *)
qLoopSpecs[m_, n2_, R_, chiralDir_, hyperDir_] := Module[{nHypers = Floor[m], drawChiral, out = {}},
  drawChiral = n2 && FractionalPart[m] > 0;
  If[nHypers > 0, AppendTo[out, {hyperDir, R, {qLoopHa, qLoopHb}, "hyper", nHypers}]];
  If[drawChiral, AppendTo[out, {chiralDir, R, {qLoopRc, qLoopRc}, "chiral", 1}]];
  out
];


(* ::Subsection:: *)
(*5.3 Links and parsing*)


(* Canonical link enumeration: one {tail, head, dir, halfQ} per link, in the order i = 1..n, j = i..n, and
   inside a pair the i -> j before the j -> i. dir = 0 for a symmetric pair and on the diagonal, +1 and -1 for
   the chirals of a non-symmetric pair. It counts links, not arrows, so it is the same in both notations. *)
qEdgeList[n_, A_] := Module[{out = {}, a, b},
  Do[
    If[i === j,
      Do[AppendTo[out, {i, i, 0, half}], {half, qSpecs[A[[i, i]]]}],
      a = A[[i, j]];
      b = A[[j, i]];
      Which[
        !qNZ[a] && !qNZ[b], Null,
        TrueQ[a == b], Do[AppendTo[out, {i, j, 0, half}], {half, qSpecs[a]}],
        True,
        Do[AppendTo[out, {i, j, 1, half}], {half, qSpecs[a]}];
        Do[AppendTo[out, {j, i, -1, half}], {half, qSpecs[b]}]
      ]
    ],
    {i, n}, {j, i, n}];
  out
];

(* The group type of a one-hot row: the position of the largest entry, all zeros mean U *)
qOneHotType[row_List] := If[TrueQ[Max[Abs[row]] == 0], "U", qTypes[[First[FirstPosition[row, Max[row]]]]]];

QuiverData[qv_?MatrixQ] := Module[{nColumns, n, signedRank, rank},
  nColumns = Length[First[qv]];
  n = nColumns - qDCols;
  (* A matrix of the earlier format, n x (n+7), without the column of the exceptional groups *)
  If[Length[qv] === nColumns - 7, Message[QuiverPlot::oldmat, Dimensions[qv]]; Return[$Failed]];
  If[n < 1 || Length[qv] =!= n, Message[QuiverPlot::badmat, Dimensions[qv]]; Return[$Failed]];
  signedRank = qv[[All, n + 1]];
  rank = Map[If[TrueQ[# < 0], -#, #] &, signedRank];
  <|
    "n" -> n,
    "A" -> qv[[All, 1 ;; n]],
    "Rank" -> rank,
    "Gauge" -> Map[!TrueQ[# < 0] &, signedRank],
    "CS" -> qv[[All, n + 2]],
    "Theta" -> qv[[All, n + 3]],
    (* An exceptional node is named by its group; "E" stays for a rank that no exceptional group has *)
    "Type" -> MapThread[If[#1 === "E", Lookup[qExceptional, #2, "E"], #1] &,
      {Map[qOneHotType, qv[[All, n + 4 ;; n + qDCols]]], rank}]
  |>
];


(* ::Section:: *)
(*6. Layout*)


qGraph[n_, A_] := Graph[Range[n],
  DeleteDuplicates[Flatten[Table[If[i < j && qLinkedQ[A, i, j], UndirectedEdge[i, j], Nothing], {i, n},
  {j, n}]]]];

(* Linear quivers. It is the GAUGE subquiver that has to be an open chain; the flavour nodes then sit above
   the gauge node each hangs from. Reading the whole graph as a chain would put a flavour node in the middle
   of the line whenever one sits at an end of the quiver. $Failed when the shape does not apply. *)
qLinLayout[n_, A_, gauge_, sep_] := Catch[Module[{gaugeNodes, flavourNodes, g, order, pos, flavoursOf},
  gaugeNodes = Select[Range[n], gauge[[#]] &];
  flavourNodes = Complement[Range[n], gaugeNodes];
  If[gaugeNodes === {}, Throw[$Failed]];
  (* One gauge node with one flavour node has no line for anything to sit above *)
  If[Length[gaugeNodes] < 2 && Length[flavourNodes] < 2, Throw[$Failed]];
  g = Graph[gaugeNodes, DeleteDuplicates[Flatten[
    Table[If[i < j && qLinkedQ[A, i, j], UndirectedEdge[i, j], Nothing], {i, gaugeNodes}, {j, gaugeNodes}]]]];
  If[!ConnectedGraphQ[g] || EdgeCount[g] =!= Length[gaugeNodes] - 1, Throw[$Failed]];
  If[Length[gaugeNodes] > 1 && Max[VertexDegree[g]] > 2, Throw[$Failed]];
  order = If[Length[gaugeNodes] === 1, gaugeNodes, FindHamiltonianPath[g]];
  If[Length[order] =!= Length[gaugeNodes], Throw[$Failed]];
  (* The gauge chain on the horizontal axis *)
  pos = <||>;
  Do[pos[order[[l]]] = {sep*(l - 1), 0.}, {l, Length[order]}];
  (* Each flavour node is attached to the first gauge node it is linked to *)
  flavoursOf = <||>;
  Do[
    Module[{gaugeNeighbours = Select[gaugeNodes, qLinkedQ[A, f, #] &]},
      If[gaugeNeighbours === {}, Throw[$Failed]];
      flavoursOf[First[gaugeNeighbours]] = Append[Lookup[flavoursOf, Key[First[gaugeNeighbours]], {}], f]
    ],
    {f, flavourNodes}];
  (* The flavour nodes of a gauge node side by side, one level above it *)
  Do[
    Module[{flavours = flavoursOf[k], m},
      m = Length[flavours];
      Do[pos[flavours[[l]]] = pos[k] + {0.8*sep*(l - (m + 1)/2), sep}, {l, m}]
    ],
    {k, Keys[flavoursOf]}];
  N[Lookup[pos, Range[n]]]
]];

(* Spine plus legs: the graph diameter horizontal, the rest hanging perpendicular, alternating up and down.
   $Failed unless the graph is a tree whose legs are chains. *)
qLegLayout[n_, g_, sep_] := Catch[Module[{diameter, periphery, ends, spine, rest, pos, sub, legCount},
  If[!TreeGraphQ[g], Throw[$Failed]];
  diameter = GraphDiameter[g];
  periphery = GraphPeriphery[g];
  ends = SelectFirst[Subsets[periphery, {2}], TrueQ[GraphDistance[g, #[[1]], #[[2]]] == diameter] &];
  If[MissingQ[ends], Throw[$Failed]];
  spine = FindShortestPath[g, ends[[1]], ends[[2]]];
  pos = AssociationThread[spine -> Table[{sep*(i - 1), 0.}, {i, Length[spine]}]];
  rest = Complement[Range[n], spine];
  If[Length[rest] === 0, Throw[Lookup[pos, Range[n]]]];
  sub = Subgraph[g, rest];
  legCount = <||>;
  Do[
    Module[{attach, root, order, k0, sign},
      If[!AllTrue[leg, VertexDegree[sub, #] <= 2 &], Throw[$Failed]];
      attach = SelectFirst[spine, Length[Intersection[AdjacencyList[g, #], leg]] > 0 &];
      If[MissingQ[attach], Throw[$Failed]];
      root = SelectFirst[leg, MemberQ[AdjacencyList[g, attach], #] &];
      If[MissingQ[root], Throw[$Failed]];
      order = SortBy[leg, GraphDistance[sub, root, #] &];
      k0 = Lookup[legCount, attach, 0];
      legCount[attach] = k0 + 1;
      sign = If[EvenQ[k0], 1, -1];
      Do[pos[order[[l]]] = pos[attach] + {0.45*sep*Floor[k0/2], sign*sep*l}, {l, Length[order]}]
    ],
    {leg, ConnectedComponents[sub]}];
  Lookup[pos, Range[n]]
]];

(* Regular polygon for a graph with exactly one independent cycle: the ring becomes an m-gon of side sep, and
   every chain hanging off a ring node is pushed radially outward. $Failed if there is not exactly one cycle,
   or if a leg branches. *)
qCycleLayout[n_, g_, sep_] := Catch[Module[{cycle, ring, m, rho, pos, rest, sub, legCount},
  If[!ConnectedGraphQ[g], Throw[$Failed]];
  If[EdgeCount[g] =!= VertexCount[g], Throw[$Failed]];
  cycle = FindCycle[g];
  If[cycle === {}, Throw[$Failed]];
  ring = DeleteDuplicates[Flatten[List @@@ First[cycle]]];
  m = Length[ring];
  If[m < 3, Throw[$Failed]];
  rho = sep/(2*Sin[Pi/m]);
  pos = <||>;
  Do[pos[ring[[l]]] = rho*{Cos[Pi/2 + 2*Pi*(l - 1)/m], Sin[Pi/2 + 2*Pi*(l - 1)/m]}, {l, m}];
  rest = Complement[Range[n], ring];
  If[Length[rest] === 0, Throw[N[Lookup[pos, Range[n]]]]];
  sub = Subgraph[g, rest];
  legCount = <||>;
  Do[
    Module[{attach, root, order, k0, angle, direction},
      If[!AllTrue[leg, VertexDegree[sub, #] <= 2 &], Throw[$Failed]];
      attach = SelectFirst[ring, Length[Intersection[AdjacencyList[g, #], leg]] > 0 &];
      If[MissingQ[attach], Throw[$Failed]];
      root = SelectFirst[leg, MemberQ[AdjacencyList[g, attach], #] &];
      If[MissingQ[root], Throw[$Failed]];
      order = SortBy[leg, GraphDistance[sub, root, #] &];
      k0 = Lookup[legCount, attach, 0];
      legCount[attach] = k0 + 1;
      (* The first leg radially, the next ones fanned out alternately on the two sides *)
      angle = If[k0 === 0, 0., 0.4*Ceiling[k0/2]*If[OddQ[k0], -1, 1]];
      direction = RotationMatrix[angle] . Normalize[pos[attach]];
      Do[pos[order[[l]]] = pos[attach] + sep*l*direction, {l, Length[order]}]
    ],
    {leg, ConnectedComponents[sub]}];
  N[Lookup[pos, Range[n]]]
]];

(* The coordinates of the nodes: the first shape that applies, in the order listed in MANUAL.md (gauge chain,
   open chain, tree, one cycle, force-directed). Also used by QuiverEditor.wl for "Tidy". *)
qLayout[n_, A_, gauge_, sep_] := Module[{g, order, positions, edges, shortest},
  If[n == 1, Return[{{0., 0.}}]];
  positions = qLinLayout[n, A, gauge, sep];
  If[positions =!= $Failed && FreeQ[positions, _Missing], Return[positions]];
  g = qGraph[n, A];
  (* An open chain is connected, has n-1 edges and no vertex of degree 3. Not PathGraphQ: it is True for cycle
     graphs too, which would flatten a circular quiver onto a line and hide the closing link *)
  If[ConnectedGraphQ[g] && EdgeCount[g] === n - 1 && Max[VertexDegree[g]] <= 2,
    order = FindHamiltonianPath[g];
    If[Length[order] === n, Return[Table[{sep*(First[FirstPosition[order, i]] - 1), 0.}, {i, n}]]]
  ];
  If[ConnectedGraphQ[g],
    positions = qLegLayout[n, g, sep];
    If[positions =!= $Failed && FreeQ[positions, _Missing], Return[N[positions]]];
    positions = qCycleLayout[n, g, sep];
    If[positions =!= $Failed && FreeQ[positions, _Missing], Return[N[positions]]]
  ];
  (* Anything else: force-directed, rescaled so that the shortest link has length sep *)
  positions = GraphEmbedding[g, "SpringElectricalEmbedding"];
  edges = List @@@ EdgeList[g];
  shortest = If[Length[edges] > 0,
    Min[Map[EuclideanDistance[positions[[First[#]]], positions[[Last[#]]]] &, edges]],
    Min[EuclideanDistance @@@ Subsets[positions, {2}]]];
  If[TrueQ[shortest > 0], positions = positions*sep/shortest];
  N[positions]
];


(* ::Section:: *)
(*7. Validation*)


(* The problems of a matrix: <|"Fatal" -> {{tag, offenders}, ...}, "Warnings" -> {...}|>; the tags are listed
   in MANUAL.md *)
qIssues[qv_?MatrixQ] := Module[{data, n, A, rank, gauge, cs, theta, type, oneHot, fatal = {}, warnings = {},
  offenders},
  data = QuiverData[qv];
  If[data === $Failed, Return[$Failed]];
  {n, A, rank, gauge, cs, theta, type} = Lookup[data, {"n", "A", "Rank", "Gauge", "CS", "Theta", "Type"}];
  oneHot = qv[[All, n + 4 ;; n + qDCols]];

  (* Fatal: adjacency entries that are not non-negative integers or halves. Heads -> False matters: with the
     default the head List of every row is tested too, fails, and makes every matrix look broken. *)
  offenders = Position[A, _?(!TrueQ[IntegerQ[2*#] && # >= 0] &), {2}, Heads -> False];
  If[offenders =!= {}, AppendTo[fatal, {"adjneg", offenders}]];
  (* Fatal: a zero rank, or a numerical rank that is not an integer *)
  offenders = Select[Range[n], (NumericQ[rank[[#]]] && !IntegerQ[rank[[#]]]) || TrueQ[rank[[#]] == 0] &];
  If[offenders =!= {}, AppendTo[fatal, {"rank0", offenders}]];
  (* Fatal: an exceptional node whose rank is not the rank of an exceptional group *)
  offenders = Select[Range[n], type[[#]] === "E" &];
  If[offenders =!= {}, AppendTo[fatal, {"excrank", offenders}]];

  (* Warning: decorations on a flavour node *)
  offenders = Select[Range[n], !gauge[[#]] && (qNZ[cs[[#]]] || qNZ[theta[[#]]]) &];
  If[offenders =!= {}, AppendTo[warnings, {"fdec", offenders}]];
  (* Warning: theta on a gauge node, unless it is an so(N) node and theta one of its 13 global forms, or an E6
     or E7 node and theta is 1, the quotient by the centre *)
  offenders = Select[Range[n],
    gauge[[#]] && qNZ[theta[[#]]]
    && !(type[[#]] === "SO" && IntegerQ[theta[[#]]] && 0 <= theta[[#]] <= 12)
    && !(MemberQ[{"E6", "E7"}, type[[#]]] && theta[[#]] === 1) &];
  If[offenders =!= {}, AppendTo[warnings, {"theta", offenders}]];
  (* Warning: a one-hot block that does not hold a single 1 *)
  offenders = Select[Range[n],
    Count[oneHot[[#]], _?(!TrueQ[# == 0] &), {1}, Heads -> False] > 1 || !AllTrue[oneHot[[#]],
    TrueQ[# == 0] || TrueQ[# == 1] &] &];
  If[offenders =!= {}, AppendTo[warnings, {"onehot", offenders}]];
  (* Warning: a flavour node with no link at all *)
  offenders = Select[Range[n],
    !gauge[[#]] && n > 1 && !AnyTrue[Delete[Range[n], #], Function[j, qLinkedQ[A, #, j]]] &];
  If[offenders =!= {}, AppendTo[warnings, {"isol", offenders}]];

  (* Warning: a symmetric half link between two different nodes that is not a half-hypermultiplet; an
     asymmetric half entry *)
  offenders = Select[Subsets[Range[n], {2}],
    qHalfQ[A[[#[[1]], #[[2]]]]] && TrueQ[A[[#[[1]], #[[2]]]] == A[[#[[2]],
    #[[1]]]]] && qReality[type[[#[[1]]]], rank[[#[[1]]]]]*qReality[type[[#[[2]]]], rank[[#[[2]]]]] != -1 &];
  If[offenders =!= {}, AppendTo[warnings, {"halfpair", offenders}]];
  offenders = Select[Tuples[Range[n], 2],
    #[[1]] != #[[2]] && qHalfQ[A[[#[[1]], #[[2]]]]] && !TrueQ[A[[#[[1]], #[[2]]]] == A[[#[[2]], #[[1]]]]] &];
  If[offenders =!= {}, AppendTo[warnings, {"halfchiral", offenders}]];
  (* Warning: a gauge E6/Z3 or E7/Z2 (theta = 1) with a link to another node, or with a numerical CS level
     that is not a multiple of 3 or 2 *)
  offenders = Select[Range[n],
    gauge[[#]] && MemberQ[{"E6", "E7"}, type[[#]]] && theta[[#]] === 1
    && (AnyTrue[Delete[Range[n], #], Function[j, qLinkedQ[A, #, j]]]
      || (NumericQ[cs[[#]]] && !IntegerQ[cs[[#]]/If[type[[#]] === "E6", 3, 2]])) &];
  If[offenders =!= {}, AppendTo[warnings, {"quotient", offenders}]];

  <|"Fatal" -> fatal, "Warnings" -> warnings|>
];

(* An entry that is a half-integer, and the reality of the fundamental of a node (the Frobenius-Schur
   indicator): -1 for Sp, SU(2) and E7 (the 56), which are pseudoreal, +1 for SO, G2 (the 7), F4 (the 26) and
   E8 (the 248), which are real, 0 for U, SU(N) with N > 2 and E6 (the 27), which are complex. A half link is
   a half-hypermultiplet only when the two indicators multiply to -1. *)
qHalfQ[m_] := TrueQ[IntegerQ[2*m] && !IntegerQ[m]];
qReality[type_, rank_] := Switch[type, "Sp" | "E7", -1, "SO" | "G2" | "F4" | "E8", 1,
  "SU", If[Abs[rank] == 2, -1, 0], _, 0];

(* One message per problem *)
(* MessageName does not evaluate its arguments: the name of the message is evaluated first, then put in it *)
qReport[issues_] := Scan[With[{tag = First[#]}, Message[MessageName[QuiverPlot, tag], Last[#]]] &,
  Join[issues["Fatal"], issues["Warnings"]]];

(* QuiverCheck: the issues of qIssues, printed by qReport unless "Messages" -> False, and the report *)
Options[QuiverCheck] = {"Messages" -> True};
QuiverCheck[qv_?MatrixQ, OptionsPattern[]] := Module[{issues = qIssues[qv]},
  If[issues === $Failed, Return[$Failed]];
  If[TrueQ[OptionValue["Messages"]], qReport[issues]];
  <|
    "OK" -> issues["Fatal"] === {} && issues["Warnings"] === {},
    "Drawable" -> issues["Fatal"] === {},
    "Fatal" -> issues["Fatal"],
    "Warnings" -> issues["Warnings"]
  |>
];


(* ::Section:: *)
(*8. Charges*)


(* The canonical list of the links of Quiver (qEdgeList on its adjacency) *)
QuiverEdgeList[qv_?MatrixQ] := Module[{data = QuiverData[qv]},
  If[data === $Failed, Return[$Failed]];
  qEdgeList[data["n"], data["A"]]
];

(* The columns of a charge matrix, by name; a matrix with fewer than 4 columns is refused *)
QuiverCharges[ch_?MatrixQ] := Module[{nColumns = Length[First[ch]]},
  If[nColumns < 4, Message[QuiverPlot::badchg, Dimensions[ch]]; Return[$Failed]];
  <|
    "E" -> Length[ch],
    "q" -> nColumns - 4,
    "Tail" -> ch[[All, 1]],
    "Head" -> ch[[All, 2]],
    "Weight" -> ch[[All, 3]],
    "R" -> ch[[All, 4]],
    "Axial" -> ch[[All, 5 ;;]]
  |>
];

(* Whether the charge matrix has one row per link of Quiver, with the tail, head and weight of that link *)
QuiverChargeCheck[qv_?MatrixQ, ch_?MatrixQ] := Module[{links, charges, mismatches},
  links = QuiverEdgeList[qv];
  charges = QuiverCharges[ch];
  If[links === $Failed || charges === $Failed, Return[$Failed]];
  If[charges["E"] =!= Length[links],
    Message[QuiverPlot::chgmis, Length[links], charges["E"]];
    Return[<|"OK" -> False, "Reason" -> "link count", "Expected" -> Length[links], "Given" -> charges["E"],
      "Links" -> links|>]
  ];
  (* Rows whose tail, head or weight differ from those of the canonical link *)
  mismatches = Select[Range[Length[links]],
    links[[#, 1]] =!= charges["Tail"][[#]] || links[[#,
    2]] =!= charges["Head"][[#]] || !TrueQ[charges["Weight"][[#]] == If[TrueQ[links[[#, 4]]], 1/2, 1]] &];
  <|"OK" -> mismatches === {}, "Reason" -> If[mismatches === {}, None, "endpoints or weight"],
    "Mismatches" -> mismatches, "Links" -> links|>
];


(* ::Section:: *)
(*9. Drawing*)


(* QuiverPlot draws in five steps, each a function below:
     1. the options, resolved once into an Association (qPlotStyle);
     2. the labels of the nodes and the captions of the so(N) global forms (qNodeLabel, qNodeCaption);
     3. the geometry: positions, and for every node the directions of its loops and of its caption
     (qGeometry);
     4. the primitives: nodes, links, loops, captions (qNodePrimitives, qLinkPrimitives, qLoopPrimitives,
     qCaptionPrimitives);
     5. the extent of the drawing, which fixes the plot range, the image size and the arrowhead size
     (qExtent).
   The arrowheads are a fixed size in plot units, so their size relative to the canvas is known only at step
   5: the primitives use the placeholder qArrowheadSize, replaced at the end. *)


(* ::Subsection:: *)
(*9.1 Options*)


Options[QuiverPlot] = {
  "Notation" -> "N=4",
  "NodeRadius" -> Automatic,
  "Scale" -> 47,
  "Separation" -> 2.0,
  "EdgeGap" -> 0.16,
  "MaxParallel" -> 3,
  "HalfHyperLabel" -> "1/2",
  "FormLabels" -> True,
  "ArrowSize" -> 0.18,
  "Charges" -> None,
  "ChargeColumns" -> All,
  "ChargeOffset" -> 0.14,
  "ChargeStyle" -> Automatic,
  "LinkStyle" -> Automatic,
  "AdjointStyle" -> Automatic,
  "AdjointChargeStyle" -> Automatic,
  "FontSize" -> 13,
  "Coordinates" -> Automatic,
  ImageSize -> Automatic
};

(* The options of a call, resolved: Automatic values filled in, the separation large enough for the nodes *)
qPlotStyle[opts___] := Module[{value, radius, linkStyle, chargeStyle},
  value[name_] := OptionValue[QuiverPlot, {opts}, name];
  radius = If[value["NodeRadius"] === Automatic, qNodeR, value["NodeRadius"]];
  linkStyle = value["LinkStyle"];
  chargeStyle = value["ChargeStyle"];
  <|
    "N2" -> MemberQ[{"N=2", "n=2", 2}, value["Notation"]],
    "Radius" -> radius,
    "Scale" -> value["Scale"],
    "Separation" -> Max[value["Separation"], 2.5*radius],
    "Gap" -> value["EdgeGap"],
    "MaxParallel" -> value["MaxParallel"],
    "HalfLabel" -> value["HalfHyperLabel"],
    "FormLabels" -> TrueQ[value["FormLabels"]],
    "ArrowSize" -> value["ArrowSize"],
    "Charges" -> value["Charges"],
    "ChargeColumns" -> value["ChargeColumns"],
    "ChargeOffset" -> value["ChargeOffset"],
    "ChargeStyle" -> chargeStyle,
    "LinkStyle" -> linkStyle,
    "AdjointStyle" -> Replace[value["AdjointStyle"], Automatic -> linkStyle],
    "AdjointChargeStyle" -> Replace[value["AdjointChargeStyle"], Automatic -> chargeStyle],
    "FontSize" -> value["FontSize"],
    "Coordinates" -> value["Coordinates"],
    "ImageSize" -> value[ImageSize]
  |>
];


(* ::Subsection:: *)
(*9.2 Labels and captions of the nodes*)


(* A gauge node whose theta is one of the 13 global forms of so(N) *)
qSOFormQ[data_, i_] := With[{theta = data["Theta"][[i]]},
  data["Gauge"][[i]] && data["Type"][[i]] === "SO" && IntegerQ[theta] && 0 <= theta <= 12
];

(* The text inside a node: the group and its N; a gauge so(N) node whose theta gauges zeta prints Spin, one
   whose theta gauges chi prints O *)
qNodeText[data_, i_] := Module[{name, type = data["Type"][[i]]},
  (* An exceptional group: its name, and the quotient by its centre when theta is 1 *)
  If[MemberQ[Values[qExceptional], type],
    Return[type <> If[data["Gauge"][[i]] && data["Theta"][[i]] === 1,
      Switch[type, "E6", "/Z3", "E7", "/Z2", _, ""], ""]]];
  name = If[qSOFormQ[data, i],
    Switch[data["Theta"][[i]], 0, "Spin", 5 | 6 | 12, "O", _, "SO"],
    data["Type"][[i]]];
  name <> "(" <> ToString[data["Rank"][[i]]] <> ")"
];

(* The caption of the global form of an so(N) gauge node (the table of theta in MANUAL.md); Spin(N) and every
   other node have none *)
qFormCaptions = <| 1 -> "[\[Zeta]=+1, \[Chi]=+1]", 2 -> "[\[Zeta]=-1, \[Chi]=+1]",
  3 -> "[\[Zeta]=+1, \[Chi]=-1]", 4 -> "[\[Zeta]=-1, \[Chi]=-1]",
  5 -> "[\[Zeta]=+1]", 6 -> "[\[Zeta]=-1]",
  7 -> "[\[Zeta]=+1, \[Chi] gen.]", 8 -> "[\[Zeta]=-1, \[Chi] gen.]",
  9 -> "[\[Zeta] gen., \[Chi]=+1]", 10 -> "[\[Zeta] gen., \[Chi]=-1]",
  11 -> "[\[Zeta] gen., \[Chi] gen.]", 12 -> "[\[Zeta] gen.]"
|>;
(* The caption of a node: the global form of an so(N) gauge node, unless "FormLabels" -> False *)
qNodeCaption[data_, i_, formLabels_] := If[formLabels && qSOFormQ[data, i],
  Lookup[qFormCaptions, data["Theta"][[i]], None], None];

(* The label inside a node: its text, with the CS level of a gauge node as a subscript. The radius of the node
   is fixed, so a long label shrinks its own font: need is the width the label needs in plot units. *)
qNodeLabel[data_, i_, radius_, fontSize_] := Module[{text, cs, need, scale},
  text = qNodeText[data, i];
  cs = If[data["Gauge"][[i]], data["CS"][[i]], 0];
  need = 0.085*StringLength[text] + 0.22 + If[qNZ[cs], 0.10, 0.];
  scale = Min[1., (radius - 0.04)/need];
  text = qNodeDisplay[data, i];
  Style[If[qNZ[cs], Subscript[If[StringQ[text], text, Row[{"(", text, ")"}]], cs], text],
    FontSize -> Round[fontSize*scale]]
];

(* What is drawn for the text of a node: the text itself or, for an exceptional group, its letter with the
   rank as a subscript, as in E_6, followed by the quotient by the centre, as in E_6/Z_3 *)
qNodeDisplay[data_, i_] := With[{text = qNodeText[data, i], type = data["Type"][[i]]},
  If[MemberQ[Values[qExceptional], type],
    Row[Join[{Subscript[StringTake[type, 1], StringDrop[type, 1]]},
      If[StringLength[text] > 2, {"/", Subscript["\[DoubleStruckCapitalZ]", StringTake[text, -1]]}, {}]]],
    text]
];


(* ::Subsection:: *)
(*9.3 Geometry*)


(* Positions of the nodes and, for every node, where its loops and its caption go:
     "LoopDir"     the adjoint hypers: straight down when that side is clear of links, the first free gap
     otherwise
     "ChiralDir"   the adjoint chiral: the same as LoopDir when there is no adjoint hyper, another gap
     otherwise
     "CaptionDir"  the caption: down or up when clear, the first free gap otherwise
   A direction is clear when it is at least 1.13 rad (65 degrees) from every link. The free gaps are scanned
   from the node's OUTWARD direction (away from the centre of the quiver), so a ring comes out rotationally
   symmetric. *)
qGeometry[data_, style_] := Module[{n, A, points, centre, neighbours, neighbourPoints, outward, gapDirs,
  loopDir, chiralDir, captionDir},
  n = data["n"];
  A = data["A"];
  points = If[style["Coordinates"] === Automatic, qLayout[n, A, data["Gauge"], style["Separation"]],
    style["Coordinates"]];
  centre = Mean[points];
  neighbours = Table[Select[Range[n], # =!= i && qLinkedQ[A, i, #] &], {i, n}];
  neighbourPoints = Map[points[[#]] &, neighbours];
  outward = Table[
    With[{w = points[[i]] - centre}, If[Norm[w] < 0.05*style["Separation"], {0., -1.}, Normalize[w]]],
    {i, n}];
  gapDirs = Table[qGapDirs[points[[i]], neighbourPoints[[i]], 1.13, outward[[i]]], {i, n}];
  loopDir = Table[qPrefDir[points[[i]], neighbourPoints[[i]], {{0., -1.}}, 1.13, gapDirs[[i]]], {i, n}];
  captionDir = Table[qPrefDir[points[[i]], neighbourPoints[[i]], {{0., -1.}, {0., 1.}}, 1.13, gapDirs[[i]]],
    {i, n}];
  chiralDir = Table[
    If[Floor[A[[i, i]]] === 0,
      loopDir[[i]],
      SelectFirst[gapDirs[[i]], Norm[# - loopDir[[i]]] > 0.01 &, -loopDir[[i]]]],
    {i, n}];
  <|"Points" -> points, "Centre" -> centre, "Degree" -> Map[Length, neighbours],
    "LoopDir" -> loopDir, "ChiralDir" -> chiralDir, "CaptionDir" -> captionDir|>
];


(* ::Subsection:: *)
(*9.4 Charge labels*)


(* The charge data of the links, one entry per link of the canonical list: the rows {R, axial...} of a charge
   matrix (columns 4 onwards), or a plain list of labels. {} when there are no charges or they do not match
   the quiver. *)
qChargeRows[charges_, nLinks_] := Module[{rows},
  rows = Which[
    charges === None, {},
    MatrixQ[charges] && Length[First[charges]] > 3, charges[[All, 4 ;;]],
    ListQ[charges], charges,
    True, {}
  ];
  If[rows =!= {} && Length[rows] =!= nLinks, Message[QuiverPlot::chgmis, nLinks, Length[rows]]; rows = {}];
  rows
];

(* The printed labels: a row of numbers through qFmt, anything else as it stands *)
qChargeLabels[rows_, columns_] := If[MatrixQ[rows], Map[qFmt[#, columns] &, rows], rows];


(* ::Subsection:: *)
(*9.5 Primitives*)


(* A node: a circle (gauge) or a square (flavour) of radius R, white, with its label *)
qNodePrimitives[data_, geometry_, labels_, radius_] := Table[
  With[{p = geometry["Points"][[i]]},
    {EdgeForm[{Black, AbsoluteThickness[1.4]}], FaceForm[White],
      If[data["Gauge"][[i]], Disk[p, radius], Rectangle[p - {radius, radius}, p + {radius, radius}]], Black,
      Inset[labels[[i]], p]}
  ],
  {i, data["n"]}];

(* The point where a link leaving node i in the direction u meets its border: the circle of a gauge node, the
   square of a flavour node *)
qBorderPoint[data_, geometry_, radius_, i_, u_] := With[{p = geometry["Points"][[i]]},
  If[data["Gauge"][[i]],
    p + radius*u,
    p + u*Min[If[TrueQ[u[[1]] == 0], 10.^6, radius/Abs[u[[1]]]],
      If[TrueQ[u[[2]] == 0], 10.^6, radius/Abs[u[[2]]]]]]
];


(* The links of the pair of nodes i < j. Every link of the pair is a STRAND {half, dir, bundleLabel}: half
   marks a half link, dir is 0 (non-chiral), +1 (i -> j) or -1 (j -> i), bundleLabel is None, or the
   multiplicity when the bundle is collapsed into one line. The strands sit side by side across the link, each
   as wide as its strokes (2 for a full hyper in N=2, which is two arrows, 1 otherwise), and the k-th strand
   corresponds to the k-th link of the pair in the canonical list, linkIndex[[k]]. The charge labels of the
   pair form a single label (qPairChargeLabel), so that the labels of parallel strands never overlap. *)
qLinkPrimitives[data_, geometry_, style_, rows_, chargeLabels_, linkIndex_, i_, j_] := Module[
  {A = data["A"], a, b, symmetric, points, u, v, strands, strokes, total, halfWidth, offsets, fontSize, n2,
    gap},
  a = A[[i, j]];
  b = A[[j, i]];
  If[!qNZ[a] && !qNZ[b], Return[{}]];
  n2 = style["N2"];
  gap = style["Gap"];
  fontSize = style["FontSize"];
  points = geometry["Points"];
  u = Normalize[points[[j]] - points[[i]]];   (* Along the link *)
  v = {-u[[2]], u[[1]]};                      (* Across the link *)
  symmetric = TrueQ[a == b];
  strands = If[symmetric,
    Map[{#, 0, None} &, qSpecs[a]],
    Join[Map[{#, 1, None} &, qSpecs[a]], Map[{#, -1, None} &, qSpecs[b]]]];
  (* Too many strokes: one line per direction, labelled with its multiplicity *)
  strokes[s_] := Map[If[n2 && #[[2]] === 0 && !#[[1]], 2, 1] &, s];
  If[Total[strokes[strands]] > style["MaxParallel"],
    strands = If[symmetric, {{False, 0, a}}, {{False, 1, a}, {False, -1, b}}]];
  total = Length[strands];
  halfWidth = gap*Total[strokes[strands]]/2;
  (* Offset of the middle of strand k across the link *)
  offsets = Table[gap*(Total[strokes[strands][[1 ;; k - 1]]] + strokes[strands][[k]]/2) - halfWidth,
    {k, total}];

  {Table[
    Module[{half, dir, bundleLabel, p1, p2, row, shape, tag},
      {half, dir, bundleLabel} = strands[[k]];
      p1 = qBorderPoint[data, geometry, style["Radius"], i, u] + offsets[[k]]*v;
      p2 = qBorderPoint[data, geometry, style["Radius"], j, -u] + offsets[[k]]*v;
      row = If[rows === {} || Length[linkIndex] < k, None, rows[[linkIndex[[k]]]]];
      (* The strand itself *)
      shape = Which[
        (* A full hyper in N=2 is two chirals, one each way *)
        n2 && dir === 0 && !half,
        With[{w = 0.5*gap*v}, {Arrowheads[qArrowheadSize], Arrow[{p1 + w, p2 + w}], Arrow[{p2 - w, p1 - w}]}],
        (* A half-hyper in N=2 is a single chiral *)
        n2 && dir === 0, {Arrowheads[qArrowheadSize], Arrow[{p1, p2}]},
        (* N=4: a plain line *)
        dir === 0, Line[{p1, p2}],
        (* A chiral, in both notations *)
        True, {Arrowheads[qArrowheadSize], Arrow[If[dir === 1, {p1, p2}, {p2, p1}]]}
      ];
      (* The tag in the middle: the multiplicity of a collapsed bundle, or 1/2 on a half link *)
      tag = Which[
        bundleLabel =!= None, Inset[qTag[qNum[bundleLabel], Round[fontSize - 2]], (p1 + p2)/2],
        half, Inset[qTag[style["HalfLabel"], Round[fontSize - 3]], (p1 + p2)/2],
        True, {}
      ];
      {Join[qStyleList[style["LinkStyle"], row], {AbsoluteThickness[1.3], shape}], tag}
    ],
    {k, total}],
    qPairChargeLabel[geometry, style, rows, chargeLabels, linkIndex, strands, offsets, halfWidth, u, v, i, j]
  }
];

(* The charge label of the pair of nodes i, j: at the middle of the link, beside the whole bundle, on the side
   away from the centre of the quiver. With several labelled strands it is a column with one row per strand,
   in the order in which the strands are drawn (from top to bottom, and from left to right for a vertical
   link), and every row of a chiral starts with an arrow in the direction of its strand, so that rows and
   arrows match.
     labelled   the strands with a charge row (a collapsed bundle has none)
     mid        the middle of the link, between the borders of the two nodes
     order      the labelled strands sorted by the position of the strand across the link, on the screen
     arrow      the arrow among the eight directions closest to the direction of a chiral strand *)
qPairChargeLabel[geometry_, style_, rows_, chargeLabels_, linkIndex_, strands_, offsets_, halfWidth_, u_, v_,
  i_, j_] :=
  Module[{labelled, mid, side, order, arrow, rowLabel, fontSize = style["FontSize"]},
  labelled = Select[Range[Length[strands]],
    chargeLabels =!= {} && strands[[#, 3]] === None && # <= Length[linkIndex] &];
  If[labelled === {}, Return[{}]];
  mid = (geometry["Points"][[i]] + geometry["Points"][[j]])/2;
  side = qSide[mid - geometry["Centre"], v];
  order = SortBy[labelled, {-offsets[[#]]*v[[2]], offsets[[#]]*v[[1]]} &];
  arrow[d_] := {"\[RightArrow]", "\[UpperRightArrow]", "\[UpArrow]", "\[UpperLeftArrow]", "\[LeftArrow]",
    "\[LowerLeftArrow]", "\[DownArrow]",
    "\[LowerRightArrow]"}[[Mod[Round[ArcTan[d[[1]], d[[2]]]/(Pi/4)], 8] + 1]];
  (* One row: the label of the strand, styled by its charge row, after the arrow of a chiral when there are
     several *)
  rowLabel[k_] := With[{label = chargeLabels[[linkIndex[[k]]]], dir = strands[[k, 2]]},
    Style @@ Join[
      {If[Length[labelled] > 1 && dir =!= 0, Row[{arrow[dir*u], " ", label}], label]},
      qStyleList[style["ChargeStyle"], rows[[linkIndex[[k]]]]]]];
  Inset[
    Style[Column[Map[rowLabel, order], Alignment -> Left, Spacings -> 0.2], Round[fontSize - 3]],
    mid + side*(halfWidth + style["ChargeOffset"])*v,
    qAlign[side*v]]
];


(* The loops of every node, with the room they take: <|"Specs", "HyperCount", "HyperExtent", "ChiralExtent",
   "TagSize"|>. HyperExtent and ChiralExtent are how far the loops of the hypers and of the chiral reach
   beyond the border of the node, including the tag with the number of hypers. *)
qLoopLayout[data_, geometry_, style_] := Module[{n = data["n"], specs, hyperCount, tagSize},
  specs = Table[
    qLoopSpecs[data["A"][[i, i]], style["N2"], style["Radius"], geometry["ChiralDir"][[i]],
      geometry["LoopDir"][[i]]],
    {i, n}];
  hyperCount = Map[Count[#, {_, _, _, "hyper", _}] &, specs];
  tagSize = 1.7*Round[style["FontSize"] - 3]*1.33/style["Scale"];
  <|
    "Specs" -> specs,
    "HyperCount" -> hyperCount,
    "HyperExtent" -> Table[If[hyperCount[[i]] === 0, 0., 2*qLoopHa + If[specs[[i, 1, 5]] > 1, tagSize, 0.]],
      {i, n}],
    "ChiralExtent" -> Table[If[Length[specs[[i]]] > hyperCount[[i]], 2*qLoopRc, 0.], {i, n}],
    "TagSize" -> tagSize
  |>
];

(* The loops of node i: one loop per kind, and its charge label past the loop. linkIndex lists the canonical
   links of the diagonal entry {i, i}: the adjoint hypers first, then the adjoint chiral, so the chiral is
   link hyperCount + 1. *)
qLoopPrimitives[geometry_, style_, loops_, rows_, chargeLabels_, linkIndex_, i_] := Module[
  {p = geometry["Points"][[i]], specs = loops["Specs"][[i]], hyperCount = loops["HyperCount"][[i]],
    fontSize = style["FontSize"], linkOf, rowOf, chargeLabelOf},
  (* The canonical link of a loop, its charge row and its charge label *)
  linkOf[spec_] := If[spec[[4]] === "hyper", 1, hyperCount + 1];
  rowOf[spec_] := If[rows === {} || Length[linkIndex] < linkOf[spec], None,
    rows[[linkIndex[[linkOf[spec]]]]]];
  chargeLabelOf[spec_, distance_, direction_] := If[chargeLabels === {} || Length[linkIndex] < linkOf[spec],
    {},
    Inset[
      Style @@ Join[{chargeLabels[[linkIndex[[linkOf[spec]]]]], Round[fontSize - 3]},
        qStyleList[style["AdjointChargeStyle"], rowOf[spec]]],
      p + (style["Radius"] + distance + style["ChargeOffset"])*direction,
      qAlign[direction]]
  ];
  Map[
    Function[spec,
      Module[{direction = spec[[1]], anchor = spec[[2]], sa = spec[[3, 1]], sb = spec[[3, 2]],
        hyperQ = spec[[4]] === "hyper"},
        {
          Join[qStyleList[style["AdjointStyle"], rowOf[spec]], {
            AbsoluteThickness[1.3], Arrowheads[qArrowheadSize],
            (* The outer loop: plain in N=4, arrowed in N=2 *)
            qLoop[p + (anchor + sa)*direction, sa, sb, direction, style["N2"], False],
            (* In N=2 a hyper is its two chirals: a second oval inside the first, running the other way and
               anchored at the same point of the node *)
            If[style["N2"] && hyperQ,
              qLoop[p + (anchor + qLoopIn*sa)*direction, qLoopIn*sa, qLoopIn*sb, direction, True, True],
              {}]
          }],
          (* The number of adjoint hypers, when it is more than one *)
          If[spec[[5]] > 1, Inset[qTag[spec[[5]], Round[fontSize - 2]],
            p + (anchor + 2*sa + 0.5*loops["TagSize"])*direction], {}],
          (* The charge label, past the loop and its tag *)
          chargeLabelOf[spec, If[hyperQ, loops["HyperExtent"][[i]], loops["ChiralExtent"][[i]]],
            If[hyperQ, geometry["LoopDir"][[i]], geometry["ChiralDir"][[i]]]]
        }
      ]
    ],
    specs]
];


(* The captions of the global forms. A caption sits outside the node, so nothing constrains its width: font
   size fs - 1. When a loop has taken the same side the caption goes BEYOND it, and beyond its charge label
   too, so node, loop and caption stay stacked. *)
qCaptionPrimitives[data_, geometry_, style_, loops_, chargeLabels_,
  adjointLinkQ_] := Module[{fontSize = style["FontSize"], gap = 0.18},
  Table[
    With[{caption = qNodeCaption[data, i, style["FormLabels"]], direction = geometry["CaptionDir"][[i]]},
      If[caption === None,
        Nothing,
        Module[{blocked, offset},
          (* How far a loop on the same side reaches *)
          blocked = Max[
            If[Norm[direction - geometry["LoopDir"][[i]]] < 0.01, loops["HyperExtent"][[i]], 0.],
            If[Norm[direction - geometry["ChiralDir"][[i]]] < 0.01, loops["ChiralExtent"][[i]], 0.]];
          offset = style["Radius"] + gap + If[blocked > 0, blocked + 0.12, 0.] +
            If[blocked > 0 && chargeLabels =!= {} && adjointLinkQ[i],
              1.6*Round[fontSize - 3]*1.33/style["Scale"], 0.];
          Inset[Style[caption, Round[fontSize - 1]], geometry["Points"][[i]] + offset*direction,
            qAlign[direction]]
        ]
      ]
    ],
    {i, data["n"]}]
];


(* ::Subsection:: *)
(*9.6 Extent*)


(* The plot range {{x0, x1}, {y0, y1}}: the nodes, the loops, and every label actually placed, plus a padding.
   The labels are read back from the Insets just built, so each is measured where it really sits and with the
   alignment it really has. *)
qExtent[data_, geometry_, style_, loops_,
  labelled_] := Module[{nodeAndLoopCorners, labelCorners, corners, pad = 0.30},
  nodeAndLoopCorners = Flatten[Table[
    With[{p = geometry["Points"][[i]], radius = style["Radius"]},
      Join[
        {p + {radius, radius}, p - {radius, radius}},
        Flatten[Map[
          Function[spec, With[{r = Max[spec[[3]]], c = p + (spec[[2]] + spec[[3, 1]])*spec[[1]]},
            {c + {r, r}, c - {r, r}}]],
          loops["Specs"][[i]]], 1]
      ]
    ],
    {i, data["n"]}], 1];
  labelCorners = Flatten[Cases[labelled,
    Inset[Style[t_, size_?NumericQ, ___], p : {_?NumericQ, _?NumericQ},
    alignment_ : {Center, Center}] :> qTextBox[t, size, p, alignment, style["Scale"]], Infinity], 1];
  corners = Join[nodeAndLoopCorners, labelCorners];
  {{Min[corners[[All, 1]]] - pad, Max[corners[[All, 1]]] + pad},
    {Min[corners[[All, 2]]] - pad, Max[corners[[All, 2]]] + pad}}
];


(* ::Subsection:: *)
(*9.7 QuiverPlot*)


QuiverPlot[qv_?MatrixQ, opts : OptionsPattern[]] := Module[
  {data, issues, style, chiralPairs, labels, geometry, links, linkIndex, rows, chargeLabels, loops, nodes,
    linkPrimitives, loopPrimitives, captions, range, width, imageSize},

  (* ---- the matrix, and its problems ---- *)
  data = QuiverData[qv];
  If[data === $Failed, Return[$Failed]];
  issues = qIssues[qv];
  If[issues =!= $Failed,
    qReport[issues];
    If[issues["Fatal"] =!= {}, Return[$Failed]]
  ];

  (* ---- 1. options ---- *)
  style = qPlotStyle[opts];
  (* A chiral pair is N=2 content and has no N=4 reading *)
  chiralPairs = Flatten[Table[If[i < j && !TrueQ[data["A"][[i, j]] == data["A"][[j, i]]], {i, j}, Nothing],
    {i, data["n"]}, {j, data["n"]}], 1];
  If[!style["N2"] && chiralPairs =!= {}, Message[QuiverPlot::chiral4, chiralPairs]];

  (* ---- 2. labels ---- *)
  labels = Table[qNodeLabel[data, i, style["Radius"], style["FontSize"]], {i, data["n"]}];

  (* ---- 3. geometry ---- *)
  geometry = qGeometry[data, style];

  (* ---- charges: canonical links, their charge rows and labels; linkIndex[{i,j}] lists the canonical links
     of the pair {i, j} (i <= j) in order ---- *)
  links = qEdgeList[data["n"], data["A"]];
  linkIndex[pair_] := Flatten[Position[links, {Min[pair], Max[pair], _, _} | {Max[pair], Min[pair], _, _},
    {1}, Heads -> False]];
  rows = qChargeRows[style["Charges"], Length[links]];
  (* A charge matrix whose rows do not have the endpoints and weights of the links: a message, since its
     labels are drawn row by row *)
  If[rows =!= {} && MatrixQ[style["Charges"]] && Length[First[style["Charges"]]] > 3,
    With[{check = QuiverChargeCheck[qv, style["Charges"]]},
      If[AssociationQ[check] && Lookup[check, "Mismatches", {}] =!= {},
        Message[QuiverPlot::chgends, check["Mismatches"]]]]];
  chargeLabels = qChargeLabels[rows, style["ChargeColumns"]];

  (* ---- 4. primitives ---- *)
  nodes = qNodePrimitives[data, geometry, labels, style["Radius"]];
  linkPrimitives = Flatten[Table[
    If[i < j, qLinkPrimitives[data, geometry, style, rows, chargeLabels, linkIndex[{i, j}], i, j], {}],
    {i, data["n"]}, {j, data["n"]}]];
  loops = qLoopLayout[data, geometry, style];
  loopPrimitives = Flatten[Table[qLoopPrimitives[geometry, style, loops, rows, chargeLabels,
    linkIndex[{i, i}], i], {i, data["n"]}]];
  captions = qCaptionPrimitives[data, geometry, style, loops, chargeLabels, linkIndex[{#, #}] =!= {} &];

  (* ---- 5. extent, image size and arrowheads ---- *)
  range = qExtent[data, geometry, style, loops, {loopPrimitives, linkPrimitives, captions}];
  width = range[[1, 2]] - range[[1, 1]];
  imageSize = If[style["ImageSize"] === Automatic, style["Scale"]*width, style["ImageSize"]];
  Graphics[
    {loopPrimitives, linkPrimitives, nodes, captions} /. qArrowheadSize -> style["ArrowSize"]/width,
    AspectRatio -> Automatic,
    PlotRange -> range,
    PlotRangePadding -> None,
    ImageSize -> imageSize
  ]
];

(* Fires only when some argument is not an option rule: in practice a pure function written without
   parentheses, which & has swallowed together with its option name *)
QuiverPlot[qv_?MatrixQ, args___] := (Message[QuiverPlot::optfn]; $Failed) /;
  !MatchQ[{args}, {(_Rule | _RuleDelayed | {(_Rule | _RuleDelayed) ...}) ...}];


(* ::Section:: *)
(*10. Load report*)


Print["QuiverPlot v", QuiverPlot$Version, " loaded (", Length[QuiverPlot$Symbols],
  " symbols) in the context ", QuiverPlot$Context, "."];
