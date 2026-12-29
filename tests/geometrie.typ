#import "../geometrie.typ" as g
#import "../analysis.typ" as a
#a.pruefe(g.laenge((3, 4, 0)), 5)
#a.pruefe(g.skalarprodukt((1, 2, 3), (4, 5, 6)), 32)
#assert(g.orthogonal((1, 0, 0), (0, 1, 0)))
#assert(g.parallel((1, 2, 3), (-2, -4, -6)))
#let axis = g.gerade(richtung: (1, 0, 0))
#assert.eq(
  g.lage(axis, g.gerade(stuetzpunkt: (3, 0, 0), richtung: (2, 0, 0))).status,
  "identisch",
)
#assert.eq(
  g.lage(axis, g.gerade(stuetzpunkt: (0, 1, 0), richtung: (2, 0, 0))).status,
  "parallel",
)
#assert.eq(
  g.lage(axis, g.gerade(stuetzpunkt: (0, 0, 1), richtung: (0, 1, 0))).status,
  "windschief",
)
#assert.eq(
  g
    .lage(axis, g.gerade(stuetzpunkt: (2, 0, 0), richtung: (0, 1, 0)))
    .koordinaten,
  (2.0, 0.0, 0.0),
)
#let E = g.koordinatenebene(normal: (0, 0, 1), wert: 0)
#assert.eq(g.lage(axis, E).status, "enthalten")
#assert.eq(
  g.lage(g.gerade(stuetzpunkt: (0, 0, 1), richtung: (1, 0, 0)), E).status,
  "parallel",
)
#assert.eq(
  g.lage(g.gerade(stuetzpunkt: (1, 2, 3), richtung: (0, 0, 1)), E).koordinaten,
  (1.0, 2.0, 0.0),
)
#assert.eq(
  g.lage(E, g.ebene-durch((2, 0, 0), (0, 2, 0), (3, 3, 0))).status,
  "identisch",
)
#assert.eq(
  g.lage(E, g.koordinatenebene(normal: (0, 0, 2), wert: 2)).status,
  "parallel",
)
#assert.eq(
  g.lage(E, g.koordinatenebene(normal: (0, 1, 0), wert: 0)).gerade.art,
  "gerade",
)
#assert.eq(g.spurpunkte(E).first().status, "enthalten")
#let v = (1, 0, 0)
#let w = (-1, $sqrt(3)$, 0)
#assert(calc.abs(g.winkel(v, w).zahl - 120) < 1e-10)
#assert(
  calc.abs(
    g.schnittwinkel(g.gerade(richtung: v), g.gerade(richtung: w)).zahl - 60,
  )
    < 1e-10,
)
#assert(not g.flaechenprobe((0.8, 0.8, 0), (0, 0, 0), (1, 0, 0), (0, 1, 0)))
#assert(g.flaechenprobe(
  (0.8, 0.8, 0),
  (0, 0, 0),
  (1, 0, 0),
  (0, 1, 0),
  art: "parallelogramm",
))
#assert.eq(g.projektion((1, 2, 3), E).koordinaten, (1.0, 2.0, 0.0))
#a.pruefe(g.dreieck((0, 0, 0), (3, 0, 0), (0, 4, 0)).flaeche, 6)
#assert.eq(g.viereck((0, 0, 0), (2, 0, 0), (2, 2, 0), (0, 2, 0)).typ, "Quadrat")
#a.pruefe(g.pythagoras(a: 3, b: 4), 5)
#a.pruefe(g.koerper("quader", a: 2, b: 3, c: 4).volumen, 24)
#a.pruefe(g.koerper("kegel", radius: 3, hoehe: 4).oberflaeche, $24pi$)
#g.rechenweg(g.lage(axis, E))

// Längen teilweise radiziert, Spaltenvektor, Punktprobe mit Rechenweg.
#a.pruefe(g.laenge((2, -10, 4)), $2 sqrt(30)$)
#assert.eq(type(g.vektor(g.verbindungsvektor((1, 2, 3), (4, 0, 1)))), content)
#let pg = g.gerade(stuetzpunkt: (1, 2, 3), richtung: (2, 0, -1))
#assert(g.punktprobedaten(pg, (5, 2, 1)).liegt)
#assert(not g.punktprobedaten(pg, (5, 3, 1)).liegt)
#let pe = g.ebene-durch((1, 0, 0), (0, 2, 0), (0, 0, 3))
#assert(g.punktprobedaten(pe, (1, 2, -3)).liegt)
#assert.eq(g.punktprobedaten(pe, (1, 1, 1)).schritte.map(s => s.id), ("einsetzen", "vergleich", "loesung"))
