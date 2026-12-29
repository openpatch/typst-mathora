#import "@preview/symbolica:0.1.0" as cas
#import "analysis.typ" as a
#import "equations.typ": lgs
#import "ergebnisse.typ" as e
#let loesung = e.loesung
#let schritt = e.schritt
#let rechenweg = e.rechenweg
#let _expr = a._ausdruck
#let _norm = a._normal
#let _zero = a._null
// Anzeige über die Schuldarstellung (Wurzeln als √, ln statt log, Vorzeichen).
#let _show(t) = math.equation(a._zeige(t))
#let _matrix(rows) = math.mat(..rows.map(row => row.map(cas.to-typst)))

/// Exact RREF with logged elementary row operations, free parameters and probes.
#let gauss(gleichungen, variablen: ($x$, $y$)) = {
  let vars = variablen.map(_expr)
  let names = vars.map(cas.canonical)
  assert(
    names.len() > 0 and names.dedup().len() == names.len(),
    message: "Unterschiedliche Variablen angeben.",
  )
  let equations = gleichungen.map(a._gleichung)
  assert(equations.len() > 0, message: "Mindestens eine Gleichung angeben.")
  let rows = ()
  for eq in equations {
    let term = _norm(cas.sub(eq.links, eq.rechts))
    let coeffs = vars.map(v => _norm(cas.derivative(term, v)))
    assert(
      coeffs.all(cas.is-constant),
      message: "Gauß benötigt lineare Gleichungen mit festgelegten Koeffizienten.",
    )
    let constant = term
    for v in vars { constant = cas.replace(constant, v, 0) }
    let rebuilt = constant
    for (c, v) in coeffs.zip(vars) { rebuilt = cas.add(rebuilt, cas.mul(c, v)) }
    assert(
      _zero(cas.sub(term, rebuilt)),
      message: "Das System ist nicht linear.",
    )
    assert(cas.is-constant(constant), message: "Parameter zuerst festlegen.")
    rows.push(coeffs + (cas.neg(constant),))
  }
  let steps = (
    e.eintrag("gleichungssystem", "Ausgangssystem", lgs(..equations.map(r => (
      _show(r.links),
      _show(r.rechts),
    )))),
    e.eintrag("matrix", "Erweiterte Matrix", _matrix(rows)),
  )
  let pivot-row = 0
  let pivots = ()
  let operation = 0
  for col in range(vars.len()) {
    let candidates = range(pivot-row, rows.len()).filter(i => {
      not _zero(rows.at(i).at(col))
    })
    if candidates.len() == 0 { continue }
    let chosen = candidates.first()
    if chosen != pivot-row {
      let temp = rows.at(pivot-row)
      rows.at(pivot-row) = rows.at(chosen)
      rows.at(chosen) = temp
      operation += 1
      steps.push(e.eintrag(
        "zeile-" + str(operation),
        "Zeilentausch " + str(pivot-row + 1) + " ↔ " + str(chosen + 1),
        _matrix(rows),
      ))
    }
    let pivot = rows.at(pivot-row).at(col)
    if not _zero(cas.sub(pivot, 1)) {
      rows.at(pivot-row) = rows.at(pivot-row).map(v => _norm(cas.div(v, pivot)))
      operation += 1
      steps.push(e.eintrag(
        "zeile-" + str(operation),
        "Zeile " + str(pivot-row + 1) + " teilen durch",
        [#_show(pivot) #_matrix(rows)],
      ))
    }
    for i in range(rows.len()) {
      if i == pivot-row { continue }
      let factor = rows.at(i).at(col)
      if _zero(factor) { continue }
      rows.at(i) = rows
        .at(i)
        .zip(rows.at(pivot-row))
        .map(pair => _norm(cas.sub(pair.first(), cas.mul(factor, pair.last()))))
      operation += 1
      steps.push(e.eintrag(
        "zeile-" + str(operation),
        "Zeile " + str(i + 1) + " − Faktor · Zeile " + str(pivot-row + 1),
        [#_show(factor) #_matrix(rows)],
      ))
    }
    pivots.push(col)
    pivot-row += 1
  }
  let impossible = rows.any(row => (
    row.slice(0, vars.len()).all(_zero) and not _zero(row.last())
  ))
  if impossible {
    steps.push(e.eintrag(
      "loesung",
      "Widerspruch",
      [Keine Lösung: eine Zeile fordert $0 != 0$.],
    ))
    return e.ergebnis(
      "lgs",
      $L = nothing$,
      schritte: steps,
      probe: true,
      status: "keine",
      werte: (:),
      rang: pivots.len(),
      matrix: rows,
    )
  }
  let free = range(vars.len()).filter(i => not pivots.contains(i))
  let values = vars.map(_ => cas.atom(0))
  for (j, col) in free.enumerate() {
    values.at(col) = cas.atom("t" + str(j + 1))
  }
  for (i, col) in pivots.enumerate().rev() {
    let value = rows.at(i).last()
    for j in free {
      value = cas.sub(value, cas.mul(rows.at(i).at(j), values.at(j)))
    }
    values.at(col) = _norm(value)
  }
  let rules = vars.zip(values).map(pair => cas.rule(..pair))
  for eq in equations {
    assert(
      _zero(cas.replace-multiple(cas.sub(eq.links, eq.rechts), rules)),
      message: "Die Gauß-Probe ist fehlgeschlagen.",
    )
  }
  let result-rows = vars
    .zip(values)
    .map(pair => (_show(pair.first()), _show(pair.last())))
  let final = lgs(..result-rows)
  if free.len() > 0 {
    final += [#parbreak() Freie reelle Parameter: #free.enumerate().map(pair => _show(values.at(pair.last()))).join([, ])]
  }
  steps.push(e.eintrag(
    "rueckwaertseinsetzen",
    "Pivotvariablen durch freie Variablen ausdrücken",
    final,
  ))
  steps.push(e.eintrag("probe", "Probe in allen Ausgangsgleichungen", lgs(
    ..equations.map(eq => (
      _show(cas.replace-multiple(eq.links, rules)),
      _show(cas.replace-multiple(eq.rechts, rules)),
    )),
  )))
  let named = (:)
  for (name, value) in names.zip(values) {
    named.insert(name, cas.to-typst(value))
  }
  e.ergebnis(
    "lgs",
    final,
    schritte: steps,
    probe: true,
    status: if free.len() == 0 { "eine" } else { "unendlich" },
    werte: named,
    _werte: values,
    frei: free.map(i => names.at(i)),
    rang: pivots.len(),
    matrix: rows,
  )
}

/// Complete finite real solution sets; linear free-variable systems use gauss.
#let loese(gleichungen, variablen: ($x$,)) = {
  let vars = variablen.map(_expr)
  let rows = gleichungen.map(a._gleichung)
  let terms = rows.map(r => cas.sub(r.links, r.rechts))
  let linear = terms.all(t => vars.all(v => cas.is-constant(cas.derivative(
    t,
    v,
  ))))
  let einzeln = vars.len() == 1
  let name = if einzeln { _show(vars.first()) } else { none }
  if linear {
    let r = gauss(gleichungen, variablen: variablen)
    if not einzeln or rows.len() != 1 { return r }
    // Eine Gleichung, eine Variable: x = 4 statt eines Gleichungssystems mit Strichen.
    let ergebnis = if r.status == "eine" {
      $#name = #_show(r._werte.first())$
    } else if r.status == "unendlich" { $L = RR$ } else { $L = {}$ }
    r.wert = ergebnis
    r.schritte = (
      e.eintrag("gleichung", "Gleichung", $#_show(rows.first().links) = #_show(rows.first().rechts)$),
      e.eintrag("loesung", "Lösung", ergebnis),
    )
    return r
  }
  let solved = cas.solve(terms, vars, domain: "real")
  assert(
    solved.coverage == "complete" and solved.branches.all(b => b.point),
    message: "Diese nichtlineare Lösungsmenge ist nicht vollständig gesichert.",
  )
  let values = solved.branches.map(b => b.values)
  // Bei einer Variablen L = {−3; 3}, sonst Zahlenpaare (x, y).
  let displayed = values.map(row => if einzeln { _show(row.first()) } else {
    math.lr($($ + row.map(_show).join($,$) + $)$)
  })
  let result = $L = #a.loesungsmenge(displayed)$
  e.ergebnis(
    "gleichungen",
    result,
    probe: true,
    status: if values.len() == 0 { "keine" } else if values.len() == 1 {
      "eine"
    } else { "mehrere" },
    loesungen: values.map(row => row.map(cas.to-typst)),
    schritte: (
      if rows.len() == 1 {
        e.eintrag("gleichung", "Gleichung", $#_show(rows.first().links) = #_show(rows.first().rechts)$)
      } else {
        e.eintrag("gleichungssystem", "Gleichungen", lgs(..rows.map(r => (
          _show(r.links),
          _show(r.rechts),
        ))))
      },
      e.eintrag("loesung", "Vollständige reelle Lösungsmenge", result),
    ),
  )
}
// Abbrechende Zahlen auf Wunsch als Dezimalzahl (−4,3 statt −43/10).
// Polynome in Schulform (absteigender Grad, Konstante zuletzt), sonst wie Symbolica.
#let _anzeige(t, dezimal) = {
  let schulform = a._schulform(t, dezimal: dezimal)
  if schulform == none { _show(t) } else { schulform }
}
// Ein faktorisierter Term mit jedem Faktor in Schulform: 3x(2x − 3), (x − 2)(x + 2).
// Die Faktoren werden aus Symbolicas Darstellung wieder eingelesen und müssen
// zusammen den Term ergeben; sonst none.
#let _faktorform(term) = {
  let gerendert = cas.to-typst(term)
  let kinder = if repr(gerendert.func()) == "sequence" { gerendert.children } else { (gerendert,) }
  let gruppen = ((),)
  for k in kinder {
    if repr(k.func()) == "equation" { gruppen.push(()) } else { gruppen.last().push(k) }
  }
  let negativ = false
  let teile = ()
  let potenz = false
  let produkt = cas.atom(1)
  for g in gruppen {
    if g.len() > 0 and g.first().fields().at("text", default: none) in ("−", "-") {
      negativ = not negativ
      g = g.slice(1)
    }
    if g.len() == 0 { continue }
    let inhalt = g.join()
    let faktor = _expr(inhalt)
    produkt = cas.mul(produkt, faktor)
    let k = if g.len() == 1 { g.first() } else { none }
    let klammer(x) = {
      let form = a._schulform(x)
      math.lr($($ + (if form == none { a._zeige(x) } else { form.body }) + $)$)
    }
    teile.push(if k != none and repr(k.func()) == "lr" {
      klammer(faktor)
    } else if k != none and repr(k.func()) == "attach" and repr(k.base.func()) == "lr" and "t" in k.fields() {
      potenz = true
      math.attach(klammer(_expr(k.base)), t: k.t)
    } else { a._zeige(faktor) })
  }
  if teile.len() < 2 and not potenz { return none }
  if negativ { produkt = cas.neg(produkt) }
  if not _zero(cas.sub(term, produkt)) { return none }
  math.equation((if negativ { (math.class("unary", $-$.body),) } else { () }) .join() + teile.join())
}
#let _umformung(term, transformed, titel, dezimal: false, anzeige: auto, pruefen: true) = {
  if pruefen {
    assert(
      _zero(cas.sub(term, transformed)),
      message: "Die Termumformung ist nicht äquivalent.",
    )
  }
  let anzeige = if anzeige == auto { _anzeige(transformed, dezimal) } else { anzeige }
  e.ergebnis(
    "term",
    anzeige,
    probe: true,
    term: transformed,
    schritte: (
      e.eintrag("umformung", titel, math.equation(_anzeige(term, dezimal).body + $=$ + anzeige.body)),
    ),
  )
}
#let vereinfachen(term, dezimal: false) = {
  let t = _expr(term)
  let normal = _norm(t)
  // Wurzeln teilweise radizieren (√108/√3 = 6, √(3x)·√(12x³) = 6x²). Variablen unter
  // der Wurzel gelten als nicht negativ; bestätigt wird über das Quadrat.
  let w = a._wurzeln(normal)
  let mit-wurzel = cas.canonical(w) != cas.canonical(normal)
  if mit-wurzel {
    assert(
      _zero(cas.sub(cas.mul(w, w), cas.mul(normal, normal))),
      message: "Die Wurzelvereinfachung ist nicht bestätigt.",
    )
  }
  _umformung(t, w, "Vereinfachen", dezimal: dezimal, pruefen: not mit-wurzel)
}

/// Rechnet einen Term exakt aus und zeigt das Ergebnis, z. B.
/// `rechne($2/3 - (-1/4)$)` → 11/12, `rechne($3.2 + (-7.5)$, dezimal: true)` → −4,3.
#let rechne(term, dezimal: false) = vereinfachen(term, dezimal: dezimal).wert
#let ausmultiplizieren(term) = _umformung(
  _expr(term),
  cas.expand(_expr(term)),
  "Ausmultiplizieren",
)
#let faktorisieren(term) = {
  let faktoren = cas.factor(_expr(term))
  let form = _faktorform(faktoren)
  _umformung(
    _expr(term),
    faktoren,
    "Faktorisieren",
    anzeige: if form == none { _show(faktoren) } else { form },
  )
}
#let quadratisch(term, variable: $x$) = {
  let x = _expr(variable)
  let term = cas.expand(_expr(term))
  let aa = _norm(cas.div(cas.derivative(cas.derivative(term, x), x), 2))
  assert(
    cas.is-constant(aa) and not _zero(aa),
    message: "Ein quadratischer Term mit a ≠ 0 ist erforderlich.",
  )
  let bb = _norm(cas.replace(cas.derivative(term, x), x, 0))
  let cc = _norm(cas.replace(term, x, 0))
  assert(cas.is-constant(bb) and cas.is-constant(cc))
  let h = _norm(cas.neg(cas.div(bb, cas.mul(2, aa))))
  let k = _norm(cas.sub(cc, cas.div(cas.pow(bb, 2), cas.mul(4, aa))))
  let vertex = cas.add(cas.mul(aa, cas.pow(cas.sub(x, h), 2)), k)
  assert(
    _zero(cas.sub(vertex, term)),
    message: "Der Term ist nicht quadratisch.",
  )
  let p = _norm(cas.div(bb, aa))
  let q = _norm(cas.div(cc, aa))
  let disc = _norm(cas.sub(cas.pow(cas.div(p, 2), 2), q))
  let roots = if a._vorzeichen(disc) < 0 { () } else {
    (
      cas.sub(cas.neg(cas.div(p, 2)), cas.pow(disc, cas.div(1, 2))),
      cas.add(cas.neg(cas.div(p, 2)), cas.pow(disc, cas.div(1, 2))),
    )
      .map(_norm)
      .dedup(key: cas.canonical)
  }
  let result = [Scheitelform: #_show(vertex); Scheitel #math.lr($($ + _show(h) + $|$ + _show(k) + $)$); #parbreak() Nullstellen: #a.loesungsmenge(roots.map(cas.to-typst))]
  e.ergebnis(
    "quadratisch",
    result,
    probe: true,
    scheitel: (cas.to-typst(h), cas.to-typst(k)),
    nullstellen: roots.map(cas.to-typst),
    schritte: (
      e.eintrag(
        "normieren",
        "Durch a teilen",
        $#_show(x)^2 + #_show(p) #_show(x) + #_show(q) = 0$,
      ),
      e.eintrag(
        "ergaenzung",
        "Quadratisch ergänzen",
        $#_show(aa) lr((#_show(x) + #_show(cas.div(p, 2))))^2 + #_show(k)$,
      ),
      e.eintrag(
        "pq",
        "pq-Formel",
        if a._vorzeichen(disc) < 0 {
          [Der Radikand ist negativ: keine reellen Nullstellen.]
        } else {
          $#cas.to-typst(x) _(1,2) = -#_show(cas.div(p, 2)) plus.minus sqrt(#_show(disc))$
        },
      ),
      e.eintrag("loesung", "Ergebnis", result),
    ),
  )
}
#let pruefe-umformung(vorher, nachher, faktor: 1) = {
  let before = a._gleichung(vorher)
  let after = a._gleichung(nachher)
  let factor = _expr(faktor)
  assert(
    cas.is-constant(factor) and not _zero(factor),
    message: "Äquivalenz benötigt einen konstanten Faktor ≠ 0.",
  )
  assert(
    _zero(cas.sub(cas.sub(after.links, after.rechts), cas.mul(factor, cas.sub(
      before.links,
      before.rechts,
    )))),
    message: "Die Gleichungsumformung ist nicht bestätigt.",
  )
}
