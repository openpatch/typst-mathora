// School statistics and probability; exact decimal input is never rounded first.
#import "@preview/symbolica:0.1.0" as cas
#import "analysis.typ" as engine
#import "algebra.typ" as algebra
#import "ergebnisse.typ" as e
#import "@preview/cetz:0.5.2" as cetz
#let loesung = e.loesung
#let schritt = e.schritt
#let rechenweg = e.rechenweg
#let _expr = engine._ausdruck
#let _norm = engine._normal
#let _zero = engine._null
#let _show(v) = math.equation(cas.to-typst(v))
#let _sum(v) = _norm(v.fold(cas.atom(0), cas.add))
#let _prob(v) = {
  let term = _expr(v)
  assert(
    engine._vorzeichen(term) >= 0 and engine._vorzeichen(cas.sub(1, term)) >= 0,
    message: "Wahrscheinlichkeiten müssen zwischen 0 und 1 liegen.",
  )
  term
}
#let _median(sorted) = {
  let n = sorted.len()
  if calc.rem(n, 2) == 1 { sorted.at(int(n / 2)) } else {
    _norm(cas.div(cas.add(sorted.at(int(n / 2) - 1), sorted.at(int(n / 2))), 2))
  }
}
#let daten(werte, korrigiert: false) = {
  assert(
    type(werte) == array and werte.len() > 0,
    message: "Mindestens einen Datenwert angeben.",
  )
  let raw = werte.map(_expr).sorted(key: engine._reell)
  let n = raw.len()
  assert(
    not korrigiert or n > 1,
    message: "Korrigierte Stichprobenvarianz benötigt n > 1.",
  )
  let mean = _norm(cas.div(_sum(raw), n))
  let variance = _norm(cas.div(
    _sum(raw.map(v => cas.pow(cas.sub(v, mean), 2))),
    if korrigiert { n - 1 } else { n },
  ))
  let sd = cas.pow(variance, cas.div(1, 2))
  let median = _median(raw)
  let half = int(n / 2)
  let q1 = if n == 1 { median } else { _median(raw.slice(0, half)) }
  let q3 = if n == 1 { median } else { _median(raw.slice(n - half)) }
  let distinct = raw.dedup(key: cas.canonical)
  let counts = distinct.map(v => raw.filter(r => _zero(cas.sub(v, r))).len())
  let most = calc.max(..counts)
  let modes = distinct
    .zip(counts)
    .filter(pair => pair.last() == most)
    .map(pair => pair.first())
  let table-data = table(
    columns: 3,
    table.header([Wert], [Anzahl], [Anteil]),
    ..distinct
      .zip(counts)
      .map(pair => (
        _show(pair.first()),
        str(pair.last()),
        _show(cas.div(pair.last(), n)),
      ))
      .flatten(),
  )
  let sd-symbol = if korrigiert { $s$ } else { $sigma$ }
  let answer = [
    $overline(x) = #cas.to-typst(mean), quad #sd-symbol^2 = #cas.to-typst(variance), quad #sd-symbol = #cas.to-typst(sd)$
    #linebreak()
    $m = #cas.to-typst(median), quad Q_1 = #cas.to-typst(q1), quad Q_3 = #cas.to-typst(q3)$
  ]
  e.ergebnis(
    "daten",
    answer,
    probe: true,
    _roh: raw,
    _werte: distinct,
    _anzahl: counts,
    mittelwert: cas.to-typst(mean),
    varianz: cas.to-typst(variance),
    standardabweichung: cas.to-typst(sd),
    median: cas.to-typst(median),
    quartile: (cas.to-typst(q1), cas.to-typst(q3)),
    spannweite: cas.to-typst(_norm(cas.sub(raw.last(), raw.first()))),
    modalwerte: modes.map(cas.to-typst),
    minimum: cas.to-typst(raw.first()),
    maximum: cas.to-typst(raw.last()),
    n: n,
    korrigiert: korrigiert,
    quartilregel: "Median der Teilhälften; bei ungeradem n Gesamtmedian auslassen; n=1: alle Quartile gleich",
    whiskerregel: "Minimum und Maximum",
    tabelle: table-data,
    schritte: (
      e.eintrag("haeufigkeiten", "Häufigkeitstabelle", table-data),
      e.eintrag(
        "mittelwert",
        "Summe der Werte durch n",
        $overline(x) = #cas.to-typst(_sum(raw)) / #n = #cas.to-typst(mean)$,
      ),
      e.eintrag(
        "varianz",
        if korrigiert { "Korrigierte Stichprobenvarianz (n − 1)" } else {
          "Empirische Varianz (n)"
        },
        $#sd-symbol^2 = #cas.to-typst(_sum(raw.map(v => cas.pow(cas.sub(v, mean), 2)))) / #(if korrigiert { n - 1 } else { n }) = #cas.to-typst(variance)$,
      ),
      e.eintrag(
        "quartile",
        "Median der Teilhälften ohne Gesamtmedian",
        $Q_1 = #cas.to-typst(q1), quad m = #cas.to-typst(median), quad Q_3 = #cas.to-typst(q3)$,
      ),
      e.eintrag("loesung", "Kennwerte", answer),
    ),
  )
}
#let haeufigkeiten(werte: (), anzahl: (), korrigiert: false) = {
  assert(werte.len() == anzahl.len() and werte.len() > 0)
  assert(
    anzahl.all(n => type(n) == int and n >= 0),
    message: "Absolute Häufigkeiten müssen nichtnegative ganze Zahlen sein.",
  )
  let expanded = ()
  for (v, n) in werte.zip(anzahl) { expanded += (v,) * n }
  daten(expanded, korrigiert: korrigiert)
}
#let verteilung(werte: (), wahrscheinlichkeiten: ()) = {
  assert(werte.len() == wahrscheinlichkeiten.len() and werte.len() > 0)
  let values = werte.map(_expr)
  assert(
    values.map(cas.canonical).dedup().len() == values.len(),
    message: "Verteilungswerte müssen eindeutig sein.",
  )
  for v in values { let _ = engine._reell(v) }
  let probs = wahrscheinlichkeiten.map(_prob)
  assert(
    _zero(cas.sub(_sum(probs), 1)),
    message: "Die Wahrscheinlichkeiten müssen sich exakt zu 1 summieren.",
  )
  let mean = _sum(values.zip(probs).map(pair => cas.mul(..pair)))
  let variance = _sum(
    values
      .zip(probs)
      .map(pair => cas.mul(
        cas.pow(cas.sub(pair.first(), mean), 2),
        pair.last(),
      )),
  )
  let largest = calc.max(..probs.map(engine._reell))
  let modes = values
    .zip(probs)
    .filter(pair => engine._reell(pair.last()) == largest)
    .map(pair => pair.first())
  let answer = $E(X) = #cas.to-typst(mean), quad V(X) = #cas.to-typst(variance), quad sigma = #cas.to-typst(cas.pow(variance, cas.div(1, 2)))$
  let tab = table(
    columns: 2,
    table.header($x$, $P(X=x)$),
    ..values.zip(probs).map(pair => pair.map(_show)).flatten(),
  )
  e.ergebnis(
    "verteilung",
    answer,
    probe: true,
    _werte: values,
    _probs: probs,
    werte: values.map(cas.to-typst),
    wahrscheinlichkeiten: probs.map(cas.to-typst),
    erwartungswert: cas.to-typst(mean),
    varianz: cas.to-typst(variance),
    standardabweichung: cas.to-typst(cas.pow(variance, cas.div(1, 2))),
    modalwerte: modes.map(cas.to-typst),
    tabelle: tab,
    schritte: (
      e.eintrag("verteilung", "Verteilung", tab),
      e.eintrag(
        "erwartungswert",
        "Werte mit Wahrscheinlichkeiten gewichten",
        $E(X) = #cas.to-typst(mean)$,
      ),
      e.eintrag(
        "varianz",
        "Quadratische Abweichungen gewichten",
        $V(X) = #cas.to-typst(variance)$,
      ),
      e.eintrag("loesung", "Kennwerte", answer),
    ),
  )
}
#let gewinn(X, einsatz: 0) = verteilung(
  werte: X._werte.map(v => cas.to-typst(cas.sub(v, _expr(einsatz)))),
  wahrscheinlichkeiten: X.wahrscheinlichkeiten,
)
#let gegenereignis(p) = cas.to-typst(_norm(cas.sub(1, _prob(p))))
#let pfadregel(probs) = cas.to-typst(_norm(
  probs.map(_prob).fold(cas.atom(1), cas.mul),
))
#let summenregel(probs) = {
  let total = _sum(probs.map(_prob))
  let _ = _prob(total)
  cas.to-typst(total)
}
#let laplace(guenstig: 1, moeglich: 6) = {
  assert(
    type(guenstig) == int
      and type(moeglich) == int
      and moeglich > 0
      and 0 <= guenstig
      and guenstig <= moeglich,
  )
  cas.to-typst(cas.div(guenstig, moeglich))
}
#let urne(anzahl: (:), ziehen: 1, zuruecklegen: true) = {
  assert(type(ziehen) == int and ziehen >= 0 and ziehen <= 20)
  assert(
    anzahl.len() > 0 and anzahl.values().all(n => type(n) == int and n >= 0),
    message: "Eine Urne benötigt nichtnegative ganzzahlige Bestände.",
  )
  let total = anzahl.values().sum()
  assert(
    total > 0 and (zuruecklegen or ziehen <= total),
    message: "Die Urne enthält nicht genügend Kugeln.",
  )
  assert(
    calc.pow(anzahl.len(), ziehen) <= 100000,
    message: "Dieser vollständige Ereignisbaum ist zu groß.",
  )
  let paths = ((folge: (), _p: cas.atom(1), bestand: anzahl, zweige: ()),)
  for _ in range(ziehen) {
    let next = ()
    for path in paths {
      let stock = path.bestand
      let sum = stock.values().sum()
      for (name, n) in stock {
        if n == 0 { continue }
        let p = cas.div(n, sum)
        let rest = stock
        if not zuruecklegen { rest.at(name) -= 1 }
        next.push((
          folge: path.folge + (name,),
          _p: cas.mul(path._p, p),
          bestand: rest,
          zweige: path.zweige + (cas.to-typst(p),),
        ))
      }
    }
    paths = next
  }
  assert(_zero(cas.sub(_sum(paths.map(p => p._p)), 1)))
  let tab = table(
    columns: 3,
    table.header([Pfad], [Zweige], [Wahrscheinlichkeit]),
    ..paths
      .map(p => (
        p.folge.join(" → "),
        p.zweige.map(math.equation).join($dot$),
        _show(p._p),
      ))
      .flatten(),
  )
  e.ergebnis(
    "urne",
    tab,
    probe: true,
    pfade: paths.map(p => p + (wahrscheinlichkeit: cas.to-typst(_norm(p._p)))),
    zuruecklegen: zuruecklegen,
    ziehen: ziehen,
    schritte: (
      e.eintrag("pfade", "Zweigprodukte und vollständige Pfade", tab),
    ),
  )
}
#let ereignisbaum(zweige) = {
  let walk(children, sequence, probability) = {
    assert(children.len() > 0)
    let probs = children.map(child => _prob(child.wahrscheinlichkeit))
    assert(
      _zero(cas.sub(_sum(probs), 1)),
      message: "Die Zweige jedes Knotens müssen sich zu 1 summieren.",
    )
    let paths = ()
    for (child, p) in children.zip(probs) {
      let seq = sequence + (child.ereignis,)
      let prob = cas.mul(probability, p)
      if child.at("kinder", default: ()).len() == 0 {
        paths.push((
          folge: seq,
          _p: prob,
          wahrscheinlichkeit: cas.to-typst(prob),
        ))
      } else { paths += walk(child.kinder, seq, prob) }
    }
    paths
  }
  let paths = walk(zweige, (), cas.atom(1))
  e.ergebnis(
    "urne",
    [#paths.len() vollständige Ereignispfade.],
    probe: true,
    pfade: paths,
    schritte: (
      e.eintrag("pfade", "Pfadprodukte", table(columns: 2, ..paths
          .map(p => (p.folge.join(" → "), _show(p._p)))
          .flatten())),
    ),
  )
}
#let vierfelder(
  ab: none,
  a-nicht-b: none,
  nicht-a-b: none,
  nicht-a-nicht-b: none,
  a: none,
  nicht-a: none,
  b: none,
  nicht-b: none,
  gesamt: none,
) = {
  let cells = ($u$, $v$, $w$, $z$).map(_expr)
  let specs = (
    (cells.at(0), ab),
    (cells.at(1), a-nicht-b),
    (cells.at(2), nicht-a-b),
    (cells.at(3), nicht-a-nicht-b),
    (cas.add(cells.at(0), cells.at(1)), a),
    (cas.add(cells.at(2), cells.at(3)), nicht-a),
    (cas.add(cells.at(0), cells.at(2)), b),
    (cas.add(cells.at(1), cells.at(3)), nicht-b),
    (_sum(cells), gesamt),
  )
  let rows = specs.filter(p => p.last() != none)
  assert(rows.len() > 0)
  let solved = algebra.gauss(rows, variablen: ($u$, $v$, $w$, $z$))
  assert(
    solved.status == "eine",
    message: "Vierfeldertafel ist widersprüchlich oder nicht eindeutig bestimmt.",
  )
  let values = (
    solved.werte.u,
    solved.werte.v,
    solved.werte.w,
    solved.werte.z,
  ).map(_expr)
  assert(
    values.all(v => engine._reell(v) >= 0),
    message: "Vierfeldertafel enthält negative Häufigkeiten.",
  )
  let total = _sum(values)
  assert(
    engine._reell(total) > 0,
    message: "Gesamthäufigkeit muss positiv sein.",
  )
  let tab = table(
    columns: 4,
    table.header([], [B], [nicht B], [Summe]),
    [A],
    _show(values.at(0)),
    _show(values.at(1)),
    _show(cas.add(values.at(0), values.at(1))),

    [nicht A],
    _show(values.at(2)),
    _show(values.at(3)),
    _show(cas.add(values.at(2), values.at(3))),

    [Summe],
    _show(cas.add(values.at(0), values.at(2))),
    _show(cas.add(values.at(1), values.at(3))),
    _show(total),
  )
  e.ergebnis(
    "vierfelder",
    tab,
    probe: true,
    _zellen: values,
    _gesamt: total,
    zellen: values.map(cas.to-typst),
    schritte: solved.schritte
      + (e.eintrag("vierfelder", "Zellen und Randsummen", tab),),
  )
}
// Events select the four disjoint elementary cells; and/or/complement are sets.
#let ereignis(name) = {
  let map = (
    A: (0, 1),
    B: (0, 2),
    "nicht A": (2, 3),
    "nicht B": (1, 3),
    "A&B": (0,),
    "A|B": (0, 1, 2),
    "alle": (0, 1, 2, 3),
    "keine": (),
  )
  assert(
    name in map,
    message: "Ereignis A, B, nicht A, nicht B, A&B oder A|B wählen.",
  )
  map.at(name)
}
#let und(A, B) = A.filter(i => B.contains(i))
#let oder(A, B) = (A + B).dedup().sorted()
#let nicht(A) = range(4).filter(i => not A.contains(i))
#let _event(value) = if type(value) == str { ereignis(value) } else { value }
#let _selected(X, args) = {
  assert(args.len() == 1, message: "Genau eine Ereigniswahl angeben.")
  let (name, limit) = args.pairs().first()
  assert(
    name
      in (
        "genau",
        "hoechstens",
        "mindestens",
        "mehr-als",
        "weniger-als",
        "zwischen",
      ),
    message: "Unbekannte Ereigniswahl.",
  )
  let bounds = if name == "zwischen" {
    assert(type(limit) == array and limit.len() == 2)
    limit
  } else { (limit,) }
  assert(
    bounds.all(k => (
      type(k) in (int, float) and k == k and calc.abs(k) != calc.inf
    )),
    message: "Ereignisgrenzen müssen endliche Zahlen sein.",
  )
  range(X.n + 1).filter(k => {
    if name == "genau" { k == limit } else if name == "hoechstens" {
      k <= limit
    } else if name == "mindestens" { k >= limit } else if name == "mehr-als" {
      k > limit
    } else if name == "weniger-als" { k < limit } else {
      assert(limit.len() == 2)
      limit.first() <= k and k <= limit.last()
    }
  })
}
#let wahrscheinlichkeit(X, ereignis: none, gegeben: none, ..auswahl) = {
  let term = none
  let number = none
  let exact = true
  let label = []
  let steps = ()
  if X.art == "binomial" {
    assert(
      ereignis == none and gegeben == none,
      message: "Binomialereignisse über genau/hoechstens/... wählen.",
    )
    let indices = _selected(X, auswahl.named())
    assert(auswahl.pos().len() == 0)
    label = [Ergebnisse: #indices.map(str).join(", ")]
    steps = X.schritte.slice(0, 2)
    steps.push(e.eintrag(
      "summe",
      "Wahrscheinlichkeiten der passenden Ergebnisse addieren",
      $P = sum_(k in #engine.loesungsmenge(indices.map(k => math.equation(str(k))))) binom(#str(X.n), k) #cas.to-typst(X._p)^k #cas.to-typst(cas.sub(1, X._p))^(#X.n - k)$,
    ))
    if X._pmf-exakt != none {
      term = _sum(indices.map(k => X._pmf-exakt.at(k)))
    } else {
      exact = false
      number = indices.map(k => X._pmf.at(k)).sum()
      assert(
        number > 0 or indices.len() == 0 or X.degeneriert != none,
        message: "Diese positive Wahrscheinlichkeit unterschreitet die numerische Darstellung; einen exakten Fall oder eine logarithmische Darstellung wählen.",
      )
    }
  } else if X.art == "vierfelder" {
    assert(auswahl.named().len() == 0 and ereignis != none)
    let event = _event(ereignis)
    assert(event.all(i => i in range(4)))
    let condition = if gegeben == none { range(4) } else { _event(gegeben) }
    let denominator = _sum(condition.map(i => X._zellen.at(i)))
    assert(
      not _zero(denominator),
      message: "Die Bedingung hat Wahrscheinlichkeit 0.",
    )
    term = _norm(cas.div(
      _sum(und(event, condition).map(i => X._zellen.at(i))),
      denominator,
    ))
    label = [Schnitt durch Wahrscheinlichkeit der Bedingung]
  } else if X.art == "urne" {
    assert(type(ereignis) == function and auswahl.named().len() == 0)
    let paths = X.pfade
    let condition = if gegeben == none { paths } else {
      paths.filter(p => gegeben(p.folge))
    }
    let denominator = _sum(condition.map(p => p._p))
    assert(
      not _zero(denominator),
      message: "Die Bedingung hat Wahrscheinlichkeit 0.",
    )
    term = _norm(cas.div(
      _sum(condition.filter(p => ereignis(p.folge)).map(p => p._p)),
      denominator,
    ))
    label = [Produkte passender vollständiger Pfade addieren]
  } else {
    assert(X.art == "verteilung" and type(ereignis) == function)
    term = _sum(
      X
        ._werte
        .zip(X._probs)
        .filter(pair => ereignis(engine._reell(pair.first())))
        .map(pair => pair.last()),
    )
    assert(
      gegeben == none,
      message: "Bedingte Ereignisse hier über eine Vierfeldertafel oder einen Ereignisbaum angeben.",
    )
  }
  if exact { number = engine._reell(term) }
  let answer = if exact { $P = #cas.to-typst(term)$ } else {
    e.runde(number, stellen: 8)
  }
  e.ergebnis(
    "wahrscheinlichkeit",
    answer,
    exakt: exact,
    probe: true,
    zahl: number,
    _term: term,
    exaktwert: if exact { cas.to-typst(term) } else { none },
    schritte: steps
      + (
        e.eintrag("ereignis", "Ereignis und Rechenregel", label),
        e.eintrag("loesung", "Wahrscheinlichkeit", answer),
      ),
  )
}
#let unabhaengig(T, A: "A", B: "B") = {
  let pa = wahrscheinlichkeit(T, ereignis: A)
  let pb = wahrscheinlichkeit(T, ereignis: B)
  let both = wahrscheinlichkeit(T, ereignis: und(_event(A), _event(B)))
  _zero(cas.sub(both._term, cas.mul(pa._term, pb._term)))
}
#let bayes(T, ereignis: "A", gegeben: "B") = wahrscheinlichkeit(
  T,
  ereignis: ereignis,
  gegeben: gegeben,
)
#let umgekehrter-baum(T, zuerst: "B") = {
  assert(zuerst in ("A", "B"), message: "Zuerst A oder B angeben.")
  let first = _event(zuerst)
  let second-name = if zuerst == "B" { "A" } else { "B" }
  let second = ereignis(second-name)
  (first, nicht(first))
    .zip((zuerst, "nicht " + zuerst))
    .map(pair => {
      let (event, label) = pair
      let probability = wahrscheinlichkeit(T, ereignis: event)
      (
        ereignis: label,
        zellen: event,
        wahrscheinlichkeit: probability.exaktwert,
        kinder: if _zero(probability._term) { () } else {
          (second, nicht(second))
            .zip((second-name, "nicht " + second-name))
            .map(child => (
              ereignis: child.last(),
              zellen: child.first(),
              wahrscheinlichkeit: wahrscheinlichkeit(
                T,
                ereignis: child.first(),
                gegeben: event,
              ).exaktwert,
            ))
        },
      )
    })
}
#let _binom(n, k) = {
  assert(type(n) == int and n >= 0 and type(k) == int)
  if k < 0 or k > n { return cas.atom(0) }
  let term = cas.atom(1)
  let count = calc.min(k, n - k)
  for i in range(1, count + 1) {
    term = cas.div(cas.mul(term, n - count + i), i)
  }
  _norm(term)
}
#let binomialkoeffizient(n, k) = cas.to-typst(_binom(n, k))
#let binomial(n: 20, p: 0.3, exakt: auto) = {
  assert(
    type(n) == int and 0 <= n and n <= 10000,
    message: "n muss ganzzahlig zwischen 0 und 10000 liegen.",
  )
  let prob = _prob(p)
  let q = cas.sub(1, prob)
  let pv = engine._reell(prob)
  let qv = engine._reell(q)
  let pmf = (0.0,) * (n + 1)
  let mode = if pv == 1 { n } else {
    calc.min(n, int(calc.floor((n + 1) * pv)))
  }
  pmf.at(mode) = 1.0
  if not _zero(prob) and not _zero(q) {
    for k in range(mode, n) {
      pmf.at(k + 1) = pmf.at(k) * (n - k) / (k + 1) * pv / qv
    }
    for k in range(1, mode + 1).rev() {
      pmf.at(k - 1) = pmf.at(k) * k / (n - k + 1) * qv / pv
    }
    let sum = pmf.sum()
    pmf = pmf.map(x => x / sum)
  }
  assert(exakt in (true, false, auto))
  let use-exact = if exakt == auto { n <= 60 } else { exakt }
  assert(
    not use-exact or n <= 300,
    message: "Exakte Binomialbrüche werden bis n = 300 unterstützt.",
  )
  let exact = if use-exact {
    range(n + 1).map(k => {
      if _zero(prob) or _zero(q) or n == 0 {
        cas.atom(if k == mode { 1 } else { 0 })
      } else {
        _norm(cas.mul(_binom(n, k), cas.pow(prob, k), cas.pow(q, n - k)))
      }
    })
  } else { none }
  if exact != none { assert(_zero(cas.sub(_sum(exact), 1))) }
  let mu = _norm(cas.mul(n, prob))
  let variance = _norm(cas.mul(mu, q))
  let modes = (mode,)
  if (
    mode > 0
      and 0 < pv
      and pv < 1
      and _zero(cas.sub(cas.mul(n + 1, prob), mode))
  ) { modes = (mode - 1, mode) }
  let answer = $X tilde B(#n,#cas.to-typst(prob)), quad #sym.mu = #cas.to-typst(mu), quad sigma^2 = #cas.to-typst(variance)$
  e.ergebnis(
    "binomial",
    answer,
    probe: true,
    n: n,
    p: pv,
    _p: prob,
    _pmf: pmf,
    _pmf-exakt: exact,
    erwartungswert: cas.to-typst(mu),
    varianz: cas.to-typst(variance),
    standardabweichung: cas.to-typst(cas.pow(variance, cas.div(1, 2))),
    modalwerte: modes,
    q: qv,
    degeneriert: if _zero(prob) { 0 } else if _zero(q) { 1 } else { none },
    schritte: (
      e.eintrag("modell", "Binomialmodell", answer),
      e.eintrag(
        "bernoulli",
        "Bernoulli-Formel",
        $P(X=k) = binom(#str(n), k) #cas.to-typst(prob)^k #cas.to-typst(q)^(#n - k)$,
      ),
      e.eintrag("kennwerte", "Erwartungswert und Varianz", answer),
    ),
  )
}
#let verteilungstabelle(X, kumuliert: false) = {
  if X.art == "verteilung" { return X.tabelle }
  assert(X.art == "binomial")
  let sum = cas.atom(0)
  let sum-float = 0.0
  let rows = ()
  for k in range(X.n + 1) {
    let value = if X._pmf-exakt != none {
      sum = cas.add(sum, X._pmf-exakt.at(k))
      _show(if kumuliert { sum } else { X._pmf-exakt.at(k) })
    } else {
      sum-float += X._pmf.at(k)
      e.runde(if kumuliert { sum-float } else { X._pmf.at(k) }, stellen: 8)
    }
    rows += (str(k), value)
  }
  table(
    columns: 2,
    table.header($k$, if kumuliert { $P(X <= k)$ } else { $P(X=k)$ }),
    ..rows,
  )
}
#let _exakt-mindestens(n, p, r) = {
  if r <= 0 { return cas.atom(1) }
  if r > n or _zero(p) { return cas.atom(0) }
  let q = cas.sub(1, p)
  if _zero(q) { return cas.atom(1) }
  let complement = r <= n - r + 1
  let lo = if complement { 0 } else { r }
  let hi = if complement { r - 1 } else { n }
  let term = cas.mul(_binom(n, lo), cas.pow(p, lo), cas.pow(q, n - lo))
  let sum = term
  for k in range(lo, hi) {
    term = cas.mul(term, cas.div(n - k, k + 1), cas.div(p, q))
    sum = cas.add(sum, term)
  }
  _norm(if complement { cas.sub(1, sum) } else { sum })
}
#let mindestversuche(p: 0.5, erfolge: 1, sicherheit: 0.95) = {
  let prob = _prob(p)
  let target = _prob(sicherheit)
  assert(type(erfolge) == int and erfolge >= 0)
  assert(
    not (_zero(prob) and erfolge > 0 and not _zero(target)),
    message: "Das Ziel ist mit p = 0 unmöglich.",
  )
  assert(
    not (
      _zero(cas.sub(target, 1))
        and not _zero(prob)
        and not _zero(cas.sub(prob, 1))
        and erfolge > 0
    ),
    message: "Sicherheit 1 ist bei 0 < p < 1 mit endlichem n nicht erreichbar.",
  )
  let passes(n) = {
    (
      engine._vorzeichen(cas.sub(_exakt-mindestens(n, prob, erfolge), target))
        >= 0
    )
  }
  let low = 0
  let high = calc.min(10000, calc.max(1, erfolge))
  if passes(0) { high = 0 } else {
    while not passes(high) {
      assert(
        high < 10000,
        message: "Die Mindestzahl liegt außerhalb des unterstützten Bereichs n ≤ 10000.",
      )
      low = high
      high = calc.min(10000, 2 * high)
    }
    while high - low > 1 {
      let mid = int((low + high) / 2)
      if passes(mid) { high = mid } else { low = mid }
    }
  }
  let current = wahrscheinlichkeit(binomial(n: high, p: p), mindestens: erfolge)
  let previous = if high == 0 { none } else {
    wahrscheinlichkeit(binomial(n: high - 1, p: p), mindestens: erfolge)
  }
  assert(passes(high) and (high == 0 or not passes(high - 1)))
  e.ergebnis(
    "mindestversuche",
    $n_min = #high$,
    probe: true,
    n: high,
    wahrscheinlichkeit: current,
    vorher: previous,
    schritte: (
      e.eintrag(
        "ziel",
        "Gesuchte Mindestzahl",
        $P(X >= #erfolge) >= #cas.to-typst(target)$,
      ),
      e.eintrag("probe", "n erreicht das Ziel", current.wert),
      e.eintrag("minimalitaet", "n − 1 erreicht das Ziel nicht", if previous
        == none { [n = 0 ist bereits minimal.] } else { previous.wert }),
    ),
  )
}
#let prognoseintervall(X, sicherheit: 0.95, um: "erwartungswert") = {
  assert(um == "erwartungswert")
  let target = engine._reell(_prob(sicherheit))
  assert(
    target > 0,
    message: "Eine positive Deckungswahrscheinlichkeit wählen.",
  )
  let mean = X.n * X.p
  let radii = range(X.n + 1).map(k => calc.abs(k - mean)).dedup().sorted()
  let selected = ()
  let coverage = 0.0
  let previous = 0.0
  let radius = 0.0
  for r in radii {
    radius = r
    selected = range(X.n + 1).filter(k => calc.abs(k - mean) <= r)
    let result = wahrscheinlichkeit(X, zwischen: (
      selected.first(),
      selected.last(),
    ))
    coverage = result.zahl
    let reached = if target == 1 and X.degeneriert == none {
      selected.len() == X.n + 1
    } else if result.exakt {
      engine._vorzeichen(cas.sub(result._term, _prob(sicherheit))) >= 0
    } else { coverage >= target }
    if reached { break }
    previous = coverage
  }
  assert(coverage >= target - 1e-14)
  let bounds = (selected.first(), selected.last())
  let answer = [#math.lr($[$ + $#bounds.first() #text(";") #bounds.last()$ + $]$); Deckung #e.runde(coverage, prozent: true).]
  e.ergebnis(
    "prognoseintervall",
    answer,
    exakt: X._pmf-exakt != none,
    probe: true,
    intervall: bounds,
    radius: radius,
    deckung: coverage,
    vorher: previous,
    konvention: "Kleinster Radius r um μ; enthalten sind alle erreichbaren ganzen k mit |k−μ|≤r. Bei nichtganzzahligem μ sind die ganzzahligen Endpunkte nicht zwingend gleich weit entfernt.",
    schritte: (
      e.eintrag("zentrum", "Erwartungswert als Zentrum", $mu = #mean$),
      e.eintrag("deckung", "Binomiale Deckung", answer),
      e.eintrag("minimalitaet", "Voriger kleinerer Radius", e.runde(
        previous,
        prozent: true,
      )),
    ),
  )
}
#let sigma-intervall(X, faktor: 1.96, sicherheit: 0.95) = {
  let target = engine._reell(_prob(sicherheit))
  let sd = calc.sqrt(X.n * X.p * (1 - X.p))
  assert(sd > 3, message: "Die Laplace-Bedingung σ > 3 ist nicht erfüllt.")
  assert(faktor > 0)
  let mean = X.n * X.p
  let lo = calc.max(0, int(calc.floor(mean - faktor * sd)))
  let hi = calc.min(X.n, int(calc.ceil(mean + faktor * sd)))
  if target == 1 {
    lo = 0
    hi = X.n
  }
  let result = wahrscheinlichkeit(X, zwischen: (lo, hi))
  while result.zahl < target {
    lo = calc.max(0, lo - 1)
    hi = calc.min(X.n, hi + 1)
    result = wahrscheinlichkeit(X, zwischen: (lo, hi))
  }
  e.ergebnis(
    "sigma-intervall",
    [Sigma-Näherung, binomial überprüft: $#lo #text(";") #hi$; #result.wert],
    exakt: false,
    probe: true,
    intervall: (lo, hi),
    deckung: result.zahl,
    schritte: (
      e.eintrag("laplace", "Laplace-Bedingung", $sigma = #sd > 3$),
      e.eintrag(
        "deckung",
        "Nach außen runden und binomial nachprüfen",
        result.wert,
      ),
    ),
  )
}

/// Bounds for the success probability; one-success targets have an exact formula.
#let p-grenze(n: 20, erfolge: 1, sicherheit: 0.95, toleranz: 1e-8) = {
  assert(
    type(n) == int
      and n > 0
      and type(erfolge) == int
      and 1 <= erfolge
      and erfolge <= n
      and toleranz > 0,
  )
  let target = _prob(sicherheit)
  let t = engine._reell(target)
  if erfolge == 1 {
    let value = _norm(cas.sub(1, cas.pow(cas.sub(1, target), cas.div(1, n))))
    return e.ergebnis(
      "p-grenze",
      $p >= #cas.to-typst(value)$,
      probe: true,
      p: engine._reell(value),
      exaktwert: cas.to-typst(value),
      schritte: (
        e.eintrag(
          "gegenereignis",
          "Mindestens ein Erfolg",
          $1-(1-p)^#n >= #cas.to-typst(target)$,
        ),
        e.eintrag(
          "auflösen",
          "Auf [0;1] monoton nach p auflösen",
          $p >= #cas.to-typst(value)$,
        ),
      ),
    )
  }
  let lo = 0.0
  let hi = 1.0
  if t == 0 { hi = 0 } else if t == 1 { lo = 1 } else {
    while hi - lo > toleranz {
      let mid = (lo + hi) / 2
      if (
        wahrscheinlichkeit(binomial(n: n, p: mid), mindestens: erfolge).zahl
          >= t
      ) { hi = mid } else { lo = mid }
    }
  }
  e.ergebnis(
    "p-grenze",
    [Numerische Grenze im Intervall #repr((lo, hi))],
    exakt: false,
    probe: true,
    p: (lo + hi) / 2,
    intervall: (lo, hi),
    fehlergrenze: (hi - lo) / 2,
    schritte: (
      e.eintrag(
        "bisektion",
        "Monotone Binomialwahrscheinlichkeit in p",
        [Bisektion auf $[0;1]$ mit Breite ≤ #toleranz; Vergleiche verwenden Gleitkommazahlen.],
      ),
    ),
  )
}
#let k-grenze(X, sicherheit: 0.95, ereignis: "mindestens") = {
  assert(ereignis in ("mindestens", "hoechstens"))
  let target = engine._reell(_prob(sicherheit))
  let found = none
  for k in range(X.n + 1) {
    let args = (:)
    args.insert(ereignis, k)
    let result = wahrscheinlichkeit(X, ..args)
    let passes = if target == 1 {
      if X.degeneriert == 0 {
        if ereignis == "mindestens" { k <= 0 } else { true }
      } else if X.degeneriert == 1 {
        if ereignis == "mindestens" { true } else { k >= X.n }
      } else { if ereignis == "mindestens" { k == 0 } else { k == X.n } }
    } else { result.zahl >= target }
    if passes {
      found = k
      if ereignis == "hoechstens" { break }
    }
  }
  let answer = if found == none { [Keine passende Grenze.] } else {
    $k = #found$
  }
  let adjacent = if found == none { none } else if ereignis == "mindestens" {
    found + 1
  } else { found - 1 }
  let args = (:)
  if adjacent != none { args.insert(ereignis, adjacent) }
  e.ergebnis("k-grenze", answer, probe: true, k: found, schritte: (
    e.eintrag("grenze", "Ganzzahlige Schwelle", answer),
    e.eintrag("probe", "Benachbarte strengere Grenze", if adjacent == none {
      []
    } else { wahrscheinlichkeit(X, ..args).wert }),
  ))
}
#let binomial-aus-kennwerten(
  erwartungswert: 1,
  varianz: none,
  standardabweichung: none,
) = {
  assert((varianz == none) != (standardabweichung == none))
  let mu = _expr(erwartungswert)
  let variance = if varianz != none { _expr(varianz) } else {
    cas.pow(_expr(standardabweichung), 2)
  }
  assert(
    engine._vorzeichen(mu) > 0 and engine._vorzeichen(variance) >= 0,
    message: "Bei μ = 0 sind n und p nicht eindeutig bestimmbar.",
  )
  let p = _norm(cas.sub(1, cas.div(variance, mu)))
  let _ = _prob(p)
  assert(not _zero(p))
  let trials = _norm(cas.div(mu, p))
  let literal = cas.canonical(trials)
  assert(
    literal.match(regex("^[0-9]+$")) != none,
    message: "Die Kennwerte liefern keine ganzzahlige Versuchszahl.",
  )
  binomial(n: int(literal), p: cas.to-typst(p))
}
#let kombinationen(n, k, geordnet: false, zuruecklegen: false) = {
  assert(type(n) == int and type(k) == int and n >= 0 and k >= 0)
  if k == 0 { return cas.to-typst(1) }
  if n == 0 or (not zuruecklegen and k > n) { return cas.to-typst(0) }
  if not geordnet {
    return binomialkoeffizient(if zuruecklegen { n + k - 1 } else { n }, k)
  }
  if zuruecklegen { return cas.to-typst(cas.pow(n, k)) }
  cas.to-typst(_norm(range(n - k + 1, n + 1).fold(cas.atom(1), cas.mul)))
}
// Park–Miller generator: integer arithmetic remains within signed 64 bits.
#let _random(seed) = {
  assert(type(seed) == int)
  calc.rem(calc.abs(seed), 2147483646) + 1
}
#let simuliere(X, anzahl: 100, seed: 1) = {
  assert(type(anzahl) == int and 0 < anzahl and anzahl <= 100000)
  let state = _random(seed)
  let draws = ()
  for _ in range(anzahl) {
    if X.art == "urne" {
      state = calc.rem(state * 16807, 2147483647)
      let u = state / 2147483647
      let cumulative = 0.0
      let chosen = X.pfade.last().folge
      for path in X.pfade {
        cumulative += engine._reell(path._p)
        if u < cumulative {
          chosen = path.folge
          break
        }
      }
      draws.push(chosen)
    } else {
      assert(X.art == "binomial")
      let successes = 0
      for _ in range(X.n) {
        state = calc.rem(state * 16807, 2147483647)
        if state / 2147483647 < X.p { successes += 1 }
      }
      draws.push(successes)
    }
  }
  e.ergebnis(
    "simulation",
    [Simulation: #anzahl Versuche, Startwert #seed.],
    exakt: false,
    probe: true,
    daten: draws,
    seed: seed,
    theorie: X,
    schritte: (
      e.eintrag("simulation", "Reproduzierbare simulierte Daten", repr(draws)),
    ),
  )
}
#let stichprobe(werte, anzahl: 10, seed: 1, zuruecklegen: true) = {
  assert(
    werte.len() > 0
      and type(anzahl) == int
      and anzahl >= 0
      and (zuruecklegen or anzahl <= werte.len()),
  )
  let state = _random(seed)
  let pool = werte
  let sample = ()
  for _ in range(anzahl) {
    state = calc.rem(state * 16807, 2147483647)
    let index = int(calc.floor(state / 2147483647 * pool.len()))
    sample.push(pool.at(index))
    if not zuruecklegen { let _ = pool.remove(index) }
  }
  sample
}
#let boxplot(D, breite: 8, hoehe: 1) = cetz.canvas({
  import cetz.draw: content, line, rect
  let minimum = engine._reell(_expr(D.minimum))
  let maximum = engine._reell(_expr(D.maximum))
  let span = calc.max(maximum - minimum, 1)
  let coord(v) = (engine._reell(_expr(v)) - minimum) / span * breite
  let (q1, q3) = D.quartile.map(coord)
  line((0, 0), (coord(D.maximum), 0))
  rect((q1, -hoehe / 2), (q3, hoehe / 2), fill: blue.lighten(85%))
  for value in (
    D.minimum,
    D.quartile.first(),
    D.median,
    D.quartile.last(),
    D.maximum,
  ).dedup(key: v => cas.canonical(_expr(v))) {
    let x = coord(value)
    line((x, -hoehe / 2), (x, hoehe / 2))
    content((x, -hoehe), math.equation(value))
  }
})
#let histogramm(X, auswahl: (:), breite: 10, hoehe: 4) = {
  let values = if X.art == "binomial" { range(X.n + 1) } else {
    X._werte.map(engine._reell)
  }
  let probs = if X.art == "binomial" { X._pmf } else {
    X._probs.map(engine._reell)
  }
  let selected = if auswahl.len() == 0 { () } else { _selected(X, auswahl) }
  let top = calc.max(..probs)
  cetz.canvas({
    import cetz.draw: content, line, rect
    let dx = breite / values.len()
    line((0, 0), (breite, 0))
    line((0, 0), (0, hoehe))
    content((-0.8, hoehe), e.runde(top, stellen: 3))
    for (i, value) in values.enumerate() {
      rect(
        (i * dx + 0.05 * dx, 0),
        ((i + 1) * dx - 0.05 * dx, probs.at(i) / top * hoehe),
        fill: if selected.contains(value) { red } else { blue },
        stroke: none,
      )
      if values.len() <= 30 { content(((i + 0.5) * dx, -0.4), str(value)) }
    }
    content((breite / 2, -0.9), [Ergebnis])
    content((-1.2, hoehe / 2), [P])
  })
}
#let diagramm(D, art: "saeulen", breite: 8, hoehe: 4) = {
  assert(art in ("saeulen", "streifen", "kreis"))
  if art == "saeulen" {
    let X = verteilung(
      werte: D._werte.map(cas.to-typst),
      wahrscheinlichkeiten: D._anzahl.map(n => cas.to-typst(cas.div(n, D.n))),
    )
    return histogramm(X, breite: breite, hoehe: hoehe)
  }
  cetz.canvas({
    import cetz.draw: arc, content, line, rect
    let start = 0.0
    let colors = (blue, red, green, orange, purple)
    for (i, n) in D._anzahl.enumerate() {
      let fraction = n / D.n
      if art == "streifen" {
        rect(
          (start * breite, 0),
          ((start + fraction) * breite, 1),
          fill: colors.at(calc.rem(i, colors.len())),
        )
        content(((start + fraction / 2) * breite, 1.5), _show(D._werte.at(i)))
      } else {
        let angle = start * 360deg
        let end = (start + fraction) * 360deg
        let radius = hoehe / 2
        line((0, 0), (radius * calc.cos(angle), radius * calc.sin(angle)))
        arc(
          (radius * calc.cos(angle), radius * calc.sin(angle)),
          start: angle,
          stop: end,
          radius: radius,
        )
        content(
          (
            1.4 * radius * calc.cos((angle + end) / 2),
            1.4 * radius * calc.sin((angle + end) / 2),
          ),
          [#_show(D._werte.at(i)) #e.runde(fraction, prozent: true)],
        )
      }
      start += fraction
    }
  })
}
