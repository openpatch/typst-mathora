#import "@preview/cetz:0.5.2"

// Schulübliche Schrägbilder von Körpern als eigene CeTZ-Elemente.

/// Standardfarben der Körper in `modus: "farbig"`.
///
/// Das Dictionary enthält `linie`, `vorne`, `hell`, `dunkel`, `akzent` und
/// `verdeckt`. Über den Parameter `farben` eines Körpers lassen sich einzelne
/// Farben überschreiben.
/// -> dictionary
#let standardfarben = (
  linie: rgb("#40545d"),
  vorne: rgb("#dce8e9"),
  hell: rgb("#f0f6f4"),
  dunkel: rgb("#b9cdd0"),
  akzent: rgb("#7798a3"),
  verdeckt: rgb("#667980"),
)

#let _colors(overrides) = standardfarben + overrides

#let _is-outline(modus) = {
  assert(modus in ("umriss", "farbig"),
    message: "modus: \"umriss\" oder \"farbig\"")
  modus == "umriss"
}

#let _effective-mode(modus, ctx) = {
  let selected = if modus == none {
    ctx.shared-state.at("solids-mode", default: "umriss")
  } else {
    modus
  }
  _is-outline(selected)
}

#let _stroke(farben, thickness: 1.2pt) = (paint: farben.linie, thickness: thickness)

#let _hidden(farben) = (paint: farben.verdeckt, thickness: 0.8pt, dash: "dotted")

#let _sub(a, b) = (
  a.at(0) - b.at(0),
  a.at(1) - b.at(1),
  a.at(2, default: 0) - b.at(2, default: 0),
)

// Die echte Tiefe in Kavalierperspektive verkürzen. Beim Standardfaktor ist
// eine nach hinten laufende Kante halb so lang wie ihre geometrische Tiefe.
#let _depth-vector(tiefe, tiefenfaktor) = {
  let projected = tiefe * tiefenfaktor
  (0.83 * projected, 0.56 * projected)
}

#let _solid(position, name, anchor-name, anchors, draw, modus) = {
  assert(anchor-name in anchors,
    message: "Unbekannter Anker \"" + anchor-name + "\"; möglich sind " + repr(anchors.keys()))
  let origin = anchors.at(anchor-name)
  let at(point) = (rel: _sub(point, origin), to: position, update: false)

  let elements = ()
  for (anchor-name, point) in anchors {
    elements += cetz.draw.anchor(anchor-name, at(point))
  }
  elements += cetz.draw.scope(ctx => {
    draw(at, _effective-mode(modus, ctx))
  })
  cetz.draw.group(elements, name: name)
}

/// Legt die Darstellung für alle folgenden Körper einer CeTZ-Leinwand fest.
/// Steht am Anfang des Leinwandrumpfs; einzelne Körper können sie überschreiben.
#let darstellung(
  /// Voreinstellung für die folgenden Körper: `"umriss"` oder `"farbig"`.
  /// Ein `modus` am einzelnen Körper hat Vorrang.
  /// -> str
  modus: "umriss",
) = {
  assert(modus in ("umriss", "farbig"), message: "modus: \"umriss\" oder \"farbig\"")
  cetz.draw.set-ctx(ctx => {
    ctx.shared-state.insert("solids-mode", modus)
    ctx
  })
}

/// Zeichnet eine Bemaßung zwischen zwei beliebigen CeTZ-Koordinaten.
///
/// Ein positiver `abstand` verschiebt die Maßlinie im Uhrzeigersinn senkrecht zur
/// Richtung von `von` nach `bis`: rechts neben eine Linie nach oben, unter eine nach rechts.
/// Die Maßlinie lässt sich benennen und hat dann die CeTZ-Pfadanker `start`, `mid`
/// und `end`.
#let bemassung(
  /// Erste CeTZ-Koordinate der gemessenen Strecke. Benannte Anker wie
  /// `"body.south-face"` sind erlaubt.
  /// -> coordinate
  von: none,
  /// Zweite CeTZ-Koordinate der gemessenen Strecke.
  /// -> coordinate
  bis: none,
  /// Vorzeichenbehafteter senkrechter Abstand der Maßlinie von der gemessenen
  /// Strecke, in Leinwandeinheiten oder als Länge. Positiv heißt im Uhrzeigersinn
  /// von `von` nach `bis`.
  /// -> int | float | length
  abstand: 0,
  /// Beschriftung nahe der Mitte der Maßlinie.
  /// -> content | none
  beschriftung: none,
  /// Senkrechter Abstand zwischen Maßlinie und Beschriftung, in Leinwandeinheiten
  /// oder als Länge.
  /// -> int | float | length
  beschriftung-abstand: 0.22,
  /// Begrenzungsstriche: `"beide"`, `"ende"` oder `"keine"`.
  /// -> str
  striche: "beide",
  /// Ganze Länge jedes Begrenzungsstrichs, in Leinwandeinheiten oder als
  /// Länge.
  /// -> int | float | length
  strichlaenge: 0.18,
  /// Ob Maßhilfslinien von den gemessenen Punkten zur verschobenen Maßlinie
  /// gezogen werden.
  /// -> bool
  hilfslinien: false,
  /// CeTZ-Name der Maßlinie. Sie hat dann die üblichen Linienanker wie
  /// `start`, `mid` und `end`.
  /// -> str | none
  name: none,
  /// CeTZ-Linie für Maßlinie, Begrenzungsstriche und Hilfslinien.
  /// -> dictionary
  stroke: (paint: standardfarben.linie, thickness: 1pt),
  /// Hintergrund hinter der Beschriftung.
  /// -> color | gradient | none
  beschriftung-hintergrund: none,
  /// Rand um den Hintergrund der Beschriftung, in Leinwandeinheiten oder als Länge.
  /// -> int | float | length
  beschriftung-rand: 0.05,
  /// CeTZ-Anker, mit dem die Beschriftung an ihrer berechneten Stelle sitzt.
  /// `"east"` setzt sie zum Beispiel links neben diese Stelle.
  /// -> str
  beschriftung-anker: "center",
) = {
  assert(von != none and bis != none,
    message: "bemassung braucht die Koordinaten von und bis.")
  assert(striche in ("beide", "ende", "keine"),
    message: "striche: \"beide\", \"ende\" oder \"keine\"")

  cetz.draw.scope(ctx => {
    let (_, a, b) = cetz.coordinate.resolve(ctx, von, bis, update: false)
    let dx = b.at(0) - a.at(0)
    let dy = b.at(1) - a.at(1)
    let distance = calc.sqrt(dx * dx + dy * dy)
    assert(distance > 0, message: "bemassung: von und bis müssen verschieden sein.")

    let number(value) = if type(value) == type(1cm) {
      cetz.util.resolve-number(ctx, value)
    } else {
      value
    }
    let off = number(abstand)
    let tick = number(strichlaenge)
    let label-gap = number(beschriftung-abstand)
    let normal = (dy / distance, -dx / distance, 0)
    let side = if off < 0 { -1 } else { 1 }
    let shifted(point, amount) = (
      point.at(0) + normal.at(0) * amount,
      point.at(1) + normal.at(1) * amount,
      point.at(2, default: 0),
    )
    let da = shifted(a, off)
    let db = shifted(b, off)
    let mid = (
      (da.at(0) + db.at(0)) / 2,
      (da.at(1) + db.at(1)) / 2,
      0,
    )
    let label-position = shifted(mid, side * label-gap)
    let elements = ()
    elements += cetz.draw.line(da, db, name: name, stroke: stroke)

    if striche == "beide" {
      elements += cetz.draw.line(
        shifted(da, -tick / 2), shifted(da, tick / 2), stroke: stroke)
    }
    if striche != "keine" {
      elements += cetz.draw.line(
        shifted(db, -tick / 2), shifted(db, tick / 2), stroke: stroke)
    }
    if hilfslinien {
      elements += cetz.draw.line(a, da, stroke: stroke)
      elements += cetz.draw.line(b, db, stroke: stroke)
    }
    if beschriftung != none {
      elements += cetz.draw.content(
        label-position,
        beschriftung,
        anchor: beschriftung-anker,
        fill: beschriftung-hintergrund,
        stroke: none,
        padding: beschriftung-rand,
      )
    }
    elements
  })
}

/// Zeichnet einen Zylinder als CeTZ-Element.
///
/// Flächen, Kreiskanten, Randpunkte und Mantelpunkte haben ausdrückliche
/// Ankernamen.
#let zylinder(
  /// CeTZ-Koordinate, an die der gewählte `anchor` gesetzt wird.
  /// -> coordinate
  position,
  /// Radius in Leinwandeinheiten; bestimmt die halbe Breite.
  /// -> int | float
  radius: 1.5,
  /// Abstand zwischen den Mittelpunkten von Deck- und Grundfläche.
  /// -> int | float
  hoehe: 3,
  /// Senkrechte Halbachse der Ellipsen von Deck- und Grundfläche. `auto` leitet
  /// sie aus `radius` ab, eine Zahl legt sie fest.
  /// -> auto | int | float
  ellipse: auto,
  /// Ob die Deckfläche als sichtbare Fläche gefüllt und umrandet wird.
  /// -> bool
  deckflaeche: true,
  /// Anzahl gleichmäßig verteilter waagerechter Hilfsringe auf dem Mantel.
  /// -> int
  ringe: 0,
  /// Darstellung dieses Körpers: `"umriss"`, `"farbig"` oder `none` für die
  /// mit `darstellung` festgelegte Voreinstellung.
  /// -> str | none
  modus: none,
  /// Einzelne Farben, die `standardfarben` überschreiben.
  /// -> dictionary
  farben: (:),
  /// CeTZ-Name, über den die Anker des Körpers erreichbar sind.
  /// -> str | none
  name: none,
  /// Name des Ankers, der an `position` gesetzt wird.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(farben)
  let r = radius
  let h = hoehe
  let e = if ellipse == auto { 0.24 * r } else { ellipse }
  let c = 0.55 * r
  let s = _stroke(f)
  let anchors = (
    default: (0, h / 2),
    center: (0, h / 2),
    north-face: (0, h),
    south-face: (0, 0),
    side-face: (0, h / 2),
    north-edge: (0, h),
    south-edge: (0, 0),
    north-east-point: (r, h),
    north-west-point: (-r, h),
    north-front-point: (0, h - e),
    north-back-point: (0, h + e),
    south-east-point: (r, 0),
    south-west-point: (-r, 0),
    south-front-point: (0, -e),
    south-back-point: (0, e),
    east-surface: (r, h / 2),
    west-surface: (-r, h / 2),
    front-surface: (0, h / 2 - e),
    back-surface: (0, h / 2 + e),
  )

  _solid(position, name, anchor, anchors, (at, outline) => {
    import cetz.draw: *
    merge-path(close: true, fill: if outline { none } else { f.vorne }, stroke: none, {
      line(at((-r, h)), at((-r, 0)))
      bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)))
      line(at((r, 0)), at((r, h)))
      bezier(at((r, h)), at((-r, h)), at((c, h + e)), at((-c, h + e)))
    })
    if not outline {
      merge-path(close: true, fill: f.dunkel, stroke: none, {
        line(at((0.72 * r, h)), at((0.72 * r, -0.19 * e)))
        bezier(at((0.72 * r, -0.19 * e)), at((r, 0)),
          at((0.83 * r, -0.15 * e)), at((0.94 * r, -0.08 * e)))
        line(at((r, 0)), at((r, h)))
        bezier(at((r, h)), at((0.72 * r, h)),
          at((0.94 * r, h + 0.08 * e)), at((0.83 * r, h + 0.15 * e)))
      })
      if deckflaeche {
        merge-path(close: true, fill: f.hell, stroke: none, {
          bezier(at((-r, h)), at((r, h)), at((-c, h - e)), at((c, h - e)))
          bezier(at((r, h)), at((-r, h)), at((c, h + e)), at((-c, h + e)))
        })
      }
    }
    if deckflaeche {
      bezier(at((-r, h)), at((r, h)), at((-c, h + e)), at((c, h + e)), stroke: _hidden(f))
      bezier(at((-r, h)), at((r, h)), at((-c, h - e)), at((c, h - e)), stroke: s)
    }
    bezier(at((-r, 0)), at((r, 0)), at((-c, e)), at((c, e)), stroke: _hidden(f))
    bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)), stroke: s)
    line(at((-r, 0)), at((-r, h)), stroke: s)
    line(at((r, 0)), at((r, h)), stroke: s)
    if ringe > 0 {
      for i in range(1, ringe + 1) {
        let y = h * i / (ringe + 1)
        bezier(at((-r, y)), at((r, y)), at((-c, y - e)), at((c, y - e)),
          stroke: (paint: if outline { f.linie } else { f.verdeckt }, thickness: 0.65pt))
      }
    }
  }, modus)
}

/// Zeichnet einen Kegel als CeTZ-Element.
#let kegel(
  /// CeTZ-Koordinate, an die der gewählte `anchor` gesetzt wird.
  /// -> coordinate
  position,
  /// Radius der Grundfläche in Leinwandeinheiten.
  /// -> int | float
  radius: 1.5,
  /// Abstand vom Mittelpunkt der Grundfläche zur Spitze `north-point`.
  /// -> int | float
  hoehe: 3,
  /// Senkrechte Halbachse der Ellipse der Grundfläche.
  /// -> int | float
  ellipse: 0.28,
  /// Darstellung dieses Körpers oder `none` für die Voreinstellung.
  /// -> str | none
  modus: none,
  /// Einzelne Farben, die `standardfarben` überschreiben.
  /// -> dictionary
  farben: (:),
  /// CeTZ-Name, über den die Anker des Körpers erreichbar sind.
  /// -> str | none
  name: none,
  /// Name des Ankers, der an `position` gesetzt wird.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(farben)
  let r = radius
  let h = hoehe
  let e = ellipse
  let c = 0.55 * r
  let s = _stroke(f)
  let anchors = (
    default: (0, h / 2),
    center: (0, h / 2),
    south-face: (0, 0),
    side-face: (0, h / 3),
    south-edge: (0, 0),
    north-point: (0, h),
    south-east-point: (r, 0),
    south-west-point: (-r, 0),
    south-front-point: (0, -e),
    south-back-point: (0, e),
  )

  _solid(position, name, anchor, anchors, (at, outline) => {
    import cetz.draw: *
    merge-path(close: true, fill: if outline { none } else { f.vorne }, stroke: none, {
      line(at((0, h)), at((-r, 0)))
      bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)))
      line(at((r, 0)), at((0, h)))
    })
    if not outline {
      merge-path(close: true, fill: f.dunkel, stroke: none, {
        line(at((0, h)), at((r, 0)))
        bezier(at((r, 0)), at((0, -e)),
          at((0.64 * r, -0.19 * e)), at((0.27 * r, -0.72 * e)))
      })
    }
    bezier(at((-r, 0)), at((r, 0)), at((-c, e)), at((c, e)), stroke: _hidden(f))
    bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)), stroke: s)
    line(at((-r, 0)), at((0, h)), stroke: s)
    line(at((r, 0)), at((0, h)), stroke: s)
  }, modus)
}

/// Zeichnet eine Kugel als CeTZ-Element.
#let kugel(
  /// CeTZ-Koordinate, an die der gewählte `anchor` gesetzt wird.
  /// -> coordinate
  position,
  /// Radius der Kugel in Leinwandeinheiten.
  /// -> int | float
  radius: 1.5,
  /// Ob der Äquator mit verdeckter und sichtbarer Hälfte gezeichnet wird.
  /// -> bool
  aequator: true,
  /// Darstellung dieses Körpers oder `none` für die Voreinstellung.
  /// -> str | none
  modus: none,
  /// Einzelne Farben, die `standardfarben` überschreiben.
  /// -> dictionary
  farben: (:),
  /// CeTZ-Name, über den die Anker des Körpers erreichbar sind.
  /// -> str | none
  name: none,
  /// Name des Ankers, der an `position` gesetzt wird.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(farben)
  let r = radius
  let e = 0.24 * r
  let c = 0.55 * r
  let s = _stroke(f)
  let anchors = (
    default: (0, 0),
    center: (0, 0),
    north-point: (0, r),
    south-point: (0, -r),
    east-point: (r, 0),
    west-point: (-r, 0),
    front-point: (0, -e),
    back-point: (0, e),
  )

  _solid(position, name, anchor, anchors, (at, outline) => {
    import cetz.draw: *
    circle(at((0, 0)), radius: r, fill: if outline { none } else { f.akzent }, stroke: s)
    if not outline {
      bezier(at((-0.62 * r, 0.52 * r)), at((0.05 * r, 0.92 * r)),
        at((-0.42 * r, 0.78 * r)), at((-0.17 * r, 0.91 * r)),
        stroke: (paint: f.hell, thickness: 2pt))
    }
    if aequator {
      bezier(at((-r, 0)), at((r, 0)), at((-c, e)), at((c, e)), stroke: _hidden(f))
      bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)), stroke: s)
    }
  }, modus)
}

/// Zeichnet eine Halbkugel als CeTZ-Element.
///
/// `projektion: "oben"` wählen, wenn die Grundfläche auf der Deckfläche eines Quaders liegt.
/// Bei gleichem `tiefenfaktor` berührt der Grundkreis dann die vier Kantenmitten
/// einer quadratischen Fläche mit der Kantenlänge `2 * radius`.
#let halbkugel(
  /// CeTZ-Koordinate, an die der gewählte `anchor` gesetzt wird.
  /// -> coordinate
  position,
  /// Radius der Halbkugel in Leinwandeinheiten.
  /// -> int | float
  radius: 1.5,
  /// Senkrechte Halbachse der Grundfläche bei `projektion: "vorne"`.
  /// `auto` leitet sie aus `radius` ab; bei `"oben"` wird sie nicht verwendet.
  /// -> auto | int | float
  ellipse: auto,
  /// Lage des Grundkreises. `"vorne"` ergibt eine waagerechte Ellipse,
  /// `"oben"` die Schrägbildebene der Vielflache.
  /// -> str
  projektion: "vorne",
  /// Verkürzung des nach hinten laufenden Radius bei `projektion: "oben"`. Den Wert
  /// des tragenden Vielflachs übernehmen, damit Fläche und Grundkreis zusammenfallen.
  /// -> int | float
  tiefenfaktor: 0.5,
  /// Ob die ebene Grundfläche als sichtbare Fläche gefüllt wird.
  /// -> bool
  grundflaeche: false,
  /// Darstellung dieses Körpers oder `none` für die Voreinstellung.
  /// -> str | none
  modus: none,
  /// Einzelne Farben, die `standardfarben` überschreiben.
  /// -> dictionary
  farben: (:),
  /// CeTZ-Name, über den die Anker des Körpers erreichbar sind.
  /// -> str | none
  name: none,
  /// Name des Ankers, der an `position` gesetzt wird.
  /// -> str
  anchor: "center",
) = {
  assert(projektion in ("vorne", "oben"),
    message: "projektion: \"vorne\" oder \"oben\"")
  let f = _colors(farben)
  let r = radius
  let e = if ellipse == auto { 0.24 * r } else { ellipse }
  let c = 0.55 * r
  let k = 0.5523 * r
  let quarter-k = 0.5523
  let depth-vector = if projektion == "oben" {
    _depth-vector(r, tiefenfaktor)
  } else {
    (0, e)
  }
  let vx = depth-vector.at(0)
  let vy = depth-vector.at(1)
  let left = (-r, 0)
  let right = (r, 0)
  let projection-x = 0.83 * tiefenfaktor
  let projection-y = 0.56 * tiefenfaktor
  let tangent-scale = calc.sqrt(1 + projection-x * projection-x)
  let tangent-rise = projection-x * projection-y / tangent-scale
  let base-rise = projection-y / tangent-scale
  let tangent-right = (r * tangent-scale, r * tangent-rise)
  let tangent-left = (-r * tangent-scale, -r * tangent-rise)
  let top = (0, r)
  let base-front = (0, -r * base-rise)
  let base-back = (0, r * base-rise)
  let top-u = (r * tangent-scale, r * tangent-rise)
  let top-v = (0, r)
  let base-u = top-u
  let base-v = (0, r * base-rise)
  let s = _stroke(f)
  let anchors = (
    default: (0, r / 2),
    center: (0, r / 2),
    south-face: (0, 0),
    curved-face: (0, r / 2),
    south-edge: (0, 0),
    north-point: (0, r),
    south-east-point: (r, 0),
    south-west-point: (-r, 0),
    south-front-point: (-vx, -vy),
    south-back-point: (vx, vy),
  )

  _solid(position, name, anchor, anchors, (at, outline) => {
    import cetz.draw: *
    if projektion == "oben" {
      let top-left-c1 = (
        tangent-left.at(0) + quarter-k * top-v.at(0),
        tangent-left.at(1) + quarter-k * top-v.at(1),
      )
      let top-left-c2 = (
        top.at(0) - quarter-k * top-u.at(0),
        top.at(1) - quarter-k * top-u.at(1),
      )
      let top-right-c1 = (
        top.at(0) + quarter-k * top-u.at(0),
        top.at(1) + quarter-k * top-u.at(1),
      )
      let top-right-c2 = (
        tangent-right.at(0) + quarter-k * top-v.at(0),
        tangent-right.at(1) + quarter-k * top-v.at(1),
      )
      let front-right-c1 = (
        tangent-right.at(0) - quarter-k * base-v.at(0),
        tangent-right.at(1) - quarter-k * base-v.at(1),
      )
      let front-right-c2 = (
        base-front.at(0) + quarter-k * base-u.at(0),
        base-front.at(1) + quarter-k * base-u.at(1),
      )
      let front-left-c1 = (
        base-front.at(0) - quarter-k * base-u.at(0),
        base-front.at(1) - quarter-k * base-u.at(1),
      )
      let front-left-c2 = (
        tangent-left.at(0) - quarter-k * base-v.at(0),
        tangent-left.at(1) - quarter-k * base-v.at(1),
      )
      let back-left-c1 = (
        tangent-left.at(0) + quarter-k * base-v.at(0),
        tangent-left.at(1) + quarter-k * base-v.at(1),
      )
      let back-left-c2 = (
        base-back.at(0) - quarter-k * base-u.at(0),
        base-back.at(1) - quarter-k * base-u.at(1),
      )
      let back-right-c1 = (
        base-back.at(0) + quarter-k * base-u.at(0),
        base-back.at(1) + quarter-k * base-u.at(1),
      )
      let back-right-c2 = (
        tangent-right.at(0) + quarter-k * base-v.at(0),
        tangent-right.at(1) + quarter-k * base-v.at(1),
      )

      merge-path(close: true, fill: if outline { none } else { f.akzent }, stroke: none, {
        bezier(at(tangent-left), at(top), at(top-left-c1), at(top-left-c2))
        bezier(at(top), at(tangent-right), at(top-right-c1), at(top-right-c2))
        bezier(at(tangent-right), at(base-front), at(front-right-c1), at(front-right-c2))
        bezier(at(base-front), at(tangent-left), at(front-left-c1), at(front-left-c2))
      })
      if not outline and grundflaeche {
        merge-path(close: true, fill: f.hell, stroke: none, {
          bezier(at(tangent-left), at(base-back), at(back-left-c1), at(back-left-c2))
          bezier(at(base-back), at(tangent-right), at(back-right-c1), at(back-right-c2))
          bezier(at(tangent-right), at(base-front), at(front-right-c1), at(front-right-c2))
          bezier(at(base-front), at(tangent-left), at(front-left-c1), at(front-left-c2))
        })
      }
      bezier(at(tangent-left), at(top), at(top-left-c1), at(top-left-c2), stroke: s)
      bezier(at(top), at(tangent-right), at(top-right-c1), at(top-right-c2), stroke: s)
      bezier(at(tangent-left), at(base-back), at(back-left-c1), at(back-left-c2), stroke: _hidden(f))
      bezier(at(base-back), at(tangent-right), at(back-right-c1), at(back-right-c2), stroke: _hidden(f))
      bezier(at(tangent-right), at(base-front), at(front-right-c1), at(front-right-c2), stroke: s)
      bezier(at(base-front), at(tangent-left), at(front-left-c1), at(front-left-c2), stroke: s)
    } else {
      merge-path(close: true, fill: if outline { none } else { f.akzent }, stroke: none, {
        bezier(at((-r, 0)), at((0, r)), at((-r, k)), at((-k, r)))
        bezier(at((0, r)), at((r, 0)), at((k, r)), at((r, k)))
        bezier(at(right), at(left), at((c, -e)), at((-c, -e)))
      })
      if not outline and grundflaeche {
        merge-path(close: true, fill: f.hell, stroke: none, {
          bezier(at(left), at(right), at((-c, e)), at((c, e)))
          bezier(at(right), at(left), at((c, -e)), at((-c, -e)))
        })
      }
      bezier(at((-r, 0)), at((0, r)), at((-r, k)), at((-k, r)), stroke: s)
      bezier(at((0, r)), at((r, 0)), at((k, r)), at((r, k)), stroke: s)
      bezier(at(left), at(right), at((-c, e)), at((c, e)), stroke: _hidden(f))
      bezier(at(left), at(right), at((-c, -e)), at((c, -e)), stroke: s)
    }
  }, modus)
}

/// Zeichnet einen Quader als CeTZ-Element.
///
/// `tiefenfaktor` bestimmt die Verkürzung der nach hinten laufenden Kanten. Die Anker
/// heißen nach ihrer räumlichen Lage: eine Richtung für Flächenmitten, zwei für
/// Kantenmitten, drei für Ecken.
#let quader(
  /// CeTZ-Koordinate, an die der gewählte `anchor` gesetzt wird.
  /// -> coordinate
  position,
  /// Breite der Vorderfläche (Ost–West) in Leinwandeinheiten.
  /// -> int | float
  breite: 3,
  /// Höhe der Vorderfläche (Nord–Süd) in Leinwandeinheiten.
  /// -> int | float
  hoehe: 2,
  /// Echte Tiefe (vorne–hinten) vor der Projektion.
  /// -> int | float
  tiefe: 1.8,
  /// Verkürzung der nach hinten laufenden Kanten. `0.5` zeichnet sie halb so lang
  /// wie ihre geometrische Tiefe; die Lage der Anker bleibt erhalten.
  /// -> int | float
  tiefenfaktor: 0.5,
  /// Darstellung dieses Körpers oder `none` für die Voreinstellung.
  /// -> str | none
  modus: none,
  /// Einzelne Farben, die `standardfarben` überschreiben.
  /// -> dictionary
  farben: (:),
  /// CeTZ-Name, über den Flächen, Kanten und Ecken erreichbar sind.
  /// -> str | none
  name: none,
  /// Name des Ankers, der an `position` gesetzt wird.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(farben)
  let (dx, dy) = _depth-vector(tiefe, tiefenfaktor)
  let a = (0, 0)
  let b = (breite, 0)
  let c = (breite, hoehe)
  let d = (0, hoehe)
  let aa = (dx, dy)
  let bb = (breite + dx, dy)
  let cc = (breite + dx, hoehe + dy)
  let dd = (dx, hoehe + dy)
  let s = _stroke(f)
  let volume-center = (breite / 2 + dx / 2, hoehe / 2 + dy / 2)
  let anchors = (
    default: volume-center,
    center: volume-center,

    // Flächenmitten.
    north-face: (breite / 2 + dx / 2, hoehe + dy / 2),
    south-face: (breite / 2 + dx / 2, dy / 2),
    east-face: (breite + dx / 2, hoehe / 2 + dy / 2),
    west-face: (dx / 2, hoehe / 2 + dy / 2),
    front-face: (breite / 2, hoehe / 2),
    back-face: (breite / 2 + dx, hoehe / 2 + dy),

    // Kantenmitten.
    north-front-edge: (breite / 2, hoehe),
    north-back-edge: (breite / 2 + dx, hoehe + dy),
    north-east-edge: (breite + dx / 2, hoehe + dy / 2),
    north-west-edge: (dx / 2, hoehe + dy / 2),
    south-front-edge: (breite / 2, 0),
    south-back-edge: (breite / 2 + dx, dy),
    south-east-edge: (breite + dx / 2, dy / 2),
    south-west-edge: (dx / 2, dy / 2),
    east-front-edge: (breite, hoehe / 2),
    east-back-edge: (breite + dx, hoehe / 2 + dy),
    west-front-edge: (0, hoehe / 2),
    west-back-edge: (dx, hoehe / 2 + dy),

    // Ecken.
    north-east-front-point: c,
    north-west-front-point: d,
    north-east-back-point: cc,
    north-west-back-point: dd,
    south-east-front-point: b,
    south-west-front-point: a,
    south-east-back-point: bb,
    south-west-back-point: aa,
  )

  _solid(position, name, anchor, anchors, (at, outline) => {
    import cetz.draw: *
    if not outline {
      merge-path(close: true, fill: f.vorne, stroke: none, {
        line(at(a), at(b)); line(at(b), at(c)); line(at(c), at(d)); line(at(d), at(a))
      })
      merge-path(close: true, fill: f.hell, stroke: none, {
        line(at(d), at(c)); line(at(c), at(cc)); line(at(cc), at(dd)); line(at(dd), at(d))
      })
      merge-path(close: true, fill: f.dunkel, stroke: none, {
        line(at(b), at(bb)); line(at(bb), at(cc)); line(at(cc), at(c)); line(at(c), at(b))
      })
    }
    line(at(a), at(aa), stroke: _hidden(f))
    line(at(aa), at(bb), stroke: _hidden(f))
    line(at(aa), at(dd), stroke: _hidden(f))
    for edge in ((a, b), (b, c), (c, d), (d, a), (b, bb), (bb, cc),
                 (cc, dd), (dd, d), (c, cc)) {
      line(at(edge.at(0)), at(edge.at(1)), stroke: s)
    }
  }, modus)
}

/// Zeichnet einen Würfel als CeTZ-Element.
#let wuerfel(
  /// CeTZ-Koordinate, an die der gewählte `anchor` gesetzt wird.
  /// -> coordinate
  position,
  /// Gemeinsame Breite, Höhe und Tiefe des Würfels.
  /// -> int | float
  kantenlaenge: 2.5,
  /// Verkürzung der nach hinten laufenden Kanten.
  /// -> int | float
  tiefenfaktor: 0.5,
  /// Darstellung dieses Körpers oder `none` für die Voreinstellung.
  /// -> str | none
  modus: none,
  /// Einzelne Farben, die `standardfarben` überschreiben.
  /// -> dictionary
  farben: (:),
  /// CeTZ-Name, über den Flächen, Kanten und Ecken erreichbar sind.
  /// -> str | none
  name: none,
  /// Name des Ankers, der an `position` gesetzt wird.
  /// -> str
  anchor: "center",
) = quader(
  position,
  breite: kantenlaenge,
  hoehe: kantenlaenge,
  tiefe: kantenlaenge,
  tiefenfaktor: tiefenfaktor,
  modus: modus,
  farben: farben,
  name: name,
  anchor: anchor,
)

/// Zeichnet eine quadratische Pyramide als CeTZ-Element.
#let pyramide(
  /// CeTZ-Koordinate, an die der gewählte `anchor` gesetzt wird.
  /// -> coordinate
  position,
  /// Ost–West-Länge der quadratischen Grundfläche.
  /// -> int | float
  breite: 3,
  /// Höhe vom Mittelpunkt der Grundfläche zur Spitze `north-point`.
  /// -> int | float
  hoehe: 2.8,
  /// Echte Länge vorne–hinten der Grundfläche vor der Projektion.
  /// -> int | float
  tiefe: 2,
  /// Verkürzung der nach hinten laufenden Kanten der Grundfläche.
  /// -> int | float
  tiefenfaktor: 0.5,
  /// Darstellung dieses Körpers oder `none` für die Voreinstellung.
  /// -> str | none
  modus: none,
  /// Einzelne Farben, die `standardfarben` überschreiben.
  /// -> dictionary
  farben: (:),
  /// CeTZ-Name, über den die Anker des Körpers erreichbar sind.
  /// -> str | none
  name: none,
  /// Name des Ankers, der an `position` gesetzt wird.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(farben)
  let (dx, dy) = _depth-vector(tiefe, tiefenfaktor)
  let a = (0, 0)
  let b = (breite, 0)
  let c = (breite + dx, dy)
  let d = (dx, dy)
  let apex = ((breite + dx) / 2, hoehe + dy / 2)
  let s = _stroke(f)
  let base-center = (breite / 2 + dx / 2, dy / 2)
  let volume-center = (
    base-center.at(0) + (apex.at(0) - base-center.at(0)) / 4,
    base-center.at(1) + (apex.at(1) - base-center.at(1)) / 4,
  )
  let anchors = (
    default: volume-center,
    center: volume-center,

    // Flächenmitten.
    south-face: base-center,
    front-face: ((a.at(0) + b.at(0) + apex.at(0)) / 3,
      (a.at(1) + b.at(1) + apex.at(1)) / 3),
    east-face: ((b.at(0) + c.at(0) + apex.at(0)) / 3,
      (b.at(1) + c.at(1) + apex.at(1)) / 3),
    back-face: ((c.at(0) + d.at(0) + apex.at(0)) / 3,
      (c.at(1) + d.at(1) + apex.at(1)) / 3),
    west-face: ((d.at(0) + a.at(0) + apex.at(0)) / 3,
      (d.at(1) + a.at(1) + apex.at(1)) / 3),

    // Kantenmitten.
    south-front-edge: ((a.at(0) + b.at(0)) / 2, (a.at(1) + b.at(1)) / 2),
    south-east-edge: ((b.at(0) + c.at(0)) / 2, (b.at(1) + c.at(1)) / 2),
    south-back-edge: ((c.at(0) + d.at(0)) / 2, (c.at(1) + d.at(1)) / 2),
    south-west-edge: ((d.at(0) + a.at(0)) / 2, (d.at(1) + a.at(1)) / 2),
    north-east-front-edge: ((apex.at(0) + b.at(0)) / 2, (apex.at(1) + b.at(1)) / 2),
    north-west-front-edge: ((apex.at(0) + a.at(0)) / 2, (apex.at(1) + a.at(1)) / 2),
    north-east-back-edge: ((apex.at(0) + c.at(0)) / 2, (apex.at(1) + c.at(1)) / 2),
    north-west-back-edge: ((apex.at(0) + d.at(0)) / 2, (apex.at(1) + d.at(1)) / 2),

    // Ecken.
    north-point: apex,
    south-east-front-point: b,
    south-west-front-point: a,
    south-east-back-point: c,
    south-west-back-point: d,
  )

  _solid(position, name, anchor, anchors, (at, outline) => {
    import cetz.draw: *
    if not outline {
      merge-path(close: true, fill: f.vorne, stroke: none, {
        line(at(a), at(b)); line(at(b), at(apex)); line(at(apex), at(a))
      })
      merge-path(close: true, fill: f.dunkel, stroke: none, {
        line(at(b), at(c)); line(at(c), at(apex)); line(at(apex), at(b))
      })
    }
    line(at(a), at(d), stroke: _hidden(f))
    line(at(d), at(c), stroke: _hidden(f))
    line(at(d), at(apex), stroke: _hidden(f))
    for edge in ((a, b), (b, c), (a, apex), (b, apex), (c, apex)) {
      line(at(edge.at(0)), at(edge.at(1)), stroke: s)
    }
  }, modus)
}

/// Zeichnet ein gerades Dreiecksprisma als CeTZ-Element.
#let prisma(
  /// CeTZ-Koordinate, an die der gewählte `anchor` gesetzt wird.
  /// -> coordinate
  position,
  /// Breite der beiden Dreiecksflächen.
  /// -> int | float
  breite: 2.5,
  /// Höhe der beiden Dreiecksflächen.
  /// -> int | float
  hoehe: 2.2,
  /// Echter Abstand zwischen vorderer und hinterer Dreiecksfläche.
  /// -> int | float
  tiefe: 2,
  /// Verkürzung der Kanten von vorne nach hinten.
  /// -> int | float
  tiefenfaktor: 0.5,
  /// Darstellung dieses Körpers oder `none` für die Voreinstellung.
  /// -> str | none
  modus: none,
  /// Einzelne Farben, die `standardfarben` überschreiben.
  /// -> dictionary
  farben: (:),
  /// CeTZ-Name, über den die Anker des Körpers erreichbar sind.
  /// -> str | none
  name: none,
  /// Name des Ankers, der an `position` gesetzt wird.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(farben)
  let (dx, dy) = _depth-vector(tiefe, tiefenfaktor)
  let a = (0, 0)
  let b = (breite, 0)
  let c = (breite / 2, hoehe)
  let aa = (dx, dy)
  let bb = (breite + dx, dy)
  let cc = (breite / 2 + dx, hoehe + dy)
  let s = _stroke(f)
  let volume-center = (
    (a.at(0) + b.at(0) + c.at(0) + aa.at(0) + bb.at(0) + cc.at(0)) / 6,
    (a.at(1) + b.at(1) + c.at(1) + aa.at(1) + bb.at(1) + cc.at(1)) / 6,
  )
  let anchors = (
    default: volume-center,
    center: volume-center,

    // Flächenmitten.
    front-face: ((a.at(0) + b.at(0) + c.at(0)) / 3,
      (a.at(1) + b.at(1) + c.at(1)) / 3),
    back-face: ((aa.at(0) + bb.at(0) + cc.at(0)) / 3,
      (aa.at(1) + bb.at(1) + cc.at(1)) / 3),
    south-face: ((a.at(0) + b.at(0) + bb.at(0) + aa.at(0)) / 4,
      (a.at(1) + b.at(1) + bb.at(1) + aa.at(1)) / 4),
    east-face: ((b.at(0) + c.at(0) + cc.at(0) + bb.at(0)) / 4,
      (b.at(1) + c.at(1) + cc.at(1) + bb.at(1)) / 4),
    west-face: ((a.at(0) + c.at(0) + cc.at(0) + aa.at(0)) / 4,
      (a.at(1) + c.at(1) + cc.at(1) + aa.at(1)) / 4),

    // Kantenmitten.
    south-front-edge: ((a.at(0) + b.at(0)) / 2, (a.at(1) + b.at(1)) / 2),
    east-front-edge: ((b.at(0) + c.at(0)) / 2, (b.at(1) + c.at(1)) / 2),
    west-front-edge: ((c.at(0) + a.at(0)) / 2, (c.at(1) + a.at(1)) / 2),
    south-back-edge: ((aa.at(0) + bb.at(0)) / 2, (aa.at(1) + bb.at(1)) / 2),
    east-back-edge: ((bb.at(0) + cc.at(0)) / 2, (bb.at(1) + cc.at(1)) / 2),
    west-back-edge: ((cc.at(0) + aa.at(0)) / 2, (cc.at(1) + aa.at(1)) / 2),
    south-west-edge: ((a.at(0) + aa.at(0)) / 2, (a.at(1) + aa.at(1)) / 2),
    south-east-edge: ((b.at(0) + bb.at(0)) / 2, (b.at(1) + bb.at(1)) / 2),
    north-edge: ((c.at(0) + cc.at(0)) / 2, (c.at(1) + cc.at(1)) / 2),

    // Ecken.
    south-west-front-point: a,
    south-east-front-point: b,
    north-front-point: c,
    south-west-back-point: aa,
    south-east-back-point: bb,
    north-back-point: cc,
  )

  _solid(position, name, anchor, anchors, (at, outline) => {
    import cetz.draw: *
    if not outline {
      merge-path(close: true, fill: f.vorne, stroke: none, {
        line(at(a), at(b)); line(at(b), at(c)); line(at(c), at(a))
      })
      merge-path(close: true, fill: f.hell, stroke: none, {
        line(at(c), at(b)); line(at(b), at(bb)); line(at(bb), at(cc)); line(at(cc), at(c))
      })
    }
    line(at(a), at(aa), stroke: _hidden(f))
    line(at(aa), at(bb), stroke: _hidden(f))
    line(at(aa), at(cc), stroke: _hidden(f))
    for edge in ((a, b), (b, c), (c, a), (b, bb), (bb, cc), (cc, c)) {
      line(at(edge.at(0)), at(edge.at(1)), stroke: s)
    }
  }, modus)
}
