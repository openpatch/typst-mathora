#import "../lib.typ": (
  analysis as a, bereiche as b, ergebnisse as e, geometrie as g, plot2d, plot3d,
  stochastik as s, unterricht as u,
)
#import "@preview/cetz:0.5.2" as cetz
#let inverse = a.umkehrfunktion(a.funktion($x^2$), bereich: b.intervall(von: 0))
#a.pruefe(a.wert(inverse, 4), 2)
#a.pruefe(
  a.wert(a.umkehrfunktion(a.funktion($x^2$), bereich: b.intervall(bis: 0)), 4),
  -2,
)
#a.pruefe(
  a.wert(
    a.umkehrfunktion(a.funktion($ln(x)$), bereich: b.intervall(
      von: 0,
      links: false,
    )),
    0,
  ),
  1,
)
#a.pruefe(
  a.wert(
    a.umkehrfunktion(a.funktion($sqrt(x)$), bereich: b.intervall(von: 0)),
    3,
  ),
  9,
)
#let f = a.schar($a x^2$)
#assert.eq(a.parameterfaelle(f).faelle.map(c => c.art), (
  "Hochpunkt",
  "konstant",
  "Tiefpunkt",
))
#a.pruefe(a.parameter-bestimmen(f, a.punkt(2, 8)).loesungen.first().a, 2)
#assert.eq(a.gemeinsame-punkte(f).punkte.first().koordinaten, (0.0, 0.0))
#assert.eq(
  a
    .scharfaelle(f, werte: (0, 2, -2))
    .map(c => c.untersuchung.extrempunkte.len()),
  (0, 1, 1),
)
#let minimum = a.minimum(a.funktion($x+16/x$), intervall: (1, 10))
#a.pruefe(minimum.y, 8)
#let rate = a.stueckweise(((0, 2, a.funktion($3$)), (2, 4, a.funktion($-1$))))
#let B = a.bestandsfunktion(rate, start: 1, bestand: 10)
#a.pruefe(a.mittelwertdaten(rate, 0, 4), 1)
#a.pruefe(a.mittelwertdaten(a.funktion($x^2$), 0, 2), $4/3$)
#assert(
  calc.abs(a.mittelwertdaten(a.funktion($sin(x)$), 0, $pi$).zahl - 2 / calc.pi)
    < 1e-12,
)
#a.pruefe(
  a
    .flaechendaten(a.funktion($x$), zwischen: a.funktion($x$), von: 0, bis: 2)
    .exaktwert,
  0,
)
#a.pruefe(a.wert(B, 4), 11)
#a.pruefe(a.wert(a.ableitung(B), 1), 3)
#a.pruefe(
  a
    .integralgrenze(a.funktion($2x$), start: 0, ziel: 9, intervall: (0, 5))
    .grenzen
    .first(),
  3,
)
#assert.eq(a.steckbrief-minimal(a.punkt(0, 1), a.punkt(2, 5)).grad, 1)
#a.pruefe(a.verdopplungszeit(a.exponentiell(verdopplungszeit: 3)), 3)
#assert.eq(
  a
    .grenzintervalle(a.funktion($x^2$), grenze: 1, intervall: (-2, 2))
    .intervalle
    .len(),
  2,
)
#let domain = a.definitionsbereich(a.funktion($(x^2-1)/(x-1)$))
#assert.eq(domain.intervalle.len(), 2)
#a.pruefe(domain.ausgeschlossen.first(), 1)
#assert.eq(
  a.definitionsbereich(a.funktion($sqrt(x)$)).intervalle.first().von,
  0.0,
)
#assert.eq(
  a.definitionsbereich(a.funktion($ln(x)$)).intervalle.first().links,
  false,
)
#assert.eq(s.binomial-aus-kennwerten(erwartungswert: 6, varianz: 4.2).n, 20)
#a.pruefe(s.kombinationen(5, 2), 10)
#a.pruefe(s.kombinationen(5, 2, geordnet: true), 20)
#assert(s.p-grenze(n: 10, sicherheit: 0.9).p > 0.2)
#assert.eq(s.k-grenze(s.binomial(n: 4, p: 0.5), sicherheit: 0.5).k, 2)
#assert.eq(e.umrechnen(1, von: "m²", nach: "cm²"), 10000.0)
#assert.eq(e.umrechnen(1, von: "l", nach: "cm³"), 1000.0)
#assert.eq(e.umrechnen(1, von: "monat", nach: "d", tage-pro-monat: 30), 30.0)
#let t = a.funktion($t^2$, variable: $t$)
#e.rechenweg(a.funktion($x+1$))
#a.rechenweg(a.tangente(t, 1))
#a.rechenweg(a.sekante(t, 0, 2))
#a.rechenweg(a.normale(t, 1))
#a.rechenweg(a.mittelwertdaten(a.funktion($sin(x)$), 0, $pi$))
#plot2d.diagramm(x-bereich: (-2, 2), y-bereich: (-1, 1), gleiche-einheiten: true, {
  plot2d.graph(a.funktion($x$))
})
#plot2d.diagramm(
  x-bereich: (0, 20),
  y-bereich: (0, 400),
  x-schritt: 5,
  y-schritt: 100,
  {
    plot2d.graph(t)
    plot2d.punkte((20, 400), funktion: t)
    plot2d.tangente(t, 5)
  },
)
#plot2d.diagramm(x-bereich: (0, 4), y-bereich: (-2, 4), { plot2d.graph(rate) })
#plot2d.diagramm(x-bereich: (-1, 1), y-bereich: (-1, 1), {
  plot2d.normale(a.funktion($x^2$), 0)
})
#plot2d.diagramm(x-bereich: (-2, 2), y-bereich: (-4, 4), {
  plot2d.graph(a.funktion($1/x$))
})
#let E = g.ebene-durch((0, 0, 0), (3, 0, 0), (0, 3, 0))
#cetz.canvas({
  plot3d.diagramm(x-max: 4, y-max: 4, z-max: 4, { plot3d.ebene(E) })
})
