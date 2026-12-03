# SCIndex3d: manual

The reference of the packages SCIndex3d, QuiverPlot and QuiverEditor. The installation and a first example are in [`README.md`](README.md); `Examples.nb` and the notebooks in `Test/` show every feature at work.

## Contents

1. [The theory](#the-theory)
2. [Writing the index](#writing-the-index)
3. [Choosing the fluxes](#choosing-the-fluxes)
4. [Expanding the index](#expanding-the-index)
5. [Quiver matrices](#quiver-matrices)
6. [Drawing a quiver](#drawing-a-quiver)
7. [Drawing a quiver with the mouse](#drawing-a-quiver-with-the-mouse)
8. [Function reference](#function-reference)
9. [Tests](#tests)
10. [Notes](#notes)
11. [Acknowledgements](#acknowledgements)
12. [References](#references)

## The theory

A theory is an `Association`, the first argument of every function that computes:

| Key | Content |
|---|---|
| `"Index"` | the index, a function of the gauge fluxes: one list of integers per gauge node |
| `"Groups"`, `"Ranks"`, `"Cartans"` | group, rank and Cartan variable of every gauge node, in the order of the fluxes |
| `"CS"` | the Chern–Simons levels (optional; used by `GenerateFluxes`, `TheoryClass` and `SelectFluxesCSMunitDress`) |
| `"Fugacities"` | `<\|"R" -> x, "Axial" -> t, "Topological" -> {…}\|>`, the fugacities of the index (optional, recommended: they are checked). The theory given by `QuiverIndex` also has `"Flavour" -> {…}`, the Cartan variables of the flavour nodes |

A theory is obtained in two ways:

- **By hand** ([Writing the index](#writing-the-index)):
  ```mathematica
  theory = <|"Index" -> index, "Groups" -> GList, "Ranks" -> gaugeRankList, "Cartans" -> gaugeCartanList,
             "CS" -> CSList, "Fugacities" -> <|"R" -> x, "Axial" -> t, "Topological" -> topCartanList|>|>
  ```
- **From the quiver matrices** ([Quiver matrices](#quiver-matrices)): `theory = QuiverIndex[{Quiver, Charges}]`. Then `theory["Index"]` shows its index written out, as an index by hand.

### The variables are checked

Every variable of the index (x, t, the topological fugacities, the gauge and flavour Cartan variables) must be a symbol with no value and no definition, used in one role only.

- `QuiverIndex` checks the names it is given.
- The functions that take a theory and `x` (`MonopoleCharge`, `GenerateFluxes`, `SelectFluxesRcharge`, `MaxFluxCheck`, `TheoryClass`, `SingleFluxIndExpand`, `IndExpand`, `TLinkOrder`) check it before computing. They read the index once, verify that it uses the `x` of the call and the Cartan variables of the theory, and find the flavour Cartan variables and the fugacities the index really uses.
- `HSLimit` checks x, t and the variables of the Hilbert series.

A variable with a value reaches the checks already replaced by the value, so it is caught where a symbol is required: a Cartan variable, `x`, the head of `w[a]`, the declared `"Axial"` fugacity. Declaring `"Fugacities"` therefore lets the checks catch a `t` with a value too. A wrong variable gives an `ERROR` and `$Failed`.

## Writing the index

### The blocks

The index is a function of the gauge fluxes, the product of:

| Block | Content |
|---|---|
| `Vec[G, n, z, M, x]` | the vector multiplet of a gauge node, with the factor 1/\|W\|: group `G`, rank `n`, Cartan variable `z` (Cartans `z[1]`…`z[n]`), flux `M` |
| `ClassicalTerm[G, n, z, M, w, Mw, k]` | the classical term of a gauge node: Chern–Simons level `k`, topological fugacity `w`, topological background flux `Mw` |
| `ChirRep[{Rep[…], …}, u, R, x]` | a chiral multiplet in the tensor product of the representations of its factors |
| `HyperRep[{Rep[…], …}, u, R, x]` | a hypermultiplet: the chiral of `ChirRep` and the chiral in the conjugate representation |
| `HalfHyperRep[{Rep[…], …}, u, R, x]` | a half-hypermultiplet: one chiral in a pseudoreal representation (checked: the product of the Frobenius–Schur indicators of the factors must be −1, otherwise the computation stops) |
| `Chir[z, M, R, x]` | one chiral of fugacity `z`, flux `M` and R-charge `R`: every field above is a product of these over its weights |

`Rep[G, n, z, M, rep]` is one factor of a field: the representation `rep` of the group `G`, gauge or flavour, of rank `n`, with Cartan variable `z` and flux `M` (for a flavour group, its background flux, a list of zeros when there is none).

- `u` carries the abelian charges of the field, e.g. `t^a` for axial charge a.
- `R` is the R-charge; `RFundN4 = 1/2` and `RAdjN4 = 1` are those of the 𝒩=4 hypermultiplets and adjoint chirals.
- Write the fields with `ChirRep`, `HyperRep` and `HalfHyperRep`. An index with `Chir` written by hand is computed correctly, but the selection of the fluxes reads it with less information ([Choosing the fluxes](#choosing-the-fluxes)), and `QuiverBuild` does not see the fields written with `Chir`.

`ClassicalTerm` gives:

| Group | Term |
|---|---|
| U(n), SU(n) | ∏ᵢ zᵢ^(k Mᵢ + Mw) w^Mᵢ |
| USp(2n) | ∏ᵢ zᵢ^(2k Mᵢ) |
| SO(N) | ∏ᵢ zᵢ^(k Mᵢ), times w when Σᵢ Mᵢ is odd: w is the magnetic ℤ₂, so `w = ±1` fixes it, a symbol keeps it as a fugacity and `w = 0` keeps only the even fluxes, which is Spin(N) |
| G₂, F₄, E₆, E₇, E₈ | the Chern–Simons term of [The exceptional groups](#the-exceptional-groups); `w` and `Mw` do not enter |
| E₆/ℤ₃, E₇/ℤ₂ | the same, times w^q, q the class of the flux in ℤ₃ or ℤ₂ |

`Mw` enters only for U and SU.

### Groups

`"U"`, `"SU"`, `"USp"`, `"SOeven[\[Chi]=+1]"`, `"SOeven[\[Chi]=-1]"`, `"SOodd[\[Chi]=+1]"`, `"SOodd[\[Chi]=-1]"`, `"G2"`, `"F4"`, `"E6"`, `"E7"`, `"E8"`, `"E6/Z3"`, `"E7/Z2"`.

- **Rank.** `n` is the rank: U(n), SU(n), USp(2n), SO(2n) (`"SOeven"`), SO(2n+1) (`"SOodd"`); 2, 4, 6, 7, 8 for G₂, F₄, E₆ and E₆/ℤ₃, E₇ and E₇/ℤ₂, E₈.
- **so(N).** `χ=+1` is SO(N), `χ=-1` its sector twisted by charge conjugation ([The twisted sector of O(N)](#the-twisted-sector-of-on)). The magnetic ℤ₂ is the fugacity `w` of `ClassicalTerm`, so Spin(N) is `w = 0`. O(N), and SO(N) with a fugacity for charge conjugation, combine the indices of the two sectors: with the matrices `QuiverIndexOrthogonalSectors` does it ([Global forms of so(N)](#global-forms-of-son)); by hand, compute the two indices and average them, or give `IndExpandSectors` the list `{{1/2, theoryPlus}, {1/2, theoryMinus}}`.
- **Exceptional groups.** `"E6"` and `"E7"` are simply connected, `"E6/Z3"` and `"E7/Z2"` their quotients by the centre ([The exceptional groups](#the-exceptional-groups)).

### Representations

| Name | Representation |
|---|---|
| `"F"`, `"Fbar"` | fundamental, antifundamental. They have the same weights for USp, SO, G₂, F₄, E₇, E₈. For the exceptional groups `"F"` is the 7, 26, 27, 56, 248 |
| `"Adj"` | adjoint; the 14, 52, 78, 133, 248 of the exceptional groups |
| `"S"`, `"Sbar"` | symmetric (traceless for SO(N), the adjoint for USp), and its conjugate for U and SU |
| `"A"`, `"Abar"` | antisymmetric (traceless for USp, the adjoint for SO(N)), and its conjugate for U and SU |
| `{"Q", q}` | charge `q` under an abelian factor: on U(1) the weight q, on SO(2) the doublet of charges ±q (`{"Young", {Abs[q]}}`); on U(n) and SU(n) with n ≥ 2 only \|q\| ≤ 1 (the fundamental, the antifundamental, singlets), on the other groups an error (see [Notes](#notes)) |
| `{"Dynkin", {a1, …}}` | the irreducible representation of Dynkin labels `a1, …`, for any group except SO(2) (weights computed by LieART) |
| `{"Dynkin", {a1, …}, det}` | for U(n): the Young diagram of those labels times the power `det` of the determinant |
| `{"Weights", {w1, …}}` | the representation of weights `w1, …`, given explicitly (basis below) |
| `{"Young", {λ1, …}}` | for SO(N): the tensor representation of O(N) of Young diagram λ, with at most N/2 rows |
| `{"Young", {λ1, …}, 1}` | for SO(N): the same, times the determinant of O(N) (which matters in the sector χ = −1) |

The exceptional groups accept `"F"`, `"Fbar"`, `"Adj"`, Dynkin labels and weights. `RepWeights[G, n, rep]` lists the weights of any of these.

### The usual fields

| Field | Written as |
|---|---|
| adjoint chiral | `ChirRep[{Rep[G, n, z, M, "Adj"]}, t^a, RAdjN4, x]` |
| adjoint hyper | `HyperRep[{Rep[G, n, z, M, "Adj"]}, t^a, R, x]` |
| bifundamental hyper, U/SU × U/SU | `HyperRep[{Rep[G1, …, "F"], Rep[G2, …, "Fbar"]}, t^a, RFundN4, x]` |
| bifundamental hyper, U/SU × USp/SO | `HyperRep[{Rep[G1, …, "F"], Rep[G2, …, "F"]}, t^a, RFundN4, x]` |
| half-hyper, USp × SO | `HalfHyperRep[{Rep["USp", …, "F"], Rep["SOeven[\[Chi]=+1]", …, "F"]}, t^a, RFundN4, x]` |
| one chiral in F × F of USp × USp | `ChirRep[{Rep["USp", …, "F"], Rep["USp", …, "F"]}, t^a, RFundN4, x]` |
| hyper with charges q1, q2 under two U(1) nodes | `HyperRep[{Rep["U", …, {"Q", q1}], Rep["U", …, {"Q", -q2}]}, t^a, RFundN4, x]` |

### The routine: an index written by hand

The index of a quiver is conveniently written with lists holding the data of its nodes, as in `Examples.nb` and in `Test_SCIndex3d.nb`. For the theory U(1)–U(2) with flavours [1] and [3]:

```mathematica
(* Theory data *)
GList = {"U", "U"};  gaugeRankList = {1, 2};  gaugeCartanList = {z1, z2};
FList = {"SU", "SU"}; flavrRankList = {1, 3}; flavrCartanList = {f1, f2};
flavrFluxes = Map[ConstantArray[0, #] &, flavrRankList];
adjAxial = {-2, -2}; fundGGAxial = {1}; fundGFAxial = {1, 1};
topCartanList = {w[1], w[2]}; topFluxes = {0, 0}; CSList = {0, 0};
L = Length[gaugeRankList]; Lf = Length[flavrRankList];

(* The index: Rep[group, rank, Cartan variable, flux, representation];
   "Adj" adjoint, "F" fundamental, "Fbar" antifundamental *)
index[gaugeFluxes_List] := PowerExpand[
  Product[Vec[GList[[i]], gaugeRankList[[i]], gaugeCartanList[[i]], gaugeFluxes[[i]], x], {i, 1, L}] *
  Product[ChirRep[{Rep[GList[[i]], gaugeRankList[[i]], gaugeCartanList[[i]], gaugeFluxes[[i]], "Adj"]},
    t^adjAxial[[i]], RAdjN4, x], {i, 1, L}] *
  Product[ClassicalTerm[GList[[i]], gaugeRankList[[i]], gaugeCartanList[[i]], gaugeFluxes[[i]],
    topCartanList[[i]], topFluxes[[i]], CSList[[i]]], {i, 1, L}] *
  Product[HyperRep[{
      Rep[GList[[i]], gaugeRankList[[i]], gaugeCartanList[[i]], gaugeFluxes[[i]], "F"],
      Rep[GList[[i+1]], gaugeRankList[[i+1]], gaugeCartanList[[i+1]], gaugeFluxes[[i+1]], "Fbar"]},
    t^fundGGAxial[[i]], RFundN4, x], {i, 1, L-1}] *
  Product[HyperRep[{
      Rep[GList[[i]], gaugeRankList[[i]], gaugeCartanList[[i]], gaugeFluxes[[i]], "F"],
      Rep[FList[[i]], flavrRankList[[i]], flavrCartanList[[i]], flavrFluxes[[i]], "Fbar"]},
    t^fundGFAxial[[i]], RFundN4, x], {i, 1, Lf}]];

(* The theory: the index function and the data of its gauge nodes *)
theory = <|"Index" -> index, "Groups" -> GList, "Ranks" -> gaugeRankList, "Cartans" -> gaugeCartanList, "CS" -> CSList,
           "Fugacities" -> <|"R" -> x, "Axial" -> t, "Topological" -> topCartanList|>|>;

(* The fluxes whose bare monopole has R-charge <= ord *)
ord = 2; maxtime = 3600;
fluxes = GenerateFluxes[theory, x, ord]["fluxes"];

(* The index *)
ind = IndExpand[theory, x, fluxes, ord, maxtime];
ind["indExp"]

(* The quiver *)
{Quiver, Charges} = QuiverBuild[theory];
QuiverPlot[Quiver, "Charges" -> Charges, "Notation" -> "N=2"]
```

- **Background fluxes.** A flavour background flux is the flux of the flavour factor (`flavrFluxes`, e.g. `{{0}, {1, 0, -1}}`); a topological one is `Mw` of `ClassicalTerm` (`topFluxes`).
- **The global lists.** A theory written this way depends on the lists of the routine ([Notes](#notes)).
- **Back and forth.** `QuiverIndex[{Quiver, Charges}]` gives back the same theory from the matrices of `QuiverBuild`.

### Representations given by Dynkin labels or by their weights

Any representation can be given by its Dynkin labels; the package computes its weights with LieART. For instance, a chiral in the spin 3/2 of SU(2), and one in the spinor of SO(7) times a doublet of a flavour SU(2):

```mathematica
ChirRep[{Rep["SU", 2, z, M, {"Dynkin", {3}}]}, t, R, x]
ChirRep[{Rep["SOodd[\[Chi]=+1]", 3, u, M, {"Dynkin", {0, 0, 1}}], Rep["SU", 2, f, {0, 0}, "F"]}, t, R, x]
```

- **Algebra and number of labels.** U(n) and SU(n) use the series A, with n − 1 labels; USp(2n) uses C, SO(2n+1) B and SO(2n) D, each with n labels; G₂, F₄, E₆, E₇, E₈ use the algebras G2, F4, E6, E7, E8 of LieART, with 2, 4, 6, 7, 8 labels.
- **Basis of the weights.** For U, SU, USp and SO it is the basis `e_i` of the Cartan torus: the fundamental of U(n) has the weights `e_1, …, e_n`, the one of USp and SO the weights `±e_i` (and 0 for SO(2n+1)). For B, C and D this is the orthogonal basis of LieART. For the exceptional groups the weights are Dynkin labels. `{"Weights", …}` uses the same bases.
- **U(n) and SU(n).** LieART gives traceless weights; the package adds (number of boxes)/n to every entry, which gives the integer weights of the Young diagram.
  - For SU(n) this changes nothing, because `z[1]…z[n] = 1` and the fluxes sum to zero.
  - For U(n) the labels give the Young diagram, and `{"Dynkin", labels, det}` multiplies it by the power `det` of the determinant. For example, the antifundamental of U(n) is `{"Dynkin", {0, …, 0, 1}, -1}`, and U(1) of charge q is `{"Dynkin", {}, q}`.
- **Flavour SU(n).** Nothing imposes `f[1]…f[n] = 1` on a flavour SU(n). The named `"Fbar"` and `{"Dynkin", {0, …, 1}}` therefore give different flavour fugacities, which coincide when the product of the `f[i]` is 1.
- **Spinors of SO(N).** They have half-integer weights, so they see half-integer fluxes when the total flux is odd. A theory with spinors needs Spin(N): topological fugacity 0 in `ClassicalTerm`, which keeps only the even fluxes.
- **Conjugation.** The conjugate of a representation given by Dynkin labels or by weights has the opposite weights, which is also correct for the complex spinors of SO(4k+2).
- **Not supported.** SO(2) has no Dynkin labels: give its representations with `{"Weights", …}`, `{"Young", {k}}` or `{"Q", q}`. The twisted sector O(N)⁻ accepts only the tensor representations of O(N) ([below](#the-twisted-sector-of-on)). The quiver matrices cannot hold these fields, so `QuiverBuild` refuses them with an error.
- **Weights given by hand.** `{"Weights", {w1, …}}` is the most general form: the list of the weights, each repeated with its multiplicity. It does not need LieART.

**LieART.** It must be installed so that ``Needs["LieART`"]`` finds it, for instance in `FileNameJoin[{$UserBaseDirectory, "Applications"}]`. The package loads it only when a representation is given by Dynkin labels, on every kernel that needs it. When loaded, LieART would normally

- set `CommonDefaultFormatTypes -> {"Output" -> TraditionalForm}` on the notebook, which changes the format and the fonts of every output, and
- put its context first on `$ContextPath`, where its symbols `C` and `D` (the series of algebras) would hide ``System`C`` and ``System`D``.

The package protects the session from both:

1. **LieART never sees a front end.** Its loading, the search of its context and every call to its functions run with `$FrontEnd = Null` and `$Notebooks = False`, and with `SetOptions`, `FrontEndExecute`, `FrontEndTokenExecute` and `Print` doing nothing. LieART cannot reach the notebook, neither at once nor through a request that the front end would execute later, and its banner is not printed.
2. **Cleanup.** The setting `CommonDefaultFormatTypes -> {"Output" -> TraditionalForm}`, if it is on the notebook, is removed when SCIndex3d is loaded and after every call to LieART; a notebook saved after an earlier loading of LieART is cleaned too.
3. **`$ContextPath`** is restored after the loading, and the functions of LieART are called by their full names.

### Conventions

- **Fluxes.** A flux is a list of `n` integers, n the rank, summing to zero for SU(n) (for the exceptional groups, its Dynkin labels: [below](#the-exceptional-groups)). The flux of a theory is one such list per gauge node, in the order of `"Groups"`; the functions that take fluxes refuse, with an `ERROR`, a list that does not fit the theory.
- **Cartans.** The Cartans of a node with Cartan variable `z` are `z[1]`, …, `z[n]`.
- **Weights.** A weight ρ of a factor contributes the monomial `z[1]^ρ_1 … z[n]^ρ_n` and the flux ρ·M. For the exceptional groups the flux is ρ·A⁻¹·M ([below](#the-exceptional-groups)).
- **Tensor products.** A field with several factors is a chiral in their tensor product: for every choice of a weight in each factor, the monomials multiply and the fluxes add.
- **Fugacities.** `x` is the R-symmetry fugacity, `t` the axial one, `w` the topological one. Any other free symbol in `u` is a further fugacity, kept in the result.
- **SU(n).** It uses the n Cartans of U(n). `SingleFluxIndExpand` imposes `z[1]…z[n] = 1` before taking the residues.

### The twisted sector of O(N)

The groups `"SOeven[\[Chi]=-1]"` and `"SOodd[\[Chi]=-1]"` are the sector of O(N) twisted by charge conjugation: the holonomy is an element of O(N) of determinant −1, as in the ℤ₂ projection of the index of O(N) of Hwang, Kim, Park and Park (the global forms follow Aharony, Razamat, Seiberg and Willett, and Córdova, Hsin and Seiberg; see [References](#references)). The terms of a factor are its eigenvalues on the representation, each with the flux it sees:

- **The vector of O(2n)⁻:** `z_i^(±1)` with flux ±M_i for i < n, plus +1 and −1 with flux 0, because the n-th Cartan is fixed.
- **The vector of O(2n+1)⁻:** `z_i^(±1)` for every i, plus −1.
- **A tensor representation of Young diagram λ** (at most N/2 rows): the monomials of its character o_λ = det(h_(λ_i−i+j) − h_(λ_i−i−j)), with h_k the complete symmetric polynomials of the eigenvalues of the vector (Koike–Terada), each eigenvalue carrying its flux. `{"Young", λ, 1}` multiplies them by the determinant, −1. The vector, `"F"`, and the adjoint, `"Adj"`, are written directly, as the eigenvalues above and their antisymmetric square.

**Accepted representations:** `"F"`, `"Adj"` (or `"A"`), `"S"` (symmetric traceless, λ = {2}), `{"Young", λ}`, `{"Young", λ, 1}`, and the Dynkin labels of a tensor representation: for SO(2n+1) an even last label, for SO(2n) the last two equal. An irreducible representation of SO(2n) with λ_n ≠ 0 is not one of O(2n): the representation of O(2n) with n rows restricts to the pair λ_n, −λ_n, and is given as `{"Young", λ}`, in both sectors.

**Refused:** spinors, which are not representations of O(N) (they need Pin(N)); explicit weights, which do not determine the holonomy; a factor of O(N)⁻ other than the vector in a tensor product with other factors.

**Sign of the bare monopole.** The eigenvalues of a real representation come in pairs (e, φ), (e⁻¹, −φ). Their prefactors (e^(−|φ|/2)) are combined before the power is taken, so a negative eigenvalue gives no sign, and the bare monopole has the sign +1 for every representation.

- In the code `PowerExpand` gives (−1)^(−|φ|/2) to each negative eigenvalue, and `ChirRep` cancels it with the sign (−1)^((1/2)Σ|φ|) over these eigenvalues: for the adjoint it is (−1)^(m_1+…).
- The sign of the bare monopole in a twisted sector is fixed only up to a character of the fluxes, (−1)^(Σm), so this convention decides which of the two theories ζ = ±1 of the sector is which.
- For O(2n+1) = SO(2n+1) × ℤ₂ the central element −1 would give instead the sign (−1)^(|λ| Σ_(ρ>0) |ρ(m)|) to a chiral of diagram λ: (−1)^(Σm) for the vector, 1 for an even number of boxes. The two conventions differ at most by ζ → −ζ, according to the matter, and agree for hypermultiplets, which are two chirals each.

### The exceptional groups

`"G2"`, `"F4"`, `"E6"`, `"E7"` and `"E8"` are gauge or flavour groups of ranks 2, 4, 6, 7 and 8, written as the others: `Vec["F4", 4, z, M, x]`, `Rep["E7", 7, z, M, "F"]`, … `"E6"` and `"E7"` are the simply connected groups; `"E6/Z3"` and `"E7/Z2"` are their quotients by the centre (last item below).

| Group | Cartan matrix (LieART) | (αᵢ, αᵢ) | `"F"` | `"Adj"` | \|W\| | det A |
|---|---|---|---|---|---|---|
| G₂ | `{{2,-1},{-3,2}}` | 2/3, 2 | the 7, `{1,0}` | the 14, `{0,1}` | 12 | 1 |
| F₄ | `{{2,-1,0,0},{-1,2,-2,0},{0,-1,2,-1},{0,0,-1,2}}` | 2, 2, 1, 1 | the 26, `{0,0,0,1}` | the 52, `{1,0,0,0}` | 1152 | 1 |
| E₆ | α₁ … α₅ a chain, α₆ attached to α₃ | 2 (all) | the 27, `{1,0,0,0,0,0}` | the 78, `{0,0,0,0,0,1}` | 51840 | 3 |
| E₇ | α₁ … α₆ a chain, α₇ attached to α₃ | 2 (all) | the 56, `{0,0,0,0,0,1,0}` | the 133, `{1,0,0,0,0,0,0}` | 2903040 | 2 |
| E₈ | α₁ … α₇ a chain, α₈ attached to α₃ | 2 (all) | the 248 (the adjoint) | the 248, `{0,0,0,0,0,0,1,0}` | 696729600 | 1 |

- **Cartan matrix.** It is the one of LieART, Aᵢⱼ = ⟨αᵢ, αⱼ^∨⟩, so that row i holds the Dynkin labels of the simple root αᵢ. For G₂ the first simple root is the short one; for F₄ α₁, α₂ are long and α₃, α₄ short. The package checks that LieART uses the same matrices.
- **Weights.** They are Dynkin labels (λ₁, …, λₙ), with the fugacity `z[1]^λ₁ … z[n]^λₙ`. `"F"` is the Weyl orbit of its highest weight and the zero weights up to its dimension: the 7 of G₂ is the six short roots and a zero weight, the 26 of F₄ the 24 short roots and two zero weights; the 27 and the 56 are single orbits. `"Fbar"` has the opposite weights for E₆ and the same weights for the other groups.
- **Reality.** The Frobenius–Schur indicator of the representation with highest weight λ is 0 when the dominant weight of the orbit of −λ is not λ, and (−1)^⟨λ, 2ρ^∨⟩ otherwise. Every representation of G₂, F₄ and E₈ is real; the 27 of E₆ is complex, and `HyperRep` and the links of `QuiverIndex` conjugate it as the fundamental of SU(N); the 56 of E₇ is pseudoreal, so a half-hypermultiplet can be in the 56, or in the 56 ⊗ N of E₇ × SO(N).
- **Fluxes.** A flux is the list of its Dynkin labels cᵢ = αᵢ(m), its coordinates in the basis of the fundamental coweights. The flux seen by a weight is λ(m) = λ·A⁻¹·c.
  - For a simply connected group a flux lies in the coroot lattice: A⁻¹·c is a list of integers, and then every weight sees an integer flux. For G₂, F₄ and E₈ (det A = 1) every list of integers is a flux; for E₆ and E₇ one list in 3, and one in 2, is. `GenerateFlux` keeps only these, and `Vec` stops at a flux outside the lattice. For E₆/ℤ₃ and E₇/ℤ₂ every list of integers is a flux (the coweight lattice).
  - A flux is dominant when its labels are ≥ 0, so `GenerateFlux[G, n, max]` gives the lists of integers in 0…`max` that lie in the lattice of the fluxes of `G`.
  - `Mult` is |W|/|W(H)|, H being the unbroken group, generated by the simple roots whose label is 0. A flux with a negative label is first brought to the dominant flux of its Weyl orbit. The orders of the Weyl groups come from the heights of the positive roots (Kostant), with no list of the elements of the group.
  - Why Dynkin labels: in the basis of the simple coroots the dominant fluxes would not be a box, and the smallest nonzero ones, the fundamental coweights, would have entries larger than 1. The fluxes with entries in {−1, 0, 1}, which `GenerateFluxes` and `TheoryClass` use as probes, would hold few or no nonzero dominant fluxes. With the Dynkin labels the probes are the sums of fundamental coweights in the lattice of the fluxes, and the largest label bounds a flux as the largest entry does for the classical groups.
- **Chern–Simons level.** `ClassicalTerm[G, n, z, M, w, Mw, k]` is the weight k(M, ·), with the inner product normalised so that the long roots have length² 2, as for the classical groups. In Dynkin labels it is `z[i]^(2 k cᵢ/(αᵢ, αᵢ))`: `z[1]^(3 k c₁) z[2]^(k c₂)` for G₂, `z[1]^(k c₁) z[2]^(k c₂) z[3]^(2 k c₃) z[4]^(2 k c₄)` for F₄, `z[i]^(k cᵢ)` for E₆, E₇, E₈. With this normalisation the Dynkin indices are 1 for the 7, 3 for the 26 and the 27, 6 for the 56; the adjoints have the dual Coxeter numbers 4, 9, 12, 18, 30.
- **Topological symmetry.** The groups have no U(1) centre: for G₂, F₄, E₆, E₇ and E₈ `w` and `Mw` do not enter `ClassicalTerm`, and the topological charge is `None` in `MonopoleCharge` and in the theory of `QuiverIndex`. The quotients have a magnetic ℤ₃ or ℤ₂ (last item).
- **Smallest slope of Δ.** It is computed by linear programming on the dominant chamber (labels ≥ 0), with one minimisation per label set to 1. The lattice of the fluxes does not enter, so the slope is a lower bound.
- **The residue: Weyl character formula.** Inside `SingleFluxIndExpand` the vector multiplet of an exceptional node keeps only the factors of the roots broken by the flux, times 1/`Mult`, and the residue is taken with the Weyl denominator formula instead of the Haar measure, which has a factor 1 − z^α per root. If the unbroken roots Δ_M have Weyl group W_M and ρ_M is half the sum of the positive ones, then for the rest g = Σ g_μ z^μ of the integrand, which is W_M-invariant,

  (1/|W|) CT[∏_{α∈Δ_M} (1 − z^α) g] = (1/`Mult`) Σ_μ g_μ s(μ),  s(μ) = ε(w) if μ + ρ_M = w ρ_M for some w ∈ W_M, 0 otherwise.

  The sign s(μ) is found by reflecting μ + ρ_M with the positive roots of Δ_M until it is dominant, after a test on its length that discards most monomials. The monomials of g are grouped by their exponents, so the sign is computed once per exponent. Outside `SingleFluxIndExpand`, or inside `Block[{scWeylRecord}, …]`, `Vec` is the whole vector multiplet, as for the classical groups, and its residue is the constant term with the Haar measure.
- **The quotients E₆/ℤ₃ and E₇/ℤ₂.** `"E6/Z3"` and `"E7/Z2"` have the root system, the Weyl group, `Mult` and the residue of E₆ and E₇; they differ in the lattices of the weights and of the fluxes. With N = 3, 2:
  - A representation of the quotient has its weights in the root lattice (λ·A⁻¹ a list of integers): `RepWeights` accepts `"Adj"` and such Dynkin labels or weights, and stops at the 27 and the 56.
  - Every list of integers is a flux. Its class in ℤ_N is q = N λ_F·A⁻¹·c mod N, λ_F the highest weight of `"F"`; q = 0 is the coroot lattice, the fluxes of E₆ and E₇. The fundamental coweights have the classes 1, 2, 0, 1, 2, 0 (E₆/ℤ₃) and 0, 0, 0, 1, 0, 1, 1 (E₇/ℤ₂).
  - The quotient has a magnetic ℤ_N symmetry, with fugacity `w`: `ClassicalTerm` multiplies the Chern–Simons weight by w^q, as the magnetic ℤ₂ of SO(N). `w` is a generic symbol, and w = 0 keeps the sectors of E₆ and E₇. The charge `"Topological"` of `MonopoleCharge` is q.
  - The Chern–Simons level is a multiple of N, so that the charge k·c of a bare monopole lies in the root lattice; any other level stops `ClassicalTerm` with an error.
  - In the quiver matrices a gauge E₆ or E₇ node with θ = 1 is the quotient ([Quiver matrices](#quiver-matrices)).

Chapter 8 of `Test_SCIndex3d.nb` checks the data of the groups, the residue against the Haar measure, and indices and Hilbert series against independent computations and, for G₂, against the Coulomb branch Hilbert series of Cremonesi, Hanany and Zaffaroni.

### How the package reads an index

`QuiverBuild` and the checks of the variables read an index function by evaluating it once. Every block (`Vec`, `ClassicalTerm`, `ChirRep`, `HyperRep`, `HalfHyperRep`, `Chir`) is temporarily replaced by a recorder that writes down its arguments and returns 1; the T-links return 1.

The fluxes passed to the index are markers, so `Vec[G, n, z, marker[a], x]` says that the node of Cartan variable `z` is the a-th gauge node. A node is identified by its Cartan variable:

- the gauge nodes are those of the `Vec` calls;
- every other Cartan variable of a factor is a flavour node.

`MonopoleCharge` evaluates the index with `Chir` and `Vec` replaced by their one-loop prefactors, `(z x^(R−1))^(−|M|/2)` and `x^(−|α·m|/2)`. The result is the fugacity of the bare monopole, whose power of x is

```
Δ = −½ Σ_roots |α·m| + Σ_chirals (1−R)/2 Σ_weights |ρ·m|
```

It also carries the axial charge (from `u = t^a`), the gauge charges (with the Chern–Simons terms of `ClassicalTerm`) and the topological charges. Since it works on the index itself, it covers every field written with the representations.

## Choosing the fluxes

The index is a sum over flux sectors, and the expansion functions take the list of the sectors explicitly. `GenerateFluxes` gives all those that contribute up to a given order.

### The R-charge of a bare monopole

The bare monopole of flux m has R-charge

```
Δ(m) = Σ_chirals (1 − R)/2 Σ_ρ |ρ(m)|  −  ½ Σ_α |α(m)|
```

where ρ runs over the weights of every chiral (with its flavour flux) and α over the roots of every gauge group. Sources:

- for 𝒩=4 theories: Borokhov, Kapustin and Wu; Gaiotto and Witten;
- for 𝒩=2 theories with general R-charges, where Δ is the zero-point R-charge of the sector: Imamura and Yokoyama.

Δ is the **R-charge** of the bare monopole, which for a chiral BPS operator is also its scaling dimension: the power of x with which the sector starts. It is one of the charges of the monopole, not the sum of them.

### The charges of a bare monopole

`MonopoleCharge[theory, x, flux]` gives an association; `MonopoleCharge[theory, x, {flux1, flux2, …}]` gives the list of them (`Dataset[…]` shows it as a table):

| Key | Content |
|---|---|
| `"Flux"` | the flux |
| `"Delta"` | the R-charge Δ |
| `"GaugeCharges"` | the charges under the Cartans of every gauge node, from the Chern–Simons terms and induced by the matter; traceless for SU(n), whose Cartans satisfy z₁…z_n = 1; Dynkin labels for the exceptional groups |
| `"Charges"` | the charges under every other variable of the index: the axial fugacity, the Cartan variables of the flavour groups (traceless for SU), the topological fugacities |
| `"Topological"` | the magnetic charge on every gauge node: the total flux for U and SU, its parity for SO (the magnetic ℤ₂), the class in ℤ₃ or ℤ₂ for E₆/ℤ₃ and E₇/ℤ₂, `None` for USp and the other exceptional groups |
| `"Sign"` | the sign of the sector: a magnetic fugacity fixed to −1 (the ℤ₂ of SO) and the numbers in the fugacities of the fields; the representations of O(N)⁻ give +1 |
| `"Fugacity"` | the whole fugacity of the bare monopole, as it enters the index |

Every term of a chiral with fugacity monomial z (the product of the axial, flavour and gauge fugacities of one weight), flux φ = ρ·m + b and R-charge R multiplies the fugacity of the monopole by z^(−|φ|/2) x^((1−R)|φ|/2). So under every abelian charge F the monopole has

```
q_F(m) = −½ Σ_chirals Σ_ρ F(ρ) |ρ(m)|
```

plus, for the gauge charges, the Chern–Simons contribution k·m (2k·m for USp), and the topological charges of the classical terms (Benini, Closset and Cremonesi; Imamura and Yokoyama).

- A sector that the index projects out, an odd flux of a Spin(N) node whose topological fugacity is 0, has `"Delta" -> Missing["AbsentSector"]` and `"Sign" -> 0`.
- The charges come from the same reading of the index as `GenerateFluxes`. For an index with `Chir` written by hand they are read from the fugacity computed by evaluating the index with the one-loop prefactors, with a warning.

### `GenerateFluxes`

```mathematica
GenerateFluxes[theory, x, ord]                    (* -> <|"fluxes", "DeltaSlope", "MaxFlux", "time"|> *)
GenerateFluxes[theory, x, ord, "MaxFlux" -> max]  (* The largest entry given by hand *)
```

The option `"MaxFlux"` is `Automatic` or a non-negative integer; any other value gives an `ERROR` (as for `TheoryClass` and `IndExpandSectors`).

`GenerateFluxes` gives **all** the fluxes whose bare monopole has R-charge Δ ≤ `ord`, in three steps:

1. **The smallest slope of Δ, `DeltaSlope`.** Δ is homogeneous of degree 1 in the gauge flux (with zero flavour fluxes), so Δ(m) ≥ DeltaSlope · ‖m‖, with ‖m‖ the largest absolute value of an entry of m. `DeltaSlope` is the minimum of Δ(m)/‖m‖: how much, at least, the R-charge of a bare monopole grows per unit of flux.
2. **The largest entry.** Flavour fluxes change Δ by at most B = Σ |c||b|, c the coefficients of Δ and b the flavour fluxes. The fluxes with Δ ≤ `ord` therefore have entries up to `MaxFlux = Floor[(ord + B)/DeltaSlope]`.
3. **The selection.** The fluxes with entries up to `MaxFlux` are generated, and those with Δ ≤ `ord` are kept: this is `SelectFluxesRcharge` applied to all these combinations, with the same code. `SelectFluxesRcharge` alone applies the selection to a list given by hand, and keeps nothing it was not given.

Taking the entries only up to `ord`, as `GenerateFluxesCombinations[theory, ord]` does, loses fluxes whenever `DeltaSlope` < 1. For example, in SQED with one flavour Δ(m) = |m|/2, so up to order 2 the fluxes m = ±3, ±4 also contribute.

**How `DeltaSlope` is computed, always exactly.**

- **The classical case:** the weights of the fundamental, antifundamental, bifundamental, adjoint, symmetric and antisymmetric of U, USp and SO with charges ±1, no SU(n) gauge node with n ≥ 3 and no exceptional gauge node.
  - The regions where Δ is linear are bounded by the hyperplanes m_i = 0 and m_i = ±m_j, whose edges are vectors with entries in {−1, 0, 1}.
  - `DeltaSlope` is therefore the minimum of Δ over the nonzero fluxes with entries in {−1, 0, 1}.
- **Every other case:** higher charges, spinors, Dynkin labels, explicit weights, SU(n) with n ≥ 3, exceptional groups.
  - Δ and ‖m‖ are invariant under the Weyl groups and under m → −m, so the slope is found in the product of the dominant Weyl chambers, with the largest entry equal to 1 at the first entry of some gauge node. For an exceptional node, whose labels have no order, every label in turn is set to 1.
  - There the vector part of Δ is linear and the matter part with R ≤ 1 is convex, so each node gives a linear program, solved exactly by `Minimize`. Chirals with R > 1 are concave and enter through binary variables.
  - The minimum may lie at a flux with larger entries. For example, with a hyper of charges (2, −1) the slope is 3/4, reached along (1, 2), while the fluxes with entries in {−1, 0, 1} would give 1.

**Theories where `DeltaSlope` ≤ 0.**

- **Without Chern–Simons levels** the theory is bad: infinitely many fluxes would contribute, and `GenerateFluxes` gives an error.
- **With Chern–Simons levels** the bare monopoles are not gauge invariant. Those with Δ ≤ 0 contribute only once they are dressed, at an order that grows with the flux and that Δ does not see. `GenerateFluxes` therefore asks for the largest entry with `"MaxFlux" -> max`, usually `"MaxFlux" -> ord`; `MaxFluxCheck` tests the choice (below).

**Speed.** Δ is computed for all the fluxes at once. The index is read once and every weight becomes a row of a matrix, so Δ = c · |W·m + b| is a single vectorised operation. An index containing `Chir` written by hand cannot be read this way: then Δ is computed with `MonopoleCharge`, and the slope from the fluxes with entries in {−1, 0, 1}, with a warning.

### Other functions

| Function | Use |
|---|---|
| `GenerateFluxesCombinations[theory, max]` | all the combinations of fluxes with entries bounded by `max`, one inequivalent flux per Weyl orbit on each node (also `[GList, rankList, max]`) |
| `GenerateFlux[G, n, max]` | the inequivalent fluxes of one group of rank `n`, with entries bounded by `max` |
| `Mult[G, M]` | the multiplicity \|W(G)\|/\|W(H)\| of the flux `M`, H the subgroup it leaves unbroken |
| `WeylU[n]`, `WeylUSp[n]`, `WeylSOeven[n]` | the order of the Weyl group of U(n) and SU(n); of USp(2n) and SO(2n+1); of SO(2n) |
| `SelectFluxesRcharge[theory, x, fluxes, ord]` | keeps the fluxes of a given list with Δ ≤ `ord`: `<\|"time", "selectedFluxes"\|>` |
| `MaxFluxCheck[theory, x, ord, maxFlux]` | checks `"MaxFlux" -> maxFlux` for a Chern–Simons theory: it expands the next shell of fluxes (largest entry `maxFlux` + 1, Δ ≤ `ord`) and gives `<\|"checked", "contributingFluxes", "time"\|>`, the number of fluxes of the shell and those contributing up to x^`ord`; with none, `maxFlux` is enough |
| `CSMunitDressTest[flux, CSlevels]` | Σₐ kₐ Tr mₐ (below) |
| `SelectFluxesCSMunitDress[theory, fluxes]` | keeps the fluxes passing `CSMunitDressTest`: `<\|"time", "selectedFluxes"\|>` |
| `TheoryClass[theory, x]` | classifies the theory (below) |

**The CSM dressing test.** `CSMunitDressTest[flux, CSlevels] = Σₐ kₐ Tr mₐ` is the charge of the bare monopole under the overall U(1) of a unitary quiver, which acts with charge 1 on the fundamental of every node.

- If the quiver has no flavours, every bifundamental and adjoint is neutral under that U(1), so no dressing can screen this charge, and it must vanish.
- The test is meant for unitary Chern–Simons-matter quivers without flavours. `SelectFluxesCSMunitDress` checks that every gauge group is U and every field is neutral under the overall U(1), and gives an error otherwise.
- USp and SO nodes have no analogous linear condition, because they have no U(1) centre.

**`TheoryClass[theory, x]`** gives `<|"Class", "DeltaMin", "Flux", "BadNodes", "UglyNodes", "DeltaSlope"|>`.

- **DeltaMin, Flux.** The smallest R-charge of a gauge-invariant monopole operator of nonzero flux, and a flux realising it.
- **Class.** `"bad"` if DeltaMin < ½, `"ugly"` if DeltaMin = ½, `"good"` otherwise (for 𝒩=4 these are the usual conditions Δ ≤ 0, Δ = ½ and Δ ≥ 1).
- **BadNodes, UglyNodes.** The gauge nodes where a flux on that node alone gives an R-charge < ½, or = ½.
- **DeltaSlope.** The smallest slope of Δ, as in `GenerateFluxes`.

The class is a property of the theory, not of a sector of its background symmetries: `TheoryClass` sets the background fluxes of the index to 0 (the flavour fluxes of the factors and the topological fluxes `Mw` of `ClassicalTerm`). An index with T-links is not classified, because the reading of the index does not see the links: every key is `Missing["TLinks"]`, with a warning.

Only the flux sectors that the index keeps count. A topological fugacity 0 projects out the sectors of odd total flux of a Spin(N) node (θ = 0 in the quiver matrices), and those of nonzero class of E₆/ℤ₃ and E₇/ℤ₂ with w = 0: their monopoles do not exist. A probe flux of such a sector is replaced by its smallest multiple whose sector is kept, twice it for Spin(N). For example, SO(3) with a half-hypermultiplet in the vector of SO(3) times the fundamental of USp(4) has DeltaMin = 1 at the flux 1, and Spin(3) with the same matter DeltaMin = 2 at the flux 2.

For an index with `Chir` written by hand the background fluxes cannot be removed and the monopoles cannot be dressed: its bare monopoles are classified as the index gives them, with a warning.

How DeltaMin is computed depends on whether the bare monopoles are gauge invariant.

- **Bare monopoles gauge invariant** (no Chern–Simons levels, no gauge charge induced by a chiral matter content). DeltaMin is the smallest Δ, exact: the minimum `d` over the probe fluxes (the fluxes with entries in {−1, 0, 1}, or the multiples above) bounds it from above, and the minimum is taken over the fluxes with entries up to `d/DeltaSlope`. With `DeltaSlope` ≤ 0 the theory is bad.
- **Bare monopoles with gauge charges q.** The gauge-invariant operators of the sector of a flux m multiply the bare monopole by chirals that are massless in its background (the zero modes, ρ(m) + b = 0) whose weights cancel q. The R-charge of the sector is Δ(m) plus the smallest R-charge of such a product, found by integer linear programming; a sector where no product cancels q has no gauge-invariant chiral operator. Weight zero is necessary for invariance under the group left unbroken by the flux, so this R-charge is a lower bound, exact when the flux breaks the gauge group to its maximal torus. For example, in the quiver U(1) − U(2)₃ − U(2)₋₃ − U(1) no product of the massless fields cancels the charges of a flux on one U(2) node alone, so those nodes are not ugly, and the theory is good, with DeltaMin = 1 on the U(1) nodes.
- **How far the fluxes go.** In the second case DeltaMin is the minimum over the fluxes with entries up to a largest entry, which is exact when the dressed R-charge has a lower bound growing linearly with the flux:
  - Δ itself, when its slope is positive, since the dressing can only increase it;
  - for classical weights and a matter content that induces no gauge charge (as the 𝒩=4 Chern–Simons-matter theories with U, USp and SO nodes), Δ(m) plus a lower bound of the cost of the dressing, when its slope, computed exactly on the fluxes with entries in {−1, 0, 1}, is positive. Two bounds are used: γ_m ‖q‖₁, γ_m the smallest R/‖ρ‖₁ of the zero modes of m; and Σₐ πₐ ‖qₐ‖₁, with prices πₐ ≥ 0 of the gauge nodes such that Σₐ πₐ ‖ρₐ‖₁ ≤ R for every chiral, found by linear programming.

  Otherwise the fluxes go up to the option `"MaxFlux"` (default 2), with a warning: the class is then likely right, but not certified. An integer `"MaxFlux"` is always used as it is. The bounds are functions of every flux, so they are computed on the probe fluxes of every sector, also of those that the index projects out.

## Expanding the index

### One sector and the sum over the sectors

```mathematica
SingleFluxIndExpand[theory, x, flux, ord]       (* -> <|"time", "indExp", "warnings"|> *)
IndExpand[theory, x, fluxes, ord, maxtime]      (* -> <|"time", "indExp", "contributingFluxes"|> *)
```

- **`SingleFluxIndExpand`** expands the index in one flux sector up to `x^ord` and takes the gauge residues: the constant term in the gauge Cartans, after `z[1]…z[n] = 1` for SU(n), and the Weyl character formula for the exceptional groups. The multiplicity `Mult` is not included. Options: `"Print" -> True` prints the progress (default `False`); `"PrintWarnings" -> False` does not print the warnings (default `True`), which are returned under `"warnings"` in any case.
- **`IndExpand`** sums the sectors of `fluxes`, each weighted by `Mult`, in parallel on the subkernels of Mathematica (their number depends on the licence; loading SCIndex3d launches them). A sector longer than `maxtime` seconds is set to zero, with a message. `"contributingFluxes"` lists the sectors that are not zero.
- **Saving.** With the option `"Save" -> <|"Folder" -> folder, "FileName" -> name|>` (default `None`, nothing is saved), the folder is created if it does not exist, and after every contributing sector the list of the results `{time, flux, expansion}` is written with `Put[allResults, folder <> "/" <> name <> ".m"]`. A relative folder is taken from the directory of the session, `Directory[]`, and a leading `~` is the home directory; the parallel kernels write the file one at a time. `IndExpandLoad[<|"Folder" -> folder, "FileName" -> name|>, x, ord]` (or `IndExpandLoad[path, x, ord]`) reads the file back as the association of `IndExpand`, for instance after an interrupted run.
- **Stopping.** `GlobalAbort[]` aborts the computation on every kernel.

Both functions check the theory and the shape of the fluxes before computing, and stop with a message if something is wrong.

### How far the expansion goes

- **Order of the expansion.** In a flux sector whose integrand, without the q-Pochhammer symbols, starts at x^Δ₀, `SingleFluxIndExpand` expands the q-Pochhammer symbols up to x^(ord − Δ₀), so that the sector is exact up to x^ord. With Δ₀ < 0 (Chern–Simons theories, S-folds with flavours) they go beyond x^ord; with Δ₀ > 0, the dimension of the bare monopole, they stop at the order that the sector needs above it.
  - Δ₀ is the sum of the lowest powers of the factors of the integrand. It is used as it is when the q-Pochhammer symbols are factors of the integrand and the other factors are polynomials in powers of x, as all the blocks of the package are.
  - For an index with other factors (a denominator in x written by hand) only Δ₀ < 0 is used, and the q-Pochhammer symbols are expanded at least up to x^ord.
- **Rational R-charges.** Before expanding, `SingleFluxIndExpand` rescales x so that every power is an integer (by the least common multiple of the denominators of the exponents), so R-charges such as 1/3 are expanded as ordinary power series. A chiral of R-charge > 2 lowers the leading power of its sector, which is taken into account; a chiral of R-charge < 0 makes the expansion in x invalid, and gives a `WARNING`.
- **Order of the T-links.** `SingleFluxIndExpand` checks that every T-link of the index is expanded up to the order its flux sector needs, and gives a `WARNING` otherwise ([T-links](#t-links)). `IndExpand` prints each warning once, with the number of flux sectors.

### Hilbert series

```mathematica
HSLimit[ind, {x, t}, {h, c}, branch, ord]                         (* -> a series in h or in c *)
HSLimit[ind, {x, t}, {h, c}, branch, ord, "AxialPower" -> p]
```

`ind` is the association of `IndExpand`, or its expansion `ind["indExp"]`. The limit replaces x → (h c)^(1/2) and t → (h/c)^p, or t → (c/h)^p for the branches with t inverted, keeps the h⁰ or c⁰ term and expands it in the other variable:

| `branch` | t → | kept term | series in | use |
|---|---|---|---|---|
| `"HB"` | (h/c)^p | c⁰ | h | Higgs branch, hypermultiplets with t, adjoint chirals with t⁻² (the default charges) |
| `"CB"` | (h/c)^p | h⁰ | c | Coulomb branch, same charges |
| `"m_HB"` | (c/h)^p | c⁰ | h | Higgs branch of an index with t inverted (hypermultiplets with t⁻¹, as in the mirror) |
| `"m_CB"` | (c/h)^p | h⁰ | c | Coulomb branch of the same index |
| `"CSM_A"` | (c/h)^p | c⁰ | h | 𝒩=4 Chern–Simons-matter theory: the branch of the twisted hypers (axial charge −1) |
| `"CSM_B"` | (c/h)^p | h⁰ | c | the branch of the hypers (axial charge +1) |

- **Order.** A term x^n t^m of the index survives only with total power n in h and c, so the series in h or c is exact up to the order of the index: if the index is known to a smaller order than `ord`, the series stops there, with a warning.
- **`"AxialPower"`.** The power p, default 1/4: then the scalar of a hypermultiplet, x^(1/2) t, gives h^(1/2). Use p = 1/2 for an index whose hypermultiplets carry t^(1/2).
- **`"CSM_A"` and `"CSM_B"`** are the same limits as `"m_HB"` and `"m_CB"`, under the names used for Chern–Simons-matter theories: `HSLimit[ind, {x, t}, {a, b}, "CSM_A", ord]`.
- **Checks.** x, t, h, c are checked as in the other functions: symbols with no value, each in one role. Negative powers of the variable set to zero (a wrong axial charge, branch or power, or a free sector) give a warning, and only its zeroth power is kept.

### T-links

A T-link is the theory T[SU(N)], or T[U(N)], inserted in the index between two rank-N nodes, as in the S-fold theories (Garozzo, Lo Monaco, Mekareeya and Sacchi):

```mathematica
TSUNint[f, y, Mf, My, t, x, ord, parallelBool]      (* -> <|"time", "indExp", "contributingFluxes"|> *)
TUNint[f, y, Mf, My, t, x, ord, parallelBool]
TUNbarint[f, y, Mf, My, t, x, ord, parallelBool]
```

- **The link.** `TSUNint` is the index of T[SU(N)], the quiver U(1) − U(2) − … − U(N−1) − [SU(N)], summed over its internal fluxes and integrated over its gauge group. N is the length of `Mf`.
- **Its two symmetries.**
  - `f` and `Mf`: the Cartan variable (Cartans `f[1]`…`f[N]`) and the flux of the SU(N) of the flavour node, which acts on the Higgs branch of the link;
  - `y` and `My`: the Cartan variable and the flux of the SU(N) that acts on its Coulomb branch. The gauge node U(a) has topological fugacity y[a]/y[a+1] and topological background flux My_a − My_(a+1).
  - `Mf` and `My` must have the same length N. `y` may be given inverted, e.g. `z2^(-1)`, which stands for the Cartans `1/z2[i]`.
- **Charges.** Inside the link the hypermultiplets carry t⁻¹ and the adjoint chirals t², with the R-charges of 𝒩=4.
- **T[U(N)].** `TUNint` multiplies T[SU(N)] by the mixed term (∏ᵢ fᵢ)^(My_N) y_N^(Σᵢ Mfᵢ); `TUNbarint`, the conjugate link, by its inverse.
- **The internal fluxes** are those whose bare monopole has R-charge ≤ `ord`, the background flux `Mf` included: with background fluxes their entries can exceed `ord`, and they are all kept. The option `"MaxFlux" -> max` sums instead all the combinations with entries up to `max`. `"contributingFluxes"` lists the internal fluxes whose sector is not zero, for a check.
- **`ord` and `parallelBool`.** The link is expanded up to x^`ord`. With `parallelBool = True` its internal sectors are expanded in parallel; inside an index expanded by `IndExpand`, which is already parallel, use `False`.

**In an index.** The link enters with `Normal[…["indExp"]]`, and its order is set from outside the expansion. In a flux sector a term of the integrand is x^a (the rest, a ≥ Δ_rest) times x^b (the link), so the link is needed up to x^(ord − Δ_rest), more than `ord` when Δ_rest, the R-charge of the bare monopole without the links, is negative. `TLinkOrder[theory, x, ord]` gives this order as a function of the gauge fluxes:

```mathematica
index[gaugeFluxes_List] := PowerExpand[( ... *
  Normal[TUNint[z1, z2^(-1), gaugeFluxes[[1]], -gaugeFluxes[[2]], t, x, linkOrder[gaugeFluxes], False]["indExp"]])];
theorySfold = <|"Index" -> index, ...|>;
linkOrder = TLinkOrder[theorySfold, x, ord];      (* ord, or ord - Delta_rest where Delta_rest < 0 *)
```

The reading of the index does not see the links, so `linkOrder` may be defined after the theory; on fluxes that are not numbers it gives `ord`. The links are non-Lagrangian, so the selection of the fluxes does not see them ([Notes](#notes)).

## Quiver matrices

A quiver is given by two matrices: `Quiver`, the nodes and their links, and `Charges`, the charges of every link (optional). `QuiverPlot` draws them, `QuiverIndex` gives their theory, `QuiverBuild` gives them from an index, and `QuiverEditor` draws them with the mouse.

### The matrix `Quiver`

`Quiver` is an `n × (n+8)` matrix, one row per node:

| Columns | Content |
|---|---|
| `1 … n` | adjacency `A` |
| `n+1` | signed rank: `> 0` gauge node, `< 0` flavour node |
| `n+2` | Chern–Simons level |
| `n+3` | θ, the global form of an so(N), E₆ or E₇ gauge node |
| `n+4 … n+8` | group type, one-hot over `{U, SU, SO, Sp, E}`, E being an exceptional group |

For example, U(1)₁ − U(2)₋₂ − [3] is the 3 × 11 matrix

```
                 A            rank  CS  θ      U SU SO Sp  E
node 1     | 0  1  0 |      |  1 |  1 | 0 |  | 1  0  0  0  0 |
node 2     | 1  0  1 |      |  2 | -2 | 0 |  | 1  0  0  0  0 |
node 3     | 0  1  0 |      | -3 |  0 | 0 |  | 1  0  0  0  0 |

Quiver = {{0,1,0, 1, 1,0, 1,0,0,0,0},
          {1,0,1, 2,-2,0, 1,0,0,0,0},
          {0,1,0,-3, 0,0, 1,0,0,0,0}};
```

(The gauge nodes have no adjoint chiral: with a Chern–Simons level it is massive, see [Notes](#notes).)

**Adjacency.** Entries are non-negative integers or halves, counted in units of links.

- **Off the diagonal**, `A[[i,j]]` counts the fields from `i` to `j`.
  - A symmetric pair of entries is non-chiral: 1 is a hypermultiplet, 1/2 a half-hypermultiplet, 3/2 one and a half. A half-hypermultiplet needs one node real and the other pseudoreal: SO, G₂, F₄ or E₈ with Sp, SU(2) or E₇.
  - An asymmetric pair is chiral: `A[[i,j]]` chirals i → j and `A[[j,i]]` chirals j → i.
- **On the diagonal**, 1/2 is an adjoint chiral (the one of the 𝒩=4 vector multiplet) and 1 an adjoint hypermultiplet, which is two chirals.
- A link between two flavour nodes, or an adjoint of a flavour node, is a gauge singlet: a legitimate field, drawn like any other.

**Signed rank.** It is the only gauge/flavour flag: > 0 for a gauge node (a circle), < 0 for a flavour node (a square). Its absolute value is:

| Type | Rank | Group |
|---|---|---|
| U, SU | N | U(N), SU(N) |
| SO | N | so(N), with the global form θ |
| Sp | n | Sp(n) = USp(2n) |
| E | 2, 4, 6, 7, 8 | G₂, F₄, E₆, E₇, E₈ (any other rank is an error) |

**Chern–Simons level.** It may be symbolic; a value not identically zero is shown as a subscript. It is ignored on flavour nodes.

**Group type.** It is one-hot: five columns with a single 1 select the entry of `{U, SU, SO, Sp, E}`, and all zero means U. (A single column with a code would invent an order between the groups.)

**Links of exceptional nodes.** A link to an exceptional node is in its smallest representation, the 7, 26, 27, 56 or 248, which is real for G₂, F₄ and E₈, pseudoreal for E₇ and complex for E₆; at the head of a link E₆ has `"Fbar"`, as U and SU.

**Earlier format.** Before the exceptional groups the matrices had `n+7` columns. A matrix of that format is refused with a message: append a 0 to every row.

### θ: the global form

θ matters only on a gauge node of type SO, or E of rank 6 or 7. On every other node it should be 0: there `QuiverCheck` warns (`theta`, or `fdec` on a flavour node) and the value is ignored, except on a gauge G₂, F₄ or E₈ node, where `QuiverIndex` refuses it.

**E₆ and E₇.** θ = 0 is the simply connected group, θ = 1 its quotient by the centre, E₆/ℤ₃ or E₇/ℤ₂. The quotient has the magnetic ℤ₃ or ℤ₂, with fugacity `w[a]`; it admits only adjoints (the 27 and the 56 are not representations of the quotient) and a Chern–Simons level that is a multiple of 3 or 2 ([The exceptional groups](#the-exceptional-groups)).

#### Global forms of so(N)

An so(N) gauge node carries two independent ℤ₂ labels:

- **ζ, the magnetic ℤ₂.** π₁(SO(N)) = ℤ₂, and ζ = ±1 is the sign of the sectors of odd total flux. Gauging it gives Spin(N).
- **χ, charge conjugation.** It is the element of O(N) with determinant −1, and gauging it gives O(N). It exists for every N (for so(2n+1) it can be taken central) and acts on the gauge invariants, so χ = −1 is meaningful for every N.

Each label is fixed to +1 or −1, gauged, or "generic": its fugacity is kept as a variable, which is not the same as fixing it to +1. θ indexes the pairs:

| θ | form | ζ | χ |
|---|---|---|---|
| 0 | Spin(N) | gauged | +1 |
| 1, 2, 3, 4 | SO(N) | +1, −1, +1, −1 | +1, +1, −1, −1 |
| 5, 6 | O(N) | +1, −1 | gauged |
| 7, 8 | SO(N) | +1, −1 | generic |
| 9, 10 | SO(N) | generic | +1, −1 |
| 11 | SO(N) | generic | generic |
| 12 | O(N) | generic | gauged |

In the index ζ is the topological fugacity of the node: `w[a]` when generic, ±1 when fixed, 0 when gauged. χ = −1 gives the groups `"SOeven[\[Chi]=-1]"` and `"SOodd[\[Chi]=-1]"`, the twisted sector ([The twisted sector of O(N)](#the-twisted-sector-of-on)); an out-of-range θ counts as 9, with the warning `theta`. `QuiverPlot` writes the form in a caption next to the node.

**χ gauged or generic.** Such a node (θ = 5, 6, 7, 8, 11, 12) combines the sectors χ = +1 and χ = −1, which are two theories: `QuiverIndex` refuses it with an `ERROR` that names them. The index is the combination of the indices of the sectors: the average for χ gauged, (1 + χ)/2 I₊ + (1 − χ)/2 I₋ for χ generic.

- **`QuiverIndexOrthogonalSectors[{Quiver, Charges}]`** gives the sectors as a list of `{weight, theory}`, one per combination of the sectors of these nodes (2ᵏ for k nodes). Each node takes the θ of χ = +1 and of χ = −1 with the same ζ (1 and 3, 2 and 4, or 9 and 10). The weight is ½ for χ gauged, (1 ± χ[i])/2 for χ generic, χ[i] being the fugacity of the charge conjugation of the node in row i (option `"ChiFugacity"`, default `χ`); the other options are those of `QuiverIndex`.
- **`IndExpandSectors[sectors, x, ord, maxtime]`** gives the index of the quiver: the sum of the weights times the indices of the sectors, each expanded by `IndExpand` on the fluxes of `GenerateFluxes` (option `"MaxFlux"`, passed to `GenerateFluxes`, for a Chern–Simons-matter theory).

```mathematica
sectors = QuiverIndexOrthogonalSectors[quiverO3];      (* {{1/2, theory of chi = +1}, {1/2, theory of chi = -1}} *)
IndExpandSectors[sectors, x, 2, 3600]                  (* the index of O(3) *)
```

### The matrix `Charges`

The charges are per link, not per pair of nodes, because the three fields of `A[[i,j]] = 3` may carry different charges. They go in a second matrix, `Charges`, of size `E × (4+q)`, with one row `{tail, head, w, R, a1, …}` per link:

- `tail`, `head`: the two nodes (equal for an adjoint);
- `w`: 1, or 1/2 for a half link (a half-hypermultiplet or an adjoint chiral);
- `R`: the R-charge;
- `a1`: the axial charge, the power of the axial fugacity t in the index; further columns `a2, …` (other U(1) charges) are printed by `QuiverPlot` and ignored by `QuiverIndex`.

Row `e` belongs to link `e` of `QuiverEdgeList[Quiver]`, the canonical order: i = 1..n, j = i..n, and inside a pair the i → j links before the j → i ones. The order counts links and does not depend on the notation, so one `Charges` serves both drawings.

**Without `Charges`**, an adjoint chiral gets R = 1 and axial charge −2, and every other link R = 1/2 and axial charge +1: the charges of 𝒩=4.

**Reading the matrices:**

| Function | Gives |
|---|---|
| `QuiverEdgeList[Quiver]` | the canonical list of the links, one `{tail, head, dir, halfQ}` each: `dir` is 0 for a hypermultiplet and on the diagonal, +1 and −1 for the chirals i → j and j → i of a pair; `halfQ` marks a half link |
| `QuiverCharges[Charges]` | `<\|"E", "q", "Tail", "Head", "Weight", "R", "Axial"\|>`: the number of links, the number of charge columns after R, and the columns; `"Axial"` holds all the columns `a1, …` |
| `QuiverChargeCheck[Quiver, Charges]` | whether `Charges` fits `Quiver`: `<\|"OK", "Reason", "Mismatches", "Links"\|>`, the rows whose tail, head or weight differ from those of the canonical link; with a different number of rows, `<\|"OK" -> False, "Reason" -> "link count", "Expected", "Given", "Links"\|>` |
| `QuiverData[Quiver]` | `<\|"n", "A", "Rank", "Gauge", "CS", "Theta", "Type"\|>`, the columns of `Quiver`, without checks |
| `QuiverCheck[Quiver]` | the checks of the matrix ([Drawing a quiver](#drawing-a-quiver)) |

### From the matrices to the index: `QuiverIndex`

`QuiverIndex[{Quiver, Charges}]`, or `QuiverIndex[Quiver]` with the default charges, gives the theory `<|"Index", "Groups", "Ranks", "Cartans", "CS", "Fugacities"|>`.

- **Fields.** An adjoint is `ChirRep` (w = 1/2) or `HyperRep` of `"Adj"`; a symmetric pair is `HyperRep` or `HalfHyperRep` of F × Fbar (F when the second group is real or pseudoreal); a chiral is `ChirRep` of F × Fbar (or F). Flavour nodes have zero background flux.
- **Charges.** The rows of `Charges` are read in order, row e for link e of `QuiverEdgeList[Quiver]`. A row whose tail, head or weight is not the one of its link, as `QuiverChargeCheck` finds, gives a `WARNING`: its charges go to that link all the same.
- **Topological fugacities.** A gauge U node has `w[a]`, an so(N) node the ζ of its θ, an E₆/ℤ₃ or E₇/ℤ₂ node `w[a]`; SU, Sp and the other exceptional nodes have no topological symmetry, and their entry is `None`.
- **Refused.** `QuiverIndex` refuses, with an `ERROR`: a gauge so(N) node with χ gauged or generic (above); a half link that is not a half-hypermultiplet (the fundamentals of its two nodes must have opposite reality: Sp, SU(2) or E₇ with SO, G₂, F₄ or E₈), and an asymmetric half entry; a link on a gauge E₆/ℤ₃ or E₇/ℤ₂, or a Chern–Simons level of these nodes that is not a multiple of 3 or 2; a θ other than 0 on a gauge exceptional node, except θ = 1 on E₆ and E₇.
- **Names of the variables.** They are options:

  | Option | Default | Value |
  |---|---|---|
  | `"RFugacity"` | `x` | a symbol |
  | `"AxialFugacity"` | `t` | a symbol |
  | `"TopologicalFugacity"` | `w` | a symbol `w` (giving `w[a]` for the gauge node `a`), or a list with one fugacity per gauge node |
  | `"GaugeCartans"` | `z1, z2, …` | a list with one variable per gauge node, or a prefix string (`"u"` gives `u1, u2, …`) |
  | `"FlavourCartans"` | `fk` | a list with one variable per flavour node (in the order of the rows of `Quiver`), or a prefix string; `k` is the first gauge node the flavour node is attached to, and a `b` is appended when two flavour nodes would get the same name |

  For instance `QuiverIndex[matrices, "RFugacity" -> q, "GaugeCartans" -> "u"]` writes the index in `q` with Cartans `u1, u2, …`, to be expanded with `IndExpand[theory, q, fluxes, ord, maxtime]`.

### From the index to the matrices: `QuiverBuild`

`QuiverBuild[theory]` (or `QuiverBuild[index]`) gives the matrices `{Quiver, Charges}` of an index function.

- The gauge nodes are those of the `Vec` calls, ordered as the flux list; the other Cartan variables are flavour nodes.
- The axial charges are read from the axial fugacity of the theory (option `"AxialFugacity"`, default `t`).
- A `HalfHyperRep` in a pseudoreal F × F (USp, SU(2) or E₇ with SO, G₂, F₄ or E₈) is a half link.
- The matrices hold only links between two nodes, with charges ±1, in the representations F, Fbar and Adj. For any other field `QuiverBuild` prints an `ERROR` and returns `$Failed`, without building a matrix. Such fields are:
  - fields charged under more than two nodes (trivalent links and beyond);
  - charges `{"Q", q}` with |q| ≠ 1;
  - fields in other representations: symmetric, antisymmetric, Dynkin labels, explicit weights.

  All of them are allowed in an index written by hand.

## Drawing a quiver

```mathematica
QuiverPlot[Quiver]
QuiverPlot[Quiver, "Charges" -> Charges, "Notation" -> "N=2"]
```

| Option | Default | Meaning |
|---|---|---|
| `"Notation"` | `"N=4"` | `"N=4"` (a hyper is a line) or `"N=2"` (a hyper is two arrows, adjoints are loops) |
| `"Charges"` | `None` | the matrix `Charges`, whose columns `R, a1, …` are printed beside the links (rows whose tail, head or weight are not those of their links give the message `chgends`); or a list of labels, one per link |
| `"ChargeColumns"` | `All` | which of the columns `R, a1, …` are printed: `All`, or their positions, e.g. `{2}` for the axial charge alone |
| `"ChargeStyle"`, `"LinkStyle"` | `Automatic` | the style of the labels and of the links: a directive, or a parenthesized function of the charge row, e.g. `(If[#[[2]] > 0, Blue, Red] &)` |
| `"AdjointStyle"`, `"AdjointChargeStyle"` | `Automatic` | the same for the self-loops alone: `Automatic` inherits, `None` strips |
| `"FormLabels"` | `True` | the captions of the global forms of so(N) |
| `"HalfHyperLabel"` | `"1/2"` | the tag of a half link |
| `"Coordinates"` | `Automatic` | one `{x, y}` per node, in plot units |
| `"NodeRadius"` | `Automatic` (0.56) | the radius of a node, in plot units |
| `"Scale"` | `47` | pixels per plot unit |
| `"Separation"` | `2.0` | the distance between linked nodes, in plot units (at least 2.5 radii) |
| `"EdgeGap"` | `0.16` | the gap between parallel strokes, in plot units |
| `"MaxParallel"` | `3` | the most parallel strokes drawn before a bundle collapses |
| `"ArrowSize"` | `0.18` | the size of the arrowheads, in plot units |
| `"ChargeOffset"` | `0.14` | the distance of the charge labels from their link, in plot units |
| `"FontSize"` | `13` | the size of the labels |
| `ImageSize` | `Automatic` | overrides the size fixed by `"Scale"` |

**Notation.** The same matrix draws two ways.

- **𝒩=4.** A hyper is one plain line and a half-hyper half a line, tagged 1/2. The adjoint hypers of a node are one loop, with their number beside it. A lone adjoint chiral is not drawn: in 𝒩=4 language it belongs to the vector multiplet.
- **𝒩=2.** A hyper is two arrows in opposite directions and a half-hyper one arrow, tagged 1/2. The adjoint hypers are a pair of nested ovals running opposite ways; the adjoint chiral is an arrowed circle hanging from another side of the node.
- **Chiral quivers.** A chiral quiver (A not symmetric) has no 𝒩=4 reading: `"N=4"` on one gives `QuiverPlot::chiral4`, and the chiral pairs are drawn with arrows.
- **Crowding.** A bundle wider than `"MaxParallel"` strokes collapses into one line labelled with its multiplicity. In 𝒩=2 a hyper is two strokes, so a pair collapses at half as many links.

**Size.**

- `"NodeRadius"` is fixed: a long label shrinks its own font instead of growing the circle.
- `"Scale"` fixes `ImageSize` from the extent of the drawing, so a node has the same size in a 2-node and a 20-node quiver.
- `"ArrowSize"` is in plot units, so arrows do not change with the size of the quiver.
- `GraphicsColumn` and `GraphicsRow` rescale their contents; stack pictures with `Column` and `Row`.

**Layout.** The coordinates are chosen by the first shape that applies:

1. **A chain of gauge nodes.** They lie on a horizontal line, and each flavour node sits above its gauge node.
2. **An open chain.** It is drawn on a straight line.
3. **A tree.** The longest path is horizontal and the legs perpendicular, as in the usual D-, E- and star-shaped quivers.
4. **One cycle.** The nodes form a regular polygon of side `"Separation"`, with anything hanging from a ring node pushed outwards.
5. **Anything else.** A force-directed layout is used.

`"Coordinates" -> {{x1, y1}, …}` overrides the layout. Self-loops and captions go straight down when there is room, otherwise into the widest free gap, scanned clockwise from the outward direction. A caption whose side is taken by a loop goes past the loop.

**Charge labels.**

- **Placement.** Every pair of linked nodes has one label, at the middle of the link, beside the bundle, on the side away from the centre of the quiver. With several links between the same two nodes the label is a column with one row per link, in the order in which the links are drawn (from top to bottom, from left to right for a vertical link); the row of a chiral starts with an arrow in its direction, so each row belongs to one arrow. Rationals print flat, so `1/2` is one line high.
- **Styles.** A style is a directive or a function of the charge row `{R, a1, …}`. The function needs parentheses, because `&` binds more loosely than `->`: `"ChargeStyle" -> (If[#[[2]] > 0, Blue, Red] &)`. Without them `QuiverPlot::optfn` explains the problem.

**Validation.** `QuiverCheck[Quiver]` prints and returns `<|"OK", "Drawable", "Fatal", "Warnings"|>`; with `"Messages" -> False` it only returns them. `QuiverPlot` runs the same checks. A matrix that is not `n × (n+8)` gives the message `badmat`, or `oldmat` when it has the `n+7` columns of the earlier format.

- **Fatal (`QuiverPlot` returns `$Failed`).**
  - `adjneg`: an adjacency entry is not a non-negative integer or half.
  - `rank0`: a rank is zero or not an integer.
  - `excrank`: an exceptional node whose rank is not 2, 4, 6, 7 or 8.
- **Warnings (drawn all the same).**
  - `fdec`: a Chern–Simons level or θ on a flavour node, which is ignored.
  - `theta`: θ on a node that is neither so(N) nor E₆ or E₇, or out of its range (0…12 for so(N), 0 or 1 for E₆ and E₇).
  - `onehot`: the type block does not hold a single 1.
  - `isol`: a flavour node with no link.
  - `halfpair`: a half link between two nodes whose fundamentals do not make a pseudoreal F × F. `QuiverIndex` refuses it.
  - `halfchiral`: an asymmetric half entry, half a chiral. `QuiverIndex` refuses it.
  - `quotient`: a gauge E₆/ℤ₃ or E₇/ℤ₂ (θ = 1) with a link, or with a Chern–Simons level that is not a multiple of 3 or 2. `QuiverIndex` refuses it.

**Output.** `QuiverPlot` returns a plain `Graphics`:

```mathematica
Export["quiver.pdf", QuiverPlot[Quiver]]
Show[QuiverPlot[Quiver], PlotLabel -> "T[SU(3)]"]
Column[QuiverPlot /@ {M1, M2, M3}]
```

## Drawing a quiver with the mouse

`QuiverEditor[var]` opens a panel that keeps `var = {Quiver, Charges}` up to date; if `var` already holds two such matrices, the panel starts from that quiver. `QuiverIndex[var]` is the theory of the drawn quiver. QuiverEditor.wl must be loaded after SCIndex3d.wl; QuiverPlot.wl is needed for the button Tidy.

- **Select.** A click on a node selects it, and you can then edit gauge/flavour, group, rank, Chern–Simons level and, for a gauge SO node, the global form. Dragging a node moves it. A click on a link selects the link.
- **Gauge node, Flavour node.** A click on empty space adds a node.
- **Groups.** The menus of the groups hold U, SU, SO, Sp and the exceptional groups G₂, F₄, E₆, E₇, E₈. The rank of an exceptional group is fixed by the group, and a gauge E₆ or E₇ node has the choice of its global form, the group or its quotient by the centre.
- **Hyper, Half-hyper, Chiral.** A drag from a node to another adds a link; a chiral goes from the first node to the second. A click on a node adds an adjoint: a chiral in Chiral mode, a hyper in Hyper mode.
- **Delete.** A click removes a node, one unit of a link, or one unit of an adjoint.
- **Colours.** The links can be coloured by their axial charge (one colour each for positive, negative and zero) or by their R-charge (a blend from R = 0 to R = 2). *Adjoints with the opposite sign* colours the adjoints by the opposite sign of their axial charge, and *coloured charges* writes the labels of the charges in the colour of their link (in black when it is off), as the options `"AdjointStyle"` and `"ChargeStyle"` of `QuiverPlot` do.
- **Buttons.** View switches between the 𝒩=4 and 𝒩=2 drawings. Tidy places the nodes with the layout of `QuiverPlot`, with links of equal length. Fit and Undo/Redo are also available.
- **Below the canvas.** The theory is classified as good, ugly or bad with `TheoryClass` (bad gauge nodes in red, within a time limit of 3 seconds). The R and axial charges of the links are edited in a table; hovering over a row highlights the link, a click selects it.
- **Refused changes.** Changes the index cannot compute are refused with a message: a half-hyper other than Sp, SU(2) or E₇ times SO, G₂, F₄ or E₈, a gauge SO(1), a link on a gauge E₆/ℤ₃ or E₇/ℤ₂, a Chern–Simons level of these nodes that is not a multiple of 3 or 2.

## Function reference

Every function has a usage message: `?IndExpand`. Options are given with their defaults.

**SCIndex3d.wl: the index**

| Function | Gives |
|---|---|
| `Vec[G, n, z, M, x]` | the vector multiplet of a gauge node |
| `ClassicalTerm[G, n, z, M, w, Mw, k]` | the classical term of a gauge node |
| `Rep[G, n, z, M, rep]` | one factor of a field, read by the three functions below |
| `ChirRep[{Rep[…], …}, u, R, x]` | a chiral multiplet |
| `HyperRep[{Rep[…], …}, u, R, x]` | a hypermultiplet |
| `HalfHyperRep[{Rep[…], …}, u, R, x]` | a half-hypermultiplet |
| `Chir[z, M, R, x]` | one chiral of fugacity `z` and flux `M` |
| `RepWeights[G, n, rep]` | the weights of a representation |
| `RFundN4`, `RAdjN4` | 1/2 and 1, the R-charges of 𝒩=4 |

**SCIndex3d.wl: fluxes and monopoles**

| Function | Gives |
|---|---|
| `GenerateFlux[G, n, max]` | the inequivalent fluxes of one group |
| `GenerateFluxesCombinations[theory, max]`, `[GList, rankList, max]` | all their combinations over the gauge nodes |
| `Mult[G, M]` | the multiplicity of a flux sector |
| `WeylU[n]`, `WeylUSp[n]`, `WeylSOeven[n]` | orders of Weyl groups |
| `MonopoleCharge[theory, x, flux]` | `<\|"Flux", "Delta", "GaugeCharges", "Charges", "Topological", "Sign", "Fugacity"\|>`; a list of them for a list of fluxes |
| `GenerateFluxes[theory, x, ord]` | `<\|"fluxes", "DeltaSlope", "MaxFlux", "time"\|>`; option `"MaxFlux" -> Automatic` |
| `SelectFluxesRcharge[theory, x, fluxes, ord]` | `<\|"time", "selectedFluxes"\|>` |
| `MaxFluxCheck[theory, x, ord, maxFlux]` | `<\|"checked", "contributingFluxes", "time"\|>` |
| `CSMunitDressTest[flux, CSlevels]` | Σₐ kₐ Tr mₐ |
| `SelectFluxesCSMunitDress[theory, fluxes]` | `<\|"time", "selectedFluxes"\|>` |
| `TheoryClass[theory, x]` | `<\|"Class", "DeltaMin", "Flux", "BadNodes", "UglyNodes", "DeltaSlope"\|>`; option `"MaxFlux" -> Automatic` |

**SCIndex3d.wl: expansion**

| Function | Gives |
|---|---|
| `SingleFluxIndExpand[theory, x, flux, ord]` | `<\|"time", "indExp", "warnings"\|>`; options `"Print" -> False`, `"PrintWarnings" -> True` |
| `IndExpand[theory, x, fluxes, ord, maxtime]` | `<\|"time", "indExp", "contributingFluxes"\|>`; option `"Save" -> None` |
| `IndExpandLoad[file, x, ord]`, `IndExpandLoad[<\|"Folder", "FileName"\|>, x, ord]` | the association of `IndExpand`, from a saved file |
| `HSLimit[ind, {x, t}, {h, c}, branch, ord]` | the Hilbert series; option `"AxialPower" -> 1/4` |
| `TSUNint`, `TUNint`, `TUNbarint` `[f, y, Mf, My, t, x, ord, parallelBool]` | `<\|"time", "indExp", "contributingFluxes"\|>`; option `"MaxFlux" -> Automatic` |
| `TLinkOrder[theory, x, ord]` | the order of the T-links, a function of the gauge fluxes |
| `GlobalAbort[]` | aborts the computation on every kernel |

**SCIndex3d.wl: quiver matrices**

| Function | Gives |
|---|---|
| `QuiverIndex[{Quiver, Charges}]`, `QuiverIndex[Quiver]` | the theory; options `"RFugacity" -> x`, `"AxialFugacity" -> t`, `"TopologicalFugacity" -> w`, `"GaugeCartans" -> Automatic`, `"FlavourCartans" -> Automatic` |
| `QuiverIndexOrthogonalSectors[{Quiver, Charges}]` | `{{weight, theory}, …}`; option `"ChiFugacity" -> χ` and those of `QuiverIndex` |
| `IndExpandSectors[sectors, x, ord, maxtime]` | the index of the sectors; option `"MaxFlux" -> Automatic` |
| `QuiverBuild[theory]`, `QuiverBuild[index]` | `{Quiver, Charges}`; option `"AxialFugacity" -> t` |

**QuiverPlot.wl and QuiverEditor.wl**

| Function | Gives |
|---|---|
| `QuiverPlot[Quiver]` | the drawing, a `Graphics`; options in [Drawing a quiver](#drawing-a-quiver) |
| `QuiverCheck[Quiver]` | `<\|"OK", "Drawable", "Fatal", "Warnings"\|>`; option `"Messages" -> True` |
| `QuiverData[Quiver]` | `<\|"n", "A", "Rank", "Gauge", "CS", "Theta", "Type"\|>` |
| `QuiverEdgeList[Quiver]` | the canonical list of the links |
| `QuiverCharges[Charges]` | `<\|"E", "q", "Tail", "Head", "Weight", "R", "Axial"\|>` |
| `QuiverChargeCheck[Quiver, Charges]` | `<\|"OK", "Reason", "Mismatches", "Links"\|>` |
| `QuiverEditor[var]` | the panel that draws `var = {Quiver, Charges}` with the mouse |

The lists `SCIndex3d$Symbols`, `QuiverPlot$Symbols` and `QuiverEditor$Symbols` hold every name defined by the packages, the internal ones included; `SCIndex3d$Version`, `QuiverPlot$Version` and `QuiverEditor$Version` give the versions.

## Tests

Open the notebooks in `Test/` and evaluate them from the top. `Test_SCIndex3d.nb` needs LieART, for the representations given by Dynkin labels (chapters 2, 5 and 8).

- **`Test_SCIndex3d.nb`** is a guide to the package by examples, ordered by topic. Each cell tests one feature: a check prints `True`, a list of `True` or `0`, and the comments give the values of the other outputs. The setup defines a few helpers (`indexOf`, `sameQ`, `sameWeights`, `plot`), and the later sections use the theories of the earlier ones.
  1. theories and quiver matrices: by an index function and by the matrices (with `QuiverEditor` and `QuiverIndex`), the checks of a theory, from the index to the matrices (chirals, half-hypers, global forms of so(N), fields the matrices cannot hold);
  2. representations: names, Dynkin labels (LieART), explicit weights, exotic matter, higher charges (U(1), SO(2) and O(2), the index of U(1) with hypermultiplets of charge 2);
  3. monopoles and fluxes: the charges of a bare monopole, `GenerateFluxes` and `SelectFluxesRcharge`, exotic weights, Chern–Simons-matter theories (`"MaxFlux"`, `SelectFluxesCSMunitDress`), `TheoryClass` (bare and dressed monopoles, background fluxes);
  4. the index: one sector and the sum over the sectors, saving the output, Chern–Simons-matter quivers, Hilbert series;
  5. orthogonal groups: the global forms of so(N) and the charge conjugation gauged or generic, the tensor representations of the twisted sector O(N)⁻ (eigenvalues checked against SO(7) × ℤ₂ and O(7) × O(1), and the index of O(3)⁻ against SO(3)), the classification of Spin(3) against SO(3);
  6. T-links: the T[SU(N)] link, S-fold theories and the order of a T-link, `TheoryClass` on a theory with T-links;
  7. subtleties of the expansion: flux sectors starting at a negative power of x, the largest flux of a Chern–Simons theory (`MaxFluxCheck`), rational R-charges, the order of the q-Pochhammer symbols;
  8. exceptional groups: weights, fluxes and Chern–Simons level of G₂; G₂ with four flavours (index and Hilbert series compared with the literature); the residue by the Weyl character formula compared with the Haar measure; F₄ and E₈; E₆ and E₇ (reality, coroot lattice, E₆ with four flavours, E₇ with six half-hypermultiplets); the quotients E₆/ℤ₃ and E₇/ℤ₂ (fluxes, magnetic symmetry, Chern–Simons level, sectors of nonzero class); the exceptional groups in the quiver matrices.
- **`Test_QuiverPlot.nb`** tests the drawing, the exceptional groups included (section 5.4).

## Notes

- **Trivalent links and higher charges.** They are written in the index by hand, with `ChirRep`, `HyperRep` and `HalfHyperRep` of three or more factors and with `{"Q", q}`. Expansion, monopoles and selection of the fluxes treat them like any other field, but the quiver matrices cannot hold them.
  - A charge is defined under an abelian factor: U(1), or SO(2), where `{"Q", q}` is the doublet of charges ±q and has the twisted sector of O(2). A field can carry a charge under a U(1) factor and a representation of a non-abelian one, as `HyperRep[{Rep["USp", 1, u, M1, "F"], Rep["U", 1, z, M2, {"Q", 2}]}, t, R, x]`.
  - On U(n) and SU(n) with n ≥ 2 the weights q e_i are a representation only for |q| ≤ 1: the representation of highest weight q e_1 is the symmetric power. A link of charge q on a non-abelian node is a non-simply-laced edge, which has no Lagrangian, so its index is not defined, and `{"Q", q}` with |q| ≥ 2 stops the computation with an `ERROR`; the same holds for `{"Q", q}` on USp, SO(N) with N ≥ 3 and the exceptional groups. The fundamental of U(n) times a power of the determinant is `{"Dynkin", {1, 0, …}, det}`.
- **T-links.** They are non-Lagrangian, so `MonopoleCharge`, `GenerateFluxes` and `SelectFluxesRcharge` do not see them, and `TheoryClass` does not classify a theory that contains them. For an index with T-links, pass all the combinations of fluxes to `IndExpand`, e.g. `GenerateFluxesCombinations[theory, max]`.
- **Errors.** A wrong input to a public function (`QuiverIndex`, `QuiverBuild`, `GenerateFluxes`, `HSLimit`, `IndExpand`, …) prints an `ERROR` and gives `$Failed`; the evaluation goes on. An error met inside the blocks of the index (`Rep`, `ChirRep`, `Vec`, `ClassicalTerm`, …), which are evaluated inside a product and often on a parallel kernel, prints an `ERROR` and aborts the whole computation, on every kernel.
- **A theory written by hand is not self-contained.** It holds the symbol `index`, and the index uses the lists of the routine (`GList`, `gaugeRankList`, …). Redefining them, for instance with the routine of another theory, changes the theory, and the checks of the variables then stop the computations. Give every theory its own names, or use `QuiverIndex`, whose index function is self-contained.
- **Chern–Simons-matter theories.** The adjoint chiral of a gauge node with a nonzero Chern–Simons level is massive and integrated out: leave it out of the index (in the routine, the product of the adjoint chirals runs over the nodes without a Chern–Simons level; in the matrices, those nodes have no adjoint). The R-charge of the bare monopoles gives no largest entry for the fluxes when some of them have Δ ≤ 0: give it with `"MaxFlux"` and test it with `MaxFluxCheck`. A rigorous bound would need the lowest order at which a dressed sector contributes to the index, which `GenerateFluxes` does not compute (`TheoryClass` bounds only the R-charge of the gauge-invariant chiral operators).

## Acknowledgements

The work of Fabio Marino and Marcus Sperling is supported by the Austrian Science Fund (FWF), START project "Phases of quantum field theories: symmetries and vacua" STA 73-N [grant DOI: [10.55776/STA73](https://doi.org/10.55776/STA73)]. The authors also acknowledge support from the Faculty of Physics, University of Vienna.

## References

- R-charge of the bare monopoles:
  - V. Borokhov, A. Kapustin, X. Wu, *Topological disorder operators in three-dimensional conformal field theory*, JHEP 11 (2002) 049, [arXiv:hep-th/0206054](https://arxiv.org/abs/hep-th/0206054)
  - D. Gaiotto, E. Witten, *S-duality of boundary conditions in N=4 super Yang-Mills theory*, Adv. Theor. Math. Phys. 13 (2009) 721, [arXiv:0807.3720](https://arxiv.org/abs/0807.3720) (𝒩=4, good / ugly / bad)
  - Y. Imamura, S. Yokoyama, *Index for three dimensional superconformal field theories with general R-charge assignments*, JHEP 04 (2011) 007, [arXiv:1101.0557](https://arxiv.org/abs/1101.0557) (𝒩=2, general R-charges)
- Charges of the bare monopoles: F. Benini, C. Closset, S. Cremonesi, *Quantum moduli space of Chern-Simons quivers, wrapped D6-branes and AdS4/CFT3*, JHEP 09 (2011) 005, [arXiv:1105.2299](https://arxiv.org/abs/1105.2299)
- Conventions of the index:
  - O. Aharony, S. S. Razamat, N. Seiberg, B. Willett, *3d dualities from 4d dualities for orthogonal groups*, JHEP 08 (2013) 099, [arXiv:1307.0511](https://arxiv.org/abs/1307.0511)
  - N. Mekareeya, M. Sacchi, *Mixed anomalies, two-groups, non-invertible symmetries, and 3d superconformal indices*, JHEP 01 (2023) 115, [arXiv:2210.02466](https://arxiv.org/abs/2210.02466)
  - W. Harding, N. Mekareeya, Z. Zhong, *Orthosymplectic quivers: indices, Hilbert series, and generalised symmetries*, JHEP 09 (2025) 212, [arXiv:2505.03875](https://arxiv.org/abs/2505.03875)
- Hilbert series limits: S. S. Razamat, B. Willett, *Down the rabbit hole with theories of class S*, JHEP 10 (2014) 099, [arXiv:1403.6107](https://arxiv.org/abs/1403.6107)
- Coulomb branch of G₂ with fundamental flavours: S. Cremonesi, A. Hanany, A. Zaffaroni, *Monopole operators and Hilbert series of Coulomb branches of 3d N = 4 gauge theories*, JHEP 01 (2014) 005, [arXiv:1309.2657](https://arxiv.org/abs/1309.2657), eq. (5.28)
- S-fold theories and T[U(N)] links: I. Garozzo, G. Lo Monaco, N. Mekareeya, M. Sacchi, *Supersymmetric indices of 3d S-fold SCFTs*, JHEP 08 (2019) 008, [arXiv:1905.07183](https://arxiv.org/abs/1905.07183)
- Orthogonal gauge groups and the twisted sector O(N)⁻:
  - C. Hwang, H. Kim, K.-J. Park, J. Park, *Index computation for 3d Chern-Simons matter theory: test of Seiberg-like duality*, JHEP 09 (2011) 037, [arXiv:1107.4942](https://arxiv.org/abs/1107.4942) (the index of O(N) and its ℤ₂ projection)
  - A. Kapustin, H. Kim, J. Park, *Dualities for 3d theories with tensor matter*, JHEP 12 (2011) 087, [arXiv:1110.2547](https://arxiv.org/abs/1110.2547) (O(N) with symmetric tensors)
  - O. Aharony, S. S. Razamat, N. Seiberg, B. Willett, [arXiv:1307.0511](https://arxiv.org/abs/1307.0511), above (O(N)₊, O(N)₋, Spin(N), Pin(N))
  - C. Córdova, P.-S. Hsin, N. Seiberg, *Global symmetries, counterterms, and duality in Chern-Simons matter theories with orthogonal gauge groups*, SciPost Phys. 4 (2018) 021, [arXiv:1711.10008](https://arxiv.org/abs/1711.10008) (global forms of so(N))
- Characters and branching rules of O(N):
  - K. Koike, I. Terada, *Young-diagrammatic methods for the representation theory of the classical groups of type B_n, C_n, D_n*, J. Algebra 107 (1987) 466–511 (the determinant of the characters of O(N))
  - R. C. King, *Branching rules for classical Lie groups using tensor and spinor methods*, J. Phys. A 8 (1975) 429–449 (the restriction O(N) → O(N−1) × O(1), used in the tests)
