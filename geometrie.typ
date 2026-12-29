// Exact coordinate geometry. Angles alone use explicitly marked approximations.
#import "@preview/symbolica:0.1.0" as cas
#import "analysis.typ" as engine
#import "algebra.typ" as algebra
#import "ergebnisse.typ" as e
#import "equations.typ": lgs
#let loesung = e.loesung
#let schritt = e.schritt
#let rechenweg = e.rechenweg
#let _expr = engine._ausdruck
#let _norm = engine._normal
#let _zero = engine._null
// Schuldarstellung: Wurzeln teilweise radiziert und als √ (2√30 statt 2·30^(1/2)).
#let _zt(t) = engine._zeige(engine._wurzeln(t))
#let _show(t) = math.equation(_zt(t))
#let _vector(v) = {
  assert(
    type(v) == array and v.len() in (2, 3),
    message: "Einen Vektor mit zwei oder drei Komponenten angeben.",
  )
  let terms = v.map(_expr)
  for t in terms { let _ = engine._reell(t) }
  terms
}
#let _vec(v) = math.vec(..v.map(_zt))
#let _add(v, w) = v.zip(w).map(p => _norm(cas.add(..p)))
#let _sub(v, w) = v.zip(w).map(p => _norm(cas.sub(..p)))
#let _scale(v, t) = v.map(x => _norm(cas.mul(x, t)))
#let _dot(v, w) = {
  assert(
    v.len() == w.len(),
    message: "Vektoren müssen dieselbe Dimension haben.",
  )
  _norm(v.zip(w).map(p => cas.mul(..p)).fold(cas.atom(0), cas.add))
}
#let _cross(v, w) = {
  assert(
    v.len() == 3 and w.len() == 3,
    message: "Kreuzprodukt benötigt drei Komponenten.",
  )
  range(3).map(i => _norm(cas.sub(
    cas.mul(v.at(calc.rem(i + 1, 3)), w.at(calc.rem(i + 2, 3))),
    cas.mul(v.at(calc.rem(i + 2, 3)), w.at(calc.rem(i + 1, 3))),
  )))
}
#let _nonzero(v) = assert(
  not v.all(_zero),
  message: "Ein Nullvektor hat keine Richtung.",
)
#let verbindungsvektor(A, B) = _sub(_vector(B), _vector(A)).map(_zt)
#let laenge(v) = _zt(cas.pow(_dot(_vector(v), _vector(v)), cas.div(1, 2)))
/// Ein Vektor als Spalte in Schulschreibweise, z. B. `#vektor(verbindungsvektor(A, B))`.
/// Nimmt Zahlen, Terme oder das Ergebnis von `verbindungsvektor`/`kreuzprodukt`.
#let vektor(v) = _vec(_vector(v))
#let skalarprodukt(v, w) = _zt(_dot(_vector(v), _vector(w)))
#let kreuzprodukt(v, w) = _cross(_vector(v), _vector(w)).map(_zt)
#let orthogonal(v, w) = _zero(_dot(_vector(v), _vector(w)))
#let parallel(v, w) = {
  let v = _vector(v)
  let w = _vector(w)
  _nonzero(v)
  _nonzero(w)
  if v.len() == 2 {
    return _zero(cas.sub(cas.mul(v.first(), w.last()), cas.mul(
      v.last(),
      w.first(),
    )))
  }
  _cross(v, w).all(_zero)
}
#let winkel(v, w, spitz: false) = {
  let v = _vector(v)
  let w = _vector(w)
  _nonzero(v)
  _nonzero(w)
  let product = _dot(v, w)
  let cosine = engine._reell(cas.div(product, cas.pow(
    cas.mul(_dot(v, v), _dot(w, w)),
    cas.div(1, 2),
  )))
  if spitz { cosine = calc.abs(cosine) }
  let deg = calc.acos(calc.clamp(cosine, -1, 1)) / 1deg
  e.ergebnis(
    "winkel",
    e.runde(deg, einheit: "°"),
    exakt: false,
    probe: true,
    zahl: deg,
    schritte: (
      e.eintrag(
        "skalarprodukt",
        "Skalarprodukt",
        $arrow("v") dot arrow("w") = #_zt(product)$,
      ),
      e.eintrag(
        "cosinus",
        "Cosinus aus Skalarprodukt und Längen",
        $cos(alpha) = #cosine$,
      ),
      e.eintrag("loesung", "Winkel", e.runde(deg, einheit: "°")),
    ),
  )
}
#let gerade(stuetzpunkt: (0, 0, 0), richtung: (1, 0, 0), name: $g$) = {
  let p = _vector(stuetzpunkt)
  let v = _vector(richtung)
  assert(p.len() == v.len())
  _nonzero(v)
  let formula = $#name: arrow(x) = #_vec(p) + t #_vec(v), quad t in RR$
  e.ergebnis(
    "gerade",
    formula,
    probe: true,
    _p: p,
    _v: v,
    name: name,
    stuetzpunkt: p.map(_zt),
    richtung: v.map(_zt),
    schritte: (e.eintrag("parameterform", "Gerade in Parameterform", formula),),
  )
}
#let gerade-durch(A, B, name: $g$) = gerade(
  stuetzpunkt: A,
  richtung: verbindungsvektor(A, B),
  name: name,
)
#let _plane(p, v, w, name) = {
  assert(
    p.len() == 3 and v.len() == 3 and w.len() == 3,
    message: "Ebenen benötigen drei Dimensionen.",
  )
  let n = _cross(v, w)
  _nonzero(n)
  let d = _dot(n, p)
  let param = $#name: arrow(x) = #_vec(p) + r #_vec(v) + s #_vec(w), quad r,s in RR$
  // Gerechnet wird mit x, y, z (Symbolica verwirft Indizes), gezeigt mit x₁, x₂, x₃.
  let coord = $#engine._summe(n.zip(($x_1$, $x_2$, $x_3$))).body = #_zt(d)$
  e.ergebnis(
    "ebene",
    coord,
    probe: true,
    _p: p,
    _v: v,
    _w: w,
    _n: n,
    _d: d,
    name: name,
    stuetzpunkt: p.map(_zt),
    spannvektoren: (v.map(_zt), w.map(_zt)),
    normal: n.map(_zt),
    schritte: (
      e.eintrag("parameterform", "Parameterform", param),
      e.eintrag(
        "normalenvektor",
        "Normalenvektor senkrecht zu beiden Spannvektoren",
        _vec(n),
      ),
      e.eintrag("koordinatenform", "Koordinatenform", coord),
    ),
  )
}
#let ebene(
  stuetzpunkt: (0, 0, 0),
  spannvektoren: ((1, 0, 0), (0, 1, 0)),
  name: $E$,
) = {
  assert(spannvektoren.len() == 2)
  _plane(
    _vector(stuetzpunkt),
    _vector(spannvektoren.first()),
    _vector(spannvektoren.last()),
    name,
  )
}
#let ebene-durch(A, B, C, name: $E$) = _plane(
  _vector(A),
  _sub(_vector(B), _vector(A)),
  _sub(_vector(C), _vector(A)),
  name,
)
#let koordinatenebene(normal: (0, 0, 1), wert: 0, name: $E$) = {
  let n = _vector(normal)
  assert(n.len() == 3)
  _nonzero(n)
  let pivot = range(3).find(i => not _zero(n.at(i)))
  let p = range(3).map(i => if i == pivot {
    cas.div(_expr(wert), n.at(pivot))
  } else { cas.atom(0) })
  let directions = range(3)
    .filter(i => i != pivot)
    .map(j => range(3).map(i => if i == j { cas.atom(1) } else if i == pivot {
      cas.neg(cas.div(n.at(j), n.at(pivot)))
    } else { cas.atom(0) }))
  _plane(p, directions.first(), directions.last(), name)
}
#let koordinatenform(E) = e.schritt(E, "koordinatenform")
#let parameterform(objekt) = e.schritt(objekt, "parameterform")
#let punktprobe(objekt, P) = {
  let p = _vector(P)
  assert(p.len() == objekt._p.len())
  if objekt.art == "ebene" {
    return _zero(cas.sub(_dot(objekt._n, p), objekt._d))
  }
  let delta = _sub(p, objekt._p)
  if delta.all(_zero) { return true }
  parallel(delta, objekt._v)
}
// Ein Faktor in einer Summe: negative Zahlen in Klammern, 2 · (−1).
#let _klammer(t) = if cas.canonical(t).starts-with("-") or cas.terms(t).len() > 1 {
  math.lr($($ + _zt(t) + $)$)
} else { _zt(t) }
/// Punktprobe mit Rechenweg. `wert` ist ein Antwortsatz, `liegt` der Wahrheitswert.
/// Gerade: Für jede Koordinate wird der Parameter bestimmt; Ebene: Einsetzen in die
/// Koordinatenform.
#let punktprobedaten(objekt, P, name: $P$) = {
  let p = _vector(P)
  assert(p.len() == objekt._p.len(), message: "Punkt und Objekt brauchen dieselbe Dimension.")
  let liegt = punktprobe(objekt, P)
  let schritte = ()
  if objekt.art == "ebene" {
    let links = _dot(objekt._n, p)
    let summe = objekt._n.zip(p).map(((n, x)) => $#_klammer(n) dot #_klammer(x)$).join($+$)
    schritte.push(e.eintrag(
      "einsetzen",
      "Koordinaten in die Koordinatenform einsetzen",
      $#summe = #_zt(links)$,
    ))
    schritte.push(e.eintrag(
      "vergleich",
      "Vergleich mit der rechten Seite",
      if liegt { $#_zt(links) = #_zt(objekt._d)$ + [ (wahre Aussage)] } else {
        $#_zt(links) != #_zt(objekt._d)$ + [ (falsche Aussage)]
      },
    ))
  } else {
    let zeilen = range(p.len()).map(i => ($#_zt(p.at(i))$, $#_zt(objekt._p.at(i)) + t dot #_klammer(objekt._v.at(i))$))
    schritte.push(e.eintrag("gleichsetzen", "Punkt mit der Geradengleichung gleichsetzen", lgs(..zeilen)))
    let werte = ()
    let aussagen = ()
    for i in range(p.len()) {
      let v = objekt._v.at(i)
      let d = _norm(cas.sub(p.at(i), objekt._p.at(i)))
      if _zero(v) {
        aussagen.push(if _zero(d) { $#_zt(p.at(i)) = #_zt(objekt._p.at(i))$ + [ (wahr)] } else {
          $#_zt(p.at(i)) != #_zt(objekt._p.at(i))$ + [ (falsch)]
        })
      } else {
        let wert = _norm(cas.div(d, v))
        werte.push(wert)
        aussagen.push($t = #_zt(wert)$)
      }
    }
    schritte.push(e.eintrag("parameter", "Parameter aus jeder Zeile", aussagen.join($quad$)))
  }
  let wo = if objekt.art == "ebene" { [in der Ebene] } else { [auf der Geraden] }
  let satz = if liegt [#name liegt #wo #objekt.name.] else [#name liegt nicht #wo #objekt.name.]
  schritte.push(e.eintrag("loesung", "Ergebnis", satz))
  e.ergebnis("punktprobe", satz, probe: true, liegt: liegt, schritte: schritte)
}
#let _point(v) = (punkt: v.map(_zt), koordinaten: v.map(engine._reell))
#let lage(g, h) = {
  if g.art == "ebene" and h.art == "gerade" { return lage(h, g) }
  let status = none
  let point = none
  let line = none
  let parameter = none
  let calculation = ()
  if g.art == "gerade" and h.art == "gerade" {
    if parallel(g._v, h._v) {
      status = if punktprobe(g, h._p) { "identisch" } else { "parallel" }
    } else {
      let r = cas.atom("r")
      let s = cas.atom("s")
      let equations = range(g._p.len()).map(i => (
        cas.add(g._p.at(i), cas.mul(r, g._v.at(i))),
        cas.add(h._p.at(i), cas.mul(s, h._v.at(i))),
      ))
      let solved = algebra.gauss(equations, variablen: ($r$, $s$))
      calculation = solved.schritte.filter(step => step.id != "loesung")
      if solved.status == "keine" { status = "windschief" } else {
        assert(solved.status == "eine")
        status = "schneidend"
        parameter = _expr(solved.werte.r)
        point = _add(g._p, _scale(g._v, parameter))
        assert(punktprobe(g, point) and punktprobe(h, point))
      }
    }
  } else if g.art == "gerade" and h.art == "ebene" {
    let denominator = _dot(h._n, g._v)
    let numerator = cas.sub(h._d, _dot(h._n, g._p))
    let t = cas.atom("t")
    calculation = (
      e.eintrag(
        "schnittgleichung",
        "Geradenparameter in die Ebenengleichung einsetzen",
        $#engine._lineare-formel(cas.add(_dot(h._n, g._p), cas.mul(denominator, t)), (t,)) = #_zt(h._d)$,
      ),
    )
    if _zero(denominator) {
      status = if _zero(numerator) { "enthalten" } else { "parallel" }
    } else {
      status = "schneidend"
      parameter = _norm(cas.div(numerator, denominator))
      point = _add(g._p, _scale(g._v, parameter))
      assert(punktprobe(h, point))
    }
  } else {
    assert(g.art == "ebene" and h.art == "ebene")
    let direction = _cross(g._n, h._n)
    if direction.all(_zero) {
      status = if punktprobe(g, h._p) { "identisch" } else { "parallel" }
    } else {
      status = "schneidend"
      let j = range(3).find(i => not _zero(direction.at(i)))
      let vars = ($x$, $y$, $z$).map(_expr)
      let solved = algebra.gauss(
        ((_dot(g._n, vars), g._d), (_dot(h._n, vars), h._d), (vars.at(j), 0)),
        variablen: ($x$, $y$, $z$),
      )
      calculation = solved.schritte
      assert(solved.status == "eine")
      point = solved._werte
      line = gerade(stuetzpunkt: point, richtung: direction, name: $s$)
      assert(
        punktprobe(g, point)
          and punktprobe(h, point)
          and _zero(_dot(g._n, direction))
          and _zero(_dot(h._n, direction)),
      )
    }
  }
  let answer = [#status.#if point != none [ #_vec(point)] #if line != none [#line.wert]]
  if parameter != none {
    calculation.push(e.eintrag(
      "parameter",
      "Parameter aus dem Schnittgleichungssystem",
      $t = #_zt(parameter)$,
    ))
  }
  e.ergebnis(
    "lage",
    answer,
    probe: true,
    status: status,
    punkt: if point == none { none } else { _point(point).punkt },
    koordinaten: if point == none { none } else { _point(point).koordinaten },
    gerade: line,
    parameter: if parameter == none { none } else { _zt(parameter) },
    schritte: (
      e.eintrag("objekte", "Gegebene Objekte", g.wert + parbreak() + h.wert),
    )
      + calculation
      + (e.eintrag("loesung", "Lage und Schnitt", answer),),
  )
}
#let schnitt = lage
#let schnittwinkel(g, h, nur-bei-schnitt: true) = {
  if g.art == "gerade" and h.art == "gerade" {
    if nur-bei-schnitt {
      assert(
        lage(g, h).status == "schneidend",
        message: "Ein Geradenschnittwinkel benötigt einen tatsächlichen eindeutigen Schnitt; für einen Richtungswinkel nur-bei-schnitt: false wählen.",
      )
    }
    return winkel(g._v, h._v, spitz: true)
  }
  if g.art == "ebene" and h.art == "ebene" {
    return winkel(g._n, h._n, spitz: true)
  }
  if g.art == "ebene" { return schnittwinkel(h, g) }
  let alpha = winkel(g._v, h._n, spitz: true)
  let value = 90 - alpha.zahl
  e.ergebnis(
    "schnittwinkel",
    e.runde(value, einheit: "°"),
    exakt: false,
    probe: true,
    zahl: value,
    schritte: alpha.schritte
      + (
        e.eintrag("komplement", "Ergänzung zum rechten Winkel", e.runde(
          value,
          einheit: "°",
        )),
      ),
  )
}
#let projektion(P, E, richtung: none) = {
  let direction = if richtung == none { E._n } else { _vector(richtung) }
  let result = lage(gerade(stuetzpunkt: P, richtung: direction), E)
  assert(
    result.status == "schneidend",
    message: "Die Projektionsrichtung liefert keinen eindeutigen Schnittpunkt.",
  )
  result
}
#let schattenpunkt(P, E, lichtquelle: none, richtung: none) = {
  assert(
    (lichtquelle == none) != (richtung == none),
    message: "Genau eine Lichtquelle oder Strahlrichtung angeben.",
  )
  let p = _vector(P)
  let source = if lichtquelle == none { p } else { _vector(lichtquelle) }
  let direction = if lichtquelle == none { _vector(richtung) } else {
    _sub(p, source)
  }
  let result = lage(gerade(stuetzpunkt: source, richtung: direction), E)
  assert(
    result.status == "schneidend",
    message: "Der Lichtstrahl hat keinen eindeutigen Schnitt mit der Ebene.",
  )
  let t = engine._reell(_expr(result.parameter))
  assert(
    t >= if lichtquelle == none { 0 } else { 1 },
    message: "Der Schatten liegt entgegen der Strahlrichtung oder vor dem beleuchteten Punkt.",
  )
  result
}
#let flaechenprobe(P, A, B, C, art: "dreieck") = {
  assert(art in ("dreieck", "parallelogramm"))
  let E = ebene-durch(A, B, C)
  if not punktprobe(E, P) { return false }
  let vars = (cas.atom("r"), cas.atom("s"))
  let delta = _sub(_vector(P), E._p)
  let solved = algebra.gauss(
    range(3).map(i => (
      cas.add(cas.mul(vars.first(), E._v.at(i)), cas.mul(
        vars.last(),
        E._w.at(i),
      )),
      delta.at(i),
    )),
    variablen: ($r$, $s$),
  )
  let r = engine._reell(_expr(solved.werte.r))
  let s = engine._reell(_expr(solved.werte.s))
  (
    r >= 0
      and s >= 0
      and if art == "dreieck" { r + s <= 1 } else { r <= 1 and s <= 1 }
  )
}
#let spurpunkte(objekt) = {
  let axes = range(3).map(i => gerade(
    richtung: range(3).map(j => if i == j { 1 } else { 0 }),
  ))
  axes.map(axis => lage(axis, objekt))
}
#let spurgeraden(E) = range(3).map(i => lage(E, koordinatenebene(
  normal: range(3).map(j => if i == j { 1 } else { 0 }),
)))
#let dreieck(A, B, C) = {
  let v = _sub(_vector(B), _vector(A))
  let w = _sub(_vector(C), _vector(A))
  if v.len() == 2 {
    v.push(cas.atom(0))
    w.push(cas.atom(0))
  }
  let cross = _cross(v, w)
  _nonzero(cross)
  let area = cas.div(cas.pow(_dot(cross, cross), cas.div(1, 2)), 2)
  let sides = (
    laenge(verbindungsvektor(A, B)),
    laenge(verbindungsvektor(B, C)),
    laenge(verbindungsvektor(C, A)),
  )
  let right = (
    orthogonal(verbindungsvektor(A, B), verbindungsvektor(A, C))
      or orthogonal(verbindungsvektor(B, A), verbindungsvektor(B, C))
      or orthogonal(verbindungsvektor(C, A), verbindungsvektor(C, B))
  )
  e.ergebnis(
    "dreieck",
    $A = #_zt(area)$,
    probe: true,
    flaeche: _zt(area),
    seiten: sides,
    rechtwinklig: right,
    schritte: (
      e.eintrag("vektoren", "Seitenvektoren", _vec(v) + _vec(w)),
      e.eintrag(
        "flaeche",
        "Halbe Parallelogrammfläche",
        $A = #_zt(area)$,
      ),
    ),
  )
}
#let viereck(A, B, C, D) = {
  if A.len() == 2 {
    A += (0,)
    B += (0,)
    C += (0,)
    D += (0,)
  }
  let E = ebene-durch(A, B, C)
  assert(punktprobe(E, D), message: "Das Viereck ist nicht eben.")
  let edges = ((A, B), (B, C), (C, D), (D, A)).map(pair => verbindungsvektor(
    ..pair,
  ))
  let turns = range(4).map(i => engine._vorzeichen(_dot(
    _cross(_vector(edges.at(i)), _vector(edges.at(calc.rem(i + 1, 4)))),
    E._n,
  )))
  assert(
    turns.all(t => t == turns.first() and t != 0),
    message: "Ein konvexes Viereck in umlaufender Punktreihenfolge angeben.",
  )
  let parallelogramm = (
    parallel(edges.at(0), edges.at(2)) and parallel(edges.at(1), edges.at(3))
  )
  let rectangle = parallelogramm and orthogonal(edges.at(0), edges.at(1))
  let rhombus = (
    parallelogramm
      and _zero(cas.sub(_expr(laenge(edges.at(0))), _expr(laenge(edges.at(1)))))
  )
  let area = _norm(cas.add(_expr(dreieck(A, B, C).flaeche), _expr(
    dreieck(A, C, D).flaeche,
  )))
  let kind = if rectangle and rhombus { "Quadrat" } else if rectangle {
    "Rechteck"
  } else if rhombus { "Raute" } else if parallelogramm {
    "Parallelogramm"
  } else { "Viereck" }
  e.ergebnis(
    "viereck",
    [#kind: $A = #_zt(area)$],
    probe: true,
    typ: kind,
    flaeche: _zt(area),
    schritte: (
      e.eintrag("zerlegung", "Zerlegen in zwei Dreiecke", [#dreieck(
          A,
          B,
          C,
        ).wert #dreieck(A, C, D).wert]),
    ),
  )
}
#let rechtwinklig(a: none, b: none, c: none, alpha: none, beta: none) = {
  let sides = (a, b, c).filter(v => v != none)
  let angles = (alpha, beta).filter(v => v != none)
  assert(
    sides.len() + angles.len() == 2 and sides.len() > 0,
    message: "Zwei Angaben wählen, davon mindestens eine Seite; c ist die Hypotenuse, a liegt gegenüber α.",
  )
  for side in sides { assert(engine._reell(_expr(side)) > 0) }
  let aa = none
  let bb = none
  let cc = none
  if sides.len() == 2 {
    if c == none { c = pythagoras(a: a, b: b) } else if a == none {
      a = pythagoras(b: b, c: c)
    } else { b = pythagoras(a: a, c: c) }
    aa = _expr(a)
    bb = _expr(b)
    cc = _expr(c)
  } else {
    let angle = if alpha != none { engine._reell(_expr(alpha)) } else {
      90 - engine._reell(_expr(beta))
    }
    assert(
      0 < angle and angle < 90,
      message: "Ein spitzer Winkel zwischen 0° und 90° ist erforderlich.",
    )
    let radians = cas.mul(_expr(angle), _expr($pi$), cas.div(1, 180))
    let sin = cas.function("sin", namespace: "symbolica")
    let cos = cas.function("cos", namespace: "symbolica")
    let s = cas.math(sin(radians))
    let t = cas.math(cos(radians))
    cc = if c != none { _expr(c) } else if a != none {
      cas.div(_expr(a), s)
    } else { cas.div(_expr(b), t) }
    aa = cas.mul(cc, s)
    bb = cas.mul(cc, t)
  }
  let angle = calc.asin(engine._reell(cas.div(aa, cc))) / 1deg
  e.ergebnis(
    "rechtwinkliges-dreieck",
    [$a = #_zt(_norm(aa)), quad b = #_zt(_norm(bb)), quad c = #_zt(_norm(cc))$; #e.runde(angle, einheit: "°")],
    probe: true,
    seiten: (
      _zt(_norm(aa)),
      _zt(_norm(bb)),
      _zt(_norm(cc)),
    ),
    alpha: angle,
    beta: 90 - angle,
    schritte: (
      e.eintrag(
        "beziehungen",
        "Pythagoras und trigonometrische Verhältnisse",
        $"a"^2+"b"^2="c"^2, quad sin(#sym.alpha)="a"/"c", quad cos(#sym.alpha)="b"/"c"$,
      ),
      e.eintrag("winkel", "Spitze Winkel ergänzen sich zu 90°", e.runde(
        angle,
        einheit: "°",
      )),
    ),
  )
}
#let pythagoras(a: none, b: none, c: none) = {
  assert(
    (a, b, c).filter(v => v == none).len() == 1,
    message: "Genau eine Seite auslassen; c ist die Hypotenuse.",
  )
  for v in (a, b, c).filter(v => v != none) {
    assert(engine._reell(_expr(v)) > 0)
  }
  let square = if c == none {
    cas.add(cas.pow(_expr(a), 2), cas.pow(_expr(b), 2))
  } else {
    cas.sub(cas.pow(_expr(c), 2), cas.pow(
      _expr(if a == none { b } else { a }),
      2,
    ))
  }
  assert(
    engine._vorzeichen(square) > 0,
    message: "Die Hypotenuse muss länger als die Kathete sein.",
  )
  _zt(cas.pow(square, cas.div(1, 2)))
}
#let aehnlichkeit(faktor: 1) = {
  assert(engine._reell(_expr(faktor)) > 0)
  (
    laenge: faktor,
    flaeche: _zt(cas.pow(_expr(faktor), 2)),
    volumen: _zt(cas.pow(_expr(faktor), 3)),
  )
}
#let koerper(
  art,
  a: none,
  b: none,
  c: none,
  radius: none,
  hoehe: none,
  grundflaeche: none,
  grundumfang: none,
  mantelflaeche: none,
) = {
  let required = (
    wuerfel: (a,),
    quader: (a, b, c),
    kugel: (radius,),
    halbkugel: (radius,),
    zylinder: (radius, hoehe),
    kegel: (radius, hoehe),
    prisma: (grundflaeche, hoehe),
    pyramide: (grundflaeche, hoehe),
  )
  assert(art in required, message: "Unbekannter Körper.")
  assert(
    required.at(art).all(v => v != none),
    message: "Erforderliche Körpermaße fehlen; siehe geometrie.koerper in API.md.",
  )
  for v in (
    a,
    b,
    c,
    radius,
    hoehe,
    grundflaeche,
    grundumfang,
    mantelflaeche,
  ).filter(v => v != none) {
    assert(
      engine._reell(_expr(v)) > 0,
      message: "Mathematische Maße müssen positiv sein.",
    )
  }
  let pi = _expr($pi$)
  let volume = none
  let surface = none
  if art == "wuerfel" {
    volume = cas.pow(_expr(a), 3)
    surface = cas.mul(6, cas.pow(_expr(a), 2))
  } else if art == "quader" {
    volume = cas.mul(_expr(a), _expr(b), _expr(c))
    surface = cas.mul(2, cas.add(
      cas.mul(_expr(a), _expr(b)),
      cas.mul(_expr(a), _expr(c)),
      cas.mul(_expr(b), _expr(c)),
    ))
  } else if art in ("kugel", "halbkugel") {
    volume = cas.mul(cas.div(4, 3), pi, cas.pow(_expr(radius), 3))
    surface = cas.mul(4, pi, cas.pow(_expr(radius), 2))
    if art == "halbkugel" {
      volume = cas.div(volume, 2)
      surface = cas.mul(3, pi, cas.pow(_expr(radius), 2))
    }
  } else if art in ("zylinder", "kegel") {
    let r = _expr(radius)
    let h = _expr(hoehe)
    volume = cas.mul(pi, cas.pow(r, 2), h)
    surface = if art == "zylinder" { cas.mul(2, pi, r, cas.add(r, h)) } else {
      cas.mul(pi, r, cas.add(r, cas.pow(
        cas.add(cas.pow(r, 2), cas.pow(h, 2)),
        cas.div(1, 2),
      )))
    }
    if art == "kegel" { volume = cas.div(volume, 3) }
  } else if art in ("prisma", "pyramide") {
    assert(
      grundflaeche != none and hoehe != none,
      message: "Grundfläche und senkrechte Höhe angeben.",
    )
    volume = cas.mul(_expr(grundflaeche), _expr(hoehe))
    if art == "pyramide" { volume = cas.div(volume, 3) }
    if art == "prisma" and grundumfang != none {
      surface = cas.add(cas.mul(2, _expr(grundflaeche)), cas.mul(
        _expr(grundumfang),
        _expr(hoehe),
      ))
    }
    if art == "pyramide" and mantelflaeche != none {
      surface = cas.add(_expr(grundflaeche), _expr(mantelflaeche))
    }
  } else { panic("Unbekannter Körper.") }
  let answer = (
    $V = #_zt(_norm(volume))$
      + if surface == none { [; Oberfläche benötigt weitere Maße.] } else {
        $quad O = #_zt(_norm(surface))$
      }
  )
  e.ergebnis(
    "koerper",
    answer,
    probe: true,
    volumen: _zt(_norm(volume)),
    oberflaeche: if surface == none { none } else {
      _zt(_norm(surface))
    },
    schritte: (e.eintrag("masse", "Mathematische Maße einsetzen", answer),),
  )
}
