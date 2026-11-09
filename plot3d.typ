#import "@preview/cetz:0.5.2"
#import "geometrie.typ" as geometrie
#import "analysis.typ" as analysis

/// Zeichnet ein endliches Stück der Geraden für den Parameterbereich.
#let gerade(g, parameter: (-2, 2), style: (:), beschriftung: auto) = {
  assert(g.art == "gerade" and parameter.first() < parameter.last())
  let point(t) = geometrie
    ._add(g._p, geometrie._scale(g._v, analysis._ausdruck(t)))
    .map(analysis._reell)
  (
    (
      type: "line",
      from: point(parameter.first()),
      to: point(parameter.last()),
      label: if beschriftung == auto { g.name } else { beschriftung },
      style: style,
      pflicht: true,
    ),
  )
}
/// Zeichnet ein begrenztes Stück der Ebene (Parameterbereiche r und s).
#let ebene(
  E,
  r: (0, 1),
  s: (0, 1),
  dreieck: false,
  style: (:),
  beschriftung: auto,
) = {
  assert(E.art == "ebene" and r.first() < r.last() and s.first() < s.last())
  let pairs = if dreieck {
    ((r.first(), s.first()), (r.last(), s.first()), (r.first(), s.last()))
  } else {
    (
      (r.first(), s.first()),
      (r.last(), s.first()),
      (r.last(), s.last()),
      (r.first(), s.last()),
    )
  }
  let points = pairs.map(pair => geometrie
    ._add(E._p, geometrie._add(
      geometrie._scale(E._v, analysis._ausdruck(pair.first())),
      geometrie._scale(E._w, analysis._ausdruck(pair.last())),
    ))
    .map(analysis._reell))
  (
    (
      type: "plane",
      points: points,
      label: if beschriftung == auto { E.name } else { beschriftung },
      style: style,
      pflicht: true,
    ),
  )
}
/// Zeichnet den Schnittpunkt aus `geometrie.schnitt`.
#let schnittpunkt(result, beschriftung: $S$, style: (:)) = {
  assert(
    result.koordinaten != none,
    message: "Dieser Lagefall hat keinen einzelnen Schnittpunkt.",
  )
  (
    (
      type: "point",
      pt: result.koordinaten,
      label: beschriftung,
      style: style,
      pflicht: true,
    ),
  )
}
/// Schreibt den Winkel zwischen v und w zwischen die beiden Vektoren.
#let winkel(v, w, von: (0, 0, 0), style: (:)) = {
  let from = von
  let value = geometrie.winkel(v, w)
  let vv = geometrie._vector(v).map(analysis._reell)
  let ww = geometrie._vector(w).map(analysis._reell)
  let middle = range(3).map(i => from.at(i) + (vv.at(i) + ww.at(i)) / 2)
  ((type: "point", pt: middle, label: value.wert, style: style),)
}

// Oblique cabinet projection helper.
// The zy-plane is drawn true-scale (sy, sz per data unit).
// The x-axis travels at angle arctan(sz/sy) from horizontal with foreshortening d:
//   each x data unit moves (-sy*d, -sz*d) in canvas, where d = grid-size/2.
// This ensures x=2 aligns with the zy-grid corner (y=-grid-size, z=-grid-size).
#let _make-proj(d, sy, sz, y0, z0) = {
  pt => {
    let x = pt.at(0)
    let y = pt.at(1)
    let z = if pt.len() >= 3 { pt.at(2) } else { 0 }
    (sy * (y - y0 - d * x), sz * (z - z0 - d * x))
  }
}

// --- Primitives — return data records, rendered by plot() ---

/// Zeichnet einen Punkt.
///
/// ```example
/// #cetz.canvas(length: 0.45cm, {
///   plot3d.diagramm(
///     x-max: 4, y-max: 4, z-max: 3, schritt: 1, size: (6, 4),
///     { plot3d.punkt((2, 3, 1), beschriftung: $A$, style: (fill: blue)) }
///   )
/// })
/// ```
///
/// -> array
#let punkt(
  /// Die Koordinaten `(x, y, z)`.
  /// -> array
  p,
  /// Beschriftung neben dem Punkt.
  /// -> content | none
  beschriftung: none,
  /// CeTZ-Stil: `fill` (Farbe, Standard `black`), `radius` (Standard `0.08`),
  /// `label: (offset: …, angle: …)` für die Lage der Beschriftung.
  /// -> dictionary
  style: (:),
) = {
  ((type: "point", pt: p, label: beschriftung, style: style),)
}

/// Zeichnet eine Strecke.
///
/// ```example
/// #cetz.canvas(length: 0.45cm, {
///   plot3d.diagramm(
///     x-max: 4, y-max: 4, z-max: 3, schritt: 1, size: (6, 4),
///     { plot3d.strecke(von: (1, 1, 0), bis: (3, 3, 2), beschriftung: $l$) }
///   )
/// })
/// ```
///
/// -> array
#let strecke(
  /// Anfangspunkt `(x, y, z)`.
  /// -> array
  von: (0, 0, 0),
  /// Endpunkt `(x, y, z)`.
  /// -> array
  bis: (0, 0, 0),
  /// Beschriftung in der Mitte der Strecke.
  /// -> content | none
  beschriftung: none,
  /// CeTZ-Stil: `paint` (Standard `black`), `thickness` (Standard `1.3pt`),
  /// `dash` (Standard `none`).
  /// -> dictionary
  style: (:),
) = {
  ((type: "line", from: von, to: bis, label: beschriftung, style: style),)
}

/// Zeichnet einen Vektor als Pfeil.
///
/// ```example
/// #cetz.canvas(length: 0.45cm, {
///   plot3d.diagramm(
///     x-max: 4, y-max: 4, z-max: 3, schritt: 1, size: (6, 4),
///     { plot3d.vektor((1, 2, 2), beschriftung: $bold(v)$) }
///   )
/// })
/// ```
///
/// -> array
#let vektor(
  /// Die Komponenten `(dx, dy, dz)`.
  /// -> array
  v,
  /// Fußpunkt `(x, y, z)` des Pfeils.
  /// -> array
  von: (0, 0, 0),
  /// Beschriftung an der Pfeilspitze.
  /// -> content | none
  beschriftung: none,
  /// CeTZ-Stil: `paint` (Standard `black`).
  /// -> dictionary
  style: (:),
) = {
  ((type: "vector", vec: v, from: von, label: beschriftung, style: style),)
}

// --- Core 3D plot ---
// Primitives are passed as positional arguments after the named parameters.

/// Zeichnet ein räumliches Koordinatensystem in Schrägbildprojektion
/// (Kavalierperspektive).
///
/// Die _zy_-Ebene erscheint unverzerrt, die _x_-Achse verkürzt unter 45°.
/// Die Elemente aus `punkt`, `strecke`, `vektor`, `gerade`, `ebene` …
/// werden als Positionsargumente übergeben.
///
/// ```example
/// #cetz.canvas(length: 0.45cm, {
///   plot3d.diagramm(
///     x-max: 5, y-max: 5, z-max: 4,
///     size: (8, 5), schritt: 1, gitter: "beide",
///     {
///       plot3d.punkt((4, 0, 0), beschriftung: $A$, style: (fill: blue))
///       plot3d.vektor((0, 3, 2), von: (4, 0, 0), beschriftung: $bold(v)$)
///       plot3d.strecke(
///         von: (4, 0, 0), bis: (4, 3, 0),
///         style: (paint: red, dash: "dashed"),
///       )
///     }
///   )
/// })
/// ```
///
/// -> array
#let diagramm(
  /// Kleinster Wert auf der x-Achse.
  /// -> int | float
  x-min: 0,
  /// Größter Wert auf der x-Achse.
  /// -> int | float
  x-max: 7,
  /// Beschriftung der x-Achse.
  /// -> content
  x-beschriftung: $x$,
  /// Kleinster Wert auf der y-Achse.
  /// -> int | float
  y-min: 0,
  /// Größter Wert auf der y-Achse.
  /// -> int | float
  y-max: 7,
  /// Beschriftung der y-Achse.
  /// -> content
  y-beschriftung: $y$,
  /// Kleinster Wert auf der z-Achse.
  /// -> int | float
  z-min: 0,
  /// Größter Wert auf der z-Achse.
  /// -> int | float
  z-max: 4,
  /// Beschriftung der z-Achse.
  /// -> content
  z-beschriftung: $z$,
  /// Welche Gitterlinien: `"haupt"`, `"fein"`, `"beide"` oder `"kein"`.
  /// -> str
  gitter: "haupt",
  /// Abstand der Hauptgitterlinien.
  /// -> int | float
  gitterweite: 1,
  /// Abstand der feinen Gitterlinien.
  /// -> int | float
  feingitterweite: 0.5,
  /// Abstand der Achsenstriche.
  /// -> int | float
  schritt: 2,
  /// Größe der Zeichenfläche `(Breite, Höhe)` in CeTZ-Einheiten.
  /// -> array
  size: (10, 6),
  /// Die Elemente aus `punkt`, `strecke`, `vektor`, … als Positionsargumente.
  ..body,
) = {
  assert(
    gitter in ("haupt", "fein", "beide", "kein"),
    message: "gitter: \"haupt\", \"fein\", \"beide\" oder \"kein\".",
  )
  let grid = (haupt: "major", fein: "minor", beide: "both", kein: "none").at(gitter)
  let (x-label, y-label, z-label) = (x-beschriftung, y-beschriftung, z-beschriftung)
  let (grid-size, minor-grid-size, tick-step) = (gitterweite, feingitterweite, schritt)
  import cetz.draw: circle, content, line
  assert(
    x-min < x-max
      and y-min < y-max
      and z-min < z-max
      and grid-size > 0
      and minor-grid-size > 0
      and tick-step > 0,
    message: "Aufsteigende Fenstergrenzen und positive Rasterabstände wählen.",
  )

  // Scale: data units → canvas units for each axis
  let sy = size.at(0) / (y-max - y-min)
  let sz = size.at(1) / (z-max - z-min)
  // X-axis foreshortening: d = grid-size/2 so that x=2 aligns with grid corner (y=-1, z=-1)
  // Direction per x data unit: (-sy*d, -sz*d)
  let d = grid-size / 2
  let proj = _make-proj(d, sy, sz, y-min, z-min)

  // Perpendicular unit vector to x-axis direction (sz, -sy)/norm, for tick marks
  let norm = calc.sqrt(sy * sy + sz * sz)
  let px = sz / norm
  let py = -sy / norm

  // Convert canvas-unit padding to data-unit offsets
  let xpad(v) = v / (d * norm)
  let ypad(v) = v / sy
  let zpad(v) = v / sz

  // Styles
  let c-axis = black
  let c-major = luma(200)
  let c-minor = luma(230)
  let s-axis = (paint: c-axis, thickness: 0.9pt)
  let s-major = (paint: c-major, thickness: 0.4pt)
  let s-minor = (paint: c-minor, thickness: 0.25pt)

  let eps = 0.001
  let cmds = ()

  // --- 1. Grid (zy-plane) extended to cover the full oblique x-axis depth ---
  // Data at x > 0 projects left (canvas x < 0) and down (canvas y < 0).
  // Loops start before z-min / y-min so the lower-left parallelogram is filled.
  let x_left = -sy * d * x-max
  let z_bottom = -sz * d * x-max

  if grid == "both" or grid == "minor" {
    let gz = calc.ceil((z-min - d * x-max) / minor-grid-size) * minor-grid-size
    while gz <= z-max + eps {
      let cy = sz * (gz - z-min)
      cmds += line((x_left, cy), (size.at(0), cy), stroke: s-minor)
      gz += minor-grid-size
    }
    let gy = calc.ceil((y-min - d * x-max) / minor-grid-size) * minor-grid-size
    while gy <= y-max + eps {
      let cx = sy * (gy - y-min)
      cmds += line((cx, z_bottom), (cx, size.at(1)), stroke: s-minor)
      gy += minor-grid-size
    }
  }

  if grid == "both" or grid == "major" {
    let gz = calc.ceil((z-min - d * x-max) / grid-size) * grid-size
    while gz <= z-max + eps {
      let cy = sz * (gz - z-min)
      cmds += line((x_left, cy), (size.at(0), cy), stroke: s-major)
      gz += grid-size
    }
    let gy = calc.ceil((y-min - d * x-max) / grid-size) * grid-size
    while gy <= y-max + eps {
      let cx = sy * (gy - y-min)
      cmds += line((cx, z_bottom), (cx, size.at(1)), stroke: s-major)
      gy += grid-size
    }
  }

  // --- 2. Axes ---

  cmds += line(
    proj((x-min - xpad(0.5), 0, 0)),
    proj((x-max + xpad(1.2), 0, 0)),
    stroke: s-axis,
    mark: (end: ">", fill: c-axis, scale: 1.2),
  )
  cmds += line(
    proj((0, y-min - ypad(0.5), 0)),
    proj((0, y-max + ypad(1.2), 0)),
    stroke: s-axis,
    mark: (end: ">", fill: c-axis, scale: 1.2),
  )
  cmds += line(
    proj((0, 0, z-min - zpad(0.5))),
    proj((0, 0, z-max + zpad(1.2))),
    stroke: s-axis,
    mark: (end: ">", fill: c-axis, scale: 1.2),
  )

  cmds += content(proj((x-max + xpad(1.8), 0, 0)), x-label)
  cmds += content(proj((0, y-max + ypad(1.8), 0)), y-label)
  cmds += content(proj((0, 0, z-max + zpad(1.8))), z-label)

  // --- 3. Tick marks — same tick-step on all three axes ---

  let teps = tick-step * 0.0001

  // X-axis
  let xi = calc.ceil(x-min / tick-step) * tick-step
  while xi <= x-max + teps {
    if calc.abs(xi) > teps {
      let p = proj((xi, 0, 0))
      cmds += line(
        (p.at(0) - px * 0.12, p.at(1) - py * 0.12),
        (p.at(0) + px * 0.12, p.at(1) + py * 0.12),
        stroke: s-axis,
      )
      cmds += content((rel: (px * 0.18, py * 0.18), to: p), text(
        size: 6.5pt,
      )[$#xi$])
    }
    xi += tick-step
  }

  // Y-axis
  let yi = calc.ceil(y-min / tick-step) * tick-step
  while yi <= y-max + teps {
    if calc.abs(yi) > teps {
      let p = proj((0, yi, 0))
      cmds += line(
        (p.at(0), p.at(1) - 0.12),
        (p.at(0), p.at(1) + 0.12),
        stroke: s-axis,
      )
      cmds += content((p.at(0), p.at(1) - 0.4), text(size: 6.5pt)[$#yi$])
    }
    yi += tick-step
  }

  // Z-axis
  let zi = calc.ceil(z-min / tick-step) * tick-step
  while zi <= z-max + teps {
    if calc.abs(zi) > teps {
      let p = proj((0, 0, zi))
      cmds += line(
        (p.at(0) - 0.12, p.at(1)),
        (p.at(0) + 0.12, p.at(1)),
        stroke: s-axis,
      )
      cmds += content((p.at(0) - 0.4, p.at(1)), text(size: 6.5pt)[$#zi$])
    }
    zi += tick-step
  }

  // --- 4. Render plot elements ---
  // body.pos() accepts either variadic dicts or a single array of dicts.
  let items = ()
  for item in body.pos() {
    if type(item) == array { items += item } else { items.push(item) }
  }
  for item in items {
    if item.at("pflicht", default: false) {
      let points = if item.type == "point" { (item.pt,) } else if (
        item.type == "plane"
      ) { item.points } else { (item.from, item.to) }
      for p in points {
        assert(
          p.len() == 3
            and x-min <= p.at(0)
            and p.at(0) <= x-max
            and y-min <= p.at(1)
            and p.at(1) <= y-max
            and z-min <= p.at(2)
            and p.at(2) <= z-max,
          message: "Ein benötigtes 3D-Bildelement liegt außerhalb des Koordinatenfensters.",
        )
      }
    }
    let ls = item.style.at("label", default: (:))
    let off = ls.at("offset", default: (0.3, 0.3))
    let ang = ls.at("angle", default: 0deg)
    if item.at("type", default: none) == "plane" {
      let pts = item.points.map(proj)
      cmds += line(
        ..pts,
        close: true,
        fill: item.style.at("fill", default: blue.transparentize(80%)),
        stroke: item.style.at("stroke", default: blue),
      )
      if item.label != none { cmds += content(pts.first(), item.label) }
    } else if item.at("type", default: none) == "point" {
      let p = proj(item.pt)
      let r = item.style.at("radius", default: 0.08)
      let col = item.style.at("fill", default: black)
      cmds += circle(p, radius: r, fill: col, stroke: none)
      if item.label != none {
        cmds += content(
          (p.at(0) + off.at(0), p.at(1) + off.at(1)),
          item.label,
          angle: ang,
        )
      }
    } else if item.at("type", default: none) == "line" {
      let col = item.style.at("paint", default: black)
      let th = item.style.at("thickness", default: 1.3pt)
      let da = item.style.at("dash", default: none)
      let pf = proj(item.from)
      let pt2 = proj(item.to)
      cmds += line(pf, pt2, stroke: (paint: col, thickness: th, dash: da))
      if item.label != none {
        let mid = (
          (pf.at(0) + pt2.at(0)) / 2 + off.at(0),
          (pf.at(1) + pt2.at(1)) / 2 + off.at(1),
        )
        cmds += content(mid, item.label, angle: ang)
      }
    } else if item.at("type", default: none) == "vector" {
      let o = item.at("from")
      let v = item.at("vec")
      let tip = (o.at(0) + v.at(0), o.at(1) + v.at(1), o.at(2) + v.at(2))
      let col = item.style.at("paint", default: black)
      cmds += line(proj(o), proj(tip), stroke: 1pt + col, mark: (
        end: ">",
        fill: col,
        scale: 0.8,
      ))
      if item.label != none {
        let pt = proj(tip)
        cmds += content(
          (pt.at(0) + off.at(0), pt.at(1) + off.at(1)),
          item.label,
          angle: ang,
        )
      }
    }
  }

  cmds
}
