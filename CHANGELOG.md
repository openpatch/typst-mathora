# Changelog

All notable changes to this project are documented in this file.

## [0.1.0] - unreleased

First release on Typst Universe. German API for school mathematics (NRW):
`analysis`, `algebra`, `geometrie`, `stochastik`, `plot2d`, `plot3d`, `solids`,
`unterricht`, `ergebnisse`, `bereiche` and the notation helpers `lgs`,
`hervorheben`, `notiz`, `umformung`.

### Highlights

- Exact calculations with Symbolica; results carry a short solution
  (`loesung`), named steps for marking criteria (`schritt`) and a full worked
  solution (`rechenweg`).
- `vereinfachen` simplifies radicals partially (√108/√3 = 6, √(3x)·√(12x³) = 6x²),
  `faktorisieren` shows every factor in school form, `algebra.loese` with one
  equation shows `x = 4` / `L = {−3; 3}`.
- Input: `12 : 3` divides left to right, numbers from `str(-1)` (Unicode minus)
  are read; subscripted variables such as `x_1` are rejected because the CAS
  would not distinguish them.
- Products of a polynomial and an exponential are shown combined
  (f′(x) = −x · e^(1−x)); their zeros come from the polynomial factor.
- `geometrie.vektor` shows a column vector, `laenge` simplifies radicals,
  coordinate form uses x₁, x₂, x₃, `punktprobedaten` gives the point test with
  a worked solution.
- All drawings use one CeTZ version (cetz 0.5.2, cetz-plot 0.1.4); Typst 0.15
  or newer is required.
