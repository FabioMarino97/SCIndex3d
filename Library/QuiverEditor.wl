(* ::Package:: *)

(* ::Title:: *)
(*QuiverEditor*)


(*
   QuiverEditor.wl: a panel that draws the quiver matrices of QuiverPlot.wl with the mouse. How the panel is
   used is described in README.md; the comments of this file explain the code.

   Copyright (c) 2026 Fabio Marino and Marcus Sperling. Released under the MIT License: see the file LICENSE.

   The file needs SCIndex3d.wl, loaded before it: the canonical order of the links (scLinks), the default
   charges (scDefaultCharges), the one-hot group type (scOneHotType, scOneHotRow), QuiverIndex and
   TheoryClass. QuiverPlot.wl is optional: the "Tidy" button uses its layout (qLayout) when it is loaded.

   Sections of the file:
     Package data      version, list of the symbols, cleaning before they are redefined
     State             the state {nodes, A, chg} of the editor and its conversion to and from the matrices
     Editing           the functions that change the state (add, delete, link, unlink, edit a node)
     Drawing           the graphics primitives of nodes, links, loops and labels
     Layout            the coordinates of the nodes
     Panel             QuiverEditor: the interface that calls the functions above

   Every symbol is defined in the context Global`; the internal ones start with "editor".
*)


(* ::Section:: *)
(*Package data*)


QuiverEditor$Version = "1.0 (2026-12-03)";

(* Every symbol defined by the file. Before anything is defined they are cleared, so that reloading the file
   starts from a blank slate. The list must be kept in sync with the definitions. *)
QuiverEditor$Symbols = {
  (* Public *)
  "QuiverEditor",
  (* Internal *)
  "editorEdgeKeys", "editorSegmentDistance",
  "editorAddNode", "editorAlign", "editorBadColor", "editorChainLayout", "editorCharges", "editorCircle",
  "editorChargeColor", "editorClass", "editorColor", "editorDefaultColours", "editorDeleteNode",
    "editorGraphLayout", "editorHighlight",
  "editorHitEdge", "editorHitLink", "editorHitNode", "editorInvalid", "editorLabel", "editorLabelGap",
  "editorLayout", "editorLink", "editorLinkedQ", "editorLoopDirs", "editorLoopHa", "editorLoopHb",
    "editorLoopIn",
  "editorLoopPrimitives", "editorLoopRc", "editorLoopShapes", "editorMatrices", "editorMiniLink",
    "editorNodeName",
  "editorNum", "editorOval", "editorPrimitives", "editorPush", "editorR", "editorRange", "editorSelColor",
  "editorSep", "editorSpecQ", "editorSplit", "editorState", "editorStatus", "editorStatusCache",
  "editorStatusCompute", "editorStrandPrimitives", "editorStrandSegment", "editorStrandText", "editorStrands",
  "editorThetaChoices", "editorThetaNote", "editorTry", "editorUnlink", "editorExceptional", "editorTypes",
  "editorNodeType", "editorTypeColumn", "editorOldSpecQ"
};
Quiet[ClearAll @@ QuiverEditor$Symbols];

(* The editor uses SCIndex3d.wl (scLinks, QuiverIndex, TheoryClass, ...): without it the panel cannot work *)
If[!StringQ[SCIndex3d$Version],
  Print["ERROR: QuiverEditor.wl needs SCIndex3d.wl: load SCIndex3d.wl first, then QuiverEditor.wl again"]];


QuiverEditor::usage = "QuiverEditor[var] opens a panel where the quiver is drawn with the mouse, and " <>
  "keeps var equal to {Quiver,Charges}; if var already holds them, the panel starts from that quiver. " <>
  "QuiverIndex[var] gives its theory.";

(* The exceptional groups and their ranks: in the matrices a node of type E is the group of its rank.
   editorTypes are the groups of the menus; editorNodeType gives the group of a node from the type of its
   one-hot columns and its rank, editorTypeColumn the type of the one-hot columns of a group *)
editorExceptional=<|"G2"->2, "F4"->4, "E6"->6, "E7"->7, "E8"->8|>;
editorTypes=Join[{"U", "SU", "SO", "Sp"}, Keys[editorExceptional]];
editorNodeType[type_, N_]:=If[type==="E",
  Switch[N, 2, "G2", 4, "F4", 6, "E6", 7, "E7", 8, "E8", _, "E"], type];
editorTypeColumn[type_]:=If[type==="E"||KeyExistsQ[editorExceptional, type], "E", type];

(* editorSpecQ tells whether its argument is {Quiver, Charges} or Quiver alone (a matrix with 8 more columns
   than rows); editorSplit gives {Quiver, Charges}, with Charges = Automatic when only Quiver is given;
   editorOldSpecQ tells the matrices of the earlier format, with 7 more columns than rows *)
editorSpecQ[q_] := (MatrixQ[q] && Length[First[q]] == Length[q] + scQuiverColumns) || (MatchQ[q,
  {_?MatrixQ, _?MatrixQ | {}}] && Length[First[First[q]]] == Length[First[q]] + scQuiverColumns);
editorOldSpecQ[q_] := (MatrixQ[q] && Length[First[q]] == Length[q] + 7) || (MatchQ[q,
  {_?MatrixQ, _?MatrixQ | {}}] && Length[First[First[q]]] == Length[First[q]] + 7);
editorSplit[q_] := If[MatrixQ[q] && Length[First[q]] == Length[q] + scQuiverColumns, {q, Automatic},
  {First[q], Last[q]}];

(* Good, ugly or bad: TheoryClass on the theory of the matrices (QuiverIndex of SCIndex3d.wl). Every variable
   of the index is a local symbol (the Cartan variables are temporary symbols, removed once they are no longer
   used), so that a value of x, t, w, z1, ... in the session does not matter. *)
editorClass[m_] := Module[{x, t, w, quiver = editorSplit[m][[1]], gauge},
  gauge = Count[quiver[[All, Length[quiver] + 1]], _?Positive];
  (* Print does nothing inside the Block: the errors of QuiverIndex (an so(N) node with chi gauged or generic,
     a half link that is not a half-hypermultiplet) give $Failed without messages *)
  Block[{Print}, TheoryClass[QuiverIndex[m, "RFugacity" -> x, "AxialFugacity" -> t,
    "TopologicalFugacity" -> w, "GaugeCartans" -> Table[Unique["editorz", {Temporary}], {gauge}],
    "FlavourCartans" -> Table[Unique["editorf", {Temporary}], {Length[quiver] - gauge}]], x]]
];


(* ::Section:: *)
(*State*)


(* The state of {Quiver, Charges}; links without charges get the default ones *)
editorState[spec_] := Module[{qv, ch, n, A, nodes, edges},
  {qv, ch} = editorSplit[spec];
  n = Length[qv];
  A = qv[[All, 1 ;; n]];
  nodes = Table[
    <|"Type" -> editorNodeType[scOneHotType[qv[[i, n + 4 ;; n + scQuiverColumns]]], Abs[qv[[i, n + 1]]]],
      "N" -> Abs[qv[[i, n + 1]]],
      "Gauge" -> qv[[i, n + 1]] > 0,
      "CS" -> qv[[i, n + 2]], "Theta" -> qv[[i, n + 3]]|>,
    {i, 1, n}];
  edges = scLinks[A];
  {nodes, A, If[ch === Automatic || ch === {} || Length[ch] != Length[edges],
      Map[scDefaultCharges, edges],
      Map[{#[[4]], If[Length[#] >= 5, #[[5]], 0]} &, ch]]}
];

(* {Quiver, Charges} of the state. The CS level is written only for gauge nodes and theta only for gauge SO
   nodes: theta is the global form of so(N), and a node that stops being a gauge SO node keeps no stale theta.
   *)
editorMatrices[{nodes_, A_, chg_}] := Module[{n, quiver, edges},
  n = Length[nodes];
  If[n == 0, Return[{{}, {}}]];
  quiver = Table[
    With[{node = nodes[[i]]},
      Join[
        A[[i]],
        {If[node["Gauge"], 1, -1]*node["N"], If[node["Gauge"], node["CS"], 0],
          If[node["Gauge"] && MemberQ[{"SO", "E6", "E7"}, node["Type"]], node["Theta"], 0]},
        scOneHotRow[editorTypeColumn[node["Type"]]]
      ]
    ],
    {i, 1, n}];
  edges = scLinks[A];
  {quiver, MapThread[Join[Take[#1, 2], {If[#1[[4]], 1/2, 1]}, #2] &, {edges, chg}]}
];

(* Charges of the links after a change: an old link keeps its charges, matched by endpoints, direction, weight
   and position among equal links; map renumbers the nodes of the old links (Missing for a removed node). A
   new link gets the default charges. *)
editorEdgeKeys[edges_] := MapIndexed[{#1, Count[Take[edges, #2[[1]]], #1]} &, edges];
editorCharges[oldA_, oldChg_, newA_, map_] := Module[{old, newEdges},
  old = MapThread[List, {editorEdgeKeys[Map[ReplacePart[#, {1 -> map[#[[1]]], 2 -> map[#[[2]]]}] &,
    scLinks[oldA]]], oldChg}];
  newEdges = scLinks[newA];
  MapThread[FirstCase[old, {#2, c_} :> c, scDefaultCharges[#1]] &, {newEdges, editorEdgeKeys[newEdges]}]
];


(* ::Section:: *)
(*Editing*)


(* Add a node; a gauge node with adjoint = True gets an adjoint chiral, the one of an N=4 vector multiplet,
   with the default charges *)
editorAddNode[{nodes_, A_, chg_}, type_, N_, gauge_, adjoint_:False]:=Module[{n=Length[nodes], s},
  s={Append[nodes, <|"Type"->type, "N"->Lookup[editorExceptional, type, N], "Gauge"->gauge, "CS"->0,
    "Theta"->If[type=="SO", 9, 0]|>],
    Append[Map[Append[#, 0]&, A], ConstantArray[0, n+1]], chg};
  If[gauge&&TrueQ[adjoint], editorLink[s, n+1, n+1, "Chiral", 1], s]
];
(* Add (d=+1) or remove (d=-1) a link of the given kind between the nodes i and j; a link that would make an
   entry negative is not changed *)
editorLink[{nodes_, A_, chg_}, i_, j_, kind_, d_]:=Module[{dA, B},
  dA=Switch[kind,
    "Hyper", If[i==j, {{i, i}->d}, {{i, j}->d, {j, i}->d}],
    "Half-hyper", If[i==j, {}, {{i, j}->d/2, {j, i}->d/2}],
    "Chiral", If[i==j, {{i, i}->d/2}, {{i, j}->d}],
    _, {}
  ];
  If[dA==={}, Return[{nodes, A, chg}]];
  B=A+Normal[SparseArray[dA, Dimensions[A]]];
  If[Min[Flatten[B]]<0, Return[{nodes, A, chg}]];
  {nodes, B, editorCharges[A, chg, B, Identity]}
];
(* Remove one unit of the link between i and j (i!=j): a chiral first, then a hyper, then a half-hyper *)
editorUnlink[st_, i_, j_]:=Module[{A=st[[2]]},
  Which[
    A[[i, j]]>A[[j, i]], editorLink[st, i, j, "Chiral", -1],
    A[[j, i]]>A[[i, j]], editorLink[st, j, i, "Chiral", -1],
    A[[i, j]]>=1, editorLink[st, i, j, "Hyper", -1],
    True, editorLink[st, i, j, "Half-hyper", -1]
  ]
];
(* Remove the node i with its links *)
editorDeleteNode[{nodes_, A_, chg_}, i_]:=Module[{keep, B, map},
  keep=Delete[Range[Length[nodes]], i];
  B=A[[keep, keep]];
  map=Function[k, Which[k<i, k, k>i, k-1, True, Missing[]]];
  {nodes[[keep]], B, editorCharges[A, chg, B, map]}
];
(* Reason why the state cannot be computed by the package, or None: half-hypers that are not Sp, SU(2) or E7
   times SO, G2, F4 or E8 (the fundamentals must have opposite reality, as for QuiverIndex), gauge SO(1),
   links on a gauge E6/Z3 or E7/Z2 (theta = 1) and CS levels of these nodes that are not multiples of 3 and 2.
   Links between flavour nodes and adjoints of flavour nodes are gauge singlets, and are allowed. reality is
   the Frobenius-Schur indicator of the fundamental of a node, as qReality of QuiverPlot.wl *)
editorInvalid[nodes_, A_]:=Module[{reality}, reality[node_]:=Switch[node["Type"], "Sp"|"E7", -1,
  "SO"|"G2"|"F4"|"E8", 1, "SU", If[node["N"]==2, -1, 0], _, 0]; Catch[
  Do[
    If[nodes[[i, "Gauge"]]&&nodes[[i, "Type"]]=="SO"&&nodes[[i, "N"]]<2,
      Throw["A gauge SO(N) node needs N>=2."]];
    If[nodes[[i, "Gauge"]]&&MemberQ[{"E6", "E7"}, nodes[[i, "Type"]]]&&nodes[[i, "Theta"]]===1,
      With[{q=If[nodes[[i, "Type"]]=="E6", 3, 2]},
        If[AnyTrue[Join[Delete[A[[i]], i], Delete[A[[All, i]], i]], #=!=0&],
          Throw["A gauge "<>nodes[[i, "Type"]]<>"/Z"<>ToString[q]<>" node only has adjoints: the "<>
            If[q==3, "27", "56"]<>" is not a representation of the quotient."]];
        If[!IntegerQ[nodes[[i, "CS"]]/q],
          Throw["The CS level of a gauge "<>nodes[[i, "Type"]]<>"/Z"<>ToString[q]<>" node is a multiple of "<>
            ToString[q]<>"."]]]],
    {i, 1, Length[nodes]}];
  Do[
    If[(!IntegerQ[A[[i, j]]]||!IntegerQ[A[[j, i]]])&&(A[[i, j]]!=A[[j, i]]||
      reality[nodes[[i]]]*reality[nodes[[j]]]!=-1),
      Throw["A half-hyper needs an Sp, SU(2) or E7 node and an SO, G2, F4 or E8 node."]],
    {i, 1, Length[nodes]}, {j, i+1, Length[nodes]}];
  None
]];
(* Apply a change: new is the state after it; refused with a message if invalid *)
editorTry[old_, new_]:=Module[{r=editorInvalid[new[[1]], new[[2]]]}, If[r===None, {new, ""}, {old, r}]];
(* Node under the point p, or None *)
editorHitNode[pos_, p_]:=Module[{d},
  If[pos==={}||!VectorQ[p, NumericQ], Return[None]];
  d=Map[Norm[#-p]&, pos];
  If[Min[d]<editorR, First[FirstPosition[d, Min[d]]], None]
];
(* Distance of the point p from the segment ab *)
editorSegmentDistance[p_, a_, b_]:=Module[{u=b-a, s}, s=Clip[(p-a).u/Max[u.u, 10^-9], {0, 1}];
  Norm[p-(a+s*u)]];
(* Link under the point p: {i,j} for a link between i and j (i<j), {i,i,"Hyper"} or {i,i,"Chiral"} for an
   adjoint loop of i drawn in the given notation, or None *)
editorHitLink[pos_, A_, p_, notation_]:=Module[{n, best, dmin, d},
  If[!VectorQ[p, NumericQ], Return[None]];
  n=Length[pos];
  best=None;
  dmin=0.25;
  Do[
    Do[
      d=Max[Norm[p-sh["Center"]]-sh["Size"], 0];
      If[d<dmin, dmin=d;best={i, i, sh["Kind"]}],
      {sh, editorLoopShapes[pos, A, i, notation]}],
    {i, 1, n}];
  Do[
    If[editorLinkedQ[A, i, j], d=editorSegmentDistance[p, pos[[i]], pos[[j]]];If[d<dmin, dmin=d;best={i, j}]],
    {i, 1, n}, {j, i+1, n}];
  best
];


(* ::Section:: *)
(*Drawing*)


(* The conventions of QuiverPlot.wl, except for the half-hyper of N=4, dashed here and tagged 1/2 there.
   N=4: a hyper is a line, a half-hyper a dashed line, the adjoint hypers one oval with their number, the
   adjoint chiral of the vector multiplet is not drawn. N=2: every chiral is an arrow, so a hyper is two
   opposite arrows and a half-hyper one arrow; the adjoint hypers are one pair of nested ovals running
   opposite ways, the adjoint chiral an arrowed circle hanging from another side of the node. Chirals of a
   non-symmetric pair are arrows in both notations *)
editorR=0.42;(* Radius of a node *)
editorLoopHa=0.32;(* Semi-axes of the oval of the adjoint hypers *)
editorLoopHb=0.26;
editorLoopRc=0.225;(* Radius of the circle of the adjoint chiral *)
editorLoopIn=0.58;(* Size of the inner oval of an adjoint hyper in N=2, relative to the outer one *)
editorSep=2.;(* Link length after Tidy, the "Separation" of QuiverPlot *)
(* Directions of the loops of the node i: {hypers, chiral}. The hyper loop goes down if that side is free of
   links, otherwise in the widest gap between them; the chiral loop in the widest gap left *)
editorLoopDirs[pos_, A_, i_]:=Module[{ang, free, widest, ld, cd},
  ang=N[Map[ArcTan@@(pos[[#]]-pos[[i]])&, Select[Range[Length[pos]], #!=i&&editorLinkedQ[A, i, #]&]]];
  free[a_, l_]:=AllTrue[l, Abs[Mod[a-#+Pi, 2*Pi]-Pi]>0.6&];
  widest[l_]:=Module[{s=Sort[l], g},
    Which[
      s==={}, -Pi/2,
      Length[s]==1, s[[1]]+Pi,
      True,
      g=Table[{Mod[s[[Mod[k, Length[s]]+1]]-s[[k]], 2*Pi], s[[k]]}, {k, 1, Length[s]}];
      With[{b=First[MaximalBy[g, First]]}, b[[2]]+b[[1]]/2]
    ]
  ];
  ld=N[If[free[-Pi/2, ang], -Pi/2, widest[ang]]];
  cd=widest[Append[ang, ld]];
  {{Cos[ld], Sin[ld]}, {Cos[cd], Sin[cd]}}
];
(* Loops of the node i: <|"Kind","Dir","Center","Size","Mult"|> *)
editorLoopShapes[pos_, A_, i_, notation_]:=Module[{m, nh, hc, dirs, out},
  m=A[[i, i]];
  nh=Floor[m];
  hc=notation=="N=2"&&FractionalPart[m]>0;
  If[nh==0&&!hc, Return[{}]];
  dirs=editorLoopDirs[pos, A, i];
  out={};
  If[nh>0, AppendTo[out,
    <|"Kind"->"Hyper", "Dir"->dirs[[1]], "Center"->pos[[i]]+(editorR+editorLoopHa)*dirs[[1]],
    "Size"->editorLoopHa,
    "Mult"->nh|>]];
  If[hc,
    With[{d=If[nh>0, dirs[[2]], dirs[[1]]]},
      AppendTo[out, <|"Kind"->"Chiral", "Dir"->d, "Center"->pos[[i]]+(editorR+editorLoopRc)*d,
        "Size"->editorLoopRc,
        "Mult"->1|>]
    ]
  ];
  out
];
(* Oval of centre c and semi-axes sa (along d) and sb, touching the node at c-sa*d; with an arrow it stops
   short of that point *)
editorOval[c_, sa_, sb_, d_, arrow_, rev_] := Module[{u, v, points},
  u = Normalize[d];
  v = {-u[[2]], u[[1]]};
  (* Without an arrow the oval is a CLOSED curve: it has no end points, so a thick stroke, such as the band
     that highlights a selected loop, has no end caps sticking out of it. An open Line starting and ending at
     the same point would show its two caps as a short segment along the tangent there. *)
  If[!arrow,
    Return[JoinedCurve[{Line[Table[c + sa*Cos[th]*u + sb*Sin[th]*v, {th, 0., 2*Pi - 2*Pi/64, 2*Pi/64}]]},
      CurveClosed -> True]]];
  points = Table[c + sa*Cos[th]*u + sb*Sin[th]*v, {th, Pi + 0.34, 3*Pi - 0.18, (2*Pi - 0.52)/56}];
  Arrow[If[rev, Reverse[points], points]]
];
(* Loops of the node i, coloured by the charges of their links; the tag gives the number of adjoint hypers
   and, with labels, the charges {R,axial}. As in QuiverPlot.wl the tag is pinned by its edge just past the
   loop, so it never covers it *)
editorLoopPrimitives[pos_, A_, i_, notation_, edges_, chg_, mode_, cols_, labels_]:=Module[{eh, ec},
  eh=Flatten[Position[edges, {i, i, 0, False}, {1}]];
  ec=Flatten[Position[edges, {i, i, 0, True}, {1}]];
  Map[
    Function[sh,
      Module[{es, c, col, txt},
        es=If[sh["Kind"]=="Hyper", eh, ec];
        c=chg[[First[es]]];
        col=editorColor[c, mode, cols, True];
        txt=editorStrandText[Length[es], c, labels];
        If[sh["Kind"]=="Hyper",
          {col, editorOval[sh["Center"], editorLoopHa, editorLoopHb, sh["Dir"], notation=="N=2", False],
            If[notation=="N=2", editorOval[pos[[i]]+(editorR+editorLoopIn*editorLoopHa)*sh["Dir"],
            editorLoopIn*editorLoopHa, editorLoopIn*editorLoopHb, sh["Dir"], True, True], {}],
            If[txt===None, {}, Inset[Style[txt, 10, editorChargeColor[col, cols], Background->White],
            pos[[i]]+(editorR+2*editorLoopHa+editorLabelGap)*sh["Dir"], editorAlign[sh["Dir"]]]]},
          {col, editorOval[sh["Center"], editorLoopRc, editorLoopRc, sh["Dir"], True, False],
            If[txt===None, {}, Inset[Style[txt, 10, editorChargeColor[col, cols], Background->White],
            pos[[i]]+(editorR+2*editorLoopRc+editorLabelGap)*sh["Dir"], editorAlign[sh["Dir"]]]]}
        ]
      ]
    ],
    editorLoopShapes[pos, A, i, notation]
  ]
];
(* Label of a node: the group, O(N) or Spin(N) for a gauge so(N) node whose chi or zeta is gauged, and the CS
   level *)
editorLabel[node_]:=Module[{s, type=node["Type"]},
  s=If[KeyExistsQ[editorExceptional, type],
    (* An exceptional group: its letter with the rank as a subscript, and the quotient by its centre *)
    Row[Join[{Subscript[StringTake[type, 1], StringDrop[type, 1]]},
      If[node["Gauge"]&&node["Theta"]===1&&MemberQ[{"E6", "E7"}, type],
        {"/", Subscript["\[DoubleStruckCapitalZ]", If[type==="E6", 3, 2]]}, {}]]],
    Which[
      node["Gauge"]&&type=="SO"&&MemberQ[{5, 6, 12}, node["Theta"]], "O",
      node["Gauge"]&&type=="SO"&&node["Theta"]==0, "Spin",
      True, type
    ]<>"("<>ToString[node["N"]]<>")"];
  If[node["Gauge"]&&node["CS"]=!=0, Subscript[If[StringQ[s], s, Row[{"(", s, ")"}]], node["CS"]], s]
];
(* Choices of the theta of a gauge so(N) node, in the order of the menu *)
editorThetaChoices={
  11->"SO(N), \[Zeta] and \[Chi] generic",
  9->"SO(N), \[Zeta] generic, \[Chi]=+1",
  10->"SO(N), \[Zeta] generic, \[Chi]=-1",
  7->"SO(N), \[Zeta]=+1, \[Chi] generic",
  8->"SO(N), \[Zeta]=-1, \[Chi] generic",
  1->"SO(N), \[Zeta]=+1, \[Chi]=+1",
  2->"SO(N), \[Zeta]=-1, \[Chi]=+1",
  3->"SO(N), \[Zeta]=+1, \[Chi]=-1",
  4->"SO(N), \[Zeta]=-1, \[Chi]=-1",
  12->"O(N), \[Zeta] generic",
  5->"O(N), \[Zeta]=+1",
  6->"O(N), \[Zeta]=-1",
  0->"Spin(N)"
};
(* The note shown under the menu of theta *)
editorThetaNote="\[Zeta]: magnetic Z2 symmetry, fugacity w[a]. \[Chi]: charge conjugation, fugacity " <>
  "\[Chi][a]. Generic: kept as a fugacity. O(N): \[Chi] gauged. Spin(N): \[Zeta] gauged.";
(* Number as a flat label: 1/2 rather than a built-up fraction *)
editorNum[m_]:=Which[IntegerQ[m], ToString[m], Head[m]===Rational,
  ToString[Numerator[m]]<>"/"<>ToString[Denominator[m]], True, ToString[m, InputForm]];
(* Name of a node in the messages: its group, a flavour node in square brackets *)
editorNodeName[nodes_, i_]:=Module[{g=If[KeyExistsQ[editorExceptional, nodes[[i, "Type"]]],
  nodes[[i, "Type"]], nodes[[i, "Type"]]<>"("<>ToString[nodes[[i, "N"]]]<>")"]},
  If[nodes[[i, "Gauge"]], g, "["<>g<>"]"]
];
(* Classification of the drawn theory: <|"Bad"->bad nodes,"Text"->message|>, kept in a cache so that dragging
   a node, which does not change the state, does not repeat it *)
editorStatusCache=<||>;
editorStatus[st_]:=Module[{h=Hash[st]},
  If[!KeyExistsQ[editorStatusCache, h],
    If[Length[editorStatusCache]>100, editorStatusCache=<||>];
    editorStatusCache[h]=editorStatusCompute[st]
  ];
  editorStatusCache[h]
];
(* The classification itself: nothing for a quiver without gauge nodes or with an invalid change; otherwise
   editorClass with a time limit of 3 seconds, the bad gauge nodes (as rows of the matrix) and the message
   shown under the canvas (with Chern-Simons levels, the lightest monopole is the lightest dressed one) *)
editorStatusCompute[st_]:=Module[{gn, cls, bad, flux, txt},
  gn=Flatten[Position[Lookup[st[[1]], "Gauge", {}], True]];
  If[gn==={}||editorInvalid[st[[1]], st[[2]]]=!=None, Return[<|"Bad"->{}, "Text"->""|>]];
  cls=Quiet[TimeConstrained[editorClass[editorMatrices[st]], 3, $TimedOut]];
  If[cls===$TimedOut,
    Return[<|"Bad"->{}, "Text"->Style["Good, ugly or bad: not determined (computation too long).", Gray]|>]];
  If[!AssociationQ[cls],
    Return[<|"Bad"->{}, "Text"->Style["Good, ugly or bad: not determined (QuiverIndex refuses the quiver: " <>
      "an so(N) node with chi gauged or generic, or a half link that is not a half-hypermultiplet).",
      Gray]|>]];
  bad=gn[[cls["BadNodes"]]];
  flux=" the lightest gauge-invariant monopole, of flux "<>ToString[cls["Flux"]]<>", has R-charge "<>
    ToString[cls["DeltaMin"], InputForm];
  txt=Switch[cls["Class"],
    "bad", Style["Bad theory:"<>flux<>"."<>If[bad==={}, "",
      " Bad gauge nodes (in red): "<>StringRiffle[Map[editorNodeName[st[[1]], #]&, bad], ", "]<>"."],
        Darker[Red]],
    "ugly", Style["Ugly theory:"<>flux<>".", Gray],
    _, Style["Good theory.", Gray]
  ];
  <|"Bad"->bad, "Text"->txt|>
];
(* Colour of a link from its charges {R,axial}: "Axial" one colour for a positive axial charge, one for a
   negative, one for zero; "R" a blend from the colour of R=0 to the colour of R=2; purple for a symbolic
   charge. The colours are set in the panel, with two more choices, as the options "AdjointStyle" and
   "ChargeStyle" of QuiverPlot.wl: "AdjointsOpposite", the adjoints (adjoint = True) coloured by the opposite
   sign of their axial charge, and "ColouredCharges", the labels of the charges in the colour of their link or
   in black (editorChargeColor) *)
editorDefaultColours=<|"Pos"->Red, "Neg"->Blue, "Zero"->Black, "Low"->Blue, "High"->Red,
  "AdjointsOpposite"->False, "ColouredCharges"->True|>;
editorColor[c_, mode_, cols_,
  adjoint_:False]:=Module[{axial=If[adjoint&&TrueQ[Lookup[cols, "AdjointsOpposite", False]], -c[[2]],
  c[[2]]]}, Switch[mode,
  "Axial", Which[!NumericQ[axial], Purple, axial>0, cols["Pos"], axial<0, cols["Neg"], True, cols["Zero"]],
  "R", If[NumericQ[c[[1]]], Blend[{cols["Low"], cols["High"]}, Clip[N[c[[1]]]/2, {0, 1}]], Purple],
  _, GrayLevel[0.25]
]];
editorChargeColor[col_, cols_]:=If[TrueQ[Lookup[cols, "ColouredCharges", True]], col, Black];
(* Colour of the selected or pointed link, the same on the canvas and in the table *)
editorSelColor=LightYellow;
(* Distance of a label from the link or loop it belongs to *)
editorLabelGap=0.12;
(* Alignment that pins a label by the edge facing the direction d, as qAlign of QuiverPlot.wl: the label
   extends away from d *)
editorAlign[d_]:={Which[d[[1]]>0.4, Left, d[[1]]<-0.4, Right, True, Center],
  Which[d[[2]]>0.4, Bottom, d[[2]]<-0.4, Top, True, Center]};
(* Label of a strand: its weight when it is not 1 and, with labels, the charges (R,axial) *)
editorStrandText[w_, c_, labels_]:=Which[
  labels&&w!=1, Row[{editorNum[w], "\[Times](", editorNum[c[[1]]], ", ", editorNum[c[[2]]], ")"}],
  labels, Row[{"(", editorNum[c[[1]]], ", ", editorNum[c[[2]]], ")"}],
  w!=1, editorNum[w],
  True, None
];
(* Strands between two different nodes: the links of a pair grouped by tail, direction and half, and also by
   charges when the drawing is coloured or labelled; each strand is drawn once, side by side with the others
   of the pair. "Kind" is "Line" (N=4 hyper), "Dashed" (N=4 half-hyper), "Arrow" (chiral, N=2 half-hyper),
   "Hyper2" (N=2 hyper: two opposite arrows) *)
editorStrands[A_, chg_, notation_, split_]:=Module[{edges, key, out},
  edges=scLinks[A];
  key[e_]:={edges[[e, 1]], edges[[e, 3]], edges[[e, 4]], If[split, chg[[e]], None]};
  out={};
  Do[
    Module[{idx, keys},
      idx=Select[Range[Length[edges]], edges[[#, 1]]!=edges[[#, 2]]&&Sort[edges[[#, 1;;2]]]=={i, j}&];
      If[idx=!={},
        keys=DeleteDuplicates[Map[key, idx]];
        out=Join[out, MapIndexed[
          Function[{k, sl},
            Module[{es=Select[idx, key[#]===k&]},
              <|"Pair"->{i, j}, "Tail"->k[[1]],
                "Kind"->Which[k[[2]]!=0, "Arrow", notation=="N=4", If[k[[3]], "Dashed", "Line"], k[[3]],
                  "Arrow", True,
                  "Hyper2"],
                "Edges"->es, "Weight"->Length[es]*If[k[[3]], 1/2, 1], "Charges"->chg[[First[es]]],
                  "Slot"->sl[[1]],
                  "Slots"->Length[keys]|>
            ]
          ],
          keys]]
      ]
    ],
    {i, 1, Length[A]}, {j, i+1, Length[A]}];
  out
];
(* Segment of a strand, shifted sideways by its slot *)
editorStrandSegment[pos_, s_]:=Module[{p=pos[[s["Pair"][[1]]]], q=pos[[s["Pair"][[2]]]], u},
  u=Normalize[q-p+10^-9];
  (s["Slot"]-(s["Slots"]+1)/2)*0.24*{-u[[2]], u[[1]]}+#&/@{p, q}
];
(* A strand, and its label placed as in QuiverPlot.wl: beside the whole bundle of the pair, on the side away
   from the centre cen of the quiver, slid towards the end with fewer links (deg: number of linked nodes), the
   labels of a pair staggered along it, and pinned by the edge facing the link, so that it never covers a link
   *)
editorStrandPrimitives[pos_, s_, mode_, cols_, labels_, cen_,
  deg_]:=Module[{i, j, a, b, u, v, col, txt, body, bw, q, w, sgn},
  {i, j}=s["Pair"];
  {a, b}=editorStrandSegment[pos, s];
  u=Normalize[pos[[j]]-pos[[i]]+10^-9];
  v={-u[[2]], u[[1]]};
  col=editorColor[s["Charges"], mode, cols];
  txt=editorStrandText[s["Weight"], s["Charges"], labels];
  body=Switch[s["Kind"],
    "Line", Line[{a, b}],
    "Dashed", {Dashing[{0.015, 0.01}], Line[{a, b}]},
    "Arrow", If[s["Tail"]==i, Arrow[{a, b}, editorR], Arrow[{b, a}, editorR]],
    "Hyper2", {Arrow[{a+0.07*v, b+0.07*v}, editorR], Arrow[{b-0.07*v, a-0.07*v}, editorR]}
  ];
  If[txt===None, Return[{col, body}]];
  (* Half-width of the bundle of the pair *)
  bw=(s["Slots"]-1)/2*0.24+0.07;
  q=pos[[i]]+(0.5+0.12*Sign[deg[[i]]-deg[[j]]]+0.1*(s["Slot"]-(s["Slots"]+1)/2))*(pos[[j]]-pos[[i]]);
  w=q-cen;
  sgn=Which[Abs[w.v]>10^-8, Sign[w.v], Abs[v[[2]]]>10^-8, Sign[v[[2]]], True, Sign[v[[1]]]];
  {col, body, Inset[Style[txt, 10, editorChargeColor[col, cols], Background->White],
    q+sgn*(bw+editorLabelGap)*v, editorAlign[sgn*v]]}
];
(* Highlight of the link e (in the order of scLinks): its strand, or its loop *)
editorHighlight[pos_, A_, edges_, strands_, notation_, e_]:=Module[{ed=edges[[e]], sh, s, prim},
  prim=If[ed[[1]]==ed[[2]],
    sh=SelectFirst[editorLoopShapes[pos, A, ed[[1]], If[ed[[4]], "N=2", notation]],
      #["Kind"]==If[ed[[4]], "Chiral", "Hyper"]&, None];
    If[sh===None, None,
      If[ed[[4]], editorOval[sh["Center"], editorLoopRc, editorLoopRc, sh["Dir"], False, False],
        editorOval[sh["Center"], editorLoopHa, editorLoopHb, sh["Dir"], False, False]]],
    s=SelectFirst[strands, MemberQ[#["Edges"], e]&, None];
    If[s===None, None, Line[editorStrandSegment[pos, s]]]
  ];
  (* A band of the selection colour with a slightly darker rim; round joins and caps keep the band smooth *)
  If[prim === None, {},
    {{Darker[editorSelColor, 0.25], AbsoluteThickness[14], JoinForm["Round"], CapForm["Round"], prim},
      {editorSelColor, AbsoluteThickness[11], JoinForm["Round"], CapForm["Round"], prim}}]
];
(* Link under the point p, as its position in scLinks (the first one of its strand or loop), or None *)
editorHitEdge[st_, pos_, p_, notation_, split_]:=Module[{edges, best, dmin, d},
  If[!VectorQ[p, NumericQ], Return[None]];
  edges=scLinks[st[[2]]];
  best=None;
  dmin=0.25;
  Do[
    d=editorSegmentDistance[p, Sequence@@editorStrandSegment[pos, s]];
    If[d<dmin, dmin=d;best=First[s["Edges"]]],
    {s, editorStrands[st[[2]], st[[3]], notation, split]}];
  Do[
    Do[
      d=Max[Norm[p-sh["Center"]]-sh["Size"], 0];
      If[d<dmin, dmin=d;best=First[Flatten[Position[edges, {i, i, 0, sh["Kind"]=="Chiral"}, {1}]]]],
      {sh, editorLoopShapes[pos, st[[2]], i, notation]}],
    {i, 1, Length[pos]}];
  best
];
(* Primitives of the canvas. v: <|"Sel" (selected node), "From" and "Cur" (link being dragged from the node
   From to the point Cur), "Notation", "Bad" (bad nodes, in pastel red), "Colour" ("None", "Axial", "R"),
   "Colours" (the colours of editorColor), "Labels" (charges on the links), "Hover" and "SelLink" (links
   highlighted from the table or selected)|> *)
editorBadColor=RGBColor[1, 0.78, 0.78];
editorPrimitives[st_, pos_,
  v_]:=Module[{nodes, A, chg, n, edges, mode, cols, labels, strands, cen, deg, links, loops, hl, disks},
  {nodes, A, chg}=st;
  n=Length[nodes];
  edges=scLinks[A];
  mode=v["Colour"];
  cols=v["Colours"];
  labels=TrueQ[v["Labels"]];
  strands=editorStrands[A, chg, v["Notation"], mode=!="None"||labels];
  cen=If[n==0, {0, 0}, Mean[pos]];
  deg=Table[Count[Range[n], j_/;j!=i&&editorLinkedQ[A, i, j]], {i, 1, n}];
  links=Map[editorStrandPrimitives[pos, #, mode, cols, labels, cen, deg]&, strands];
  loops=Table[editorLoopPrimitives[pos, A, i, v["Notation"], edges, chg, mode, cols, labels], {i, 1, n}];
  hl=Map[editorHighlight[pos, A, edges, strands, v["Notation"], #]&,
    Select[DeleteDuplicates[{v["SelLink"], v["Hover"]}], IntegerQ[#]&&#<=Length[edges]&]];
  disks=Table[
    With[{c=pos[[i]]},
      {EdgeForm[{AbsoluteThickness[If[i===v["Sel"]||i===v["From"], 2.5, 1.2]],
        Which[i===v["From"], Blue, i===v["Sel"], Red, True, Black]}],
        If[MemberQ[v["Bad"], i], editorBadColor, White],
        If[nodes[[i, "Gauge"]], Disk[c, editorR], Rectangle[c-editorR, c+editorR]], Black,
        Inset[Style[editorLabel[nodes[[i]]], 11], c]}
    ],
    {i, 1, n}];
  {
    hl,
    {AbsoluteThickness[1.5], Arrowheads[0.025], links, loops},
    If[IntegerQ[v["From"]]&&VectorQ[v["Cur"], NumericQ], {Blue, Dashed, Line[{pos[[v["From"]]], v["Cur"]}]},
      {}],
    disks
  }
];
(* Miniature of the link ed (an element of scLinks) with its nodes, for the table of the links; the tail on
   the left *)
editorMiniLink[nodes_, ed_, c_, notation_, mode_,
  cols_]:=Module[{i=ed[[1]], j=ed[[2]], r=0.55, col, node, p={0, 0}, q={2.3, 0}, body},
  col=editorColor[c, mode, cols, i==j];
  node[k_, pt_]:={EdgeForm[Black], White, If[nodes[[k, "Gauge"]], Disk[pt, r], Rectangle[pt-r, pt+r]], Black,
    Inset[Style[editorLabel[nodes[[k]]], 8], pt]};
  If[i==j,
    body=If[ed[[4]],
      editorOval[p+{r+0.3, 0}, 0.3, 0.3, {1, 0}, True, False],
      {editorOval[p+{r+0.45, 0}, 0.45, 0.34, {1, 0}, notation=="N=2", False],
        If[notation=="N=2", editorOval[p+{r+0.26, 0}, 0.26, 0.2, {1, 0}, True, True], {}]}
    ];
    Graphics[{{col, AbsoluteThickness[1.3], Arrowheads[0.08], body}, node[i, p]},
      PlotRange->{{-0.7, 3.0}, {-0.7, 0.7}}, ImageSize->{112, 34}],
    body=Which[
      ed[[3]]!=0||(ed[[4]]&&notation=="N=2"), Arrow[{p, q}, r],
      notation=="N=4", {If[ed[[4]], Dashing[{0.03, 0.02}], {}], Line[{p, q}]},
      True, {Arrow[{p+{0, 0.13}, q+{0, 0.13}}, r], Arrow[{q-{0, 0.13}, p-{0, 0.13}}, r]}
    ];
    Graphics[{{col, AbsoluteThickness[1.3], Arrowheads[0.08], body}, node[i, p], node[j, q]},
      PlotRange->{{-0.7, 3.0}, {-0.7, 0.7}}, ImageSize->{112, 34}]
  ]
];


(* ::Section:: *)
(*Layout*)


(* History for Undo: the last 50 states {st,pos} *)
editorPush[hist_, s_]:=Append[Take[hist, -Min[Length[hist], 49]], s];
(* Positions of n nodes on a circle *)
editorCircle[n_]:=Table[If[n==1, {0., 0.}, N[3*{Cos[2*Pi*(i-1)/n], Sin[2*Pi*(i-1)/n]}]], {i, 1, n}];
(* Layout. If the gauge nodes form a chain: the chain on a horizontal line with links of length editorSep,
   each flavour node above the barycentre of the gauge nodes it is linked to, the flavour nodes spread at
   least editorSep apart. Otherwise the layout of QuiverPlot.wl (tree, ring, or force-directed) with links of
   length editorSep, or a force-directed layout rescaled on the shortest link when QuiverPlot.wl is not loaded
   *)
editorLayout[A_, gauge_]:=Module[{n, p},
  n=Length[A];
  If[n==0, Return[{}]];
  p=editorChainLayout[A, gauge];
  If[p===$Failed, p=editorGraphLayout[A, gauge]];
  If[!MatrixQ[p, NumericQ], p=editorCircle[n]];
  (* Centred on the origin *)
  Map[#-(Max/@Transpose[p]+Min/@Transpose[p])/2&, N[p]]
];
(* Whether the nodes i and j are linked, in either direction *)
editorLinkedQ[A_, i_, j_]:=A[[i, j]]!=0||A[[j, i]]!=0;
(* The layout of a chain of gauge nodes: $Failed when the gauge nodes are not a chain (one node of degree <= 1
   at each end, the others of degree 2) *)
editorChainLayout[A_, gauge_]:=Module[{n, gn, fn, g, ord, x, fx, fo, free, last, att, sh},
  n=Length[A];
  gn=Select[Range[n], gauge[[#]]&];
  fn=Select[Range[n], !gauge[[#]]&];
  If[gn==={}, Return[$Failed]];
  g=Graph[gn, Flatten[Table[If[i<j&&editorLinkedQ[A, i, j], UndirectedEdge[i, j], Nothing], {i, gn},
    {j, gn}]]];
  If[!ConnectedGraphQ[g]||EdgeCount[g]!=Length[gn]-1||(Length[gn]>1&&Max[VertexDegree[g]]>2),
    Return[$Failed]];
  ord=If[Length[gn]==1, gn, FindHamiltonianPath[g]];
  If[Length[ord]!=Length[gn], Return[$Failed]];
  x=Association[Table[ord[[k]]->editorSep*(k-1), {k, 1, Length[ord]}]];
  (* Barycentre of the gauge neighbours; flavour nodes with no gauge neighbour go at the right end *)
  fx=Association[Map[#->Module[{nb=Select[gn, Function[gg, editorLinkedQ[A, #, gg]]]},
    If[nb==={}, Infinity, Mean[x/@nb]]]&, fn]];
  fo=SortBy[fn, {fx[#]&, #&}];
  last=-Infinity;
  free=editorSep*Length[ord];
  Do[
    x[f]=Which[fx[f]===Infinity, free=free+editorSep;free-editorSep, True, Max[fx[f], last+editorSep]];
    last=x[f],
    {f, fo}];
  (* The spreading is centred on the barycentres *)
  att=Select[fn, fx[#]=!=Infinity&];
  If[att=!={}, sh=Mean[Map[x[#]-fx[#]&, att]];Scan[(x[#]=x[#]-sh)&, att]];
  Table[If[gauge[[i]], {x[i], 0.}, {x[i], editorSep}], {i, 1, n}]
];
(* Any other quiver: the layout of QuiverPlot.wl (qLayout) when it is loaded, rescaled so that the links have
   length editorSep; a force-directed layout rescaled on the shortest link otherwise *)
editorGraphLayout[A_, gauge_]:=Module[{n, g, e, p, dm},
  n=Length[A];
  If[DownValues[qLayout]=!={}, Return[qLayout[n, A, gauge, editorSep]]];
  g=Graph[Range[n], Flatten[Table[If[editorLinkedQ[A, i, j], UndirectedEdge[i, j], Nothing], {i, 1, n},
    {j, i+1, n}]]];
  e=List@@@EdgeList[g];
  If[e==={}, Return[editorCircle[n]]];
  p=GraphEmbedding[g, "SpringElectricalEmbedding"];
  dm=Min[Map[Norm[p[[#[[1]]]]-p[[#[[2]]]]]&, e]];
  If[dm>0, p*editorSep/dm, p]
];
(* Plot range containing the nodes and their loops, at least 10 x 7, with the aspect ratio of the canvas *)
editorRange[pos_]:=Module[{xs, ys, c, w, h},
  If[pos==={}, Return[{{-5, 5}, {-3.5, 3.5}}]];
  xs=pos[[All, 1]];
  ys=pos[[All, 2]];
  c={(Max[xs]+Min[xs])/2, (Max[ys]+Min[ys])/2-0.5};
  w=Max[Max[xs]-Min[xs]+3, 10];
  h=Max[Max[ys]-Min[ys]+4, 7];
  If[w/h>10/7, h=0.7*w, w=h/0.7];
  {{c[[1]]-w/2, c[[1]]+w/2}, {c[[2]]-h/2, c[[2]]+h/2}}
];


(* ::Section:: *)
(*Panel*)


(* Mouse: in "Select" a click selects a node and a drag moves it, a click on a link selects the link; in the
   node modes a click on empty space adds a node; in the link modes a drag from a node to another adds a link
   (a chiral goes from the first to the second), a click on a node adds an adjoint (adjoint chiral for
   "Chiral", adjoint hyper for "Hyper"); in "Delete" a click removes a node, one unit of a link, or one unit
   of an adjoint. "Tidy" places the nodes with the layout of QuiverPlot, with links of equal length. In the
   table of the links, the mouse over a link highlights it on the canvas and a click selects it *)
SetAttributes[QuiverEditor, HoldFirst];
QuiverEditor[var_Symbol]/;editorOldSpecQ[var]:=scFail["the variable holds matrices of the earlier format, " <>
  "with n+7 columns: the matrices now have n+8 columns, the last one for the exceptional groups; append " <>
  "a 0 to every row"];
QuiverEditor[var_Symbol]:=With[{s0=If[editorSpecQ[var], editorState[var], {{}, {}, {}}]},
  With[{p0=If[s0[[1]]==={}, {}, editorLayout[s0[[2]], s0[[1]][[All, "Gauge"]]]]},
  DynamicModule[{st=s0, pos=p0, range=editorRange[p0], notation="N=4", mode="Select", sel=None, drag=None,
    from=None, cur=None, gtype="U", grank=1, gadj=True, ftype="SU", frank=1, hist={}, fut={}, before=None,
    msg=Replace[editorInvalid[s0[[1]], s0[[2]]], None->""], hover=None, selLink=None, colour="None",
    cols=editorDefaultColours, labels=False, setNode, record},
    var=editorMatrices[st];
    Panel[Column[{
      (* Settings: editing, new nodes, view, colours *)
      Grid[{
        {Style["Edit", Bold], Row[{SetterBar[Dynamic[mode, (mode=#;from=None)&],
          {"Select", "Gauge node", "Flavour node", "Hyper", "Half-hyper", "Chiral", "Delete"}], Spacer[15],
          Button["\:21b6 Undo", If[hist=!={},
             fut=Append[fut, {st, pos}];{st, pos}=Last[hist];hist=Most[hist];sel=None;selLink=None;msg="";
               var=editorMatrices[st]],
             Enabled->Dynamic[hist=!={}]],
           Button["Redo \:21b7", If[fut=!={},
             hist=editorPush[hist, {st, pos}];{st, pos}=Last[fut];fut=Most[fut];sel=None;selLink=None;msg="";
               var=editorMatrices[st]],
             Enabled->Dynamic[fut=!={}]]}]},
        {Style["New nodes", Bold],
          Row[{"gauge ", PopupMenu[Dynamic[gtype], editorTypes], Spacer[5], "rank ",
          InputField[Dynamic[grank, If[IntegerQ[#]&&#>0, grank=#]&], Number, FieldSize->3], Spacer[10],
          Checkbox[Dynamic[gadj]], " adjoint chiral", Spacer[25], "flavour ",
          PopupMenu[Dynamic[ftype], editorTypes], Spacer[5], "rank ",
          InputField[Dynamic[frank, If[IntegerQ[#]&&#>0, frank=#]&], Number, FieldSize->3]}]},
        {Style["View", Bold], Row[{SetterBar[Dynamic[notation], {"N=4", "N=2"}], Spacer[15],
          Button["Tidy", record[{st, pos}];pos=editorLayout[st[[2]], st[[1]][[All, "Gauge"]]];
          range=editorRange[pos]], Button["Fit", range=editorRange[pos]], Spacer[15],
          Checkbox[Dynamic[labels]], " charges (R, axial) on the links"}]},
        {Style["Colours", Bold], Column[{
           Row[{SetterBar[Dynamic[colour], {"None"->"none", "Axial"->"by axial charge", "R"->"by R-charge"}],
             Spacer[15],
             (* The colours of the code, each with its own setter *)
             Dynamic[Switch[colour,
               "Axial", Row[{ColorSetter[Dynamic[cols["Pos"]]], " > 0", Spacer[10],
                 ColorSetter[Dynamic[cols["Neg"]]], " < 0", Spacer[10], ColorSetter[Dynamic[cols["Zero"]]],
                 " = 0", Spacer[10], Style["\[FilledSquare]", Purple], " symbolic"}],
               "R", Row[{"R = 0 ", ColorSetter[Dynamic[cols["Low"]]], " ",
                 Graphics[Table[{Blend[{cols["Low"], cols["High"]}, k/19], Rectangle[{k, 0}, {k+1, 1}]},
                 {k, 0, 19}],
                   ImageSize->{100, 12}, AspectRatio->Full, PlotRangePadding->None],
                 " ", ColorSetter[Dynamic[cols["High"]]], " R = 2"}],
               _, ""
             ]]}],
           (* Below, the choices of the colouring and the default colours *)
           Dynamic[Switch[colour,
             "Axial", Row[{Checkbox[Dynamic[cols["AdjointsOpposite"]]], " adjoints with the opposite sign",
               Spacer[15], Checkbox[Dynamic[cols["ColouredCharges"]]], " coloured charges", Spacer[15],
               Button["Default", cols=editorDefaultColours, Appearance->"Palette"]}],
             "R", Row[{Checkbox[Dynamic[cols["ColouredCharges"]]], " coloured charges", Spacer[15],
               Button["Default", cols=editorDefaultColours, Appearance->"Palette"]}],
             _, ""
           ]]
         }, Spacings->0.7]}
      }, Alignment->{Left, Center}, Spacings->{1.5, 0.9}, Dividers->{None, {False, True, True, True, False}},
        FrameStyle->GrayLevel[0.85]],
      EventHandler[
        Graphics[Dynamic[editorPrimitives[st, pos,
          <|"Sel"->sel, "From"->from, "Cur"->cur, "Notation"->notation, "Bad"->editorStatus[st]["Bad"],
          "Colour"->colour, "Colours"->cols, "Labels"->labels, "Hover"->hover, "SelLink"->selLink|>]],
          PlotRange->Dynamic[range], ImageSize->{700, 490}, Frame->True, FrameTicks->None,
            FrameStyle->GrayLevel[0.8],
            Background->White],
        {
          "MouseDown":>Module[{p=MousePosition["Graphics"], h, l},
            If[VectorQ[p, NumericQ],
              h=editorHitNode[pos, p];
              (* State before the change, saved in the history if something changes *)
              before={st, pos};
              Switch[mode,
                "Select",
                sel=h;
                drag=h;
                If[h===None, selLink=editorHitEdge[st, pos, p, notation, colour=!="None"||labels]],
                "Gauge node"|"Flavour node",
                If[h===None,
                  record[before];
                  st=If[mode=="Gauge node",
                    editorAddNode[st, gtype, If[gtype=="SO", Max[grank, 2], grank], True, gadj],
                    editorAddNode[st, ftype, frank, False]];msg="";
                  AppendTo[pos, p];sel=Length[pos];var=editorMatrices[st],
                  sel=h;drag=h
                ],
                "Hyper"|"Half-hyper"|"Chiral",
                If[h=!=None, from=h;cur=p],
                "Delete",
                If[h=!=None,
                  st=editorDeleteNode[st, h];pos=Delete[pos, h];sel=None;selLink=None;msg="",
                  l=editorHitLink[pos, st[[2]], p, notation];
                  Which[
                    l===None, Null,
                    Length[l]==3, st=editorLink[st, l[[1]], l[[1]], l[[3]], -1];selLink=None,
                    True, st=editorUnlink[st, l[[1]], l[[2]]];selLink=None
                  ]
                ];
                If[{st, pos}=!=before, record[before]];
                var=editorMatrices[st]
              ]
            ]
          ],
          "MouseDragged":>Module[{p=MousePosition["Graphics"]},
            If[VectorQ[p, NumericQ],
              p={Clip[p[[1]], range[[1]]+{0.5, -0.5}], Clip[p[[2]], range[[2]]+{0.5, -0.5}]};
              Which[
                IntegerQ[drag], pos[[drag]]=p,
                IntegerQ[from], cur=p
              ]
            ]
          ],
          "MouseUp":>Module[{p=MousePosition["Graphics"], h},
            If[IntegerQ[from],
              h=editorHitNode[pos, p];
              If[IntegerQ[h], {st, msg}=editorTry[st, editorLink[st, from, h, mode, 1]];sel=h;selLink=None];
              var=editorMatrices[st]
            ];
            (* A link added or a node moved *)
            If[MatchQ[before, {_, _}]&&{st, pos}=!=before&&(IntegerQ[from]||IntegerQ[drag]), record[before]];
            before=None;
            from=None;
            cur=None;
            drag=None
          ]
        }
      ],
      (* Why the last action was refused *)
      Dynamic[Style[msg, Red]],
      (* Good, ugly or bad theory, and the bad gauge nodes *)
      Dynamic[editorStatus[st]["Text"]],
      (* Selected node *)
      Dynamic[
        If[!IntegerQ[sel]||sel>Length[st[[1]]],
          Style["Select a node to edit it.", Gray],
          (* The CS level only for a gauge node, the form of the group only for a gauge so(N) node *)
          Grid[Join[
            {{Style["Node "<>ToString[sel], Bold],
              SetterBar[Dynamic[st[[1, sel, "Gauge"]], setNode[sel, "Gauge", #]&],
              {True->"gauge", False->"flavour"}]},
              {"Group", PopupMenu[Dynamic[st[[1, sel, "Type"]], setNode[sel, "Type", #]&],
              editorTypes]},
              (* The rank of an exceptional group is fixed *)
              {"Rank", InputField[Dynamic[st[[1, sel, "N"]], If[IntegerQ[#]&&#>0, setNode[sel, "N", #]]&],
              Number, FieldSize->4, Enabled->!KeyExistsQ[editorExceptional, st[[1, sel, "Type"]]]]}},
            If[st[[1, sel, "Gauge"]],
              {{"CS level", InputField[Dynamic[st[[1, sel, "CS"]],
                If[MatchQ[#, _Integer|_Rational], setNode[sel, "CS", #],
                  msg="The CS level must be a number."]&],
                Expression, FieldSize->4]}},
              {}],
            If[st[[1, sel, "Gauge"]]&&st[[1, sel, "Type"]]=="SO",
              {{"Global form", PopupMenu[Dynamic[st[[1, sel, "Theta"]], setNode[sel, "Theta", #]&],
                editorThetaChoices]}, {"", Style[editorThetaNote, Gray, 10]}},
              {}],
            (* The global form of an E6 or E7 gauge node: the group, or its quotient by the centre *)
            If[st[[1, sel, "Gauge"]]&&MemberQ[{"E6", "E7"}, st[[1, sel, "Type"]]],
              {{"Global form", PopupMenu[Dynamic[st[[1, sel, "Theta"]], setNode[sel, "Theta", #]&],
                If[st[[1, sel, "Type"]]=="E6", {0->"E6", 1->"E6/Z3"}, {0->"E7", 1->"E7/Z2"}]]}},
              {}]
          ], Alignment->Left]
        ]
      ],
      (* Charges of the links. Each link is drawn with its nodes; the mouse over it highlights it on the
         canvas, a click selects it (and its row) *)
      Dynamic[
        Module[{edges=scLinks[st[[2]]]},
          If[edges==={}, "",
            Grid[Prepend[
              Table[
                With[{e=e, g=editorMiniLink[st[[1]], edges[[e]], st[[3, e]], notation, colour, cols]},
                  {EventHandler[
                     Mouseover[g, Show[g, Background->editorSelColor]],
                     {"MouseEntered":>(hover=e), "MouseExited":>(If[hover===e, hover=None]),
                       "MouseClicked":>(selLink=If[selLink===e, None, e])}],
                   If[edges[[e, 4]], 1/2, 1],
                   InputField[Dynamic[st[[3, e, 1]],
                     If[NumericQ[#]&&0<#<2,
                     If[#=!=st[[3, e, 1]], record[{st, pos}]];st[[3, e, 1]]=#;msg="";var=editorMatrices[st],
                     msg="The R-charge must be a number between 0 and 2."]&], Expression, FieldSize->4],
                   InputField[Dynamic[st[[3, e, 2]],
                     (If[#=!=st[[3, e, 2]], record[{st, pos}]];st[[3, e, 2]]=#;var=editorMatrices[st])&],
                       Expression,
                     FieldSize->4]}
                ],
                {e, 1, Length[edges]}],
              {"Link", "w", "R", "Axial"}],
              Frame->All, Alignment->{Center, Center},
              Background->{None, Prepend[Table[If[e===selLink, editorSelColor, None], {e, 1, Length[edges]}],
                LightGray]}]
          ]
        ],
        TrackedSymbols:>{st, selLink, notation, colour, cols}
      ]
    }]],
    Initialization:>(
      (* Save the state s in the history of Undo; a new change empties the list of Redo *)
      record[s_]:=(hist=editorPush[hist, s];fut={});
      (* Change a property of a node: a new group resets theta, to 9 (zeta generic, chi=+1) for SO and 0
         otherwise, so that the theta of a group is never read as the one of another (1 is SO with zeta=+1,
         chi=+1, and E6/Z3); a gauge SO node gets rank >= 2, and theta 9 when it becomes gauge with theta 0;
         a flavour node loses CS level and theta; refused if the quiver becomes invalid *)
      setNode[i_, key_, val_]:=Module[{new=st},
        If[val===st[[1, i, key]], Return[]];
        new[[1, i, key]]=val;
        If[key==="Type", new[[1, i, "Theta"]]=If[val=="SO", 9, 0]];
        (* An exceptional group fixes the rank; only E6 and E7 have a theta, 0 or 1 *)
        If[KeyExistsQ[editorExceptional, new[[1, i, "Type"]]],
          new[[1, i, "N"]]=editorExceptional[new[[1, i, "Type"]]];
          If[!(MemberQ[{"E6", "E7"}, new[[1, i, "Type"]]]&&new[[1, i, "Theta"]]===1), new[[1, i, "Theta"]]=0]
        ];
        If[new[[1, i, "Gauge"]]&&new[[1, i, "Type"]]=="SO",
          If[new[[1, i, "N"]]<2, new[[1, i, "N"]]=2];
          If[key==="Gauge"&&new[[1, i, "Theta"]]==0, new[[1, i, "Theta"]]=9]
        ];
        If[!new[[1, i, "Gauge"]], new[[1, i, "CS"]]=0;new[[1, i, "Theta"]]=0];
        If[editorInvalid[new[[1]], new[[2]]]===None,
          record[{st, pos}];st=new;msg="";var=editorMatrices[st],
          msg=editorInvalid[new[[1]], new[[2]]]
        ]
      ]
    )
  ]]
];


(* The load message, as the one of QuiverPlot.wl: version, number of symbols defined by the file, context *)
Print["QuiverEditor v", QuiverEditor$Version, " loaded (", Length[QuiverEditor$Symbols],
  " symbols) in the context ", Context[], "."];
