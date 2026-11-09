// Shared output contract. Calculation modules own the mathematical evidence.
#import "@preview/symbolica:0.1.0" as _cas
#let _exakt(v) = {
  if type(v) == int { return _cas.atom(v) }
  assert(
    type(v) == float and v == v and calc.abs(v) != calc.inf,
    message: "Eine endliche Zahl angeben.",
  )
  let parts = str(v).split("e")
  let exp = if parts.len() == 2 { int(parts.last()) } else { 0 }
  let digits = parts.first().split(".")
  let count = (if digits.len() == 2 { digits.last().len() } else { 0 }) - exp
  _cas.div(_cas.atom(digits.join("")), _cas.pow(10, count))
}
#let schritte(..eintraege) = {
  let rows = eintraege.pos()
  assert(
    rows.map(r => r.id).dedup().len() == rows.len(),
    message: "Schrittnamen müssen eindeutig sein.",
  )
  rows
}
#let eintrag(id, titel, inhalt) = (id: id, titel: titel, inhalt: inhalt)
#let ergebnis(
  art,
  wert,
  schritte: (),
  exakt: true,
  voraussetzungen: (),
  probe: none,
  ..daten,
) = (
  _mathora-ergebnis: true,
  art: art,
  wert: wert,
  schritte: schritte,
  exakt: exakt,
  voraussetzungen: voraussetzungen,
  pruefung: (
    rechnung: if probe == true { "geprüft" } else { "ungeprüft" },
    genauigkeit: if exakt { "exakt" } else { "numerisch" },
    zeichnung: "ungeprüft",
  ),
  ..daten.named(),
)
#let loesung(r, block: true) = {
  if r.at("_mathora", default: false) {
    return math.equation(block: block, $#r.name lr((#r.variable)) = #r.formel$)
  }
  assert(
    r.at("_mathora-ergebnis", default: false),
    message: "Bitte ein berechnetes Ergebnis angeben.",
  )
  if type(r.wert) == content { r.wert } else { repr(r.wert) }
}
#let schritt(r, id) = {
  let rows = r.at("schritte", default: ())
  let found = rows.filter(s => s.id == id)
  assert(
    found.len() == 1,
    message: "Unbekannter Schritt: "
      + id
      + ". Verfügbar: "
      + rows.map(s => s.id).join(", "),
  )
  found.first().inhalt
}
#let rechenweg(r) = {
  let rows = r.at("schritte", default: ())
  if rows.len() == 0 { return loesung(r) }
  rows
    .map(s => block(breakable: true)[
      #block(sticky: true)[*#s.titel*]
      #s.inhalt
    ])
    .join(parbreak())
}

/// Finite numbers are rounded only here. The underlying value is preserved.
#let runde(wert, stellen: 3, prozent: false, einheit: none, naeherung: true) = {
  assert(
    type(stellen) == int and stellen >= 0 and stellen <= 12,
    message: "Stellenzahl zwischen 0 und 12 wählen.",
  )
  assert(
    type(wert) in (int, float) and calc.abs(wert) != calc.inf and wert == wert,
    message: "Eine endliche Zahl angeben.",
  )
  let v = if prozent { 100 * wert } else { wert }
  let s = str(calc.round(v, digits: stellen)).replace(".", ",").replace("-", "−")
  math.equation(
    (if naeherung { $approx$ } else { [] })
      + text(s)
      + (if prozent { $thin%$ } else { [] })
      + (if einheit == none { [] } else { $thin$ + text(einheit) }),
  )
}

// Dimensions and SI factors; lengths raised to a power are separate dimensions.
#let _einheiten = (
  mm: ("laenge", 0.001),
  cm: ("laenge", 0.01),
  dm: ("laenge", 0.1),
  m: ("laenge", 1),
  km: ("laenge", 1000),
  "mm²": ("flaeche", 0.000001),
  "cm²": ("flaeche", 0.0001),
  "dm²": ("flaeche", 0.01),
  "m²": ("flaeche", 1),
  "km²": ("flaeche", 1000000),
  ha: ("flaeche", 10000),
  "mm³": ("volumen", 1e-9),
  "cm³": ("volumen", 1e-6),
  "dm³": ("volumen", 0.001),
  "m³": ("volumen", 1),
  ml: ("volumen", 1e-6),
  l: ("volumen", 0.001),
  mg: ("masse", 1e-6),
  g: ("masse", 0.001),
  kg: ("masse", 1),
  t: ("masse", 1000),
  s: ("zeit", 1),
  min: ("zeit", 60),
  h: ("zeit", 3600),
  d: ("zeit", 86400),
  woche: ("zeit", 604800),
)
#let umrechnen(
  wert,
  von: "cm",
  nach: "m",
  tage-pro-monat: none,
  tage-pro-jahr: none,
  exakt: false,
) = {
  let units = _einheiten
  if tage-pro-monat != none {
    assert(tage-pro-monat > 0)
    units.insert("monat", ("zeit", 86400 * tage-pro-monat))
  }
  if tage-pro-jahr != none {
    assert(tage-pro-jahr > 0)
    units.insert("jahr", ("zeit", 86400 * tage-pro-jahr))
  }
  assert(
    von in units and nach in units,
    message: "Unbekannte Einheit; Monat/Jahr benötigen eine ausdrückliche Tageskonvention.",
  )
  assert(
    units.at(von).first() == units.at(nach).first(),
    message: "Die Einheiten haben unterschiedliche Dimensionen.",
  )
  let result = _cas.cancel(_cas.mul(_exakt(wert), _cas.div(
    _exakt(units.at(von).last()),
    _exakt(units.at(nach).last()),
  )))
  if exakt { _cas.to-typst(result) } else { _cas.evaluate(result).re }
}
