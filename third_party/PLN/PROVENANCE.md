# lib_pln

`lib_pln.metta` is `lib_pln.metta` of https://github.com/trueagi-io/PLN at
`ab458c96c8c5500175545cca4960216bf4bbe43c` (2026-11-15; sha256 of the upstream file
`8aaed955dd1e840f04e7c3ac2d7ff8b9a831654b1fdcc513615d12bbd76c572e`), MIT licensed
(`LICENSE`), with one change:

    sed 's/(STV /(PLN.Prior /g'

lib_pln reads a node's prior with a one-argument function `(STV node)`.
PeTTaChainer's truth value is the two-argument `(STV strength confidence)`, and
PeTTa refuses a function name with two arities in one space
(`function_input_arities(STV,[1])`), so the two libraries cannot be loaded together
otherwise. Every `(STV ` in the upstream file is the prior function; none is a truth
value (lib_pln writes those `stv`). Priors are therefore written
`(= (PLN.Prior node) (stv p c))`.

The file is used only through `lib_pln_unified.metta` (README.md).
To update it, take the new upstream file, apply the same `sed`, and record the commit
and hash here. Renaming the prior function upstream would remove the patch.
