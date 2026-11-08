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
#let _show(t) = math.equation(cas.to-typst(t))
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
  if linear { return gauss(gleichungen, variablen: variablen) }
  let solved = cas.solve(terms, vars, domain: "real")
  assert(
    solved.coverage == "complete" and solved.branches.all(b => b.point),
    message: "Diese nichtlineare Lösungsmenge ist nicht vollständig gesichert.",
  )
  let values = solved.branches.map(b => b.values)
  let displayed = values.map(row => math.lr(
    $($ + row.map(cas.to-typst).join($,$) + $)$,
  ))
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
      e.eintrag("gleichungssystem", "Gleichungen", lgs(..rows.map(r => (
        _show(r.links),
        _show(r.rechts),
      )))),
      e.eintrag("loesung", "Vollständige reelle Lösungsmenge", result),
    ),
  )
}
#let _umformung(term, transformed, titel) = {
  assert(
    _zero(cas.sub(term, transformed)),
    message: "Die Termumformung ist nicht äquivalent.",
  )
  e.ergebnis(
    "term",
    _show(transformed),
    probe: true,
    term: transformed,
    schritte: (
      e.eintrag("umformung", titel, $#_show(term) = #_show(transformed)$),
    ),
  )
}
#let vereinfachen(term) = _umformung(
  _expr(term),
  _norm(_expr(term)),
  "Vereinfachen",
)
#let ausmultiplizieren(term) = _umformung(
  _expr(term),
  cas.expand(_expr(term)),
  "Ausmultiplizieren",
)
#let faktorisieren(term) = _umformung(
  _expr(term),
  cas.factor(_expr(term)),
  "Faktorisieren",
)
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
