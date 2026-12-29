// School analysis helpers. The teacher API uses exact, displayable values;
// Symbolica payloads stay inside the module.
#import "@preview/symbolica:0.1.0" as cas
#import "equations.typ": lgs
#import "ergebnisse.typ" as ergebnisse
#import "bereiche.typ" as bereiche
#let _schritt = ergebnisse.eintrag
#let _log = cas.function("log", namespace: "symbolica")

#let _dezimal(s) = {
  let parts = s.replace("E", "e").split("e")
  let exponent = if parts.len() == 2 { int(parts.at(1)) } else { 0 }
  let digits = parts.first().split(".")
  let places = if digits.len() == 2 { digits.at(1).len() } else { 0 }
  let numerator = int(digits.join(""))
  let power = places - exponent
  if power >= 0 { cas.div(numerator, cas.pow(10, power)) } else {
    cas.mul(numerator, cas.pow(10, -power))
  }
}

// Rebuild math containers so decimal literals become fractions *before*
// Symbolica parses them. Do not convert through floating-point CAS output.
#let _exakter-inhalt(value) = {
  if type(value) == array { return value.map(_exakter-inhalt) }
  if type(value) != content { return value }
  let fields = value.fields()
  let kind = repr(value.func())
  if kind == "equation" { return _exakter-inhalt(fields.body) }
  // Vorzeichen aus `_zeige` sind als math.class markiert; gerechnet wird mit dem Inhalt.
  if kind == "class" { return _exakter-inhalt(fields.body) }
  if kind == "h" { return [ ] }
  // In school notation e is Euler's number. Symbolica treats a plain Latin
  // e as a parameter, so turn this notation into its built-in exp function.
  if (
    kind == "attach"
      and "t" in fields
      and fields.base.fields().at("text", default: none) in ("e", "𝑒")
  ) {
    let argument = _exakter-inhalt(fields.t)
    return $exp(#argument)$.body
  }
  if fields.at("text", default: none) in ("e", "𝑒") { return $exp(1)$.body }
  // `str(-1)` liefert einen einzigen Text „−1“ mit Unicode-Minus; Symbolica liest das
  // Minus nur als eigenes Zeichen.
  if (
    "text" in fields
      and type(fields.text) == str
      and fields.text.starts-with("−")
      and fields.text.len() > "−".len()
  ) {
    return $-$.body + _exakter-inhalt(text(fields.text.slice("−".len())))
  }
  if (
    "text" in fields
      and type(fields.text) == str
      and fields.text.match(regex("^[+-]?[0-9]+\.[0-9]+$")) != none
  ) {
    return cas.to-typst(_dezimal(fields.text))
  }
  if kind == "sequence" {
    // Schulterme: Eine Zahl oder ein Buchstabe direkt vor einer runden Klammer ist ein
    // Faktor, kein Funktionsaufruf – 3(y + 2), 2x(x - y), a(a + b). Typst legt das wie
    // f(x) ab; Symbolica liest es nur mit Leerzeichen als Produkt.
    let kinder = fields.children
    // Schulschreibweise „12 : 3“: Der Doppelpunkt teilt von links nach rechts,
    // 12 : 3 · 2 = (12 : 3) · 2. Symbolica kennt kein „:“, daher als Bruch.
    let geteilt(k) = type(k) == content and k.fields().at("text", default: none) in (":", "∶")
    let leer(k) = type(k) == content and repr(k.func()) == "space"
    if kinder.any(geteilt) {
      let aus = ()
      let i = 0
      while i < kinder.len() {
        let k = kinder.at(i)
        if not geteilt(k) {
          aus.push(k)
          i += 1
          continue
        }
        while aus.len() > 0 and leer(aus.last()) { let _ = aus.pop() }
        assert(aus.len() > 0, message: "Vor „:“ fehlt der Dividend.")
        let links = aus.pop()
        let j = i + 1
        while j < kinder.len() and leer(kinder.at(j)) { j += 1 }
        assert(j < kinder.len(), message: "Nach „:“ fehlt der Divisor.")
        let rechts = kinder.at(j)
        if rechts.fields().at("text", default: none) in ("−", "-") and j + 1 < kinder.len() {
          j += 1
          rechts = rechts + kinder.at(j)
        }
        aus.push(math.frac(links, rechts))
        i = j + 1
      }
      kinder = aus
    }
    let neu = ()
    for (i, kind) in kinder.enumerate() {
      neu.push(_exakter-inhalt(kind))
      let naechstes = kinder.at(i + 1, default: none)
      if (
        naechstes != none
          and repr(naechstes.func()) == "lr"
          and repr(naechstes.body.func()) == "sequence"
          and naechstes.body.children.first().fields().at("text", default: none) == "("
          and type(kind.fields().at("text", default: none)) == str
          and kind.text.match(regex("^([0-9]+(\\.[0-9]+)?|\\p{L})$")) != none
          and kind.text not in ("e", "𝑒")
      ) { neu.push([ ]) }
    }
    return neu.join()
  }
  // Symbolica verwirft tiefgestellte Indizes: x_1 + 2x_2 würde zu 3x.
  assert(
    not (kind == "attach" and "b" in fields),
    message: "Indizes wie x_1 werden beim Rechnen nicht unterschieden; bitte verschiedene Buchstaben (x, y, z) verwenden.",
  )
  let positional = (
    equation: ("body",),
    attach: ("base",),
    frac: ("num", "denom"),
    lr: ("body",),
    root: ("index", "radicand"),
    op: ("text",),
  )
  if kind not in positional { return value }
  for (key, field) in fields { fields.insert(key, _exakter-inhalt(field)) }
  if kind == "root" and "index" not in fields {
    return math.sqrt(fields.remove("radicand"), ..fields)
  }
  let args = ()
  for key in positional.at(kind) {
    if key in fields { args.push(fields.remove(key)) }
  }
  (value.func())(..args, ..fields)
}

#let _argument(call) = {
  let rendered = cas.to-typst(call)
  let items = if repr(rendered.func()) == "sequence" {
    rendered.fields().children
  } else { (rendered,) }
  let args = items.filter(c => repr(c.func()) == "lr")
  assert(
    args.len() == 1,
    message: "Diese Funktionsargumente werden nicht unterstützt.",
  )
  cas.math(_exakter-inhalt(args.first()))
}


#let _ausdruck(value) = {
  if (
    type(value) == dictionary
      and value.at("_mathora-ergebnis", default: false)
      and value.at("_term", default: none) != none
  ) { return value._term }
  if type(value) == dictionary and value.at("_mathora", default: false) {
    return value._term
  }
  if type(value) == content {
    let term = cas.math(_exakter-inhalt(value))
    for atom in cas.indeterminates(term) {
      if cas.canonical(atom).starts-with("ln(") {
        term = cas.replace(term, atom, cas.math(_log(_argument(atom))))
      }
    }
    return term
  }
  if type(value) == float {
    assert(
      value != calc.inf and value != -calc.inf and value == value,
      message: "Bitte eine endliche Zahl angeben.",
    )
    return _dezimal(str(value))
  }
  cas.atom(value)
}
#let _normal(term) = cas.cancel(cas.expand(term))
#let _null(term) = cas.canonical(_normal(term)) == "0"
#let _einsetzen(term, variable, stelle) = _normal(cas.replace(
  term,
  variable,
  _ausdruck(stelle),
))
#let _reell(term) = {
  let value = cas.evaluate(term)
  assert(
    value.im == 0
      and value.re != calc.inf
      and value.re != -calc.inf
      and value.re == value.re,
    message: "Der Wert ist keine endliche reelle Zahl. Prüfen Sie den Definitionsbereich und die Parameter.",
  )
  value.re
}
#let _vorzeichen(term) = {
  if _null(term) { return 0 }
  let literal = cas.canonical(_normal(term))
  if literal.match(regex("^-?[0-9]+(/[0-9]+)?$")) != none {
    return if literal.starts-with("-") { -1 } else { 1 }
  }
  let value = _reell(term)
  assert(
    value != 0,
    message: "Das Vorzeichen lässt sich numerisch nicht sicher bestimmen.",
  )
  if value < 0 { -1 } else { 1 }
}
// n = k² · m mit quadratfreiem m.
#let _quadratfrei(n) = {
  let k = 1
  let m = n
  let p = 2
  while p * p <= m {
    while calc.rem(m, p * p) == 0 {
      m = calc.quo(m, p * p)
      k *= p
    }
    p += 1
  }
  (k, m)
}
#let _hat-wurzel(term) = cas.canonical(term).match(regex("\\^\\(-?[0-9]+/2\\)")) != none
// Teilweise radizieren über das Quadrat: Ist t² ein Monom c · x^a · y^b, wird
// t = ± k/q · x^(a div 2) … · √(m · x^(a mod 2) …). Variablen gelten wie in der
// Schule als nicht negativ; das Vorzeichen kommt aus t an der Stelle 1.
#let _wurzel-monom(term) = {
  let s = _normal(cas.mul(term, term))
  if _null(s) or cas.terms(s).len() != 1 { return none }
  let vars = cas.indeterminates(s, enter-functions: false)
  if vars.any(v => cas.canonical(v).match(regex("^[A-Za-z][A-Za-z0-9_]*$")) == none) {
    return none
  }
  let exps = ()
  for v in vars {
    let e = cas.canonical(_normal(cas.div(cas.mul(cas.derivative(s, v), v), s)))
    if e.match(regex("^[0-9]+$")) == none { return none }
    exps.push(int(e))
  }
  let c = s
  for (v, e) in vars.zip(exps) { c = _normal(cas.div(c, cas.pow(v, e))) }
  let literal = cas.canonical(c)
  if literal.match(regex("^[0-9]+(/[0-9]+)?$")) == none { return none }
  let teile = literal.split("/")
  let p = int(teile.first())
  let q = if teile.len() == 2 { int(teile.last()) } else { 1 }
  let (k, m) = _quadratfrei(p * q)
  let probe = term
  for v in vars { probe = cas.replace(probe, v, 1) }
  let wert = cas.evaluate(probe)
  if wert.im != 0 or wert.re == 0 { return none }
  let aussen = cas.div(if wert.re < 0 { -k } else { k }, q)
  let innen = cas.atom(m)
  for (v, e) in vars.zip(exps) {
    aussen = cas.mul(aussen, cas.pow(v, calc.quo(e, 2)))
    if calc.rem(e, 2) == 1 { innen = cas.mul(innen, v) }
  }
  if cas.canonical(innen) == "1" { aussen } else {
    cas.mul(aussen, cas.pow(innen, cas.div(1, 2)))
  }
}
// Wurzelterme vereinfachen: √108/√3 = 6, √8 + √2 = 3√2, √(3x)·√(12x³) = 6x².
#let _wurzeln(term) = {
  if not _hat-wurzel(term) { return term }
  let ganz = _wurzel-monom(term)
  if ganz != none { return ganz }
  cas.terms(term).map(x => {
    let r = _wurzel-monom(x)
    if r == none { x } else { r }
  }).fold(cas.atom(0), cas.add)
}
#let _schulinhalt(value) = {
  if type(value) != content { return value }
  let fields = value.fields()
  let kind = repr(value.func())
  if kind == "sequence" { return fields.children.map(_schulinhalt).join() }
  if kind == "attach" and "t" in fields and repr(fields.t.func()) == "frac" {
    let power = fields.t.fields()
    let denominator = power.denom.fields().at("text", default: none)
    let zaehler = power.num.fields().at("text", default: none)
    // x^(3/2) = x √x, x^(5/2) = x² √x
    if (
      denominator == "2"
        and type(zaehler) == str
        and zaehler.match(regex("^[0-9]+$")) != none
        and int(zaehler) > 1
        and calc.odd(int(zaehler))
    ) {
      let q = calc.quo(int(zaehler), 2)
      let b = _schulinhalt(fields.base)
      return (if q == 1 { b } else { math.attach(b, t: str(q)) }) + math.sqrt(b)
    }
    if (
      zaehler == "1"
        and denominator in ("2", "3")
    ) {
      let basis = fields.base
      // (3x)^(1/2) → √(3x) ohne die Klammern des Potenzschreibens
      if repr(basis.func()) == "lr" {
        let innen = basis.body
        if repr(innen.func()) == "sequence" and innen.children.len() >= 2 {
          let ks = innen.children
          if ks.first().fields().at("text", default: none) == "(" and ks.last().fields().at("text", default: none) == ")" {
            basis = ks.slice(1, ks.len() - 1).join()
          }
        }
      }
      return if denominator == "2" {
        math.sqrt(_schulinhalt(basis))
      } else { math.root(3, _schulinhalt(basis)) }
    }
  }
  if kind == "op" {
    let collect(c) = if type(c) != content { "" } else if (
      "text" in c.fields() and type(c.fields().text) == str
    ) { c.fields().text } else if repr(c.func()) == "sequence" {
      c.fields().children.map(collect).join()
    } else if "base" in c.fields() { collect(c.fields().base) } else { "" }
    if collect(fields.text) == "log" { return math.op("ln") }
  }
  let positional = (
    equation: ("body",),
    attach: ("base",),
    frac: ("num", "denom"),
    lr: ("body",),
    root: ("index", "radicand"),
    op: ("text",),
  )
  if kind not in positional { return value }
  for (key, v) in fields { fields.insert(key, _schulinhalt(v)) }
  if kind == "root" and "index" not in fields {
    return math.sqrt(fields.remove("radicand"), ..fields)
  }
  let args = ()
  for key in positional.at(kind) {
    if key in fields { args.push(fields.remove(key)) }
  }
  (value.func())(..args, ..fields)
}
#let _zeige(term) = {
  if cas.canonical(term).starts-with("-") and cas.terms(term).len() == 1 {
    // Ausdrücklich als Vorzeichen: Ein eigenes `$-$` würde in einer
    // umgebenden Formel (etwa nach „|“) als Rechenzeichen mit Abstand gesetzt.
    math.class("unary", $-$.body) + _schulinhalt(cas.to-typst(cas.neg(term)))
  } else { _schulinhalt(cas.to-typst(term)) }
}
#let _gruppe(term) = if cas.terms(term).len() > 1 {
  $lr((#_zeige(term)))$
} else { _zeige(term) }

// Exact rational coefficient p/q as a terminating decimal ("0,0012"), or none
// when q has prime factors other than 2 and 5 (then the fraction stays).
#let _dezimalzahl(coefficient) = {
  let literal = cas.canonical(_normal(coefficient))
  if literal.match(regex("^-?[0-9]+(/[0-9]+)?$")) == none { return none }
  let parts = literal.split("/")
  let p = int(parts.first())
  let q = if parts.len() == 2 { int(parts.last()) } else { 1 }
  let rest = q
  for prime in (2, 5) { while calc.rem(rest, prime) == 0 { rest = int(rest / prime) } }
  if rest != 1 { return none }
  let stellen = 0
  while calc.rem(calc.abs(p) * calc.pow(10, stellen), q) != 0 and stellen < 15 { stellen += 1 }
  if calc.rem(calc.abs(p) * calc.pow(10, stellen), q) != 0 { return none }
  let ziffern = str(calc.quo(calc.abs(p) * calc.pow(10, stellen), q))
  if stellen > 0 {
    while ziffern.len() <= stellen { ziffern = "0" + ziffern }
    ziffern = ziffern.slice(0, ziffern.len() - stellen) + "," + ziffern.slice(ziffern.len() - stellen)
  }
  text((if p < 0 { "−" } else { "" }) + ziffern)
}
#let _koeffizient(term, dezimal) = {
  let d = if dezimal { _dezimalzahl(term) } else { none }
  if d == none { _zeige(term) } else { d }
}

#let _summe(terms, dezimal: false) = {
  let result = []
  let first = true
  for (coefficient, monomial) in terms {
    if _null(coefficient) { continue }
    let negative = if cas.is-constant(coefficient) {
      _vorzeichen(coefficient) < 0
    } else {
      (
        cas.terms(coefficient).len() == 1
          and cas.canonical(coefficient).starts-with("-")
      )
    }
    let magnitude = if negative { cas.neg(coefficient) } else { coefficient }
    if not first {
      result += if negative { $-$ } else { $+$ }
    } else if negative { result += $-$ }
    if monomial == none { result += _koeffizient(magnitude, dezimal) } else {
      if not _null(cas.sub(magnitude, 1)) {
        let factor = _koeffizient(magnitude, dezimal)
        if cas.terms(magnitude).len() > 1 {
          factor = math.lr($($ + factor + $)$)
        }
        result += factor
      }
      result += monomial
    }
    first = false
  }
  math.equation(if first { $0$ } else { result })
}

// Ein Polynom in mehreren Variablen in Schulform: ausmultipliziert, nach absteigendem
// Gesamtgrad, bei gleichem Grad alphabetisch, Konstante zuletzt (4a² − 12ab + 9b²).
// Liefert none, wenn der Term kein Polynom ist.
#let _schulform(term, dezimal: false) = {
  let t = _normal(term)
  let vars = cas
    .indeterminates(t, enter-functions: false)
    .filter(v => cas.canonical(v).match(regex("^[A-Za-z][A-Za-z0-9_]*$")) != none)
    .sorted(key: cas.canonical)
  if vars.len() == 0 {
    return if cas.is-constant(t) { math.equation(_koeffizient(t, dezimal)) } else { none }
  }
  let eintraege = ()
  for (key, c) in cas.coefficient-list(cas.expand(t), vars) {
    if not cas.is-constant(c) { return none }
    let exps = ()
    for v in vars {
      let e = cas.canonical(_normal(cas.div(cas.mul(cas.derivative(key, v), v), key)))
      if e.match(regex("^[0-9]+$")) == none { return none }
      exps.push(int(e))
    }
    let rest = key
    for (v, e) in vars.zip(exps) { rest = _normal(cas.div(rest, cas.pow(v, e))) }
    if not _null(cas.sub(rest, 1)) { return none }
    eintraege.push((exps: exps, c: c))
  }
  let sortiert = eintraege.sorted(key: e => (-e.exps.sum(), e.exps.map(x => -x)))
  _summe(dezimal: dezimal, sortiert.map(e => {
    let teile = vars
      .zip(e.exps)
      .filter(p => p.last() > 0)
      .map(((v, x)) => if x == 1 { cas.to-typst(v) } else {
        math.attach(cas.to-typst(v), t: str(x))
      })
    (e.c, if teile.len() == 0 { none } else { teile.join() })
  }))
}

#let _epotenzen(value, variable) = {
  if type(value) == array {
    return value.map(v => _epotenzen(v, variable)).flatten()
  }
  if type(value) != content { return () }
  let fields = value.fields()
  let result = ()
  if repr(value.func()) == "attach" and "t" in fields {
    let base = _ausdruck(fields.base)
    if (
      cas.canonical(base) == "𝑒" and cas.contains(_ausdruck(fields.t), variable)
    ) { result.push(_ausdruck(value)) }
  }
  for field in fields.values() { result += _epotenzen(field, variable) }
  result.dedup(key: cas.canonical)
}
// Ein Produkt aus Polynom und e-Funktion zusammengefasst: −x · e^(1−x) statt
// e^(1−x) − e^(1−x)(1 + x). Symbolica sortiert solche Ableitungen nicht so; der
// Faktor wird durch Ersetzen der e-Potenz gewonnen und mit einer Probe bestätigt.
#let _e-form(term, variable, dezimal: false) = {
  for call in _epotenzen(cas.to-typst(term), variable) {
    let q = _normal(cas.replace(term, call, 1))
    if _epotenzen(cas.to-typst(q), variable).len() > 0 { continue }
    if cas.contains(q, call) or not _null(cas.sub(term, cas.mul(q, call))) { continue }
    let e = _schulinhalt(cas.to-typst(call))
    if _null(cas.sub(q, 1)) { return math.equation(e) }
    if _null(cas.add(q, 1)) { return math.equation(math.class("unary", $-$.body) + e) }
    let poly = _schulform(q, dezimal: dezimal)
    let faktor = if poly == none { _gruppe(q) } else if cas.terms(_normal(q)).len() > 1 {
      math.lr($($ + poly.body + $)$)
    } else { poly.body }
    return math.equation(faktor + $dot$ + e)
  }
  none
}

#let _formel(term, variable: none, dezimal: false) = {
  let sonst() = {
    let e = if variable == none { none } else { _e-form(term, variable, dezimal: dezimal) }
    if e == none { math.equation(_zeige(term)) } else { e }
  }
  if variable == none { return sonst() }
  let terms = ()
  for (key, coefficient) in cas.coefficient-list(cas.expand(term), variable) {
    if cas.contains(coefficient, variable) {
      return sonst()
    }
    let power = _normal(cas.div(
      cas.mul(cas.derivative(key, variable), variable),
      key,
    ))
    let literal = cas.canonical(power)
    if literal.match(regex("^[0-9]+$")) == none {
      return sonst()
    }
    terms.push((int(literal), coefficient))
  }
  _summe(
    dezimal: dezimal,
    terms
      .sorted(key: pair => -pair.first())
      .map(pair => {
        let (power, coefficient) = pair
        let monomial = if power == 0 { none } else if power == 1 {
          cas.to-typst(variable)
        } else { math.attach(cas.to-typst(variable), t: str(power)) }
        (coefficient, monomial)
      }),
  )
}
#let _lineare-formel(term, variables, dezimal: false) = {
  let terms = variables.map(v => (cas.coefficient(term, v), cas.to-typst(v)))
  let constant = term
  for v in variables { constant = cas.replace(constant, v, 0) }
  _summe(terms + ((constant, none),), dezimal: dezimal)
}

// Keep input denominator exclusions even if the CAS cancels them later.
#let _nenner(value, variable) = {
  if type(value) == array {
    return value.map(v => _nenner(v, variable)).flatten()
  }
  if type(value) != content { return () }
  let fields = value.fields()
  let result = ()
  if repr(value.func()) == "frac" {
    let denominator = _ausdruck(fields.denom)
    if not cas.is-constant(denominator) or _null(denominator) {
      result.push(denominator)
    }
  }
  if repr(value.func()) == "attach" and "t" in fields {
    let exponent = _ausdruck(fields.t)
    if cas.is-constant(exponent) and _reell(exponent) < 0 {
      let base = _ausdruck(fields.base)
      if cas.contains(base, variable) { result.push(base) }
    }
  }
  for field in fields.values() { result += _nenner(field, variable) }
  result
}
#let _radikanden(value) = {
  if type(value) == array { return value.map(_radikanden).flatten() }
  if type(value) != content { return () }
  let fields = value.fields()
  let result = ()
  if repr(value.func()) == "root" {
    let index = fields.at("index", default: $2$)
    let order = _reell(_ausdruck(index))
    if calc.rem(order, 2) == 0 {
      result.push((term: _ausdruck(fields.radicand), strikt: false))
    }
  }
  if repr(value.func()) == "attach" and "t" in fields {
    let power = _ausdruck(fields.t)
    if cas.is-constant(power) {
      let s = cas.canonical(power).split("/")
      if s.len() == 2 and calc.rem(int(s.last()), 2) == 0 {
        result.push((term: _ausdruck(fields.base), strikt: _reell(power) < 0))
      }
    }
  }
  for field in fields.values() { result += _radikanden(field) }
  result
}
#let _zulaessig(f, x) = {
  let number = _reell(_ausdruck(x))
  (
    (f.bereich == none or bereiche.enthaelt(f.bereich, number))
      and f._nenner.all(n => not _null(_einsetzen(n, f._variable, x)))
      and f._restriktionen.all(r => if r.strikt {
        _vorzeichen(_einsetzen(r.term, f._variable, x)) > 0
      } else { _vorzeichen(_einsetzen(r.term, f._variable, x)) >= 0 })
  )
}
#let _funktion(
  term,
  variable,
  name,
  nenner: (),
  restriktionen: (),
  bereich: none,
  dezimal: false,
) = (
  _mathora: true,
  _dezimal: dezimal,
  _term: term,
  _variable: variable,
  _nenner: nenner,
  _restriktionen: restriktionen,
  bereich: bereich,
  name: name,
  variable: cas.to-typst(variable),
  formel: _formel(term, variable: variable, dezimal: dezimal),
  graph: t => {
    if bereich != none {
      assert(
        bereiche.enthaelt(bereich, t),
        message: "Die Stelle liegt außerhalb des gewählten Definitionsbereichs.",
      )
    }
    for r in restriktionen {
      assert(
        if r.strikt { _vorzeichen(_einsetzen(r.term, variable, t)) > 0 } else {
          _vorzeichen(_einsetzen(r.term, variable, t)) >= 0
        },
        message: "Der Wert ist keine endliche reelle Zahl im Definitionsbereich.",
      )
    }
    for n in nenner {
      assert(
        not _null(_einsetzen(n, variable, t)),
        message: "Die Funktion ist an dieser Stelle nicht definiert.",
      )
    }
    _reell(_einsetzen(term, variable, t))
  },
)
#let _wert(f, stelle) = {
  if f.at("_stueckweise", default: false) {
    let x = _reell(_ausdruck(stelle))
    assert(
      not f.at("_kritisch", default: ()).contains(x),
      message: "Die stückweise Funktion ist an dieser Stelle nicht differenzierbar.",
    )
    let matches = f._teile.filter(t => bereiche.enthaelt(t.bereich, x))
    assert(
      matches.len() == 1,
      message: "Die stückweise Funktion ist an dieser Stelle nicht eindeutig definiert.",
    )
    return _wert(matches.first().funktion, stelle)
  }
  if f.bereich != none {
    assert(
      bereiche.enthaelt(f.bereich, _reell(_ausdruck(stelle))),
      message: "Die Stelle liegt außerhalb des gewählten Definitionsbereichs.",
    )
  }
  for r in f._restriktionen {
    assert(
      if r.strikt {
        _vorzeichen(_einsetzen(r.term, f._variable, stelle)) > 0
      } else { _vorzeichen(_einsetzen(r.term, f._variable, stelle)) >= 0 },
      message: "Der Wert ist keine endliche reelle Zahl im Definitionsbereich.",
    )
  }
  for n in f._nenner {
    assert(
      not _null(_einsetzen(n, f._variable, stelle)),
      message: "Die Funktion ist an dieser Stelle nicht definiert.",
    )
  }
  let result = _einsetzen(f._term, f._variable, stelle)
  if cas.is-constant(result) { let _ = _reell(result) }
  result
}
#let _polynom(f) = {
  assert(
    f._nenner.len() == 0,
    message: "Diese Berechnung unterstützt ganzrationale Funktionen ohne Definitionslücken.",
  )
  let terms = cas.coefficient-list(cas.expand(f._term), f._variable)
  for (key, coefficient) in terms {
    assert(
      not cas.contains(coefficient, f._variable)
        and cas.is-constant(coefficient),
      message: "Diese Berechnung benötigt eine ganzrationale Funktion mit festgelegten reellen Koeffizienten.",
    )
    let _ = _reell(coefficient)
    let exponent = _normal(cas.div(
      cas.mul(cas.derivative(key, f._variable), f._variable),
      key,
    ))
    assert(
      cas.canonical(exponent).match(regex("^[0-9]+$")) != none,
      message: "Diese Berechnung unterstützt ganzrationale Funktionen mit nichtnegativen ganzzahligen Exponenten.",
    )
  }
}
#let _loesungen(equations, variables) = {
  let result = cas.solve(equations, variables, domain: "real")
  assert(
    result.coverage == "complete",
    message: "Die Lösungsmenge ist nicht vollständig gesichert. Legen Sie zuerst die Parameter fest.",
  )
  assert(
    result.branches.all(branch => branch.point),
    message: "Die Bedingungen sind nicht eindeutig: Es gibt freie Variablen oder zusätzliche Einschränkungen.",
  )
  result.branches.map(branch => branch.values)
}
#let _exp-argument(call) = {
  let rendered = cas.to-typst(call)
  if repr(rendered.func()) == "attach" { return _ausdruck(rendered.fields().t) }
  _argument(call)
}
#let _nullstellen(f, intervall: none) = {
  assert(
    not _null(f._term),
    message: "Die Nullfunktion hat unendlich viele Nullstellen.",
  )
  if cas.is-constant(f._term) { return () }
  let functions = cas
    .indeterminates(f._term, enter-functions: false)
    .filter(t => (
      cas.canonical(t).contains("(") and cas.contains(t, f._variable)
    ))
  functions += _epotenzen(cas.to-typst(f._term), f._variable)
  let term = f._term
  if functions.len() > 0 {
    assert(
      functions.len() == 1,
      message: "Die vollständige Nullstellensuche unterstützt hier genau eine affine exp-/sin-/cos-Funktion.",
    )
    let call = functions.first()
    let head = if cas.canonical(call).starts-with("𝑒^") { "exp" } else {
      cas.canonical(call).split("(").first()
    }
    let arg = if head == "exp" { _exp-argument(call) } else { _argument(call) }
    let slope = _normal(cas.derivative(arg, f._variable))
    let offset = _normal(cas.replace(arg, f._variable, 0))
    assert(
      cas.is-constant(slope) and cas.is-constant(offset) and not _null(slope),
      message: "Ein affines Funktionsargument mit Steigung ≠ 0 ist erforderlich.",
    )
    if head == "exp" {
      // Ersetzen statt Dividieren: Symbolica vereinfacht 𝑒^(1−x−(1−x)) nicht zu 1.
      let polynomial = _normal(cas.replace(term, call, 1))
      if (
        _epotenzen(cas.to-typst(polynomial), f._variable).len() == 0
          and _null(cas.sub(term, cas.mul(polynomial, call)))
      ) {
        return _nullstellen(
          _funktion(polynomial, f._variable, f.name),
          intervall: intervall,
        ).filter(x => _zulaessig(f, x))
      }
    }
    let amplitude = _normal(cas.coefficient(term, call))
    let shift = _normal(cas.replace(term, call, 0))
    assert(
      cas.is-constant(amplitude)
        and not _null(amplitude)
        and cas.is-constant(shift)
        and _null(cas.sub(term, cas.add(cas.mul(amplitude, call), shift))),
      message: "Diese Funktionsfamilie wird für die vollständige Nullstellensuche nicht unterstützt.",
    )
    let target = _normal(cas.neg(cas.div(shift, amplitude)))
    if head == "exp" {
      if _vorzeichen(target) <= 0 { return () }
      let x = _normal(cas.div(cas.sub(cas.math(_log(target)), offset), slope))
      return if _zulaessig(f, x) { (x,) } else { () }
    }
    assert(
      head in ("sin", "cos") and intervall != none,
      message: "Periodische Nullstellen benötigen ein endliches Suchintervall.",
    )
    let t = _reell(target)
    if t < -1 or t > 1 { return () }
    let inverse = cas.function(
      if head == "sin" { "asin" } else { "acos" },
      namespace: "symbolica",
    )
    let angle = cas.math(inverse(target))
    let pi = _ausdruck($pi$)
    let phases = if head == "sin" { (angle, cas.sub(pi, angle)) } else {
      (angle, cas.neg(angle))
    }
    let low = _reell(_ausdruck(intervall.first()))
    let high = _reell(_ausdruck(intervall.last()))
    let roots = ()
    for phase in phases {
      let transformed = (
        cas.add(cas.mul(slope, _ausdruck(low)), offset),
        cas.add(cas.mul(slope, _ausdruck(high)), offset),
      )
        .map(_reell)
        .sorted()
      let kmin = int(calc.ceil(
        (transformed.first() - _reell(phase)) / (2 * calc.pi) - 1e-12,
      ))
      let kmax = int(calc.floor(
        (transformed.last() - _reell(phase)) / (2 * calc.pi) + 1e-12,
      ))
      for k in range(kmin, kmax + 1) {
        let x = _normal(cas.div(
          cas.sub(cas.add(phase, cas.mul(2, pi, k)), offset),
          slope,
        ))
        if _zulaessig(f, x) { roots.push(x) }
      }
    }
    return roots.dedup(key: cas.canonical).sorted(key: _reell)
  }
  assert(
    cas
      .indeterminates(term)
      .all(v => (
        cas.is-constant(v) or cas.canonical(v) == cas.canonical(f._variable)
      )),
    message: "Diese Berechnung benötigt festgelegten reellen Koeffizienten; Scharparameter zuerst einsetzen.",
  )
  // Complete exact solver coverage establishes these roots even when a
  // radical identity such as cbrt(2)^3 = 2 cannot be simplified by cancel.
  _loesungen((term,), (f._variable,))
    .map(v => v.first())
    .filter(x => _zulaessig(f, x))
    .sorted(key: _reell)
}
#let _derivative(f, order) = {
  assert(
    type(order) == int and order >= 0,
    message: "Die Ableitungsordnung muss eine nichtnegative ganze Zahl sein.",
  )
  let term = f._term
  for _ in range(order) { term = cas.derivative(term, f._variable) }
  let name = if order == 0 { f.name } else {
    math.attach(f.name, t: math.primes(order))
  }
  _funktion(
    term,
    f._variable,
    name,
    nenner: f._nenner,
    restriktionen: f._restriktionen,
    bereich: f.bereich,
    dezimal: f.at("_dezimal", default: false),
  )
}
#let _extremtyp(f, stelle, stationaer: false) = {
  if not stationaer and not _null(_wert(_derivative(f, 1), stelle)) {
    return none
  }
  let df = _derivative(f, 2)
  let order = 2
  while not _null(df._term) {
    assert(
      order <= 30,
      message: "Die Extrempunktklassifikation ist für diese Funktion nicht gesichert.",
    )
    let value = _wert(df, stelle)
    if not _null(value) {
      if calc.rem(order, 2) != 0 { return none }
      return if _vorzeichen(value) < 0 { "Hochpunkt" } else { "Tiefpunkt" }
    }
    df = _derivative(df, 1)
    order += 1
  }
  none
}
#let _wendetyp(f, stelle, kandidat: false) = {
  let df = _derivative(f, 2)
  if (not kandidat and not _null(_wert(df, stelle))) or _null(df._term) {
    return none
  }
  df = _derivative(df, 1)
  let order = 1
  while not _null(df._term) {
    assert(
      order <= 30,
      message: "Der Krümmungswechsel ist für diese Funktion nicht gesichert.",
    )
    if not _null(_wert(df, stelle)) {
      if calc.rem(order, 2) == 0 { return none }
      return if _null(_wert(_derivative(f, 1), stelle)) { "Sattelpunkt" } else {
        "Wendepunkt"
      }
    }
    df = _derivative(df, 1)
    order += 1
  }
  none
}
#let _punktdaten(f, x, art) = {
  let y = _wert(f, x)
  let dezimal = f.at("_dezimal", default: false)
  // `_x`/`_y` keep the exact terms: displayed content does not always survive a
  // round trip back into a term (long decimals, implicit roots).
  // `.x`/`.y` sind zum Anzeigen, `.koordinaten` zum Weiterrechnen.
  (
    art: art,
    x: _koeffizient(x, dezimal),
    y: _koeffizient(y, dezimal),
    koordinaten: (_reell(x), _reell(y)),
    _x: x,
    _y: y,
  )
}

/// Definiert eine Funktion einmal für Formeln, Berechnungen und Graphen.
/// Dezimalzahlen im Term werden als exakte Dezimalbrüche gelesen.
/// `dezimal: true` zeigt abbrechende Koeffizienten in `.formel` als Dezimalzahlen
/// (0,0012 statt 3/2500), auch in allen Ableitungen; gerechnet wird weiter exakt.
/// Ergebnis: `.formel`, `.graph`, `.name` und `.variable`.
#let funktion(term, variable: $x$, name: $f$, bereich: none, dezimal: false) = {
  let variable = _ausdruck(variable)
  assert(
    cas.indeterminates(variable).len() == 1
      and cas.canonical(variable).match(regex("^[a-zA-Z][a-zA-Z0-9_]*$"))
        != none,
    message: "Bitte ein einzelnes Variablensymbol angeben, zum Beispiel $x$ oder $t$.",
  )
  let expression = _ausdruck(term)
  let restrictions = _radikanden(term)
  for atom in cas.indeterminates(expression) {
    if cas.canonical(atom).starts-with("log(") {
      restrictions.push((term: _argument(atom), strikt: true))
    }
  }
  _funktion(
    expression,
    variable,
    name,
    nenner: _nenner(term, variable),
    restriktionen: restrictions,
    bereich: bereich,
    dezimal: dezimal,
  )
}

/// Zeigt nur die Funktionsgleichung einer bereits berechneten Funktion.
/// Verwendet deren Namen und Variable; `block: false` setzt die Lösung inline.
#let loesung(f, block: true) = {
  if type(f) == dictionary and f.at("_mathora-ergebnis", default: false) {
    return ergebnisse.loesung(f, block: block)
  }
  assert(
    type(f) == dictionary and f.at("_mathora", default: false),
    message: "Bitte eine Mathora-Funktion angeben, zum Beispiel aus funktion oder steckbrief.",
  )
  math.equation(block: block, $#f.name lr((#f.variable)) = #f.formel$)
}

/// Liefert eine neue Funktion, zum Beispiel `ableitung(f, ordnung: 2)`.
#let ableitung(f, ordnung: 1) = {
  if f.at("_stueckweise", default: false) {
    let parts = f._teile.map(p => (
      p + (funktion: ableitung(p.funktion, ordnung: ordnung))
    ))
    let critical = if ordnung == 0 { () } else {
      range(f._teile.len() - 1)
        .filter(i => {
          let x = f._teile.at(i).bereich.bis
          range(ordnung + 1).any(order => {
            not _null(cas.sub(
              _wert(_derivative(f._teile.at(i).funktion, order), x),
              _wert(_derivative(f._teile.at(i + 1).funktion, order), x),
            ))
          })
        })
        .map(i => f._teile.at(i).bereich.bis)
    }
    let graph(x) = {
      assert(
        not critical.contains(x),
        message: "Die stückweise Funktion ist an dieser Stelle nicht differenzierbar.",
      )
      let matches = parts.filter(p => bereiche.enthaelt(p.bereich, x))
      assert(matches.len() == 1)
      (matches.first().funktion.graph)(x)
    }
    return (
      f
        + (
          _teile: parts,
          _kritisch: critical,
          name: math.attach(f.name, t: math.primes(ordnung)),
          formel: math.cases(..parts.map(p => (
            p.funktion.formel + [ für ] + bereiche.darstellung(p.bereich)
          ))),
          graph: graph,
        )
    )
  }
  let result = _derivative(f, ordnung)
  let steps = ()
  let input = f
  for order in range(ordnung) {
    let output = _derivative(input, 1)
    let terms = cas.terms(input._term)
    if terms.len() > 1 {
      steps.push(_schritt(
        "summenregel-" + str(order + 1),
        "Summenregel: Summanden einzeln ableiten",
        lgs(..terms.map(t => (
          $lr((#_formel(t, variable: f._variable)))'$,
          _formel(cas.derivative(t, f._variable), variable: f._variable),
        ))),
      ))
    }
    let polynomial-rules = ()
    for (key, coefficient) in cas.coefficient-list(
      input._term,
      input._variable,
    ) {
      if cas.contains(coefficient, input._variable) { continue }
      let exponent = _normal(cas.div(
        cas.mul(cas.derivative(key, input._variable), input._variable),
        key,
      ))
      if not cas.is-constant(exponent) { continue }
      let term = cas.mul(coefficient, key)
      polynomial-rules.push((
        $lr((#_formel(term, variable: input._variable)))'$,
        _formel(
          cas.derivative(term, input._variable),
          variable: input._variable,
        ),
      ))
    }
    if polynomial-rules.len() > 0 {
      steps.push(_schritt(
        "potenzregel-" + str(order + 1),
        "Potenz- und Faktorregel: (a·xⁿ)′ = a·n·xⁿ⁻¹",
        lgs(..polynomial-rules),
      ))
    }
    let calls = cas
      .indeterminates(input._term, enter-functions: false)
      .filter(t => (
        cas.contains(t, input._variable)
          and cas.canonical(t).split("(").first() in ("sin", "cos", "log")
      ))
    if calls.len() == 1 {
      let call = calls.first()
      let amplitude = _normal(cas.coefficient(input._term, call))
      let offset = _normal(cas.replace(input._term, call, 0))
      if cas.is-constant(amplitude) and cas.is-constant(offset) {
        let arg = _argument(call)
        steps.push(_schritt(
          "kettenregel-" + str(order + 1),
          "Kettenregel: äußere Ableitung mal innere Ableitung",
          [
            $g = #_zeige(arg), quad g' = #_zeige(cas.derivative(arg, input._variable))$
            $lr((#_zeige(call)))' = #_zeige(cas.derivative(call, input._variable))$
          ],
        ))
      }
    }
    let powers = _epotenzen(cas.to-typst(input._term), input._variable)
    if powers.len() == 1 {
      let v = powers.first()
      let u = _normal(cas.div(input._term, v))
      let du = cas.derivative(u, input._variable)
      let dv = cas.derivative(v, input._variable)
      // Den Produktregel-Schritt nur zeigen, wenn er sich symbolisch bestätigen lässt;
      // e^(1 - x) = e · e^(-x) erkennt der CAS nicht immer. Die Ableitung selbst
      // ist davon unabhängig.
      if (
        not cas.contains(u, v)
          and _null(cas.sub(output._term, cas.add(cas.mul(du, v), cas.mul(u, dv))))
      ) {
        steps.push(_schritt(
          "produktregel-" + str(order + 1),
          "Produktregel u′v + uv′",
          $u = #cas.to-typst(u), quad v = #cas.to-typst(v), quad u' = #cas.to-typst(du), quad v' = #cas.to-typst(dv)$,
        ))
        steps.push(_schritt(
          "kettenregel-" + str(order + 1),
          "Kettenregel für die Exponentialfunktion",
          $g = #cas.to-typst(_exp-argument(v)), quad g' = #cas.to-typst(cas.derivative(_exp-argument(v), input._variable)), quad (e^g)' = g' e^g$,
        ))
      }
    }
    steps.push(_schritt(
      "ableitung-" + str(order + 1),
      "Ableitung vereinfachen",
      loesung(output),
    ))
    input = output
  }
  (
    result
      + (schritte: steps + (_schritt("loesung", "Ergebnis", loesung(result)),))
  )
}

/// Liefert den exakten Funktionswert als darstellbare Mathematik.
#let wert(f, stelle) = _zeige(_wert(f, stelle))

/// Liefert einen numerischen Funktionswert, zum Beispiel für weitere Zahlenrechnungen.
#let zahl(f, stelle) = (f.graph)(stelle)

/// Reelle Nullstellen einer ganzrationalen Funktion, aufsteigend und ohne Wiederholungen.
/// Ein optionales geschlossenes `intervall: (a, b)` begrenzt die Suche.
#let nullstellen(f, intervall: none) = {
  let roots = _nullstellen(f, intervall: intervall)
  if intervall != none {
    assert(
      intervall.len() == 2
        and _reell(_ausdruck(intervall.first()))
          <= _reell(_ausdruck(intervall.last())),
      message: "Bitte ein Intervall (a, b) mit a <= b angeben.",
    )
    roots = roots.filter(x => (
      _reell(_ausdruck(intervall.first())) <= _reell(x)
        and _reell(x) <= _reell(_ausdruck(intervall.last()))
    ))
  }
  roots.map(_zeige)
}

// Certify an entire interval from its domain boundaries, not from a sampling grid.
#let _regulaer(f, von, bis) = {
  let limits = (_reell(_ausdruck(von)), _reell(_ausdruck(bis))).sorted()
  let lo = limits.first()
  let hi = limits.last()
  assert(
    _zulaessig(f, lo) and _zulaessig(f, hi),
    message: "Das Integral benötigt ein Intervall ohne Definitionslücken.",
  )
  for n in f._nenner {
    assert(
      _nullstellen(_funktion(n, f._variable, $n$), intervall: (lo, hi)).all(
        x => _reell(x) < lo or _reell(x) > hi,
      ),
      message: "Das Integral benötigt ein Intervall ohne Definitionslücken oder Polstellen.",
    )
  }
  for r in f._restriktionen {
    let boundary = _funktion(r.term, f._variable, $r$)
    let roots = if _null(r.term) { () } else {
      _nullstellen(boundary, intervall: (lo, hi)).filter(x => (
        lo < _reell(x) and _reell(x) < hi
      ))
    }
    let cuts = (lo,) + roots.map(_reell) + (hi,)
    for (l, h) in cuts.slice(0, -1).zip(cuts.slice(1)) {
      let sign = _vorzeichen(_wert(boundary, (l + h) / 2))
      assert(
        if r.strikt { sign > 0 and roots.len() == 0 } else { sign >= 0 },
        message: "Das Integral verlässt den reellen Definitionsbereich.",
      )
    }
  }
}

/// Setzt ein Array exakter Werte als Lösungsmenge, auch die leere Menge.
#let loesungsmenge(werte) = {
  if werte.len() == 0 { return $nothing$ }
  // Semikolon wie bei Intervallen: Das Komma ist Dezimalzeichen.
  math.lr($brace.l$ + werte.join($#text(";") space$) + $brace.r$)
}

/// Lokale Hoch- und Tiefpunkte einer ganzrationalen Funktion.
/// Prüft auch Fälle wie x^4; stationäre Wendepunkte werden nicht als Extrema ausgegeben.
// Filtert berechnete Punkte: `art: "Hochpunkt"` lässt nur diese Art übrig,
// `bei: 2` liefert genau den einen Punkt an dieser Stelle (kein Array).
#let _auswahl(punkte, art, bei, was) = {
  if art != none {
    punkte = punkte.filter(p => lower(p.art) == lower(art))
  }
  if bei == none { return punkte }
  let x = _reell(_ausdruck(bei))
  let treffer = punkte.filter(p => calc.abs(p.koordinaten.first() - x) < 1e-9)
  assert(
    treffer.len() == 1,
    message: "An der Stelle " + repr(bei) + " liegt kein "
      + (if art == none { was } else { art }) + ".",
  )
  treffer.first()
}

/// Extrempunkte als Liste. `art: "Hochpunkt"` oder `"Tiefpunkt"` filtert,
/// `bei: 2` liefert direkt den einen Punkt an der Stelle 2.
#let extrempunkte(f, intervall: none, art: none, bei: none) = {
  let df = _derivative(f, 1)
  if _null(df._term) { return _auswahl((), art, bei, "Extrempunkt") }
  let points = ()
  for x in _nullstellen(df, intervall: intervall) {
    if not _zulaessig(f, x) { continue }
    if (
      intervall != none
        and not (
          _reell(_ausdruck(intervall.first())) < _reell(x)
            and _reell(x) < _reell(_ausdruck(intervall.last()))
        )
    ) { continue }
    let typ = _extremtyp(f, x, stationaer: true)
    if typ != none { points.push(_punktdaten(f, x, typ)) }
  }
  _auswahl(points, art, bei, "Extrempunkt")
}

/// Wendepunkte und Sattelpunkte einer ganzrationalen Funktion.
/// Prüft den Krümmungswechsel, auch wenn die dritte Ableitung verschwindet.
#let wendepunkte(f, intervall: none, art: none, bei: none) = {
  let ddf = _derivative(f, 2)
  if _null(ddf._term) { return _auswahl((), art, bei, "Wendepunkt") }
  let points = ()
  for x in _nullstellen(ddf, intervall: intervall) {
    if not _zulaessig(f, x) { continue }
    let typ = _wendetyp(f, x, kandidat: true)
    if typ != none { points.push(_punktdaten(f, x, typ)) }
  }
  _auswahl(points, art, bei, "Wendepunkt")
}

/// Gibt Punktdaten als Tabelle mit Art, x und y aus.
#let punkttabelle(punkte) = {
  if punkte.len() == 0 { return [Keine entsprechenden Punkte.] }
  table(
    columns: 3,
    table.header([*Art*], $x$, $y$),
    ..punkte.map(p => (p.art, p.x, p.y)).flatten(),
  )
}

/// Eine Stammfunktion ohne freie Integrationskonstante.
/// Die Integration muss vollständig sein; F' = f wird automatisch geprüft.
#let stammfunktion(f, konstante: 0, an: none) = {
  let result = cas.integrate-with-steps(f._term, f._variable)
  assert(
    result.complete,
    message: "Es konnte keine vollständige Stammfunktion bestimmt werden.",
  )
  assert(
    _null(cas.sub(cas.derivative(result.result, f._variable), f._term)),
    message: "Die Stammfunktion konnte durch Ableiten nicht bestätigt werden.",
  )
  let term = cas.add(result.result, _ausdruck(konstante))
  let restrictions = f._restriktionen
  for call in cas
    .indeterminates(term, enter-functions: false)
    .filter(t => (
      cas.canonical(t).starts-with("log(") and cas.contains(t, f._variable)
    )) {
    let argument = _argument(call)
    if an != none and _vorzeichen(_einsetzen(argument, f._variable, an)) < 0 {
      let positive = cas.neg(argument)
      term = cas.replace(term, call, cas.math(_log(positive)))
      restrictions.push((term: positive, strikt: true))
    } else { restrictions.push((term: argument, strikt: true)) }
  }
  assert(
    _null(cas.sub(cas.derivative(term, f._variable), f._term)),
    message: "Die reelle Stammfunktion wurde nicht bestätigt.",
  )
  let F = _funktion(
    term,
    f._variable,
    $F$,
    nenner: f._nenner,
    restriktionen: restrictions,
    bereich: f.bereich,
  )
  (
    F
      + (
        schritte: result
          .steps
          .enumerate()
          .map(pair => _schritt(
            "integration-" + str(pair.first() + 1),
            pair.last().description,
            [Rechenkernschritt: #math.equation(_zeige(pair.last().input)) → #math.equation(_zeige(pair.last().output))],
          ))
          + (
            _schritt("loesung", "Stammfunktion", loesung(F)),
            _schritt("probe", "Ableiten bestätigt den Integranden", loesung(
              ableitung(F),
            )),
          ),
      )
  )
}

#let _integral(f, von, bis) = {
  if f.at("_stueckweise", default: false) {
    let a = _reell(_ausdruck(von))
    let b = _reell(_ausdruck(bis))
    if a > b { return cas.neg(_integral(f, bis, von)) }
    assert(
      f._teile.first().bereich.von <= a and b <= f._teile.last().bereich.bis,
      message: "Das Integral liegt außerhalb der Teilintervalle.",
    )
    let total = cas.atom(0)
    for part in f._teile {
      let lo = calc.max(a, part.bereich.von)
      let hi = calc.min(b, part.bereich.bis)
      if lo < hi { total = cas.add(total, _integral(part.funktion, lo, hi)) }
    }
    return _normal(total)
  }
  _regulaer(f, von, bis)
  let _ = _reell(_ausdruck(von))
  let _ = _reell(_ausdruck(bis))
  let F = stammfunktion(f, an: cas.to-typst(cas.div(
    cas.add(_ausdruck(von), _ausdruck(bis)),
    2,
  )))
  _normal(cas.sub(_wert(F, bis), _wert(F, von)))
}
/// Bestimmtes, orientiertes Integral einer ganzrationalen Funktion.
/// Vertauschte Grenzen kehren das Vorzeichen um.
#let integral(f, von, bis) = cas.to-typst(_integral(f, von, bis))

/// Flächeninhalt: Teilintegrale an allen Nullstellen trennen und Beträge addieren.
/// Mit `zwischen: g` wird die Fläche zwischen f und g berechnet.
#let flaeche(f, von, bis, zwischen: none) = {
  _regulaer(f, von, bis)
  if zwischen != none {
    _regulaer(zwischen, von, bis)
    assert(
      cas.canonical(f._variable) == cas.canonical(zwischen._variable),
      message: "Beide Funktionen müssen dieselbe Variable verwenden.",
    )
    f = _funktion(
      cas.sub(f._term, zwischen._term),
      f._variable,
      f.name,
      nenner: f._nenner + zwischen._nenner,
      restriktionen: f._restriktionen + zwischen._restriktionen,
    )
  }
  let a = _ausdruck(von)
  let b = _ausdruck(bis)
  assert(
    _reell(a) <= _reell(b),
    message: "Für einen Flächeninhalt muss von <= bis gelten.",
  )
  if _null(f._term) or _null(cas.sub(a, b)) { return cas.to-typst(0) }
  _regulaer(f, von, bis)
  let roots = _nullstellen(f, intervall: (von, bis)).filter(x => (
    _reell(a) < _reell(x) and _reell(x) < _reell(b)
  ))
  let grenzen = (a,) + roots + (b,)
  let F = stammfunktion(f, an: cas.to-typst(cas.div(cas.add(a, b), 2)))
  let sum = cas.atom(0)
  for i in range(grenzen.len() - 1) {
    let value = _normal(cas.sub(_wert(F, grenzen.at(i + 1)), _wert(
      F,
      grenzen.at(i),
    )))
    sum = cas.add(sum, if _vorzeichen(value) < 0 { cas.neg(value) } else {
      value
    })
  }
  cas.to-typst(_normal(sum))
}

/// Mittlerer Funktionswert einer ganzrationalen Funktion auf [von; bis].
#let mittelwert(f, von, bis) = {
  assert(
    _reell(_ausdruck(von)) < _reell(_ausdruck(bis)),
    message: "Für den Mittelwert muss von < bis gelten.",
  )
  cas.to-typst(cas.div(_integral(f, von, bis), cas.sub(
    _ausdruck(bis),
    _ausdruck(von),
  )))
}

/// Tangentenfunktion an der Stelle x0 mit exakt berechneter Steigung.
#let tangente(f, x0) = {
  let m = _wert(_derivative(f, 1), x0)
  let y0 = _wert(f, x0)
  let term = cas.add(y0, cas.mul(m, cas.sub(
    f._variable,
    _ausdruck(x0),
  )))
  let result = _funktion(cas.expand(term), f._variable, $t$)
  assert(
    _null(cas.sub(_wert(result, x0), y0))
      and _null(cas.sub(_wert(_derivative(result, 1), x0), m)),
  )
  (
    result
      + (
        schritte: (
          _schritt("steigung", "Steigung am Berührpunkt", $m = #_zeige(m)$),
          _schritt(
            "punktform",
            "Punkt-Steigungs-Form",
            $#result.name lr((#result.variable)) = #_gruppe(m) lr((#result.variable - #_gruppe(_ausdruck(x0)))) + #_zeige(y0)$,
          ),
          _schritt("loesung", "Tangentenfunktion", loesung(result)),
          _schritt(
            "probe",
            "Berührpunkt und Steigung geprüft",
            $#result.name lr((#_zeige(_ausdruck(x0)))) = #_zeige(y0), quad #result.name' lr((#_zeige(_ausdruck(x0)))) = #_zeige(m)$,
          ),
        ),
      )
  )
}

/// Stoppt die Übersetzung, wenn zwei Werte oder Funktionsterme nicht exakt übereinstimmen.
#let pruefe(
  ist,
  soll,
  meldung: "Die mathematische Probe ist fehlgeschlagen.",
) = {
  assert(_null(cas.sub(_ausdruck(ist), _ausdruck(soll))), message: meldung)
}

#let _flach(body) = {
  if repr(body.func()) == "sequence" {
    body.fields().children.map(_flach).flatten()
  } else { (body,) }
}
#let _gleichung(row) = {
  if type(row) == array {
    assert(
      row.len() == 2,
      message: "Eine Gleichung als Paar benötigt eine linke und eine rechte Seite.",
    )
    return (links: _ausdruck(row.first()), rechts: _ausdruck(row.last()))
  }
  assert(
    type(row) == content,
    message: "Bitte Gleichungen als Mathematik oder als Paare (links, rechts) angeben.",
  )
  let body = if repr(row.func()) == "equation" { row.body } else { row }
  let parts = _flach(body)
  let equals = parts
    .enumerate()
    .filter(pair => pair.last().fields().at("text", default: none) == "=")
  assert(
    equals.len() == 1,
    message: "Eine Gleichung benötigt genau ein Gleichheitszeichen.",
  )
  let index = equals.first().first()
  assert(
    index > 0 and index < parts.len() - 1,
    message: "Beide Seiten der Gleichung müssen angegeben werden.",
  )
  (
    links: _ausdruck(parts.slice(0, index).join()),
    rechts: _ausdruck(parts.slice(index + 1).join()),
  )
}

/// Löst ein Gleichungssystem mit genau einer reellen Lösung.
/// Zum Beispiel `loese(($2x + y = 5$, $x - y = 1$), variablen: ($x$, $y$))`.
/// Ergebnis: `.werte.x`, `.werte.y` und `.gleichungen` für die Darstellung.
#let loese(gleichungen, variablen: ($x$,)) = {
  let variables = variablen.map(_ausdruck)
  let names = variables.map(cas.canonical)
  assert(
    names.len() > 0 and names.dedup().len() == names.len(),
    message: "Bitte unterschiedliche Lösungsvariablen angeben.",
  )
  let rows = gleichungen.map(_gleichung)
  let solutions = _loesungen(
    rows.map(r => cas.sub(r.links, r.rechts)),
    variables,
  )
  assert(
    solutions.len() > 0,
    message: "Das Gleichungssystem hat keine reelle Lösung.",
  )
  assert(
    solutions.len() == 1,
    message: "Das Gleichungssystem hat mehrere Lösungen; loese benötigt eine eindeutige Lösung.",
  )
  let values = solutions.first()
  let rules = variables.zip(values).map(pair => cas.rule(..pair))
  let werte = (:)
  for (name, value) in names.zip(values) {
    werte.insert(name, cas.to-typst(value))
  }
  for row in rows {
    assert(
      _null(cas.replace-multiple(cas.sub(row.links, row.rechts), rules)),
      message: "Die Lösung konnte nicht durch Einsetzen bestätigt werden.",
    )
  }
  (
    werte: werte,
    gleichungen: rows.map(r => (cas.to-typst(r.links), cas.to-typst(r.rechts))),
  )
}

/// Zeigt die Variablen und ihre exakten Werte in einer Tabelle.
#let loesungstabelle(loesung) = table(
  columns: 2,
  table.header([*Variable*], [*Wert*]),
  ..loesung
    .werte
    .pairs()
    .map(pair => (_formel(cas.atom(pair.first())), pair.last()))
    .flatten(),
)

#let _bedingung(art, x, y, ordnungen) = (
  art: art,
  x: _ausdruck(x),
  y: if y == none { none } else { _ausdruck(y) },
  ordnungen: ordnungen,
)
// Ein Punkt kommt als `x, y`, als Paar `(x, y)` oder – bei Extrem-, Wende- und
// Sattelpunkten – nur als Stelle `x`.
#let _xy(args, wer, y-pflicht: false) = {
  assert(
    args.named().len() == 0,
    message: wer + ": Punkt als x, y oder (x, y) angeben, ohne Namen wie y:.",
  )
  let pos = args.pos()
  let (x, y) = if pos.len() == 1 and type(pos.first()) == array {
    assert(pos.first().len() == 2, message: wer + ": Ein Punkt hat genau zwei Koordinaten.")
    pos.first()
  } else if pos.len() == 1 { (pos.first(), none) } else {
    assert(pos.len() == 2, message: wer + ": Punkt als x, y oder (x, y) angeben.")
    pos
  }
  assert(not y-pflicht or y != none, message: wer + ": Bitte x und y angeben.")
  (x, y)
}
#let _punktbedingung(art, args, ohne-y, mit-y) = {
  let (x, y) = _xy(args, lower(art))
  _bedingung(art, x, y, if y == none { ohne-y } else { mit-y })
}
/// Steckbriefbedingung: Der Graph geht durch (x | y). `punkt(2, 5)` oder `punkt((2, 5))`.
#let punkt(..p) = {
  let (x, y) = _xy(p, "punkt", y-pflicht: true)
  _bedingung("Punkt", x, y, (0,))
}
/// Steckbriefbedingung: f(x) = 0.
#let nullstelle(x) = punkt(x, 0)
/// Steckbriefbedingung: f'(x) = m.
#let steigung(x, m) = _bedingung("Steigung", x, m, (1,))
/// Steckbriefbedingung: f''(x) = k. k = 0 fordert nur die notwendige Bedingung.
#let kruemmung(x, k: 0) = _bedingung("Krümmung", x, k, (2,))
/// Steckbriefbedingung: Hochpunkt, nach dem Lösen einschließlich Klassifikation geprüft.
/// `hochpunkt(2)` kennt nur die Stelle, `hochpunkt(2, 5)` oder `hochpunkt((2, 5))` auch den Wert.
#let hochpunkt(..p) = _punktbedingung("Hochpunkt", p, (1,), (0, 1))
/// Steckbriefbedingung: Tiefpunkt, nach dem Lösen einschließlich Klassifikation geprüft.
#let tiefpunkt(..p) = _punktbedingung("Tiefpunkt", p, (1,), (0, 1))
/// Steckbriefbedingung: Extrempunkt; Hoch- oder Tiefpunkt wird automatisch geprüft.
#let extrempunkt(..p) = _punktbedingung("Extrempunkt", p, (1,), (0, 1))
/// Steckbriefbedingung: Wendepunkt mit optionalem Funktionswert.
#let wendepunkt(..p) = _punktbedingung("Wendepunkt", p, (2,), (0, 2))
/// Steckbriefbedingung: Sattelpunkt mit optionalem Funktionswert.
#let sattelpunkt(..p) = _punktbedingung("Sattelpunkt", p, (1, 2), (0, 1, 2))

/// Bestimmt eine ganzrationale Funktion aus Schulbuchbedingungen.
/// `grad` ist der gewünschte Grad; `symmetrie` ist none, "y-achse" oder "ursprung".
/// Das Ergebnis ist eine Funktion mit `.formel`, `.graph`, `.koeffizienten`,
/// `.bedingungen`, `.gleichungen` und `.ansatz`. Alle Bedingungen werden geprüft.
/// `dezimal: true` zeigt abbrechende Zahlen überall als Dezimalzahl (0,8 statt 4/5):
/// in der Funktion, ihren Ableitungen, den Bedingungen, dem LGS und der Probe.
#let steckbrief(
  ..bedingungen,
  grad: 3,
  symmetrie: none,
  variable: $x$,
  name: $f$,
  dezimal: false,
) = {
  assert(
    type(grad) == int and 0 <= grad and grad <= 25,
    message: "Bitte einen Grad zwischen 0 und 25 angeben.",
  )
  assert(
    symmetrie in (none, "y-achse", "ursprung"),
    message: "Symmetrie: none, \"y-achse\" oder \"ursprung\".",
  )
  let bedingungen = bedingungen.pos()
  assert(bedingungen.len() > 0, message: "Bitte Steckbriefbedingungen angeben.")
  let powers = range(grad + 1)
    .rev()
    .filter(p => (
      symmetrie == none
        or (symmetrie == "y-achse" and calc.rem(p, 2) == 0)
        or (symmetrie == "ursprung" and calc.rem(p, 2) == 1)
    ))
  assert(
    powers.len() > 0 and powers.first() == grad,
    message: "Der gewünschte Grad passt nicht zur Symmetrie.",
  )
  let variable = _ausdruck(variable)
  let letters = "abcdefghijklmnopqrstuvwxyz"
    .clusters()
    .filter(letter => letter != cas.canonical(variable))
  assert(
    powers.len() <= letters.len(),
    message: "Für diesen Grad stehen nicht genügend Koeffizientennamen zur Verfügung.",
  )
  let names = letters.slice(0, powers.len())
  let variables = names.map(cas.atom)
  let term = cas.atom(0)
  for (v, p) in variables.zip(powers) {
    term = cas.add(term, cas.mul(v, cas.pow(variable, p)))
  }
  let ansatz = _funktion(term, variable, name)
  let equations = ()
  let rows = ()
  let conditions = ()
  let probe-terms = ()
  for b in bedingungen {
    for order in b.ordnungen {
      let target = if b.art in ("Punkt", "Steigung", "Krümmung") or order == 0 {
        b.y
      } else { cas.atom(0) }
      let value = _wert(_derivative(ansatz, order), b.x)
      equations.push(cas.sub(value, target))
      rows.push((
        _lineare-formel(value, variables, dezimal: dezimal),
        math.equation(_koeffizient(target, dezimal)),
      ))
      probe-terms.push(value)
      let symbol = if order == 0 { name } else {
        math.attach(name, t: math.primes(order))
      }
      conditions.push((
        $#symbol lr((#_koeffizient(b.x, dezimal)))$,
        _koeffizient(target, dezimal),
      ))
    }
  }
  let solutions = _loesungen(equations, variables)
  assert(
    solutions.len() > 0,
    message: "Die Steckbriefbedingungen widersprechen sich: Es gibt keine Lösung.",
  )
  assert(
    solutions.len() == 1,
    message: "Die Steckbriefbedingungen bestimmen mehrere Funktionen.",
  )
  let values = solutions.first()
  assert(
    not _null(values.first()),
    message: "Die Bedingungen liefern eine Funktion niedrigeren Grades als angefordert.",
  )
  let rules = variables.zip(values).map(pair => cas.rule(..pair))
  let f = _funktion(
    cas.expand(cas.replace-multiple(term, rules)),
    variable,
    name,
    dezimal: dezimal,
  )
  for equation in equations {
    assert(
      _null(cas.replace-multiple(equation, rules)),
      message: "Eine Steckbriefbedingung konnte nicht bestätigt werden.",
    )
  }
  for b in bedingungen {
    if b.art == "Extrempunkt" {
      assert(
        _extremtyp(f, b.x) != none,
        message: "Der angeforderte Extrempunkt konnte nicht bestätigt werden.",
      )
    }
    if b.art in ("Hochpunkt", "Tiefpunkt") {
      assert(
        _extremtyp(f, b.x) == b.art,
        message: "Der angeforderte "
          + b.art
          + " konnte nicht bestätigt werden.",
      )
    }
    if b.art == "Wendepunkt" {
      assert(
        _wendetyp(f, b.x) != none,
        message: "Der angeforderte Wendepunkt konnte nicht bestätigt werden.",
      )
    }
    if b.art == "Sattelpunkt" {
      assert(
        _wendetyp(f, b.x) == "Sattelpunkt",
        message: "Der angeforderte Sattelpunkt konnte nicht bestätigt werden.",
      )
    }
  }
  let coefficients = (:)
  for (key, value) in names.zip(values) {
    coefficients.insert(key, if dezimal { _koeffizient(value, true) } else {
      cas.to-typst(value)
    })
  }
  let max-order = bedingungen
    .map(b => calc.max(..b.ordnungen))
    .fold(0, calc.max)
  let derivatives = range(1, max-order + 1).map(order => _derivative(
    ansatz,
    order,
  ))
  let probe = probe-terms
    .enumerate()
    .map(pair => {
      let (i, term) = pair
      (
        conditions.at(i).first(),
        math.equation(_koeffizient(cas.replace-multiple(term, rules), dezimal)),
        [erfüllt],
      )
    })
  f += (
    ansatz: ansatz,
    koeffizienten: coefficients,
    gleichungen: rows,
    bedingungen: conditions,
    ableitungen: derivatives,
    probe: probe,
  )
  (
    f
      + (
        schritte: (
          ergebnisse.eintrag("bedingungen", "Bedingungen", lgs(
            nummern: true,
            ..conditions,
          )),
          ergebnisse.eintrag(
            "ansatz",
            "Ansatz und Ableitungen",
            loesung(ansatz) + derivatives.map(loesung).join(),
          ),
          ergebnisse.eintrag("gleichungssystem", "Gleichungssystem", lgs(
            nummern: true,
            ..rows,
          )),
          ergebnisse.eintrag("koeffizienten", "Koeffizienten", loesungstabelle((
            werte: coefficients,
          ))),
          ergebnisse.eintrag("loesung", "Funktionsgleichung", loesung(f)),
          ergebnisse.eintrag(
            "probe",
            "Probe durch Einsetzen und Punktklassifikation",
            lgs(nummern: true, ..probe),
          ),
        ),
        pruefung: (rechnung: "geprüft", zeichnung: "ungeprüft"),
      )
  )
}

/// Zeigt die ursprünglichen Bedingungen und das daraus erzeugte Gleichungssystem.
#let _steckbrief-rechenweg(f) = [
  *Bedingungen*
  #lgs(nummern: true, ..f.bedingungen)

  *Ansatz und Ableitungen*

  #loesung(f.ansatz)
  #for df in f.ableitungen [
    #loesung(df)
  ]

  *Gleichungssystem*
  #lgs(nummern: true, ..f.gleichungen)

  *Koeffizienten*
  #loesungstabelle((werte: f.koeffizienten))

  *Funktionsgleichung*

  #loesung(f)

  *Probe durch Einsetzen*
  #lgs(nummern: true, ..f.probe)
  Geforderte Hoch-, Tief-, Extrem-, Wende- und Sattelpunkte werden zusätzlich
  geprüft.
]

// ── Lösungen schreiben ─────────────────────────────────────────────────────
// Kurze Verben, die ein Ergebnis fertig gesetzt zurückgeben. Sie sind für
// Musterlösungen gedacht: kein `.map`, kein `.join`, kein `eval` im Dokument.

#let _ableiten = ableitung
#let runde = ergebnisse.runde

// Eine Eingabezahl so zeigen, wie sie getippt wurde: 0.8 → 0,8, -2 → −2.
#let _eingabe(v) = {
  if type(v) == content { return v }
  if type(v) in (int, float) {
    return text(str(v).replace(".", ",").replace("-", "−"))
  }
  _zeige(_ausdruck(v))
}

#let _ist-funktion(f) = type(f) == dictionary and f.at("_mathora", default: false)
#let _ist-punkt(p) = type(p) == dictionary and "_x" in p and "koordinaten" in p
// Eine Stelle als exakter Term und als Anzeige: Zahl, Inhalt oder berechneter Punkt.
#let _stelle(an) = if _ist-punkt(an) { (an._x, an.x) } else { (_ausdruck(an), _eingabe(an)) }
#let _ist-steckbrief(f, wer) = assert(
  _ist-funktion(f) and "bedingungen" in f,
  message: wer + ": Bitte ein Ergebnis von steckbrief angeben.",
)

/// Setzt eine Funktion, einen Funktionswert oder einen Punkt als fertige Formel.
///
/// - `zeige(f)` → $f(x) = …$
/// - `zeige(f, ableitung: 2)` → $f''(x) = …$
/// - `zeige(f, an: 2)` → $f(2) = …$, auch mit `ableitung:`
/// - `vorzeichen: true` hängt „< 0“ oder „> 0“ an (hinreichende Bedingung)
/// - `stellen: 2` ergänzt den gerundeten Wert: $f(5) = 6 e^(-4) approx 0.11$;
///   `exakt: false` zeigt nur den gerundeten Wert
/// - `an:` nimmt auch einen berechneten Punkt: `zeige(f, ableitung: 2, an: T)`
/// - `zeige(T, name: $T$)` → $T(40 | 78)$ für einen berechneten Punkt
///   (aus `extrempunkte`, `wendepunkte` …) oder ein Zahlenpaar `(40, 78)`
/// - `zeige(punkte)` setzt eine Liste berechneter Punkte: „(0 | 0) und (−1 | −1)“
/// - `block: true` setzt die Formel abgesetzt statt im Fließtext
#let zeige(
  objekt,
  ableitung: 0,
  an: none,
  name: auto,
  vorzeichen: false,
  stellen: none,
  exakt: true,
  block: false,
) = {
  if _ist-funktion(objekt) {
    let g = if ableitung == 0 { objekt } else {
      _ableiten(objekt, ordnung: ableitung)
    }
    let n = if name == auto { g.name } else { name }
    if an == none {
      assert(stellen == none and not vorzeichen, message: "zeige: stellen und vorzeichen brauchen eine Stelle an:.")
      return math.equation(block: block, $#n lr((#g.variable)) = #g.formel$)
    }
    let (stelle, anzeige) = _stelle(an)
    let v = _wert(g, stelle)
    let links = $#n lr((#anzeige))$
    let rechts = _koeffizient(v, objekt.at("_dezimal", default: false))
    if stellen != none {
      let zahl = _reell(v)
      let gerundet = runde(zahl, stellen: stellen, naeherung: false)
      if calc.abs(zahl - calc.round(zahl, digits: stellen)) < 1e-12 {
        return math.equation(block: block, $#links = #gerundet$)
      }
      if not exakt { return math.equation(block: block, $#links approx #gerundet$) }
      return math.equation(block: block, $#links = #rechts approx #gerundet$)
    }
    let vergleich = if vorzeichen {
      assert(cas.is-constant(v), message: "zeige: Das Vorzeichen hängt noch von einem Parameter ab.")
      if _null(v) { [] } else if _vorzeichen(v) < 0 { $< 0$ } else { $> 0$ }
    } else { [] }
    return math.equation(block: block, $#links = #rechts #vergleich$)
  }
  assert(
    ableitung == 0 and an == none and not vorzeichen,
    message: "zeige: ableitung, an und vorzeichen gibt es nur für Funktionen.",
  )
  if type(objekt) == array and objekt.len() > 0 and objekt.all(_ist-punkt) {
    return objekt.map(p => zeige(p, stellen: stellen, block: block)).join([ und ])
  }
  let n = if name == auto { [] } else { name }
  let (x, y, xs, ys) = if type(objekt) == dictionary and "koordinaten" in objekt {
    (objekt.x, objekt.y, ..objekt.koordinaten)
  } else {
    assert(
      type(objekt) == array and objekt.len() == 2,
      message: "zeige: Eine Funktion, einen berechneten Punkt oder ein Paar (x, y) angeben.",
    )
    let (a, b) = objekt
    let num(v) = if type(v) in (int, float) { v } else { _reell(_ausdruck(v)) }
    (_eingabe(a), _eingabe(b), num(a), num(b))
  }
  if stellen != none {
    let r(v) = runde(v, stellen: stellen, naeherung: false)
    return math.equation(block: block, $#n approx (#r(xs) | #r(ys))$)
  }
  math.equation(block: block, $#n (#x | #y)$)
}

/// Art des Punktes an der Stelle: "Hochpunkt", "Tiefpunkt", "Wendepunkt",
/// "Sattelpunkt" oder `none`. Für Sätze wie „In $T$ liegt ein #art(g, 2).“
#let art(f, stelle) = {
  let x = _stelle(stelle).first()
  let typ = _extremtyp(f, x)
  if typ != none { return typ }
  _wendetyp(f, x)
}

/// Die Bedingungen eines Steckbriefs als Fließtext: „f(0) = 0, f'(1) = 0, …“.
/// `block: true` setzt sie untereinander zwischen zwei Strichen.
#let bedingungen(f, block: false) = {
  _ist-steckbrief(f, "bedingungen")
  if block { return math.equation(block: true, lgs(..f.bedingungen)) }
  f.bedingungen.map(((l, r)) => $#l = #r$).join([, ])
}

/// Das lineare Gleichungssystem eines Steckbriefs, abgesetzt mit Strichen.
/// Weitere Angaben gehen an `lgs`, z. B. `nummern: true`.
#let gleichungen(f, ..optionen) = {
  _ist-steckbrief(f, "gleichungen")
  math.equation(block: true, lgs(..f.gleichungen, ..optionen))
}

/// Die gefundenen Koeffizienten eines Steckbriefs: „a = −1, b = 2“.
#let koeffizienten(f) = {
  _ist-steckbrief(f, "koeffizienten")
  f.koeffizienten.pairs().map(((k, v)) => $#math.italic(k) = #v$).join([, ])
}

/// Die Probe eines Steckbriefs: jede Bedingung mit eingesetzter Funktion,
/// „g(0) = −4, g(2) = 0, …“.
#let probe(f) = {
  _ist-steckbrief(f, "probe")
  f.probe.map(((l, w, _)) => $#l = #w$).join([, ])
}

/// A named step is directly usable as the description of an Assessio expectation.
#let schritt(r, id) = ergebnisse.schritt(r, id)
#let rechenweg(r) = {
  if "schritte" in r { return ergebnisse.rechenweg(r) }
  assert(
    r.at("_mathora", default: false),
    message: "Ein berechnetes Ergebnis angeben.",
  )
  loesung(r)
}
#let _ergebnis(art, wert, steps, ..daten) = ergebnisse.ergebnis(
  art,
  wert,
  schritte: steps,
  probe: true,
  ..daten.named(),
)

/// Values stay exact; the table uses the function's actual variable and name.
#let wertetabelle(f, stellen: ()) = {
  assert(stellen.len() > 0, message: "Mindestens eine Tabellenstelle angeben.")
  table(
    columns: 2,
    table.header(math.equation(f.variable), $#f.name lr((#f.variable))$),
    ..stellen
      .map(x => (
        math.equation(cas.to-typst(_ausdruck(x))),
        math.equation(wert(f, x)),
      ))
      .flatten(),
  )
}
#let nullstellendaten(f, intervall: none) = {
  _polynom(f)
  // Work on the exact terms: a round trip through displayed content loses the
  // index of implicit roots such as root(p, k) (cubics with three irrational roots).
  let roots = _nullstellen(f, intervall: intervall)
  if intervall != none {
    roots = roots.filter(x => (
      _reell(_ausdruck(intervall.first())) <= _reell(x)
        and _reell(x) <= _reell(_ausdruck(intervall.last()))
    ))
  }
  roots.map(x => {
    let df = _derivative(f, 1)
    let order = 1
    while _null(_wert(df, x)) {
      order += 1
      df = _derivative(df, 1)
      assert(
        order <= 26,
        message: "Die Vielfachheit konnte nicht bestätigt werden.",
      )
    }
    (
      _punktdaten(f, x, "Nullstelle")
        + (vielfachheit: order, vorzeichenwechsel: calc.rem(order, 2) == 1)
    )
  })
}
#let schnittpunkte(f, g, intervall: none) = {
  assert(
    cas.canonical(f._variable) == cas.canonical(g._variable),
    message: "Dieselbe Variable verwenden.",
  )
  let diff = _funktion(
    cas.sub(f._term, g._term),
    f._variable,
    $h$,
    nenner: f._nenner + g._nenner,
  )
  if _null(diff._term) {
    return _ergebnis(
      "schnittpunkte",
      [Die Graphen stimmen auf ihrem gemeinsamen Definitionsbereich überein.],
      (),
      status: "identisch",
      punkte: (),
    )
  }
  let points = nullstellen(diff, intervall: intervall).map(x => _punktdaten(
    f,
    _ausdruck(x),
    "Schnittpunkt",
  ))
  _ergebnis(
    "schnittpunkte",
    punkttabelle(points),
    (
      _schritt("gleichsetzen", "Gleichsetzen", $#f.formel = #g.formel$),
      _schritt("loesung", "Schnittpunkte", punkttabelle(points)),
    ),
    status: if points.len() == 0 { "keine" } else { "endlich" },
    punkte: points,
  )
}
#let _optimum(f, intervall, maximum) = {
  assert(intervall.len() == 2)
  let (a, b) = intervall.map(_ausdruck)
  assert(
    _reell(a) <= _reell(b),
    message: "Ein geschlossenes endliches Intervall wählen.",
  )
  _regulaer(f, a, b)
  let df = ableitung(f)
  let candidates = (a, b)
  if not _null(df._term) {
    candidates += _nullstellen(df, intervall: intervall).filter(x => (
      _reell(a) < _reell(x) and _reell(x) < _reell(b)
    ))
  }
  candidates = candidates.dedup(key: cas.canonical)
  let data = candidates.map(x => _punktdaten(f, x, "Kandidat"))
  let sorted = data.sorted(key: p => p.koordinaten.last())
  let best = if maximum { sorted.last() } else { sorted.first() }
  let chosen = data.filter(p => _null(cas.sub(p._y, best._y)))
  let constant = _null(df._term)
  let answer = if constant {
    [Überall im Intervall: #math.equation(best.y).]
  } else { punkttabelle(chosen) }
  _ergebnis(
    if maximum { "maximum" } else { "minimum" },
    answer,
    (
      _schritt("ableitung", "Innere stationäre Stellen", loesung(df)),
      _schritt(
        "kandidaten",
        "Randwerte und innere Kandidaten",
        punkttabelle(data),
      ),
      _schritt("vergleich", "Wertevergleich", answer),
    ),
    ueberall: constant,
    punkte: chosen,
    kandidaten: data,
    y: best.y,
    zahl: best.koordinaten.last(),
    intervall: intervall,
  )
}
#let minimum(f, intervall: (0, 1)) = _optimum(f, intervall, false)
#let maximum(f, intervall: (0, 1)) = _optimum(f, intervall, true)
#let mittlere-aenderungsrate(f, a, b) = {
  assert(
    not _null(cas.sub(_ausdruck(a), _ausdruck(b))),
    message: "Zwei verschiedene Stellen angeben.",
  )
  cas.to-typst(_normal(cas.div(cas.sub(_wert(f, b), _wert(f, a)), cas.sub(
    _ausdruck(b),
    _ausdruck(a),
  ))))
}
#let sekante(f, a, b) = {
  let slope = _ausdruck(mittlere-aenderungsrate(f, a, b))
  let result = _funktion(
    cas.expand(cas.add(_wert(f, a), cas.mul(slope, cas.sub(
      f._variable,
      _ausdruck(a),
    )))),
    f._variable,
    $s$,
  )
  pruefe(wert(result, a), wert(f, a))
  pruefe(wert(result, b), wert(f, b))
  (
    result
      + (
        schritte: (
          _schritt(
            "steigung",
            "Differenzenquotient",
            $m = (#_gruppe(_wert(f, b)) - #_gruppe(_wert(f, a))) / (#_gruppe(_ausdruck(b)) - #_gruppe(_ausdruck(a))) = #_zeige(slope)$,
          ),
          _schritt(
            "punktform",
            "Punkt-Steigungs-Form",
            $#result.name lr((#result.variable)) = #_gruppe(slope) lr((#result.variable - #_gruppe(_ausdruck(a)))) + #wert(f, a)$,
          ),
          _schritt("loesung", "Sekantenfunktion", loesung(result)),
          _schritt(
            "probe",
            "Beide Punkte geprüft",
            $#result.name lr((#_zeige(_ausdruck(a)))) = #wert(f, a), quad #result.name lr((#_zeige(_ausdruck(b)))) = #wert(f, b)$,
          ),
        ),
      )
  )
}
#let normale(f, x0) = {
  let m = _wert(ableitung(f), x0)
  if _null(m) {
    let answer = $#f.variable = #cas.to-typst(_ausdruck(x0))$
    return _ergebnis(
      "vertikale-gerade",
      answer,
      (
        _schritt("steigung", "Tangentensteigung", $"m" = 0$),
        _schritt("loesung", "Vertikale Gerade durch den Berührpunkt", answer),
      ),
      vertikal: true,
      x: cas.to-typst(_ausdruck(x0)),
      koordinaten: (_reell(_ausdruck(x0)), zahl(f, x0)),
    )
  }
  let result = _funktion(
    cas.expand(cas.add(_wert(f, x0), cas.mul(cas.neg(cas.div(1, m)), cas.sub(
      f._variable,
      _ausdruck(x0),
    )))),
    f._variable,
    $n$,
  )
  pruefe(wert(result, x0), wert(f, x0))
  pruefe(cas.mul(m, _wert(_derivative(result, 1), x0)), -1)
  (
    result
      + (
        vertikal: false,
        schritte: (
          _schritt("steigung", "Tangentensteigung", $m = #_zeige(m)$),
          _schritt(
            "normalensteigung",
            "Senkrechte Richtungen",
            $m_n = -1 / #_zeige(m) = #_zeige(cas.neg(cas.div(1, m)))$,
          ),
          _schritt("loesung", "Normale durch den Berührpunkt", loesung(result)),
          _schritt(
            "probe",
            "Berührpunkt und Orthogonalität geprüft",
            $#result.name lr((#_zeige(_ausdruck(x0)))) = #wert(f, x0), quad m dot m_n = -1$,
          ),
        ),
      )
  )
}
#let steigungswinkel(f, x0, grad: true) = {
  let m = _reell(_wert(ableitung(f), x0))
  let alpha = calc.atan(m)
  ergebnisse.ergebnis(
    "steigungswinkel",
    ergebnisse.runde(alpha / if grad { 1deg } else { 1rad }, einheit: if grad {
      "°"
    } else { "rad" }),
    exakt: false,
    probe: true,
    zahl: alpha / if grad { 1deg } else { 1rad },
    schritte: (
      _schritt("steigung", "Steigung", $"m" = #wert(ableitung(f), x0)$),
      _schritt("winkel", "Winkel aus tan α = m", $#sym.alpha = arctan(#m)$),
    ),
  )
}
#let bestandsfunktion(rate, start: 0, bestand: 0) = {
  let F = stammfunktion(rate, an: start)
  let result = _funktion(
    _normal(cas.add(F._term, cas.sub(_ausdruck(bestand), _wert(F, start)))),
    rate._variable,
    $B$,
    nenner: rate._nenner,
    restriktionen: F._restriktionen,
    bereich: rate.bereich,
  )
  pruefe(ableitung(result), rate)
  pruefe(wert(result, start), bestand)
  (
    result
      + (
        schritte: (
          _schritt("stammfunktion", "Eine Stammfunktion der Rate", loesung(F)),
          _schritt(
            "anfangswert",
            "Integrationskonstante aus dem Anfangsbestand",
            $C = #cas.to-typst(_normal(cas.sub(_ausdruck(bestand), _wert(F, start))))$,
          ),
          _schritt("loesung", "Bestandsfunktion", loesung(result)),
          _schritt(
            "probe",
            "Anfangswert und Ableitung prüfen",
            $B lr((#cas.to-typst(_ausdruck(start)))) = #cas.to-typst(_ausdruck(bestand)), quad B' = #rate.formel$,
          ),
        ),
      )
  )
}
#let integralfunktion(f, start: 0) = bestandsfunktion(
  f,
  start: start,
  bestand: 0,
)
#let stammfunktion-durch(f, x, y) = bestandsfunktion(f, start: x, bestand: y)

/// Interval mean with reusable integral and normalization steps.
#let mittelwertdaten(f, von, bis) = {
  let left = _ausdruck(von)
  let right = _ausdruck(bis)
  assert(
    _reell(left) < _reell(right),
    message: "Für den Mittelwert muss von < bis gelten.",
  )
  let integral-value = _integral(f, left, right)
  let width = _normal(cas.sub(right, left))
  let mean = _normal(cas.div(integral-value, width))
  let steps = if f.at("_stueckweise", default: false) {
    (_schritt("teilfunktionen", "Stückweise integrieren", f.formel),)
  } else {
    let F = stammfunktion(f, an: (_reell(left) + _reell(right)) / 2)
    (_schritt("stammfunktion", "Geprüfte Stammfunktion", loesung(F)),)
  }
  let answer = $overline(#f.name) = #_zeige(mean)$
  _ergebnis(
    "intervallmittelwert",
    answer,
    steps
      + (
        _schritt(
          "integral",
          "Orientiertes Integral",
          $#sym.integral _(#_zeige(left))^(#_zeige(right)) #f.formel dif #f.variable = #_zeige(integral-value)$,
        ),
        _schritt(
          "mittelwert",
          "Integral durch Intervalllänge teilen",
          $overline(#f.name) = 1 / #_zeige(width) dot lr((#_zeige(integral-value))) = #_zeige(mean)$,
        ),
        _schritt("loesung", "Mittlerer Funktionswert", answer),
      ),
    _term: mean,
    exaktwert: cas.to-typst(mean),
    zahl: _reell(mean),
    intervall: (von, bis),
  )
}
#let alle-stammfunktionen(f) = {
  let F = stammfunktion(f)
  $F lr((#F.variable)) = #F.formel + C, quad C in RR$
}
#let einsetzen(f, parameter: (:)) = {
  let term = f._term
  let denominators = f._nenner
  for (name, value) in parameter {
    if name in f.at("annahmen", default: (:)) {
      let assumption = f.annahmen.at(name)
      let sign = _vorzeichen(_ausdruck(value))
      assert(
        assumption == "reell"
          or (assumption == "positiv" and sign > 0)
          or (assumption == "negativ" and sign < 0)
          or (assumption == "ungleich-null" and sign != 0),
        message: "Der Parameterwert widerspricht den Scharannahmen.",
      )
    }
    let symbol = cas.atom(name)
    assert(
      cas.canonical(symbol) != cas.canonical(f._variable),
      message: "Die Funktionsvariable ist kein Scharparameter.",
    )
    term = cas.replace(term, symbol, _ausdruck(value))
    denominators = denominators.map(n => cas.replace(
      n,
      symbol,
      _ausdruck(value),
    ))
  }
  assert(
    denominators.all(n => not _null(n)),
    message: "Der Parameterwert macht einen Nenner identisch null.",
  )
  let restrictions = f._restriktionen
  for (name, value) in parameter {
    restrictions = restrictions.map(r => (
      term: cas.replace(r.term, cas.atom(name), _ausdruck(value)),
      strikt: r.strikt,
    ))
  }
  _funktion(
    _normal(term),
    f._variable,
    f.name,
    nenner: denominators,
    restriktionen: restrictions,
    bereich: f.bereich,
  )
}
#let flaechendaten(f, von: none, bis: none, zwischen: none) = {
  let g = if zwischen == none {
    funktion($0$, variable: math.equation(f.variable))
  } else { zwischen }
  assert(
    cas.canonical(f._variable) == cas.canonical(g._variable),
    message: "Beide Funktionen müssen dieselbe Variable verwenden.",
  )
  assert(
    (von == none) == (bis == none),
    message: "Beide Grenzen angeben oder beide weglassen.",
  )
  if von != none {
    assert(
      _reell(_ausdruck(von)) <= _reell(_ausdruck(bis)),
      message: "Für einen Flächeninhalt muss von <= bis gelten.",
    )
    _regulaer(f, von, bis)
    _regulaer(g, von, bis)
  }
  let common = if f.bereich == none { g.bereich } else if g.bereich == none {
    f.bereich
  } else { bereiche.schnitt(f.bereich, g.bereich) }
  assert(
    common != none or f.bereich == none or g.bereich == none,
    message: "Die Funktionen haben keinen gemeinsamen Bereich.",
  )
  let diff = _funktion(
    cas.sub(f._term, g._term),
    f._variable,
    $h$,
    nenner: f._nenner + g._nenner,
    restriktionen: f._restriktionen + g._restriktionen,
    bereich: common,
  )
  if _null(diff._term) {
    return _ergebnis(
      "flaeche",
      $A = 0$,
      (),
      exaktwert: cas.to-typst(0),
      zahl: 0,
      teile: (),
      grenzen: (),
    )
  }
  let roots = _nullstellen(diff, intervall: if von == none { none } else {
    (von, bis)
  })
  if von == none or bis == none {
    assert(
      von == none and bis == none,
      message: "Beide Grenzen angeben oder beide weglassen.",
    )
    if roots.len() < 2 {
      return _ergebnis(
        "flaeche",
        [Keine endlich eingeschlossene Fläche.],
        (),
        zahl: 0,
        teile: (),
        grenzen: (),
      )
    }
    von = roots.first()
    bis = roots.last()
  }
  let a = _ausdruck(von)
  let b = _ausdruck(bis)
  assert(
    _reell(a) <= _reell(b),
    message: "Für einen Flächeninhalt muss von <= bis gelten.",
  )
  _regulaer(f, a, b)
  _regulaer(g, a, b)
  let bounds = (
    (a,)
      + roots.filter(x => _reell(a) < _reell(x) and _reell(x) < _reell(b))
      + (b,)
  )
  let total = cas.atom(0)
  let pieces = ()
  for (left, right) in bounds.slice(0, -1).zip(bounds.slice(1)) {
    let signed = _integral(diff, left, right)
    let magnitude = if _vorzeichen(signed) < 0 { cas.neg(signed) } else {
      signed
    }
    total = cas.add(total, magnitude)
    pieces.push((
      von: cas.to-typst(left),
      bis: cas.to-typst(right),
      integral: cas.to-typst(signed),
      betrag: cas.to-typst(magnitude),
      koordinaten: (_reell(left), _reell(right)),
    ))
  }
  let rows = table(
    columns: 4,
    table.header([von], [bis], [Integral], [Betrag]),
    ..pieces
      .map(p => (
        math.equation(p.von),
        math.equation(p.bis),
        math.equation(p.integral),
        math.equation(p.betrag),
      ))
      .flatten(),
  )
  _ergebnis(
    "flaeche",
    $A = #cas.to-typst(_normal(total))$,
    (
      _schritt("schnittstellen", "Nullstellen der Differenz", loesungsmenge(
        roots.map(cas.to-typst),
      )),
      _schritt("teilintegrale", "An Schnittstellen aufteilen", rows),
      _schritt(
        "loesung",
        "Beträge addieren",
        $A = #cas.to-typst(_normal(total))$,
      ),
    ),
    exaktwert: cas.to-typst(_normal(total)),
    zahl: _reell(total),
    teile: pieces,
    grenzen: bounds.map(cas.to-typst),
  )
}

/// A prescribed tangent supplies value and slope from that same function.
#let tangentenbedingung(x, t) = (
  punkt(x, wert(t, x)),
  steigung(x, wert(ableitung(t), x)),
)
#let anschluss(x, g, ordnung: 1) = range(ordnung + 1).map(i => _bedingung(
  if i == 0 { "Punkt" } else if i == 1 { "Steigung" } else { "Krümmung" },
  x,
  wert(ableitung(g, ordnung: i), x),
  (i,),
))

#let exponentiell(
  anfang: 1,
  faktor: none,
  rate: none,
  punkte: none,
  verdopplungszeit: none,
  halbwertszeit: none,
  start: 0,
  variable: $x$,
  name: $f$,
) = {
  assert(
    (faktor, rate, punkte, verdopplungszeit, halbwertszeit)
      .filter(v => v != none)
      .len()
      == 1,
    message: "Genau Faktor, e-Rate, zwei Messpunkte oder eine Halbwerts-/Verdopplungszeit wählen.",
  )
  let k = none
  if punkte != none {
    assert(punkte.len() == 2 and punkte.all(p => p.len() == 2))
    let (p, q) = punkte
    start = p.first()
    anfang = p.last()
    assert(
      _reell(_ausdruck(anfang)) > 0
        and _reell(_ausdruck(q.last())) > 0
        and p.first() != q.first(),
      message: "Zwei positive Messwerte an unterschiedlichen Zeiten angeben.",
    )
    k = cas.div(
      cas.math(_log(cas.div(_ausdruck(q.last()), _ausdruck(anfang)))),
      cas.sub(_ausdruck(q.first()), _ausdruck(start)),
    )
  } else if faktor != none {
    assert(
      _reell(_ausdruck(faktor)) > 0,
      message: "Der Wachstumsfaktor muss positiv sein.",
    )
    k = cas.math(_log(_ausdruck(faktor)))
  } else if verdopplungszeit != none or halbwertszeit != none {
    let duration = _ausdruck(if verdopplungszeit != none {
      verdopplungszeit
    } else { halbwertszeit })
    assert(_vorzeichen(duration) > 0)
    k = cas.div(
      cas.math(_log(if verdopplungszeit != none { 2 } else { cas.div(1, 2) })),
      duration,
    )
  } else { k = _ausdruck(rate) }
  let x = _ausdruck(variable)
  let exp = cas.function("exp", namespace: "symbolica")
  let term = cas.mul(_ausdruck(anfang), cas.math(exp(cas.mul(k, cas.sub(
    x,
    _ausdruck(start),
  )))))
  let f = _funktion(_normal(term), x, name)
  pruefe(wert(f, start), anfang)
  (
    f
      + (
        modell: "exponentiell",
        _rate: k,
        _anfang: _ausdruck(anfang),
        _start: _ausdruck(start),
        schritte: (
          _schritt("rate", "e-Rate", $k = #cas.to-typst(_normal(k))$),
          _schritt("loesung", "Exponentialmodell", loesung(f)),
          _schritt(
            "probe",
            "Anfangswert",
            $#name lr((#cas.to-typst(_ausdruck(start)))) = #cas.to-typst(_ausdruck(anfang))$,
          ),
        ),
      )
  )
}
#let begrenztes-wachstum(
  grenze: 100,
  anfang: 0,
  rate: none,
  messpunkt: none,
  start: 0,
  variable: $x$,
  name: $B$,
) = {
  assert(
    (rate == none) != (messpunkt == none),
    message: "Eine positive Rate oder einen weiteren Messpunkt wählen.",
  )
  let delta = cas.sub(_ausdruck(grenze), _ausdruck(anfang))
  let k = if rate != none { _ausdruck(rate) } else {
    assert(messpunkt.first() != start and not _null(delta))
    let ratio = cas.div(
      cas.sub(_ausdruck(grenze), _ausdruck(messpunkt.last())),
      delta,
    )
    assert(
      _vorzeichen(ratio) > 0,
      message: "Der Messpunkt passt nicht zum begrenzten Modell.",
    )
    cas.neg(cas.div(cas.math(_log(ratio)), cas.sub(
      _ausdruck(messpunkt.first()),
      _ausdruck(start),
    )))
  }
  assert(
    _vorzeichen(k) > 0,
    message: "Begrenztes Wachstum benötigt eine positive Annäherungsrate.",
  )
  let residual = exponentiell(
    anfang: cas.to-typst(delta),
    rate: cas.to-typst(cas.neg(k)),
    start: start,
    variable: variable,
  )
  let f = _funktion(
    _normal(cas.sub(_ausdruck(grenze), residual._term)),
    residual._variable,
    name,
  )
  pruefe(wert(f, start), anfang)
  (
    f
      + (
        modell: "begrenzt",
        _rate: k,
        _grenze: _ausdruck(grenze),
        _anfang: _ausdruck(anfang),
        _start: _ausdruck(start),
        schritte: (
          _schritt(
            "differenz",
            "Differenz zur Sättigungsgrenze",
            loesung(residual),
          ),
          _schritt("loesung", "Begrenztes Modell", loesung(f)),
          _schritt("probe", "Anfangswert", $#name lr((#start)) = #anfang$),
        ),
      )
  )
}
#let _dauer(f, faktor) = {
  assert(
    f.at("modell", default: none) == "exponentiell",
    message: "Ein Exponentialmodell angeben.",
  )
  assert(
    not _null(f._rate),
    message: "Ein konstantes Modell hat keine Verdopplungs-/Halbwertszeit.",
  )
  let value = _normal(cas.div(cas.math(_log(_ausdruck(faktor))), f._rate))
  assert(
    _vorzeichen(value) > 0,
    message: "Die gewünschte Änderung liegt bei diesem Modell in der Vergangenheit.",
  )
  cas.to-typst(value)
}
#let verdopplungszeit(f) = _dauer(f, 2)
#let halbwertszeit(f) = _dauer(f, $1/2$)
#let zeitpunkt(f, ziel) = {
  let target = _ausdruck(ziel)
  let ratio = none
  let rate = none
  if f.modell == "exponentiell" {
    assert(
      not _null(f._anfang),
      message: "Die Nullfunktion erreicht entweder jeden Zeitpunkt oder keinen; keine eindeutige Zielzeit.",
    )
    ratio = cas.div(target, f._anfang)
    rate = f._rate
  } else {
    let delta = cas.sub(f._grenze, f._anfang)
    assert(
      not _null(delta),
      message: "Das stationäre Modell hat keine eindeutige Zielzeit.",
    )
    ratio = cas.div(cas.sub(f._grenze, target), delta)
    rate = cas.neg(f._rate)
  }
  assert(
    _vorzeichen(ratio) > 0 and not _null(rate),
    message: "Der Zielwert ist nicht zu einer eindeutigen endlichen Zeit erreichbar; eine Sättigungsgrenze wird nur asymptotisch erreicht.",
  )
  cas.to-typst(_normal(cas.add(f._start, cas.div(cas.math(_log(ratio)), rate))))
}
#let transformiere(
  f,
  horizontal: 0,
  vertikal: 0,
  x-faktor: 1,
  y-faktor: 1,
  name: $g$,
) = {
  let scale = _ausdruck(x-faktor)
  assert(
    not _null(scale),
    message: "Der horizontale Streckfaktor darf nicht null sein.",
  )
  let input = cas.div(cas.sub(f._variable, _ausdruck(horizontal)), scale)
  let term = cas.add(
    cas.mul(_ausdruck(y-faktor), cas.replace(f._term, f._variable, input)),
    _ausdruck(vertikal),
  )
  let domain = if f.bereich == none { none } else {
    let ends = (
      f.bereich.von * _reell(scale) + horizontal,
      f.bereich.bis * _reell(scale) + horizontal,
    )
    bereiche.intervall(
      von: calc.min(..ends),
      bis: calc.max(..ends),
      links: if _vorzeichen(scale) > 0 { f.bereich.links } else {
        f.bereich.rechts
      },
      rechts: if _vorzeichen(scale) > 0 { f.bereich.rechts } else {
        f.bereich.links
      },
      ausgeschlossen: f.bereich.ausgeschlossen.map(x => (
        x * _reell(scale) + horizontal
      )),
    )
  }
  _funktion(
    _normal(term),
    f._variable,
    name,
    nenner: f._nenner.map(n => cas.replace(n, f._variable, input)),
    restriktionen: f._restriktionen.map(r => (
      term: cas.replace(r.term, f._variable, input),
      strikt: r.strikt,
    )),
    bereich: domain,
  )
}
#let zusammensetzen(f, g, name: $h$) = {
  assert(
    f.bereich == none,
    message: "Bei eingeschränktem äußeren Bereich zuerst einen passenden Urbildbereich ausdrücklich bestimmen.",
  )
  _funktion(
    _normal(cas.replace(f._term, f._variable, g._term)),
    g._variable,
    name,
    nenner: g._nenner
      + f._nenner.map(n => cas.replace(n, f._variable, g._term)),
    restriktionen: g._restriktionen
      + f._restriktionen.map(r => (
        term: cas.replace(r.term, f._variable, g._term),
        strikt: r.strikt,
      )),
    bereich: g.bereich,
  )
}
#let zeitfenster(f, breite: 1, art: "differenz") = {
  assert(_reell(_ausdruck(breite)) > 0 and art in ("differenz", "quotient"))
  let next = cas.replace(f._term, f._variable, cas.add(
    f._variable,
    _ausdruck(breite),
  ))
  let term = if art == "differenz" { cas.sub(next, f._term) } else {
    cas.div(next, f._term)
  }
  let denominators = (
    f._nenner
      + f._nenner.map(n => cas.replace(n, f._variable, cas.add(
        f._variable,
        _ausdruck(breite),
      )))
  )
  if art == "quotient" { denominators.push(f._term) }
  assert(
    f.bereich == none,
    message: "Für eingeschränkte Funktionen ein gemeinsames Zeitfenster festlegen.",
  )
  _funktion(
    _normal(term),
    f._variable,
    $h$,
    nenner: denominators,
    restriktionen: f._restriktionen
      + f._restriktionen.map(r => (
        term: cas.replace(r.term, f._variable, cas.add(
          f._variable,
          _ausdruck(breite),
        )),
        strikt: r.strikt,
      )),
  )
}
#let stueckweise(teile, variable: $x$, name: $f$) = {
  assert(teile.len() > 0)
  let pieces = teile
    .enumerate()
    .map(pair => {
      let (i, part) = pair
      assert(
        part.len() == 3 and part.first() < part.at(1),
        message: "Teil als (von, bis, Funktion) angeben.",
      )
      if i > 0 {
        assert(
          teile.at(i - 1).at(1) == part.first(),
          message: "Teilintervalle müssen lückenlos aneinander anschließen.",
        )
      }
      (
        bereich: bereiche.intervall(
          von: part.first(),
          bis: part.at(1),
          links: true,
          rechts: i == teile.len() - 1,
        ),
        funktion: part.last(),
      )
    })
  let boundaries = range(pieces.len() - 1).map(i => {
    let x = pieces.at(i).bereich.bis
    let left = pieces.at(i).funktion
    let right = pieces.at(i + 1).funktion
    let continuous = _null(cas.sub(_wert(left, x), _wert(right, x)))
    (
      x: x,
      stetig: continuous,
      differenzierbar: continuous
        and _null(cas.sub(_wert(ableitung(left), x), _wert(
          ableitung(right),
          x,
        ))),
    )
  })
  let formula = math.cases(..pieces.map(p => (
    p.funktion.formel + [ für ] + bereiche.darstellung(p.bereich)
  )))
  let graph(x) = {
    let part = pieces.filter(p => bereiche.enthaelt(p.bereich, x))
    assert(
      part.len() == 1,
      message: "Die Stelle liegt außerhalb der stückweisen Funktion.",
    )
    zahl(part.first().funktion, x)
  }
  (
    _mathora: true,
    _stueckweise: true,
    _teile: pieces,
    _variable: _ausdruck(variable),
    name: name,
    variable: variable,
    formel: formula,
    graph: graph,
    grenzen: boundaries,
    schritte: (
      _schritt(
        "teilfunktionen",
        "Teilfunktionen und Endpunktzuordnung",
        formula,
      ),
      _schritt("uebergaenge", "Stetigkeit und Ableitbarkeit", repr(boundaries)),
    ),
  )
}

/// Continuous stock for a piecewise rate, with a possibly interior start time.
#let stueckweiser-bestand(rate, start: 0, bestand: 0) = {
  assert(rate.at("_stueckweise", default: false))
  let origin = rate._teile.first().bereich.von
  let initial = cas.sub(_ausdruck(bestand), _integral(rate, origin, start))
  let parts = ()
  let stock = initial
  for p in rate._teile {
    let B = bestandsfunktion(
      p.funktion,
      start: p.bereich.von,
      bestand: cas.to-typst(stock),
    )
    parts.push((p.bereich.von, p.bereich.bis, B))
    stock = _wert(B, p.bereich.bis)
  }
  let result = stueckweise(parts, name: $B$)
  pruefe(wert(result, start), bestand)
  (
    result
      + (
        schritte: (
          _schritt(
            "anfangswert",
            "Anfangsbestand bis zur ersten Teilgrenze zurückrechnen",
            _formel(initial),
          ),
          _schritt(
            "teilbestaende",
            "Teilweise integrieren und stetig anschließen",
            loesung(result),
          ),
          _schritt(
            "probe",
            "Anfangswert und sämtliche Teilableitungen",
            [Alle Teilstammfunktionen wurden durch Ableiten und die Übergangsbestände durch Einsetzen geprüft.],
          ),
        ),
      )
  )
}
#let integralgrenze(f, start: 0, ziel: 1, intervall: (0, 10)) = {
  let I = integralfunktion(f, start: start)
  let equation = _funktion(
    cas.sub(I._term, _ausdruck(ziel)),
    f._variable,
    $h$,
    nenner: f._nenner,
    restriktionen: f._restriktionen,
  )
  let roots = _nullstellen(equation, intervall: intervall).filter(x => (
    _reell(_ausdruck(intervall.first())) <= _reell(x)
      and _reell(x) <= _reell(_ausdruck(intervall.last()))
  ))
  for x in roots { _regulaer(f, start, x) }
  _ergebnis(
    "integralgrenze",
    loesungsmenge(roots.map(cas.to-typst)),
    (
      _schritt(
        "integralfunktion",
        "Integralfunktion zur festen unteren Grenze",
        loesung(I),
      ),
      _schritt(
        "gleichung",
        "Integralziel als Funktionswert",
        $#I.formel = #cas.to-typst(_ausdruck(ziel))$,
      ),
      _schritt("loesung", "Zulässige Grenzen", loesungsmenge(roots.map(
        cas.to-typst,
      ))),
    ),
    grenzen: roots.map(cas.to-typst),
  )
}
#let tabellenfunktion(stellen: (), werte: (), name: $r$) = {
  assert(stellen.len() == werte.len() and stellen.len() >= 2)
  let parts = range(stellen.len() - 1).map(i => {
    let x0 = stellen.at(i)
    let x1 = stellen.at(i + 1)
    assert(x0 < x1)
    let slope = cas.div(
      cas.sub(_ausdruck(werte.at(i + 1)), _ausdruck(werte.at(i))),
      cas.sub(_ausdruck(x1), _ausdruck(x0)),
    )
    let f = _funktion(
      cas.add(_ausdruck(werte.at(i)), cas.mul(slope, cas.sub(
        _ausdruck($x$),
        _ausdruck(x0),
      ))),
      _ausdruck($x$),
      $r$,
    )
    (x0, x1, f)
  })
  stueckweise(parts, name: name)
}
#let produktsumme(f, a, b, anzahl: 10, stuetzstelle: "rechts") = {
  assert(type(anzahl) == int and anzahl > 0 and anzahl <= 10000 and a < b)
  assert(stuetzstelle in ("links", "rechts", "mitte", "oben", "unten"))
  _regulaer(f, a, b)
  let h = cas.div(cas.sub(_ausdruck(b), _ausdruck(a)), anzahl)
  let total = cas.atom(0)
  let rectangles = ()
  for i in range(anzahl) {
    let left = _normal(cas.add(_ausdruck(a), cas.mul(i, h)))
    let right = _normal(cas.add(left, h))
    let x = if stuetzstelle == "links" { left } else if (
      stuetzstelle == "rechts"
    ) { right } else { cas.div(cas.add(left, right), 2) }
    let y = if stuetzstelle in ("oben", "unten") {
      _ausdruck(
        _optimum(f, (_reell(left), _reell(right)), stuetzstelle == "oben").y,
      )
    } else { _wert(f, x) }
    total = cas.add(total, cas.mul(h, y))
    rectangles.push((
      von: _reell(left),
      bis: _reell(right),
      hoehe: _reell(y),
      stelle: cas.to-typst(x),
    ))
  }
  _ergebnis(
    "produktsumme",
    $S = #cas.to-typst(_normal(total))$,
    (
      _schritt(
        "rechtecke",
        "Rechteckbreite und gewählte Stützstellen",
        $Delta x = #cas.to-typst(h)$,
      ),
      _schritt(
        "summe",
        "Rechteckflächen addieren",
        $S = #cas.to-typst(_normal(total))$,
      ),
    ),
    exaktwert: cas.to-typst(_normal(total)),
    zahl: _reell(total),
    rechtecke: rectangles,
    stuetzstelle: stuetzstelle,
  )
}
#let konvergenztabelle(
  f,
  a,
  b,
  anzahl: (10, 20, 40),
  stuetzstelle: "rechts",
) = table(
  columns: 2,
  table.header($n$, $S_n$),
  ..anzahl
    .map(n => (
      str(n),
      produktsumme(f, a, b, anzahl: n, stuetzstelle: stuetzstelle).wert,
    ))
    .flatten(),
)
#let numerische-nullstelle(f, intervall: (0, 1), toleranz: 1e-8) = {
  let (lo, hi) = intervall
  assert(lo < hi and toleranz > 0)
  _regulaer(f, lo, hi)
  let df = ableitung(f)
  _regulaer(df, lo, hi)
  assert(
    not _null(df._term)
      and _nullstellen(df, intervall: (lo, hi))
        .filter(x => lo < _reell(x) and _reell(x) < hi)
        .len()
        == 0,
    message: "Das Intervall ist nicht als monotones Isolationsintervall bestätigt.",
  )
  assert(
    zahl(f, lo) * zahl(f, hi) <= 0,
    message: "Das Intervall klammert keine Nullstelle ein.",
  )
  let iterations = 0
  while hi - lo > toleranz {
    let mid = (lo + hi) / 2
    if zahl(f, mid) == 0 {
      lo = mid
      hi = mid
      break
    }
    if zahl(f, lo) * zahl(f, mid) <= 0 { hi = mid } else { lo = mid }
    iterations += 1
    assert(
      iterations < 1000,
      message: "Die numerische Nullstellensuche konvergiert nicht.",
    )
  }
  let x = (lo + hi) / 2
  ergebnisse.ergebnis(
    "numerische-nullstelle",
    ergebnisse.runde(x, stellen: 8),
    exakt: false,
    probe: true,
    zahl: x,
    intervall: (lo, hi),
    fehlergrenze: (hi - lo) / 2,
    residuum: calc.abs(zahl(f, x)),
    vollstaendig: false,
    schritte: (
      _schritt(
        "isolation",
        "Monotones Intervall und Vorzeichenwechsel",
        repr(intervall),
      ),
      _schritt(
        "bisektion",
        "Bisektion mit Fehlergrenze",
        [#ergebnisse.runde(x, stellen: 8); Fehler ≤ #((hi - lo) / 2); Residuum #calc.abs(zahl(f, x))],
      ),
    ),
  )
}
#let numerisches-integral(f, a, b, anzahl: 100) = {
  assert(
    a < b and type(anzahl) == int and anzahl > 0 and calc.rem(anzahl, 2) == 0,
  )
  _regulaer(f, a, b)
  let fourth = ableitung(f, ordnung: 4)
  _regulaer(fourth, a, b)
  let fifth = ableitung(fourth)
  let candidates = (a, b)
  if not _null(fifth._term) {
    candidates += _nullstellen(fifth, intervall: (a, b))
      .filter(x => a < _reell(x) and _reell(x) < b)
      .map(_reell)
  }
  let bound = calc.max(..candidates.map(x => calc.abs(zahl(fourth, x))))
  let h = (b - a) / anzahl
  let sum = zahl(f, a) + zahl(f, b)
  for i in range(1, anzahl) {
    sum += (if calc.rem(i, 2) == 0 { 2 } else { 4 }) * zahl(f, a + i * h)
  }
  let result = h / 3 * sum
  let error = (b - a) / 180 * calc.pow(h, 4) * bound
  ergebnisse.ergebnis(
    "numerisches-integral",
    ergebnisse.runde(result, stellen: 8),
    exakt: false,
    probe: true,
    zahl: result,
    fehlergrenze: error,
    schritte: (
      _schritt(
        "verfahren",
        "Zusammengesetzte Simpsonregel",
        [#anzahl gleich breite Teilintervalle.],
      ),
      _schritt(
        "fehler",
        "Analytische Schranke der vierten Ableitung",
        [Maximalbetrag #bound; Quadraturfehler ≤ #error. Rundungsfehler sind darin nicht enthalten.],
      ),
      _schritt("loesung", "Näherung", ergebnisse.runde(result, stellen: 8)),
    ),
  )
}

#let _polynomdaten(f) = {
  let terms = cas
    .coefficient-list(cas.expand(f._term), f._variable)
    .map(pair => {
      let (key, coefficient) = pair
      let power = _normal(cas.div(
        cas.mul(cas.derivative(key, f._variable), f._variable),
        key,
      ))
      (power: cas.canonical(power), coefficient: coefficient)
    })
  assert(
    terms.all(t => (
      t.power.match(regex("^[0-9]+$")) != none
        and not cas.contains(t.coefficient, f._variable)
    )),
    message: "Ein Polynom ist erforderlich.",
  )
  terms
    .map(t => (power: int(t.power), coefficient: t.coefficient))
    .sorted(key: t => -t.power)
}
#let grenzwert(f, richtung: "plus", stelle: none, seite: "rechts") = {
  assert(richtung in ("plus", "minus") and seite in ("links", "rechts"))
  if stelle != none {
    assert(
      _zulaessig(f, stelle),
      message: "Grenzwerte an Polstellen oder offenen Wurzel-/Logarithmusrändern benötigen eine spezielle einseitige Untersuchung.",
    )
    return wert(f, stelle)
  }
  if _null(f._term) { return $0$ }
  let powers = _epotenzen(cas.to-typst(f._term), f._variable)
  if powers.len() == 1 {
    let call = powers.first()
    let arg = _exp-argument(call)
    let slope = _normal(cas.derivative(arg, f._variable))
    assert(cas.is-constant(slope))
    let quotient = _normal(cas.div(f._term, call))
    if not cas.contains(quotient, call) {
      let poly = _polynomdaten(_funktion(quotient, f._variable, f.name))
      if _vorzeichen(slope) * if richtung == "plus" { 1 } else { -1 } < 0 {
        return $0$
      }
      let sign = (
        _vorzeichen(poly.first().coefficient)
          * if richtung == "minus" and calc.rem(poly.first().power, 2) == 1 {
            -1
          } else { 1 }
      )
      return if sign < 0 { $-infinity$ } else { $infinity$ }
    }
  }
  // Rational functions: clearing preserved input denominators gives a polynomial
  // numerator. Leading degrees determine the end behaviour exactly.
  let denominator = f._nenner.fold(cas.atom(1), cas.mul)
  let numerator = _normal(cas.mul(f._term, denominator))
  let top = _polynomdaten(_funktion(numerator, f._variable, f.name))
  let bottom = _polynomdaten(_funktion(denominator, f._variable, $d$))
  let degree = top.first().power - bottom.first().power
  let ratio = _normal(cas.div(
    top.first().coefficient,
    bottom.first().coefficient,
  ))
  if _null(numerator) or degree < 0 { return $0$ }
  if degree == 0 { return cas.to-typst(ratio) }
  let sign = (
    _vorzeichen(ratio)
      * if richtung == "minus" and calc.rem(degree, 2) != 0 { -1 } else { 1 }
  )
  if sign < 0 { $-infinity$ } else { $infinity$ }
}
#let umkehrfunktion(f, bereich: none) = {
  assert(
    bereich != none,
    message: "Für die Umkehrfunktion einen monotonen Bereich ausdrücklich wählen.",
  )
  if type(bereich) == array {
    bereich = bereiche.intervall(von: bereich.first(), bis: bereich.last())
  }
  assert(
    bereich.von < bereich.bis and f._nenner.len() == 0,
    message: "Einen nichtleeren Bereich ohne Definitionslücken wählen.",
  )
  let x = f._variable
  let term = none
  let image-ends = none
  let family = none
  let functions = (
    cas
      .indeterminates(f._term, enter-functions: false)
      .filter(t => cas.canonical(t).contains("(") and cas.contains(t, x))
      + _epotenzen(cas.to-typst(f._term), x)
  )
  let restrictions = ()
  if functions.len() == 1 {
    let call = functions.first()
    let head = if cas.canonical(call).starts-with("𝑒^") { "exp" } else {
      cas.canonical(call).split("(").first()
    }
    assert(
      head in ("exp", "log"),
      message: "Die Umkehrung unterstützt hier Exponential- und Logarithmusfunktionen.",
    )
    let arg = if head == "exp" { _exp-argument(call) } else { _argument(call) }
    let m = _normal(cas.derivative(arg, x))
    let c = _normal(cas.replace(arg, x, 0))
    let amp = _normal(cas.coefficient(f._term, call))
    let offset = _normal(cas.replace(f._term, call, 0))
    assert(
      (m, c, amp, offset).all(cas.is-constant)
        and not _null(m)
        and not _null(amp)
        and _null(cas.sub(f._term, cas.add(cas.mul(amp, call), offset))),
      message: "Eine affine exp-/log-Funktion angeben.",
    )
    let transformed = cas.div(cas.sub(x, offset), amp)
    if head == "exp" {
      term = cas.div(cas.sub(cas.math(_log(transformed)), c), m)
      restrictions.push((term: transformed, strikt: true))
    } else {
      let exp = cas.function("exp", namespace: "symbolica")
      term = cas.div(cas.sub(cas.math(exp(transformed)), c), m)
    }
    let limit(t) = {
      if t not in (-calc.inf, calc.inf) {
        let u = _reell(_einsetzen(arg, x, t))
        if head == "log" and u == 0 { return -calc.inf * _vorzeichen(amp) }
        assert(
          head != "log" or u > 0,
          message: "Der gewählte Bereich liegt außerhalb des Logarithmusbereichs.",
        )
        return _reell(_einsetzen(f._term, x, t))
      }
      let direction = if t == calc.inf { 1 } else { -1 }
      if head == "exp" {
        if direction * _vorzeichen(m) > 0 { calc.inf * _vorzeichen(amp) } else {
          _reell(offset)
        }
      } else {
        assert(direction * _vorzeichen(m) > 0)
        calc.inf * _vorzeichen(amp)
      }
    }
    image-ends = (limit(bereich.von), limit(bereich.bis))
    family = head
  } else if f._restriktionen.len() == 1 {
    let arg = f._restriktionen.first().term
    let root = cas.pow(arg, cas.div(1, 2))
    let amp = _normal(cas.coefficient(f._term, root))
    let offset = _normal(cas.replace(f._term, root, 0))
    let m = _normal(cas.derivative(arg, x))
    let c = _normal(cas.replace(arg, x, 0))
    assert(
      (amp, offset, m, c).all(cas.is-constant)
        and not _null(amp)
        and not _null(m)
        and _null(cas.sub(f._term, cas.add(cas.mul(amp, root), offset))),
      message: "Eine affine Quadratwurzelfunktion angeben.",
    )
    let transformed = cas.div(cas.sub(x, offset), amp)
    restrictions.push((term: transformed, strikt: false))
    term = cas.div(cas.sub(cas.pow(transformed, 2), c), m)
    let limit(t) = {
      if t not in (-calc.inf, calc.inf) {
        assert(_reell(_einsetzen(arg, x, t)) >= 0)
        return _reell(_einsetzen(f._term, x, t))
      }
      assert((if t == calc.inf { 1 } else { -1 }) * _vorzeichen(m) > 0)
      calc.inf * _vorzeichen(amp)
    }
    image-ends = (limit(bereich.von), limit(bereich.bis))
    family = "wurzel"
  } else {
    let data = _polynomdaten(f)
    assert(
      data.first().power in (1, 2),
      message: "Die Umkehrung unterstützt affine und quadratische Polynome.",
    )
    let aa = _normal(cas.div(cas.derivative(cas.derivative(f._term, x), x), 2))
    let bb = _normal(cas.replace(cas.derivative(f._term, x), x, 0))
    let cc = _normal(cas.replace(f._term, x, 0))
    if _null(aa) { term = cas.div(cas.sub(x, cc), bb) } else {
      let h = _normal(cas.neg(cas.div(bb, cas.mul(2, aa))))
      let k = _normal(cas.sub(cc, cas.div(cas.pow(bb, 2), cas.mul(4, aa))))
      let vertex = _reell(h)
      assert(
        bereich.bis <= vertex or bereich.von >= vertex,
        message: "Der Parabelbereich muss ganz auf einer Seite des Scheitels liegen.",
      )
      let branch = if bereich.bis <= vertex { -1 } else { 1 }
      let radicand = cas.div(cas.sub(x, k), aa)
      restrictions.push((term: radicand, strikt: false))
      term = cas.add(h, cas.mul(branch, cas.pow(radicand, cas.div(1, 2))))
    }
    let limit(t) = if t not in (-calc.inf, calc.inf) {
      _reell(_einsetzen(f._term, x, t))
    } else {
      let leading = data.first()
      (
        calc.inf
          * _vorzeichen(leading.coefficient)
          * if leading.power == 1 and t == -calc.inf { -1 } else { 1 }
      )
    }
    image-ends = (limit(bereich.von), limit(bereich.bis))
    family = "polynom"
  }
  assert(image-ends.first() != image-ends.last())
  let increasing = image-ends.first() < image-ends.last()
  let image = bereiche.intervall(
    von: calc.min(..image-ends),
    bis: calc.max(..image-ends),
    links: if increasing { bereich.links } else { bereich.rechts },
    rechts: if increasing { bereich.rechts } else { bereich.links },
  )
  let inverse = _funktion(
    _normal(term),
    x,
    math.attach(f.name, t: $-1$),
    restriktionen: restrictions,
    bereich: image,
  )
  // The selected family is algebraically invertible; the declared monotone
  // branch fixes the square-root sign. Additional composition probes catch
  // mistakes in branch/offset/scale without asserting unsupported CAS identities.
  let lo = if bereich.von == -calc.inf {
    if bereich.bis == calc.inf { -2 } else { bereich.bis - 3 }
  } else { bereich.von }
  let hi = if bereich.bis == calc.inf { lo + 3 } else { bereich.bis }
  for fraction in (0.25, 0.5, 0.75) {
    let t = lo + (hi - lo) * fraction
    assert(
      _zulaessig(f, t),
      message: "Der gewählte Umkehrbereich widerspricht dem ursprünglichen Definitionsbereich.",
    )
    let y = zahl(f, t)
    assert(
      calc.abs(zahl(inverse, y) - t) <= 1e-9 * calc.max(1, calc.abs(t)),
      message: "Die Umkehrprobe ist fehlgeschlagen.",
    )
  }
  (
    inverse
      + (
        ursprungsbereich: bereich,
        familie: family,
        schritte: (
          _schritt(
            "bereich",
            "Monotone Branche und Bildbereich",
            [#bereiche.darstellung(bereich) → #bereiche.darstellung(image)],
          ),
          _schritt(
            "loesung",
            "Nach x auflösen und Variablen tauschen",
            loesung(inverse),
          ),
          _schritt(
            "probe",
            "Zusammensetzung auf der gewählten Branche",
            [Die verwendete Umkehrregel gilt für #family; die gewählte Branche bestimmt das Wurzelvorzeichen. Drei zusätzliche Einsetzproben wurden geprüft.],
          ),
        ),
      )
  )
}
#let grenzintervalle(
  f,
  grenze: 0,
  intervall: (0, 10),
  vergleich: "groesser",
) = {
  assert(vergleich in ("groesser", "kleiner", "mindestens", "hoechstens"))
  let (lo, hi) = intervall
  assert(lo < hi)
  _regulaer(f, lo, hi)
  let diff = _funktion(
    cas.sub(f._term, _ausdruck(grenze)),
    f._variable,
    $h$,
    nenner: f._nenner,
    restriktionen: f._restriktionen,
  )
  let equality = vergleich in ("mindestens", "hoechstens")
  let cuts = (
    (lo,)
      + (
        if _null(diff._term) { () } else {
          _nullstellen(diff, intervall: intervall)
            .map(_reell)
            .filter(x => lo < x and x < hi)
        }
      )
      + (hi,)
  )
  let selected = ()
  let matches(x) = {
    let s = _vorzeichen(_wert(diff, x))
    if vergleich in ("groesser", "mindestens") {
      s > 0 or (equality and s == 0)
    } else { s < 0 or (equality and s == 0) }
  }
  for (left, right) in cuts.slice(0, -1).zip(cuts.slice(1)) {
    if matches((left + right) / 2) {
      selected.push(bereiche.intervall(
        von: left,
        bis: right,
        links: matches(left),
        rechts: matches(right),
      ))
    }
  }
  let isolated = if equality {
    cuts.filter(x => (
      matches(x) and not selected.any(b => bereiche.enthaelt(b, x))
    ))
  } else { () }
  let duration = selected.map(b => b.bis - b.von).sum()
  _ergebnis(
    "grenzintervalle",
    [#selected.map(bereiche.darstellung).join([ ∪ ]) #if isolated.len() > 0 { loesungsmenge(isolated) }; Dauer #duration.],
    (
      _schritt(
        "grenzen",
        "Gesicherte Schnittstellen mit dem Grenzwert",
        repr(cuts),
      ),
      _schritt(
        "vorzeichen",
        "Vorzeichen auf den Teilintervallen",
        repr(selected),
      ),
    ),
    intervalle: selected,
    einzelstellen: isolated,
    dauer: duration,
  )
}
#let schar(term, parameter: ($a$,), annahmen: (:), variable: $x$, name: $f$) = {
  let parameters = parameter.map(_ausdruck)
  let names = parameters.map(cas.canonical)
  assert(
    names.dedup().len() == names.len()
      and not names.contains(cas.canonical(_ausdruck(variable))),
  )
  assert(
    annahmen.keys().all(k => names.contains(k))
      and annahmen
        .values()
        .all(v => v in ("positiv", "negativ", "ungleich-null", "reell")),
    message: "Annahmen als (a: \"positiv\"/\"negativ\"/\"ungleich-null\"/\"reell\") angeben.",
  )
  (
    funktion(term, variable: variable, name: name)
      + (_schar: true, parameter: names, annahmen: annahmen)
  )
}

/// Domain boundaries are solved completely, then every sign interval is classified.
#let definitionsbereich(f) = {
  let bounds = ()
  let excluded = ()
  for denominator in f._nenner {
    assert(
      not _null(denominator),
      message: "Die Funktion hat einen identisch verschwindenden Nenner.",
    )
    let roots = _nullstellen(_funktion(denominator, f._variable, $d$))
    excluded += roots
    bounds += roots
  }
  for restriction in f._restriktionen {
    if not _null(restriction.term) {
      bounds += _nullstellen(_funktion(restriction.term, f._variable, $r$))
    }
  }
  let finite = bounds.map(_reell)
  if f.bereich != none {
    finite += (
      (f.bereich.von, f.bereich.bis).filter(x => x not in (-calc.inf, calc.inf))
        + f.bereich.ausgeschlossen
    )
  }
  finite = finite.dedup().sorted()
  let cuts = (-calc.inf,) + finite + (calc.inf,)
  let intervals = ()
  for (lo, hi) in cuts.slice(0, -1).zip(cuts.slice(1)) {
    let sample = if lo == -calc.inf {
      if hi == calc.inf { 0 } else { hi - calc.max(1, calc.abs(hi)) }
    } else if hi == calc.inf { lo + calc.max(1, calc.abs(lo)) } else {
      (lo + hi) / 2
    }
    if _zulaessig(f, sample) {
      intervals.push(bereiche.intervall(
        von: lo,
        bis: hi,
        links: lo != -calc.inf and _zulaessig(f, lo),
        rechts: hi != calc.inf and _zulaessig(f, hi),
      ))
    }
  }
  let isolated = finite.filter(x => (
    _zulaessig(f, x) and not intervals.any(b => bereiche.enthaelt(b, x))
  ))
  let answer = (
    intervals.map(bereiche.darstellung).join([ ∪ ])
      + if isolated.len() == 0 { [] } else { loesungsmenge(isolated) }
  )
  _ergebnis(
    "definitionsbereich",
    if intervals.len() == 0 and isolated.len() == 0 { $D = nothing$ } else {
      [$D =$ #answer]
    },
    (
      _schritt(
        "ausschluesse",
        "Ursprüngliche Nenner ausschließen",
        loesungsmenge(excluded.map(cas.to-typst)),
      ),
      _schritt(
        "bereich",
        "Radikanden, Logarithmen und gewählter Bereich",
        answer,
      ),
    ),
    intervalle: intervals,
    einzelstellen: isolated,
    ausgeschlossen: excluded.map(cas.to-typst),
  )
}
#let untersuche(
  f,
  intervall: (-5, 5),
  teile: (
    "definitionsbereich",
    "symmetrie",
    "nullstellen",
    "extrempunkte",
    "wendepunkte",
    "monotonie",
    "randwerte",
  ),
) = {
  assert(intervall.len() == 2 and intervall.first() < intervall.last())
  let allowed = (
    "definitionsbereich",
    "symmetrie",
    "nullstellen",
    "extrempunkte",
    "wendepunkte",
    "monotonie",
    "randwerte",
    "grenzwerte",
  )
  assert(
    teile.all(t => allowed.contains(t)) and teile.dedup().len() == teile.len(),
  )
  let steps = ()
  let data = (:)
  let domain = definitionsbereich(f)
  if teile.contains("definitionsbereich") {
    steps.push(_schritt(
      "definitionsbereich",
      "Definitionsbereich",
      domain.wert,
    ))
    data.insert("definitionsbereich", domain)
  }
  if teile.contains("symmetrie") {
    let reflected = cas.replace(f._term, f._variable, cas.neg(f._variable))
    let symmetric-domain = (
      domain.intervalle.all(b => domain.intervalle.any(c => (
        b.von == -c.bis
          and b.bis == -c.von
          and b.links == c.rechts
          and b.rechts == c.links
      )))
        and domain.einzelstellen.all(x => domain.einzelstellen.contains(-x))
    )
    let kind = if symmetric-domain and _null(cas.sub(reflected, f._term)) {
      "y-achse"
    } else if symmetric-domain and _null(cas.add(reflected, f._term)) {
      "ursprung"
    } else { "keine bestätigte Standardsymmetrie" }
    steps.push(_schritt(
      "symmetrie",
      "Term und Definitionsbereich spiegeln",
      [#kind],
    ))
    data.insert("symmetrie", kind)
  }
  if teile.contains("nullstellen") {
    let roots = if _null(f._term) { () } else {
      nullstellen(f, intervall: intervall)
    }
    steps.push(_schritt(
      "nullstellen",
      "Reelle Nullstellen im Untersuchungsintervall",
      if _null(f._term) { [Jede definierte Stelle ist eine Nullstelle.] } else {
        loesungsmenge(roots)
      },
    ))
    data.insert("nullstellen", roots)
  }
  if teile.contains("extrempunkte") {
    let points = extrempunkte(f, intervall: intervall)
    steps.push(_schritt(
      "extrempunkte",
      "Stationäre Stellen klassifizieren",
      punkttabelle(points),
    ))
    data.insert("extrempunkte", points)
  }
  if teile.contains("wendepunkte") {
    let points = wendepunkte(f, intervall: intervall)
    steps.push(_schritt(
      "wendepunkte",
      "Krümmungswechsel klassifizieren",
      punkttabelle(points),
    ))
    data.insert("wendepunkte", points)
  }
  if teile.contains("monotonie") {
    let df = ableitung(f)
    let cuts = (intervall.first(), intervall.last())
    if not _null(df._term) {
      cuts += _nullstellen(df, intervall: intervall).map(_reell)
    }
    cuts += domain
      .intervalle
      .map(b => (b.von, b.bis))
      .flatten()
      .filter(x => intervall.first() < x and x < intervall.last())
    cuts = cuts
      .filter(x => intervall.first() <= x and x <= intervall.last())
      .dedup()
      .sorted()
    let monotony = ()
    for (lo, hi) in cuts.slice(0, -1).zip(cuts.slice(1)) {
      let middle = (lo + hi) / 2
      if not _zulaessig(f, middle) { continue }
      let sign = _vorzeichen(_wert(df, middle))
      monotony.push((
        von: lo,
        bis: hi,
        art: if sign > 0 { "streng steigend" } else if sign < 0 {
          "streng fallend"
        } else { "konstant" },
      ))
    }
    let tab = table(
      columns: 3,
      table.header([von], [bis], [Monotonie]),
      ..monotony.map(p => (str(p.von), str(p.bis), p.art)).flatten(),
    )
    steps.push(_schritt(
      "monotonie",
      "Vorzeichen der Ableitung zwischen allen kritischen Stellen",
      loesung(df) + tab,
    ))
    data.insert("monotonie", monotony)
  }
  if teile.contains("randwerte") {
    let values = intervall
      .filter(x => _zulaessig(f, x))
      .map(x => _punktdaten(f, _ausdruck(x), "Randwert"))
    steps.push(_schritt(
      "randwerte",
      "Definierte Randwerte des Untersuchungsintervalls",
      punkttabelle(values),
    ))
    data.insert("randwerte", values)
  }
  if teile.contains("grenzwerte") {
    let limits = (
      grenzwert(f, richtung: "minus"),
      grenzwert(f, richtung: "plus"),
    )
    steps.push(_schritt(
      "grenzwerte",
      "Verhalten für x → ±∞",
      $lim_(x -> -infinity) f(x) = #limits.first(), quad lim_(x -> infinity) f(x) = #limits.last()$,
    ))
    data.insert("grenzwerte", limits)
  }
  let short = steps
    .map(s => {
      let body = if s.id == "monotonie" {
        table(columns: 3, ..data
            .monotonie
            .map(p => (str(p.von), str(p.bis), p.art))
            .flatten())
      } else { s.inhalt }
      [*#s.titel*: #body]
    })
    .join(parbreak())
  _ergebnis("untersuchung", short, steps, ..data)
}
#let scharfaelle(f, werte: (), parameter: "a", intervall: (-5, 5)) = {
  assert(
    f.at("_schar", default: false)
      and f.parameter.contains(parameter)
      and werte.len() > 0,
  )
  werte.map(v => {
    let params = (:)
    params.insert(parameter, v)
    let concrete = einsetzen(f, parameter: params)
    let examination = untersuche(concrete, intervall: intervall)
    (parameter: v, funktion: concrete, untersuchung: examination)
  })
}

/// Explicit symbolic sign cases for λ(a−a₀)xⁿ+c. General families are
/// specialized with einsetzen/scharfaelle instead of claiming CAS completeness.
#let parameterfaelle(f) = {
  assert(
    f.at("_schar", default: false) and f.parameter.len() == 1,
    message: "Eine Schar mit genau einem Parameter angeben.",
  )
  let parameter = cas.atom(f.parameter.first())
  let data = _polynomdaten(f)
  assert(
    data.first().power > 0 and data.filter(t => t.power > 0).len() == 1,
    message: "Symbolische Vorzeichenfälle unterstützen λ(a−a₀)xⁿ+c.",
  )
  let coefficient = data.first().coefficient
  let slope = _normal(cas.derivative(coefficient, parameter))
  let offset = _normal(cas.replace(coefficient, parameter, 0))
  assert(
    cas.is-constant(slope) and not _null(slope) and cas.is-constant(offset),
  )
  assert(_null(cas.sub(coefficient, cas.add(
    cas.mul(slope, parameter),
    offset,
  ))))
  let c = data
    .filter(t => t.power == 0)
    .map(t => t.coefficient)
    .fold(cas.atom(0), cas.add)
  assert(cas.is-constant(c))
  let boundary = _normal(cas.neg(cas.div(offset, slope)))
  let even = calc.rem(data.first().power, 2) == 0
  let cases = (-1, 0, 1).map(sign => {
    let label = if sign == 0 { "gleich" } else if sign < 0 { "kleiner" } else {
      "groesser"
    }
    let leading-sign = sign * _vorzeichen(slope)
    let kind = if sign == 0 { "konstant" } else if even {
      if leading-sign > 0 { "Tiefpunkt" } else { "Hochpunkt" }
    } else { "kein Extrempunkt" }
    (
      bedingung: label,
      grenze: cas.to-typst(boundary),
      grad: if sign == 0 { 0 } else { data.first().power },
      art: kind,
      stationaer: sign != 0 and data.first().power > 1,
    )
  })
  let tab = table(
    columns: 3,
    table.header([Parameter relativ zu], [Grad], [Klassifikation bei x = 0]),
    ..cases
      .map(c => ([#c.bedingung #_formel(boundary)], str(c.grad), c.art))
      .flatten(),
  )
  _ergebnis(
    "parameterfaelle",
    tab,
    (
      _schritt(
        "sonderwert",
        "Verschwindender Leitkoeffizient",
        $a_0 = #cas.to-typst(boundary)$,
      ),
      _schritt("faelle", "Vorzeichen und Gradwechsel", tab),
    ),
    faelle: cases,
    sonderwert: cas.to-typst(boundary),
  )
}
#let parameter-bestimmen(f, ..bedingungen) = {
  assert(f.at("_schar", default: false))
  let conditions = bedingungen.pos()
  let equations = ()
  for b in conditions {
    for order in b.ordnungen {
      let target = if b.art in ("Punkt", "Steigung", "Krümmung") or order == 0 {
        b.y
      } else { cas.atom(0) }
      equations.push(cas.sub(_wert(_derivative(f, order), b.x), target))
    }
  }
  let variables = f.parameter.map(cas.atom)
  let values = _loesungen(equations, variables)
  let solutions = ()
  let functions = ()
  for row in values {
    let allowed = f
      .parameter
      .zip(row)
      .all(pair => {
        let assumption = f.annahmen.at(pair.first(), default: "reell")
        let sign = _vorzeichen(pair.last())
        (
          assumption == "reell"
            or (assumption == "positiv" and sign > 0)
            or (assumption == "negativ" and sign < 0)
            or (assumption == "ungleich-null" and sign != 0)
        )
      })
    if not allowed { continue }
    let named = (:)
    for (name, value) in f.parameter.zip(row) {
      named.insert(name, cas.to-typst(value))
    }
    let concrete = einsetzen(f, parameter: named)
    let rules = variables.zip(row).map(pair => cas.rule(..pair))
    for equation in equations {
      assert(
        _null(cas.replace-multiple(equation, rules)),
        message: "Die Parameterprobe ist fehlgeschlagen.",
      )
    }
    let valid = conditions.all(b => if b.art in ("Hochpunkt", "Tiefpunkt") {
      _extremtyp(concrete, b.x) == b.art
    } else if b.art == "Extrempunkt" {
      _extremtyp(concrete, b.x) != none
    } else if b.art == "Wendepunkt" {
      _wendetyp(concrete, b.x) != none
    } else if b.art == "Sattelpunkt" {
      _wendetyp(concrete, b.x) == "Sattelpunkt"
    } else { true })
    if valid {
      solutions.push(named)
      functions.push(concrete)
    }
  }
  let answer = if solutions.len() == 0 {
    [Keine zulässigen Parameterwerte.]
  } else { solutions.map(v => loesungstabelle((werte: v))).join(parbreak()) }
  _ergebnis(
    "parameter",
    answer,
    (
      _schritt("gleichungen", "Bedingungen einsetzen", lgs(..equations.map(
        t => (_formel(t), $0$),
      ))),
      _schritt(
        "loesung",
        "Zulässige Parameter mit Probe und Klassifikation",
        answer,
      ),
    ),
    loesungen: solutions,
    funktionen: functions,
  )
}
#let gemeinsame-punkte(f) = {
  assert(f.at("_schar", default: false) and f.parameter.len() == 1)
  let p = cas.atom(f.parameter.first())
  let df = _normal(cas.derivative(f._term, p))
  assert(
    not cas.contains(df, p),
    message: "Gemeinsame Punkte unterstützen hier affine Parameterabhängigkeit.",
  )
  let roots = _nullstellen(_funktion(df, f._variable, f.name))
  let fixed = einsetzen(f, parameter: {
    let d = (:)
    d.insert(f.parameter.first(), if f.annahmen.at(
      f.parameter.first(),
      default: "reell",
    )
      == "negativ" { -1 } else { 1 })
    d
  })
  let points = roots.map(x => _punktdaten(fixed, x, "Gemeinsamer Punkt"))
  _ergebnis(
    "gemeinsame-punkte",
    punkttabelle(points),
    (
      _schritt(
        "parameterterm",
        "Parameterkoeffizient gleich null",
        _formel(df),
      ),
      _schritt("punkte", "Parameterunabhängige Punkte", punkttabelle(points)),
    ),
    punkte: points,
  )
}
#let steckbrief-minimal(
  ..bedingungen,
  max-grad: 8,
  symmetrie: none,
  variable: $x$,
  name: $f$,
) = {
  assert(type(max-grad) == int and 0 <= max-grad and max-grad <= 25)
  let conditions = bedingungen.pos()
  let x = _ausdruck(variable)
  for grade in range(max-grad + 1) {
    let powers = range(grade + 1)
      .rev()
      .filter(p => (
        symmetrie == none
          or (symmetrie == "y-achse" and calc.rem(p, 2) == 0)
          or (symmetrie == "ursprung" and calc.rem(p, 2) == 1)
      ))
    if powers.len() == 0 or powers.first() != grade { continue }
    let vars = "abcdefghijklmnopqrstuvwxyz"
      .clusters()
      .filter(letter => letter != cas.canonical(x))
      .slice(0, powers.len())
      .map(cas.atom)
    let term = vars
      .zip(powers)
      .map(pair => cas.mul(pair.first(), cas.pow(x, pair.last())))
      .fold(cas.atom(0), cas.add)
    let ansatz = _funktion(term, x, name)
    let equations = ()
    for b in conditions {
      for order in b.ordnungen {
        let target = if (
          b.art in ("Punkt", "Steigung", "Krümmung") or order == 0
        ) { b.y } else { cas.atom(0) }
        equations.push(cas.sub(_wert(_derivative(ansatz, order), b.x), target))
      }
    }
    let solved = cas.solve(equations, vars, domain: "real")
    if (
      solved.coverage != "complete"
        or solved.branches.len() != 1
        or not solved.branches.first().point
    ) { continue }
    let values = solved.branches.first().values
    if grade > 0 and _null(values.first()) { continue }
    let rules = vars.zip(values).map(pair => cas.rule(..pair))
    let f = _funktion(_normal(cas.replace-multiple(term, rules)), x, name)
    let valid = conditions.all(b => if b.art in ("Hochpunkt", "Tiefpunkt") {
      _extremtyp(f, b.x) == b.art
    } else if b.art == "Extrempunkt" {
      _extremtyp(f, b.x) != none
    } else if b.art == "Wendepunkt" { _wendetyp(f, b.x) != none } else if b.art
      == "Sattelpunkt" { _wendetyp(f, b.x) == "Sattelpunkt" } else { true })
    if valid {
      return (
        steckbrief(
          ..conditions,
          grad: grade,
          symmetrie: symmetrie,
          variable: variable,
          name: name,
        )
          + (grad: grade)
      )
    }
  }
  panic(
    "Bis max-grad gibt es keinen eindeutig bestimmten, fachlich passenden Steckbrief.",
  )
}

// Keep the familiar stock API for piecewise data as well.
#let _glatter-bestand = bestandsfunktion
#let bestandsfunktion(rate, start: 0, bestand: 0) = {
  if rate.at("_stueckweise", default: false) {
    stueckweiser-bestand(rate, start: start, bestand: bestand)
  } else { _glatter-bestand(rate, start: start, bestand: bestand) }
}
#let integralfunktion(f, start: 0) = bestandsfunktion(
  f,
  start: start,
  bestand: 0,
)
#let stammfunktion-durch(f, x, y) = bestandsfunktion(f, start: x, bestand: y)
