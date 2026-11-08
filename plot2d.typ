// plot2d.typ - school coordinate systems around CeTZ-Plot.
//
// A wrapper that absorbs the boilerplate repeated in every exam figure:
// the canvas, the school-book axes, the tick steps, the boxed frame, and
// the eqalc `math-to-data` conversion from `$f(x) = ...$` to a plottable
// function. Functions are passed as math expressions; the label shown in
// the legend defaults to the function's name.
//
// Pinned to the versions the materials use: cetz 0.4.2, cetz-plot 0.1.3,
// eqalc 0.1.4.

#import "@preview/cetz:0.4.2"
#import "@preview/cetz-plot:0.1.3": plot as _cplot
#import "@preview/eqalc:0.1.4": math-to-data
#import "analysis.typ" as analysis

/// Checks actual coordinates and required visibility before drawing.
#let pruefe(f, x-range: (-5, 5), y-range: auto, punkte: ()) = {
  assert(
    x-range.len() == 2 and x-range.first() < x-range.last(),
    message: "Das Plotfenster benötigt zwei aufsteigende x-Grenzen.",
  )
  if y-range != auto {
    assert(
      y-range.first() < y-range.last(),
      message: "Aufsteigende y-Grenzen wählen.",
    )
  }
  for p in punkte {
    let xy = if type(p) == dictionary { p.koordinaten } else { p }
    assert(
      xy.len() == 2
        and x-range.first() <= xy.first()
        and xy.first() <= x-range.last(),
      message: "Ein Pflichtpunkt liegt außerhalb des x-Fensters.",
    )
    if y-range != auto {
      assert(
        y-range.first() <= xy.last() and xy.last() <= y-range.last(),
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

/// A school coordinate system with one or more function graphs. Call it in
/// place of the `cetz.canvas` + `plot.plot` boilerplate and put `add`,
/// `add-point`, `add-tangent`, `hatch-area`, ... calls in its body.
///
/// ```example
/// #plot2d.plot(x-range: (-2, 2), y-range: (-2, 4), size: (5, 5), {
///   plot2d.add($f(x) = x^2$)
/// })
/// ```
///
/// -> content
#let plot(
  /// Visible x-range.
  /// -> array
  x-range: (-5, 5),
  /// Visible y-range; `auto` lets the data decide.
  /// -> array | auto
  y-range: auto,
  /// Distance between labelled x-ticks; `auto` lets the data decide.
  /// -> int | auto
  x-tick-step: 1,
  /// Distance between labelled y-ticks; `auto` lets the data decide.
  /// -> int | auto
  y-tick-step: auto,
  /// `"both"` (major and minor lines), `"major"` or `"none"`.
  /// -> string
  grid: "both",
  /// Step of the minor grid lines; `auto` reuses the major tick step.
  /// -> int | auto
  minor-step: auto,
  /// Canvas size in cm.
  /// -> array
  size: (6, 6),
  /// Fit the requested size with equal physical lengths per axis unit.
  /// Requires an explicit y-range.
  gleiche-einheiten: false,
  /// Axis style; `"school-book"` draws the classic cross axes.
  /// -> string
  axis-style: "school-book",
  /// Whether to draw the black frame around the plot, as on exam sheets.
  /// -> bool
  frame: true,
  x-label: auto,
  y-label: $y$,
  x-einheit: none,
  y-einheit: none,
  /// The plot body: `add`, `add-point`, `add-tangent`, ... calls.
  /// -> content
  body,
) = {
  let _ = pruefe(none, x-range: x-range, y-range: y-range)
  assert(
    size.len() == 2
      and size.all(v => type(v) in (int, float) and v > 0 and v != calc.inf),
    message: "Zwei positive endliche Zeichnungsgrößen wählen.",
  )
  for step in (x-tick-step, y-tick-step, minor-step).filter(v => v != auto) {
    assert(
      type(step) in (int, float) and step > 0 and step != calc.inf,
      message: "Achsen- und Gitterschritte müssen positiv und endlich sein.",
    )
  }
  if gleiche-einheiten {
    assert(
      y-range != auto,
      message: "Gleiche Achseneinheiten benötigen ein ausdrückliches y-Fenster.",
    )
    let spans = (
      x-range.last() - x-range.first(),
      y-range.last() - y-range.first(),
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
  if x-label != auto and variables.len() > 0 {
    analysis.pruefe(
      x-label,
      variable,
      meldung: "Die x-Achsenbeschriftung passt nicht zur Funktionsvariable.",
    )
  }
  for item in body {
    if item.at("_mathora-add", default: false) {
      let domain = if item.domain == auto { x-range } else { item.domain }
      if item.at("teilintervall", default: false) {
        domain = (
          calc.max(domain.first(), x-range.first()),
          calc.min(domain.last(), x-range.last()),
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
              y-range != auto,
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
          x-range: x-range,
          y-range: y-range,
          punkte: item.punkte,
        )
      }
      resolved += item.bild
    } else { resolved.push(item) }
  }
  let options = (
    x-min: x-range.at(0),
    x-max: x-range.at(1),
    x-tick-step: x-tick-step,
    x-grid: grid,
    axis-style: axis-style,
    size: size,
    x-label: (if x-label == auto { variable } else { x-label })
      + (if x-einheit == none { [] } else { [ in #x-einheit] }),
    y-label: y-label + (if y-einheit == none { [] } else { [ in #y-einheit] }),
  )
  if y-range != auto {
    options.y-min = y-range.at(0)
    options.y-max = y-range.at(1)
  }
  if y-tick-step != auto { options.y-tick-step = y-tick-step }
  options.y-grid = grid
  if grid == "both" {
    options.x-minor-tick-step = if minor-step == auto { x-tick-step } else {
      minor-step
    }
    if y-tick-step != auto {
      options.y-minor-tick-step = if minor-step == auto { y-tick-step } else {
        minor-step
      }
    }
  }
  let rendered = cetz.canvas(length: 1cm, {
    _cplot.plot(..options, resolved)
  })
  if frame {
    box(stroke: 1pt + black, inset: 1em, rendered)
  } else {
    rendered
  }
}

/// Adds the graph of a function, given as math expression.
///
/// ```example
/// #plot2d.plot(x-range: (-2, 2), {
///   plot2d.add($f(x) = x^2$, color: blue)
/// })
/// ```
///
/// -> content
#let add(
  /// The function, as math expression (`$f(x) = ...$`) or as a Typst
  /// function (`x => calc.pow(x, 2)`) or an `analysis.funktion` result.
  /// -> content | function | dictionary
  f,
  /// `auto` uses the actual x-window of the surrounding plot.
  /// -> array | auto
  domain: auto,
  /// Stroke colour; `auto` uses the palette (blue, red, green, ...).
  /// -> color | auto
  color: auto,
  /// Whether the graph is dashed - the house style for derived
  /// functions ($F$, $f'$) in figures.
  /// -> bool
  dashed: false,
  /// Stroke thickness.
  /// -> length
  thickness: 1pt,
  /// Legend label; `auto` uses the function name ($f(x)$, $g(x)$, ...).
  /// -> content | auto
  label: auto,
  /// Number of samples.
  /// -> int
  samples: 200,
  /// Whether to fill the area between graph and x-axis.
  /// -> bool
  fill: false,
) = {
  if type(f) == dictionary and f.at("_stueckweise", default: false) {
    let items = ()
    for (i, part) in f._teile.enumerate() {
      let bounds = if domain == auto {
        (part.bereich.von, part.bereich.bis)
      } else {
        (
          calc.max(domain.first(), part.bereich.von),
          calc.min(domain.last(), part.bereich.bis),
        )
      }
      if bounds.first() >= bounds.last() { continue }
      let descriptors = add(
        part.funktion,
        domain: bounds,
        color: color,
        dashed: dashed,
        thickness: thickness,
        label: if i == 0 {
          if label == auto { $#f.name lr((#f.variable))$ } else { label }
        } else { none },
        samples: samples,
        fill: fill,
      )
      items += descriptors.map(d => d + (teilintervall: true))
    }
    return items
  }
  let data = _as-data(f)
  let style = (:)
  if color != auto or dashed or thickness != 1pt {
    let stroke = (
      paint: if color == auto { blue } else { color },
      thickness: thickness,
    )
    if dashed { stroke.dash = "dashed" }
    style.stroke = stroke
  }
  (
    (
      _mathora-add: true,
      domain: domain,
      samples: samples,
      fill: fill,
      label: if label == auto { data.label } else { label },
      style: style,
      func: data.func,
      funktion: if type(f) == dictionary and f.at("_mathora", default: false) {
        f
      } else { none },
    ),
  )
}

/// Marks points on the plot, e.g. intersections or extrema, without connecting them.
///
/// -> content
#let add-point(
  /// One or more `(x, y)` pairs.
  /// -> array
  ..points,
  /// Legend label shared by all points.
  /// -> content | none
  label: none,
  /// Colour of the markers; `auto` uses the palette.
  /// -> color | auto
  color: auto,
  /// Marker shape: `"o"`, `"square"`, `"triangle"`, `"*"`, `"x"`, `"+"`.
  /// -> string
  mark: "o",
  /// Marker size.
  /// -> length
  mark-size: 0.2,
  funktion: none,
  pflicht: true,
) = {
  let exact-points = points.pos()
  if exact-points.len() == 0 { return () }
  let points = exact-points.map(p => if type(p) == dictionary {
    p.koordinaten
  } else { p })
  if funktion != none {
    let _ = pruefe(
      funktion,
      x-range: (-calc.inf, calc.inf),
      punkte: exact-points,
    )
  }
  let style = if color == auto { (:) } else { (stroke: color, fill: color) }
  let bild = _cplot.add(
    label: label,
    mark: mark,
    mark-size: mark-size,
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

/// Adds the tangent of a function at $x_0$, with the slope computed
/// numerically - no derivative needed in the source.
///
/// -> content
#let add-tangent(
  /// The function, as math expression or Typst function.
  /// -> content | function
  f,
  /// The point of contact.
  /// -> float
  x0,
  /// Restricts the drawn domain; defaults to a wide, clipped window.
  /// -> array
  domain: auto,
  /// Stroke colour; `auto` uses the palette.
  /// -> color | auto
  color: auto,
  /// Whether the tangent is dashed.
  /// -> bool
  dashed: true,
  /// Legend label.
  /// -> content | none
  label: none,
) = {
  if type(f) == dictionary and f.at("_mathora", default: false) {
    return add(
      analysis.tangente(f, x0),
      domain: domain,
      color: color,
      dashed: dashed,
      label: label,
    )
  }
  let data = _as-data(f)
  let h = 0.0001 * calc.max(calc.abs(x0), 1.0)
  let y0 = (data.func)(x0)
  let m = ((data.func)(x0 + h) - (data.func)(x0 - h)) / (2 * h)
  let tangent = x => y0 + m * (x - x0)
  add(tangent, domain: domain, color: color, dashed: dashed, label: label)
}

/// Shades the area between a function and the x-axis - the area of an
/// integral, a probability, or a difference of areas.
///
/// -> content
#let hatch-area(
  /// The function, as math expression or Typst function.
  /// -> content | function
  f,
  /// Left boundary of the area.
  /// -> float
  from,
  /// Right boundary of the area.
  /// -> float
  to,
  /// Fill paint; defaults to a light grey. A tiling pattern works too.
  /// -> color | tiling
  fill: gray.lighten(75%),
  /// Number of samples between the boundaries.
  /// -> int
  samples: 100,
  between: none,
) = {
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

/// Draw the checked normal, including vertical normals.
#let add-normal(f, x0, color: red, domain: auto) = {
  let n = analysis.normale(f, x0)
  if n.vertikal {
    _cplot.add-vline(
      x0,
      style: (stroke: (paint: color, dash: "dashed")),
      label: none,
    )
  } else { add(n, domain: domain, color: color, dashed: true) }
}
/// Rectangle data come directly from analysis.produktsumme.
#let add-produktsumme(summe, fill: blue.lighten(80%)) = {
  for r in summe.rechtecke {
    _cplot.add(
      fill: true,
      fill-type: "shape",
      style: (fill: fill, stroke: 0.3pt + blue),
      ((r.von, 0), (r.von, r.hoehe), (r.bis, r.hoehe), (r.bis, 0), (r.von, 0)),
    )
  }
}

/// Draws horizontal lines, e.g. an asymptote or the target value of an
/// optimisation problem.
///
/// -> content
#let add-hline(
  /// The y-value of the line.
  /// -> float
  y,
  /// Stroke colour; `auto` uses the palette.
  /// -> color | auto
  color: gray,
  /// Whether the line is dashed.
  /// -> bool
  dashed: true,
  /// Legend label.
  /// -> content | none
  label: none,
) = {
  let style = (paint: color, thickness: 1pt)
  if dashed { style.dash = "dashed" }
  _cplot.add-hline(y, style: (stroke: style), label: label)
}

/// Draws vertical lines, e.g. the boundary of an area or the position of
/// an extremum.
///
/// -> content
#let add-vline(
  /// The x-value of the line.
  /// -> float
  x,
  /// Stroke colour.
  /// -> color
  color: gray,
  /// Whether the line is dashed.
  /// -> bool
  dashed: true,
  /// Legend label.
  /// -> content | none
  label: none,
) = {
  let style = (paint: color, thickness: 1pt)
  if dashed { style.dash = "dashed" }
  _cplot.add-vline(x, style: (stroke: style), label: label)
}
