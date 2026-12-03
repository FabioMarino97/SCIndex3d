# SCIndex3d

Wolfram Language packages for the **superconformal index of 3d 𝒩≥2 gauge theories** on S²×S¹, and for **drawing their quivers**.

| Package | What it does |
|---|---|
| `SCIndex3d.wl` | the building blocks of the index, the fields given by their representation, the selection of the flux sectors, the expansion of the index (in parallel), Hilbert series limits, T-links, quiver matrices ↔ index |
| `QuiverPlot.wl` | draws a quiver from its matrices, in 𝒩=4 or 𝒩=2 notation |
| `QuiverEditor.wl` | draws the matrices of a quiver with the mouse |

---

## Repository structure

```
.
├── README.md
├── MANUAL.md                     the reference of the packages
├── LICENSE
├── CITATION.cff
├── Examples.nb                   examples of use of the packages
├── Library
│   ├── SCIndex3d.wl
│   ├── QuiverPlot.wl
│   └── QuiverEditor.wl
└── Test
    ├── Test_SCIndex3d.nb
    └── Test_QuiverPlot.nb
```

## Requirements and installation

- Wolfram Mathematica (developed with version 15.0).
- [LieART](https://github.com/rfeger/LieART), only for the representations given by Dynkin labels (and for `Test_SCIndex3d.nb`, which tests them). Install it so that ``Needs["LieART`"]`` finds it, for instance in `FileNameJoin[{$UserBaseDirectory, "Applications"}]`; the package loads it the first time it is needed.

Start a notebook placed in the main folder, like `Examples.nb`, with:

```mathematica
PrependTo[$Path, FileNameJoin[{NotebookDirectory[], "Library"}]];
Get["SCIndex3d.wl"];
Get["QuiverPlot.wl"];
Get["QuiverEditor.wl"];      (* After SCIndex3d.wl *)
```

In a notebook placed in a subfolder, such as those in `Test/`, replace `NotebookDirectory[]` with `ParentDirectory[NotebookDirectory[]]`.

Each package prints a line when it is loaded, for instance

```
SCIndex3d v3.0 (2026-12-03) loaded (159 symbols) in the context Global`.
QuiverPlot v2.0 (2026-12-03) loaded (59 symbols) in the context Global`.
QuiverEditor v1.0 (2026-12-03) loaded (62 symbols) in the context Global`.
```

**Names.** The packages define all their symbols in the context `` Global` ``, the internal ones included (those starting with `sc` for SCIndex3d, `q` for QuiverPlot and `editor` for QuiverEditor), so the parallel kernels receive the definitions they need automatically. Do not use these names, or the names of the functions of the packages, for your own variables: a value given to one of them breaks the package until it is loaded again. The lists `SCIndex3d$Symbols`, `QuiverPlot$Symbols` and `QuiverEditor$Symbols` hold all the names. Loading SCIndex3d launches the parallel kernels.

## Quick start

The theory U(1)–U(2) with flavours [1] and [3], given by its quiver matrix: one row per node, in the order U(1), U(2), [1], [3].

```mathematica
(*           adjacency          rank  CS  θ     U  SU SO Sp E  *)
quiver = {{1/2, 1,   1, 0,      1,   0,  0,    1, 0, 0, 0, 0},   (* U(1) *)
          {1,   1/2, 0, 1,      2,   0,  0,    1, 0, 0, 0, 0},   (* U(2) *)
          {1,   0,   0, 0,     -1,   0,  0,    1, 0, 0, 0, 0},   (* [1]  *)
          {0,   1,   0, 0,     -3,   0,  0,    1, 0, 0, 0, 0}};  (* [3]  *)
QuiverPlot[quiver]

(* The theory, and the fluxes whose bare monopole has R-charge <= 2 *)
theory = QuiverIndex[quiver];
fluxes = GenerateFluxes[theory, x, 2]["fluxes"];

(* The index up to x^2, with at most 3600 s for each flux sector:
   <|"time", "indExp", "contributingFluxes"|> *)
ind = IndExpand[theory, x, fluxes, 2, 3600]

(* Higgs and Coulomb branch Hilbert series, in h and in c *)
HSLimit[ind, {x, t}, {h, c}, "HB", 2]
HSLimit[ind, {x, t}, {h, c}, "CB", 2]
```

A matrix with n nodes has n + 8 columns:

| Columns | Content | Here |
|---|---|---|
| 1 … n | adjacency. Off the diagonal, a symmetric pair of entries 1 is a hypermultiplet between the two nodes and 1/2 a half-hypermultiplet; an asymmetric pair counts the chirals in each direction. On the diagonal, 1/2 is the adjoint chiral of the 𝒩=4 vector multiplet and 1 an adjoint hypermultiplet | the links U(1)–U(2), U(1)–[1], U(2)–[3], and the adjoint chirals of the gauge nodes |
| n+1 | signed rank: positive for a gauge node, negative for a flavour node. It is N for U(N), SU(N), SO(N); n for Sp(n) = USp(2n); 2, 4, 6, 7, 8 for G₂, F₄, E₆, E₇, E₈ | 1, 2, −1, −3 |
| n+2 | Chern–Simons level (ignored on flavour nodes) | 0 |
| n+3 | θ, the global form of a gauge node of type so(N), E₆ or E₇ (below); 0 on the other nodes | 0 |
| n+4 … n+8 | group type: a single 1 among U, SU, SO, Sp, E (E is the exceptional group of that rank) | U for every node |

**θ, the global form.**

- **E₆ and E₇:** 0 is the simply connected group, 1 its quotient by the centre, E₆/ℤ₃ or E₇/ℤ₂ (only adjoint matter, Chern–Simons level a multiple of 3 or 2).
- **so(N):** the form is fixed by two ℤ₂ labels. ζ = ±1 is the sign of the sectors of odd total flux (the magnetic ℤ₂; gauging it gives Spin(N)); χ = ±1 is charge conjugation (gauging it gives O(N)). "Generic" keeps a label as a fugacity of the index.

  | θ | form | ζ | χ |
  |---|---|---|---|
  | 0 | Spin(N) | gauged | +1 |
  | 1, 2, 3, 4 | SO(N) | +1, −1, +1, −1 | +1, +1, −1, −1 |
  | 5, 6 | O(N) | +1, −1 | gauged |
  | 7, 8 | SO(N) | +1, −1 | generic |
  | 9, 10 | SO(N) | generic | +1, −1 |
  | 11 | SO(N) | generic | generic |
  | 12 | O(N) | generic | gauged |

  With χ gauged or generic (θ = 5, 6, 7, 8, 11, 12) the index combines two theories, the sectors χ = +1 and χ = −1: compute it with `QuiverIndexOrthogonalSectors` and `IndExpandSectors` instead of `QuiverIndex` and `IndExpand`.

**Charges.** Without a matrix of charges every link has the charges of 𝒩=4: R = 1 and axial charge −2 for the adjoint chirals, R = 1/2 and axial charge +1 for every other link. The matrix of the charges and the details of the format are in [Quiver matrices](MANUAL.md#quiver-matrices); `QuiverEditor[var]` draws the matrices with the mouse. An index can also be written by hand, with fields in any representation: see [Writing the index](MANUAL.md#writing-the-index) and the Basic Tutorial of `Examples.nb`.

## What the packages do

- **Gauge groups:** U(n), SU(n), USp(2n), SO(N) with its global forms (Spin(N), O(N) and the twisted sector O(N)⁻), G₂, F₄, E₆, E₇, E₈ and the quotients E₆/ℤ₃, E₇/ℤ₂.
- **Matter:** chirals, hypermultiplets and half-hypermultiplets in any representation, named or given by Dynkin labels (LieART) or by explicit weights; fields charged under three or more nodes, and higher charges.
- **Couplings:** Chern–Simons levels, flavour and topological background fluxes.
- **Flux sectors:** the charges of the bare monopoles, all the fluxes up to a given R-charge, the classification of the theory as good, ugly or bad.
- **Expansion:** in parallel, with the partial results saved to a file; Hilbert series limits; T[SU(N)] and T[U(N)] links for S-fold theories.
- **Quivers:** from the quiver matrices to the index and back; drawings in 𝒩=4 or 𝒩=2 notation, also with the mouse.

## Documentation

- [`MANUAL.md`](MANUAL.md), the reference: the theory and its checks, writing the index and its conventions, the choice of the fluxes, the expansion (Hilbert series, T-links), the quiver matrices, the drawings, every function with its options, the references.
- `Examples.nb`: a basic tutorial and examples of theories.
- `Test/Test_SCIndex3d.nb`: a guide to the package by examples, ordered by topic, where every cell tests one feature; `Test/Test_QuiverPlot.nb` tests the drawings. Evaluate them from the top.
- Every function has a usage message: `?IndExpand`.

## Authors and citation

- Fabio Marino ([INSPIRE](https://inspirehep.net/authors/2619963))
- Marcus Sperling ([INSPIRE](https://inspirehep.net/authors/1261572))

If you use these packages in your work, please cite this repository: the file `CITATION.cff` holds the reference.

## Acknowledgements

The work of Fabio Marino and Marcus Sperling is supported by the Austrian Science Fund (FWF), START project "Phases of quantum field theories: symmetries and vacua" STA 73-N [grant DOI: [10.55776/STA73](https://doi.org/10.55776/STA73)]. The authors also acknowledge support from the Faculty of Physics, University of Vienna.

## Use of AI tools

Parts of the code, the test notebooks and the documentation were written with the assistance of Claude, an AI model by Anthropic. The authors reviewed and tested all of it and are responsible for its content.

## License

The packages and the notebooks are released under the MIT License: see the file `LICENSE`.
