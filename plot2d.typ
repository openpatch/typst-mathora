// plot2d.typ – Koordinatensysteme in Schulschreibweise auf Basis von CeTZ-Plot.
//
// Nimmt den Vorspann ab, der sich in jeder Klausurgrafik wiederholt: Leinwand,
// Schulbuchachsen, Achsenschritte, Rahmen und die Umwandlung von
// `$f(x) = ...$` in eine zeichenbare Funktion (eqalc `math-to-data`).
// Eigene Parameter heißen deutsch; was unverändert an CeTZ geht (`size`,
// `fill`, `style`), behält den CeTZ-Namen.
//
// Pinned to one CeTZ version for all of mathora: cetz 0.5.2, cetz-plot 0.1.4,
// eqalc 0.1.4.

#import "@preview/cetz:0.5.2"
#import "@preview/cetz-plot:0.1.4": plot as _cplot
#import "@preview/eqalc:0.1.4": math-to-data
#import "analysis.typ" as analysis

/// Checks actual coordinates and required visibility before drawing.
#let pruefe(f, x-bereich: (-5, 5), y-bereich: auto, punkte: ()) = {
  assert(
    x-bereich.len() == 2 and x-bereich.first() < x-bereich.last(),
    message: "Das Plotfenster benötigt zwei aufsteigende x-Grenzen.",
  )
  if y-bereich != auto {
    assert(
      y-bereich.first() < y-bereich.last(),
      message: "Aufsteigende y-Grenzen wählen.",
    )
  }
  for p in punkte {
    let xy = if type(p) == dictionary { p.koordinaten } else { p }
    assert(
      xy.len() == 2
        and x-bereich.first() <= xy.first()
        and xy.first() <= x-bereich.last(),
      message: "Ein Pflichtpunkt liegt außerhalb des x-Fensters.",
    )
    if y-bereich != auto {
      assert(
        y-bereich.first() <= xy.last() and xy.last() <= y-bereich.last(),
        message: "Ein Pflichtpunkt liegt außerhalb des y-Fensters.",
      )
    }
    if type(p) == dictionary and "x" in p and "y" in p {
      assert(
        xy
          == (
            analysis._reell(if "_x" in p { p._x } else { analysis._ausdruck(p.x) }),
            analysis._reell(if "_y" in p { p._y } else { analysis._ausdruck(p.y) }),
          ),
        message: "Die numerischen Punktkoordinaten widersprechen den exakten Punktdaten.",
      )
      if f != none {
        analysis.pruefe(
          analysis.wert(f, p.x),
          p.y,
          meldung: "Die Punktdaten gehören nicht zur Funktion.",
        )
      }
    } else if f != none {
      analysis.pruefe(
        analysis.wert(f, xy.first()),
        xy.last(),
        meldung: "Die Punktkoordinaten gehören nicht zur Funktion.",
      )
    }
  }
  (
    rechnung: if f == none { "ungeprüft" } else { "Punktproben geprüft" },
    zeichnung: "Koordinaten und Pflichtpunkte geprüft",
    vollstaendig: false,
  )
}

// Turns math content (or a callable) into plottable data:
// a Typst function plus the `$f(x)$` label.
#let _as-data(f) = {
  if type(f) == dictionary and f.at("_mathora", default: false) {
    (func: f.graph, label: $#f.name lr((#f.variable))$)
  } else if type(f) == function {
    (func: f, label: none)
  } else {
    let d = math-to-data(f)
    (func: d.func, label: d.fx-math)
  }
}

// CeTZ-Werte zu den deutschen Werten von `gitter` und `achsen`.
#let _gitter = (beide: "both", haupt: "major", kein: "none")
#let _achsen = (schulbuch: "school-book", kasten: "scientific", links: "left", keine: none)

/// Ein Koordinatensystem in Schulschreibweise mit einem oder mehreren Graphen.
/// Ersetzt den Vorspann aus `cetz.canvas` und `plot.plot`; in den Rumpf kommen
/// `graph`, `punkte`, `tangente`, `flaeche`, … .
///
/// ```example
/// #plot2d.diagramm(x-bereich: (-2, 2), y-bereich: (-2, 4), size: (5, 5), {
///   plot2d.graph($f(x) = x^2$)
/// })
/// ```
///
/// -> content
#let diagramm(
  /// Sichtbarer x-Bereich.
  /// -> array
  x-bereich: (-5, 5),
  /// Sichtbarer y-Bereich; `auto` richtet sich nach den Daten.
  /// -> array | auto
  y-bereich: auto,
  /// Abstand der beschrifteten Striche auf der x-Achse; `auto` nach den Daten.
  /// -> int | auto
  x-schritt: 1,
  /// Abstand der beschrifteten Striche auf der y-Achse; `auto` nach den Daten.
  /// -> int | auto
  y-schritt: auto,
  /// `"beide"` (Haupt- und Feinlinien), `"haupt"` oder `"kein"`.
  /// -> str
  gitter: "beide",
  /// Abstand der feinen Gitterlinien; `auto` nimmt den Achsenschritt.
  /// -> int | auto
  feinschritt: auto,
  /// Größe der Zeichenfläche in cm.
  /// -> array
  size: (6, 6),
  /// Passt die Größe so an, dass eine Einheit auf beiden Achsen gleich lang ist.
  /// Braucht einen ausdrücklichen y-Bereich.
  gleiche-einheiten: false,
  /// Achsenstil: `"schulbuch"` (Achsenkreuz), `"kasten"`, `"links"` oder `"keine"`.
  /// -> str
  achsen: "schulbuch",
  /// Ob ein schwarzer Rahmen um das Diagramm gezogen wird, wie auf Klausurbögen.
  /// -> bool
  rahmen: true,
  /// Beschriftung der x-Achse; `auto` nimmt die Funktionsvariable.
  x-beschriftung: auto,
  /// Beschriftung der y-Achse.
  y-beschriftung: $y$,
  x-einheit: none,
  y-einheit: none,
  /// Der Rumpf: `graph`, `punkte`, `tangente`, … .
  /// -> content
  body,
) = {
  assert(gitter in _gitter, message: "gitter: \"beide\", \"haupt\" oder \"kein\".")
  assert(achsen in _achsen, message: "achsen: \"schulbuch\", \"kasten\", \"links\" oder \"keine\".")
  let grid = _gitter.at(gitter)
  let _ = pruefe(none, x-bereich: x-bereich, y-bereich: y-bereich)
  assert(
    size.len() == 2
      and size.all(v => type(v) in (int, float) and v > 0 and v != calc.inf),
    message: "Zwei positive endliche Zeichnungsgrößen wählen.",
  )
  for step in (x-schritt, y-schritt, feinschritt).filter(v => v != auto) {
    assert(
      type(step) in (int, float) and step > 0 and step != calc.inf,
      message: "Achsen- und Gitterschritte müssen positiv und endlich sein.",
    )
  }
  if gleiche-einheiten {
    assert(
      y-bereich != auto,
      message: "Gleiche Achseneinheiten benötigen ein ausdrückliches y-Fenster.",
    )
    let spans = (
      x-bereich.last() - x-bereich.first(),
      y-bereich.last() - y-bereich.first(),
    )
    let scale = calc.min(
      ..size.zip(spans).map(pair => pair.first() / pair.last()),
    )
    size = spans.map(v => scale * v)
  }
  let resolved = ()
  let variables = body
    .filter(i => i.at("_mathora-add", default: false) and i.funktion != none)
    .map(i => i.funktion.variable)
    .dedup()
  assert(
    variables.len() <= 1,
    message: "Funktionsgraphen mit unterschiedlichen Variablen benötigen eine ausdrückliche Umbenennung.",
  )
  let variable = if variables.len() == 0 { $x$ } else {
    math.equation(variables.first())
  }
  if x-beschriftung != auto and variables.len() > 0 {
    analysis.pruefe(
      x-beschriftung,
      variable,
      meldung: "Die x-Achsenbeschriftung passt nicht zur Funktionsvariable.",
    )
  }
  for item in body {
    if item.at("_mathora-add", default: false) {
      let domain = if item.domain == auto { x-bereich } else { item.domain }
      if item.at("teilintervall", default: false) {
        domain = (
          calc.max(domain.first(), x-bereich.first()),
          calc.min(domain.last(), x-bereich.last()),
        )
        if domain.first() >= domain.last() { continue }
      }
      assert(
        domain.first() < domain.last(),
        message: "Der Zeichenbereich muss aufsteigend sein.",
      )
      let segments = (domain,)
      if (
        item.funktion != none
          and not item.funktion.at("_stueckweise", default: false)
      ) {
        let definition = analysis.definitionsbereich(item.funktion)
        segments = ()
        for part in definition.intervalle {
          let lo = calc.max(domain.first(), part.von)
          let hi = calc.min(domain.last(), part.bis)
          if lo >= hi { continue }
          let gap = (hi - lo) / item.samples / 100
          let open-left = lo == part.von and not part.links
          let open-right = hi == part.bis and not part.rechts
          if open-left or open-right {
            assert(
              y-bereich != auto,
              message: "Teilgraphen ohne Definitionslücken an offenen oder ausgeschlossenen Rändern benötigen ein ausdrückliches y-Fenster.",
            )
          }
          if open-left { lo += gap }
          if open-right { hi -= gap }
          analysis._regulaer(item.funktion, lo, hi)
          segments.push((lo, hi))
        }
      }
      for (i, segment) in segments.enumerate() {
        let style = item.style
        if segments.len() > 1 and "stroke" not in style { style.stroke = blue }
        resolved += _cplot.add(
          domain: segment,
          samples: item.samples,
          fill: item.fill,
          fill-type: "axis",
          label: if i == 0 { item.label } else { none },
          style: style,
          item.func,
        )
      }
    } else if item.at("_mathora-points", default: false) {
      if item.pflicht {
        let _ = pruefe(
          item.funktion,
          x-bereich: x-bereich,
          y-bereich: y-bereich,
          punkte: item.punkte,
        )
      }
      resolved += item.bild
    } else { resolved.push(item) }
  }
  let options = (
    x-min: x-bereich.at(0),
    x-max: x-bereich.at(1),
    x-tick-step: x-schritt,
    x-grid: grid,
    axis-style: _achsen.at(achsen),
    size: size,
    x-label: (if x-beschriftung == auto { variable } else { x-beschriftung })
      + (if x-einheit == none { [] } else { [ in #x-einheit] }),
    y-label: y-beschriftung + (if y-einheit == none { [] } else { [ in #y-einheit] }),
  )
  if y-bereich != auto {
    options.y-min = y-bereich.at(0)
    options.y-max = y-bereich.at(1)
  }
  if y-schritt != auto { options.y-tick-step = y-schritt }
  options.y-grid = grid
  if grid == "both" {
    options.x-minor-tick-step = if feinschritt == auto { x-schritt } else {
      feinschritt
    }
    if y-schritt != auto {
      options.y-minor-tick-step = if feinschritt == auto { y-schritt } else {
        feinschritt
      }
    }
  }
  let rendered = cetz.canvas(length: 1cm, {
    _cplot.plot(..options, resolved)
  })
  if rahmen {
    box(stroke: 1pt + black, inset: 1em, rendered)
  } else {
    rendered
  }
}

/// Zeichnet den Graphen einer Funktion.
///
/// ```example
/// #plot2d.diagramm(x-bereich: (-2, 2), {
///   plot2d.graph($f(x) = x^2$, farbe: blue)
/// })
/// ```
///
/// -> content
#let graph(
  /// Die Funktion als Formel (`$f(x) = ...$`), als Typst-Funktion
  /// (`x => calc.pow(x, 2)`) oder als Ergebnis von `analysis.funktion`.
  /// -> content | function | dictionary
  f,
  /// Zeichenbereich; `auto` nimmt den x-Bereich des Diagramms.
  /// -> array | auto
  bereich: auto,
  /// Linienfarbe; `auto` nimmt die Palette (blau, rot, grün, …).
  /// -> color | auto
  farbe: auto,
  /// Ob der Graph gestrichelt ist – Hausstil für abgeleitete Funktionen
  /// ($F$, $f'$) in Grafiken.
  /// -> bool
  gestrichelt: false,
  /// Linienstärke.
  /// -> length
  dicke: 1pt,
  /// Legendeneintrag; `auto` nimmt den Funktionsnamen ($f(x)$, $g(x)$, …).
  /// -> content | auto
  beschriftung: auto,
  /// Anzahl der Stützstellen.
  /// -> int
  stuetzstellen: 200,
  /// Ob die Fläche zwischen Graph und x-Achse gefüllt wird.
  /// -> bool
  fuellen: false,
) = {
  if type(f) == dictionary and f.at("_stueckweise", default: false) {
    let items = ()
    for (i, part) in f._teile.enumerate() {
      let bounds = if bereich == auto {
        (part.bereich.von, part.bereich.bis)
      } else {
        (
          calc.max(bereich.first(), part.bereich.von),
          calc.min(bereich.last(), part.bereich.bis),
        )
      }
      if bounds.first() >= bounds.last() { continue }
      let descriptors = graph(
        part.funktion,
        bereich: bounds,
        farbe: farbe,
        gestrichelt: gestrichelt,
        dicke: dicke,
        beschriftung: if i == 0 {
          if beschriftung == auto { $#f.name lr((#f.variable))$ } else { beschriftung }
        } else { none },
        stuetzstellen: stuetzstellen,
        fuellen: fuellen,
      )
      items += descriptors.map(d => d + (teilintervall: true))
    }
    return items
  }
  let data = _as-data(f)
  let style = (:)
  if farbe != auto or gestrichelt or dicke != 1pt {
    let stroke = (
      paint: if farbe == auto { blue } else { farbe },
      thickness: dicke,
    )
    if gestrichelt { stroke.dash = "dashed" }
    style.stroke = stroke
  }
  (
    (
      _mathora-add: true,
      domain: bereich,
      samples: stuetzstellen,
      fill: fuellen,
      label: if beschriftung == auto { data.label } else { beschriftung },
      style: style,
      func: data.func,
      funktion: if type(f) == dictionary and f.at("_mathora", default: false) {
        f
      } else { none },
    ),
  )
}

/// Markiert Punkte im Diagramm, z. B. Schnitt- oder Extrempunkte, ohne sie zu verbinden.
///
/// -> content
#let punkte(
  /// Ein oder mehrere Paare `(x, y)` oder berechnete Punkte (`extrempunkte` …).
  /// -> array
  ..punkte,
  /// Gemeinsamer Legendeneintrag.
  /// -> content | none
  beschriftung: none,
  /// Farbe der Markierungen; `auto` nimmt die Palette.
  /// -> color | auto
  farbe: auto,
  /// Form: `"o"`, `"square"`, `"triangle"`, `"*"`, `"x"`, `"+"`.
  /// -> str
  marke: "o",
  /// Größe der Markierung.
  /// -> float
  groesse: 0.2,
  /// Wenn angegeben, wird geprüft, dass die Punkte auf ihrem Graphen liegen.
  funktion: none,
  /// Ob die Punkte im sichtbaren Bereich liegen müssen.
  pflicht: true,
) = {
  let exact-points = punkte.pos()
  if exact-points.len() == 0 { return () }
  let points = exact-points.map(p => if type(p) == dictionary {
    p.koordinaten
  } else { p })
  if funktion != none {
    let _ = pruefe(
      funktion,
      x-bereich: (-calc.inf, calc.inf),
      punkte: exact-points,
    )
  }
  let style = if farbe == auto { (:) } else { (stroke: farbe, fill: farbe) }
  let bild = _cplot.add(
    label: beschriftung,
    mark: marke,
    mark-size: groesse,
    mark-style: style,
    style: (stroke: none),
    points,
  )
  (
    (
      _mathora-points: true,
      punkte: exact-points,
      funktion: funktion,
      pflicht: pflicht,
      bild: bild,
    ),
  )
}

/// Zeichnet die Tangente an den Graphen bei $x_0$. Für eine mathora-Funktion
/// exakt, sonst mit numerisch bestimmter Steigung.
///
/// -> content
#let tangente(
  /// Die Funktion als Formel, Typst-Funktion oder mathora-Funktion.
  /// -> content | function | dictionary
  f,
  /// Die Berührstelle.
  /// -> float
  x0,
  /// Zeichenbereich; `auto` nimmt den x-Bereich des Diagramms.
  /// -> array
  bereich: auto,
  /// Linienfarbe; `auto` nimmt die Palette.
  /// -> color | auto
  farbe: auto,
  /// Ob die Tangente gestrichelt ist.
  /// -> bool
  gestrichelt: true,
  /// Legendeneintrag.
  /// -> content | none
  beschriftung: none,
) = {
  if type(f) == dictionary and f.at("_mathora", default: false) {
    return graph(
      analysis.tangente(f, x0),
      bereich: bereich,
      farbe: farbe,
      gestrichelt: gestrichelt,
      beschriftung: beschriftung,
    )
  }
  let data = _as-data(f)
  let h = 0.0001 * calc.max(calc.abs(x0), 1.0)
  let y0 = (data.func)(x0)
  let m = ((data.func)(x0 + h) - (data.func)(x0 - h)) / (2 * h)
  let tangent = x => y0 + m * (x - x0)
  graph(tangent, bereich: bereich, farbe: farbe, gestrichelt: gestrichelt, beschriftung: beschriftung)
}

/// Färbt die Fläche zwischen Graph und x-Achse – die Fläche eines Integrals,
/// eine Wahrscheinlichkeit oder eine Flächendifferenz. Mit `zwischen: g` die
/// Fläche zwischen zwei Graphen.
///
/// -> content
#let flaeche(
  /// Die Funktion als Formel, Typst-Funktion oder mathora-Funktion.
  /// -> content | function | dictionary
  f,
  /// Linke Grenze.
  /// -> float
  von,
  /// Rechte Grenze.
  /// -> float
  bis,
  /// Füllung; hellgrau voreingestellt, ein Muster (`tiling`) geht auch.
  /// -> color | tiling
  fill: gray.lighten(75%),
  /// Anzahl der Stützstellen zwischen den Grenzen.
  /// -> int
  stuetzstellen: 100,
  /// Zweite Funktion: Fläche zwischen beiden Graphen.
  zwischen: none,
) = {
  let (from, to, samples, between) = (von, bis, stuetzstellen, zwischen)
  let data = _as-data(f)
  assert(from < to and type(samples) == int and samples >= 2)
  if type(f) == dictionary and f.at("_mathora", default: false) {
    analysis._regulaer(f, from, to)
  }
  if between != none {
    let other = _as-data(between)
    if type(between) == dictionary and between.at("_mathora", default: false) {
      analysis._regulaer(between, from, to)
    }
    let xs = range(samples + 1).map(i => from + (to - from) * i / samples)
    let polygon = (
      xs.map(x => (x, (data.func)(x))) + xs.rev().map(x => (x, (other.func)(x)))
    )
    return _cplot.add(
      fill: true,
      fill-type: "shape",
      style: (fill: fill, stroke: none),
      polygon + (polygon.first(),),
    )
  }
  _cplot.add(
    domain: (from, to),
    samples: samples,
    fill: true,
    fill-type: "axis",
    label: none,
    style: (fill: fill, stroke: none),
    data.func,
  )
}

/// Zeichnet die geprüfte Normale, auch eine senkrechte.
#let normale(f, x0, farbe: red, bereich: auto) = {
  let n = analysis.normale(f, x0)
  if n.vertikal {
    _cplot.add-vline(
      x0,
      style: (stroke: (paint: farbe, dash: "dashed")),
      label: none,
    )
  } else { graph(n, bereich: bereich, farbe: farbe, gestrichelt: true) }
}
/// Zeichnet die Rechtecke einer Produktsumme aus `analysis.produktsumme`.
#let produktsumme(summe, fill: blue.lighten(80%)) = {
  for r in summe.rechtecke {
    _cplot.add(
      fill: true,
      fill-type: "shape",
      style: (fill: fill, stroke: 0.3pt + blue),
      ((r.von, 0), (r.von, r.hoehe), (r.bis, r.hoehe), (r.bis, 0), (r.von, 0)),
    )
  }
}

/// Zeichnet eine waagerechte Linie, z. B. eine Asymptote oder einen Zielwert.
///
/// -> content
#let waagerechte(
  /// Der y-Wert der Linie.
  /// -> float
  y,
  /// Linienfarbe.
  /// -> color
  farbe: gray,
  /// Ob die Linie gestrichelt ist.
  /// -> bool
  gestrichelt: true,
  /// Legendeneintrag.
  /// -> content | none
  beschriftung: none,
) = {
  let style = (paint: farbe, thickness: 1pt)
  if gestrichelt { style.dash = "dashed" }
  _cplot.add-hline(y, style: (stroke: style), label: beschriftung)
}

/// Zeichnet eine senkrechte Linie, z. B. eine Flächengrenze oder die Lage
/// eines Extremums.
///
/// -> content
#let senkrechte(
  /// Der x-Wert der Linie.
  /// -> float
  x,
  /// Linienfarbe.
  /// -> color
  farbe: gray,
  /// Ob die Linie gestrichelt ist.
  /// -> bool
  gestrichelt: true,
  /// Legendeneintrag.
  /// -> content | none
  beschriftung: none,
) = {
  let style = (paint: farbe, thickness: 1pt)
  if gestrichelt { style.dash = "dashed" }
  _cplot.add-vline(x, style: (stroke: style), label: beschriftung)
}
