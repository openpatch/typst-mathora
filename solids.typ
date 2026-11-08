#import "@preview/cetz:0.5.2"

// School-style pseudo-3D solids implemented as native CeTZ elements.

/// Default colors used by solids in `mode: "color"`.
///
/// The dictionary contains `line`, `front`, `light`, `dark`, `accent`, and
/// `hidden`. Pass a partial dictionary through a solid's `colors` parameter to
/// override only selected paints.
/// -> dictionary
#let default-colors = (
  line: rgb("#40545d"),
  front: rgb("#dce8e9"),
  light: rgb("#f0f6f4"),
  dark: rgb("#b9cdd0"),
  accent: rgb("#7798a3"),
  hidden: rgb("#667980"),
)

#let _colors(overrides) = default-colors + overrides

#let _is-outline(mode) = {
  assert(mode in ("outline", "color"),
    message: "mode must be \"outline\" or \"color\"")
  mode == "outline"
}

#let _effective-mode(mode, ctx) = {
  let selected = if mode == none {
    ctx.shared-state.at("solids-mode", default: "outline")
  } else {
    mode
  }
  _is-outline(selected)
}

#let _stroke(colors, thickness: 1.2pt) = (paint: colors.line, thickness: thickness)

#let _hidden(colors) = (paint: colors.hidden, thickness: 0.8pt, dash: "dotted")

#let _sub(a, b) = (
  a.at(0) - b.at(0),
  a.at(1) - b.at(1),
  a.at(2, default: 0) - b.at(2, default: 0),
)

// Project the true depth with cabinet-style foreshortening. At the default
// scale, a receding edge is half as long as its geometric depth.
#let _depth-vector(depth, depth-scale) = {
  let projected = depth * depth-scale
  (0.83 * projected, 0.56 * projected)
}

#let _solid(position, name, anchor-name, anchors, draw, mode) = {
  assert(anchor-name in anchors,
    message: "unknown anchor \"" + anchor-name + "\"; expected one of " + repr(anchors.keys()))
  let origin = anchors.at(anchor-name)
  let at(point) = (rel: _sub(point, origin), to: position, update: false)

  let elements = ()
  for (anchor-name, point) in anchors {
    elements += cetz.draw.anchor(anchor-name, at(point))
  }
  elements += cetz.draw.scope(ctx => {
    draw(at, _effective-mode(mode, ctx))
  })
  cetz.draw.group(elements, name: name)
}

/// Sets the default rendering mode for subsequent solids in a CeTZ canvas.
/// Put this first in the canvas body; individual solids may still override it.
#let set-mode(
  /// Canvas-wide default for subsequent solids: `"outline"` or `"color"`.
  /// An explicit `mode` on an individual solid takes precedence.
  /// -> str
  mode: "outline",
) = {
  assert(mode in ("outline", "color"), message: "mode must be \"outline\" or \"color\"")
  cetz.draw.set-ctx(ctx => {
    ctx.shared-state.insert("solids-mode", mode)
    ctx
  })
}

/// Draws a dimension between any two CeTZ coordinates.
///
/// A positive `offset` moves the line clockwise-normal to the direction from
/// `start` to `end`: to the right of an upward line and below a rightward line.
/// The main dimension line can be named and exposes CeTZ's `start`, `mid`, and
/// `end` path anchors.
#let dimension(
  /// First CeTZ coordinate of the measured segment. Named anchors such as
  /// `"body.south-face"` are accepted.
  /// -> coordinate
  start: none,
  /// Second CeTZ coordinate of the measured segment.
  /// -> coordinate
  end: none,
  /// Signed perpendicular distance from the measured segment to the dimension
  /// line, in canvas units or as an absolute length. Positive is clockwise
  /// from `start` to `end`.
  /// -> int | float | length
  offset: 0,
  /// Optional content placed near the middle of the dimension line.
  /// -> content | none
  label: none,
  /// Perpendicular gap between the dimension line and label, in canvas units
  /// or as an absolute length.
  /// -> int | float | length
  label-offset: 0.22,
  /// End-tick selection: `"both"`, `"end"`, or `"none"`.
  /// -> str
  ticks: "both",
  /// Full length of each orthogonal end tick, in canvas units or as an
  /// absolute length.
  /// -> int | float | length
  tick-size: 0.18,
  /// Whether to draw witness lines from the measured anchors to the offset
  /// dimension line.
  /// -> bool
  extensions: false,
  /// Optional CeTZ name for the main dimension line. It exposes the normal
  /// line anchors such as `start`, `mid`, and `end`.
  /// -> str | none
  name: none,
  /// CeTZ stroke used for the dimension line, ticks, and witness lines.
  /// -> dictionary
  stroke: (paint: default-colors.line, thickness: 1pt),
  /// Optional background paint behind the label.
  /// -> color | gradient | none
  label-fill: none,
  /// Padding around the label background, in canvas units or as a length.
  /// -> int | float | length
  label-padding: 0.05,
  /// CeTZ content anchor used to attach the label to its calculated position.
  /// For example, `"east"` places the label to the left of that position.
  /// -> str
  label-anchor: "center",
) = {
  assert(start != none and end != none,
    message: "dimension requires start and end coordinates")
  assert(ticks in ("both", "end", "none"),
    message: "ticks must be \"both\", \"end\", or \"none\"")

  cetz.draw.scope(ctx => {
    let (_, a, b) = cetz.coordinate.resolve(ctx, start, end, update: false)
    let dx = b.at(0) - a.at(0)
    let dy = b.at(1) - a.at(1)
    let distance = calc.sqrt(dx * dx + dy * dy)
    assert(distance > 0, message: "dimension start and end must differ")

    let number(value) = if type(value) == type(1cm) {
      cetz.util.resolve-number(ctx, value)
    } else {
      value
    }
    let off = number(offset)
    let tick = number(tick-size)
    let label-gap = number(label-offset)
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

    if ticks == "both" {
      elements += cetz.draw.line(
        shifted(da, -tick / 2), shifted(da, tick / 2), stroke: stroke)
    }
    if ticks != "none" {
      elements += cetz.draw.line(
        shifted(db, -tick / 2), shifted(db, tick / 2), stroke: stroke)
    }
    if extensions {
      elements += cetz.draw.line(a, da, stroke: stroke)
      elements += cetz.draw.line(b, db, stroke: stroke)
    }
    if label != none {
      elements += cetz.draw.content(
        label-position,
        label,
        anchor: label-anchor,
        fill: label-fill,
        stroke: none,
        padding: label-padding,
      )
    }
    elements
  })
}

/// Draws a cylinder as a native CeTZ element.
///
/// Faces, circular edges, rim points, and lateral surface landmarks use
/// explicit topology names.
#let cylinder(
  /// CeTZ coordinate at which the selected `anchor` is placed.
  /// -> coordinate
  position,
  /// True radius in canvas units; controls the horizontal half-width.
  /// -> int | float
  radius: 1.5,
  /// Distance between the centres of the north and south faces.
  /// -> int | float
  height: 3,
  /// Vertical semi-depth used to project each circular face. `auto` derives it
  /// from `radius`; a number sets it explicitly.
  /// -> auto | int | float
  ellipse: auto,
  /// Whether the north circular face is filled and outlined as a visible face.
  /// -> bool
  top-face: true,
  /// Number of evenly spaced horizontal guide rings on the side surface.
  /// -> int
  rings: 0,
  /// Local rendering mode: `"outline"`, `"color"`, or `none` to inherit the
  /// mode established by `set-mode`.
  /// -> str | none
  mode: none,
  /// Partial overrides for `default-colors`.
  /// -> dictionary
  colors: (:),
  /// Optional CeTZ element name used to reference this solid's anchors.
  /// -> str | none
  name: none,
  /// Name of the solid anchor that is placed at `position`.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(colors)
  let r = radius
  let h = height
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
    merge-path(close: true, fill: if outline { none } else { f.front }, stroke: none, {
      line(at((-r, h)), at((-r, 0)))
      bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)))
      line(at((r, 0)), at((r, h)))
      bezier(at((r, h)), at((-r, h)), at((c, h + e)), at((-c, h + e)))
    })
    if not outline {
      merge-path(close: true, fill: f.dark, stroke: none, {
        line(at((0.72 * r, h)), at((0.72 * r, -0.19 * e)))
        bezier(at((0.72 * r, -0.19 * e)), at((r, 0)),
          at((0.83 * r, -0.15 * e)), at((0.94 * r, -0.08 * e)))
        line(at((r, 0)), at((r, h)))
        bezier(at((r, h)), at((0.72 * r, h)),
          at((0.94 * r, h + 0.08 * e)), at((0.83 * r, h + 0.15 * e)))
      })
      if top-face {
        merge-path(close: true, fill: f.light, stroke: none, {
          bezier(at((-r, h)), at((r, h)), at((-c, h - e)), at((c, h - e)))
          bezier(at((r, h)), at((-r, h)), at((c, h + e)), at((-c, h + e)))
        })
      }
    }
    if top-face {
      bezier(at((-r, h)), at((r, h)), at((-c, h + e)), at((c, h + e)), stroke: _hidden(f))
      bezier(at((-r, h)), at((r, h)), at((-c, h - e)), at((c, h - e)), stroke: s)
    }
    bezier(at((-r, 0)), at((r, 0)), at((-c, e)), at((c, e)), stroke: _hidden(f))
    bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)), stroke: s)
    line(at((-r, 0)), at((-r, h)), stroke: s)
    line(at((r, 0)), at((r, h)), stroke: s)
    if rings > 0 {
      for i in range(1, rings + 1) {
        let y = h * i / (rings + 1)
        bezier(at((-r, y)), at((r, y)), at((-c, y - e)), at((c, y - e)),
          stroke: (paint: if outline { f.line } else { f.hidden }, thickness: 0.65pt))
      }
    }
  }, mode)
}

/// Draws a cone as a native CeTZ element.
#let cone(
  /// CeTZ coordinate at which the selected `anchor` is placed.
  /// -> coordinate
  position,
  /// Radius of the circular south face in canvas units.
  /// -> int | float
  radius: 1.5,
  /// Axial distance from the south face centre to `north-point`.
  /// -> int | float
  height: 3,
  /// Vertical semi-depth used to project the circular south face.
  /// -> int | float
  ellipse: 0.28,
  /// Local rendering mode, or `none` to inherit the canvas default.
  /// -> str | none
  mode: none,
  /// Partial overrides for `default-colors`.
  /// -> dictionary
  colors: (:),
  /// Optional CeTZ element name used to reference this solid's anchors.
  /// -> str | none
  name: none,
  /// Name of the solid anchor that is placed at `position`.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(colors)
  let r = radius
  let h = height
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
    merge-path(close: true, fill: if outline { none } else { f.front }, stroke: none, {
      line(at((0, h)), at((-r, 0)))
      bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)))
      line(at((r, 0)), at((0, h)))
    })
    if not outline {
      merge-path(close: true, fill: f.dark, stroke: none, {
        line(at((0, h)), at((r, 0)))
        bezier(at((r, 0)), at((0, -e)),
          at((0.64 * r, -0.19 * e)), at((0.27 * r, -0.72 * e)))
      })
    }
    bezier(at((-r, 0)), at((r, 0)), at((-c, e)), at((c, e)), stroke: _hidden(f))
    bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)), stroke: s)
    line(at((-r, 0)), at((0, h)), stroke: s)
    line(at((r, 0)), at((0, h)), stroke: s)
  }, mode)
}

/// Draws a sphere as a native CeTZ element.
#let sphere(
  /// CeTZ coordinate at which the selected `anchor` is placed.
  /// -> coordinate
  position,
  /// Sphere radius in canvas units.
  /// -> int | float
  radius: 1.5,
  /// Whether to draw the projected equator with hidden and visible halves.
  /// -> bool
  equator: true,
  /// Local rendering mode, or `none` to inherit the canvas default.
  /// -> str | none
  mode: none,
  /// Partial overrides for `default-colors`.
  /// -> dictionary
  colors: (:),
  /// Optional CeTZ element name used to reference this solid's anchors.
  /// -> str | none
  name: none,
  /// Name of the solid anchor that is placed at `position`.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(colors)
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
    circle(at((0, 0)), radius: r, fill: if outline { none } else { f.accent }, stroke: s)
    if not outline {
      bezier(at((-0.62 * r, 0.52 * r)), at((0.05 * r, 0.92 * r)),
        at((-0.42 * r, 0.78 * r)), at((-0.17 * r, 0.91 * r)),
        stroke: (paint: f.light, thickness: 2pt))
    }
    if equator {
      bezier(at((-r, 0)), at((r, 0)), at((-c, e)), at((c, e)), stroke: _hidden(f))
      bezier(at((-r, 0)), at((r, 0)), at((-c, -e)), at((c, -e)), stroke: s)
    }
  }, mode)
}

/// Draws a hemisphere as a native CeTZ element.
///
/// Set `projection: "top"` when the base lies on the north face of a cuboid.
/// With matching `depth-scale` values, the projected base circle touches all
/// four edge centres of a square face whose edge length is `2 * radius`.
#let hemisphere(
  /// CeTZ coordinate at which the selected `anchor` is placed.
  /// -> coordinate
  position,
  /// Hemisphere radius in canvas units.
  /// -> int | float
  radius: 1.5,
  /// Vertical semi-depth of the base when `projection` is `"front"`.
  /// `auto` derives it from `radius`; it is ignored for `"top"` projection.
  /// -> auto | int | float
  ellipse: auto,
  /// Orientation of the base circle. `"front"` produces a horizontal ellipse;
  /// `"top"` applies the same cabinet plane used by polyhedra.
  /// -> str
  projection: "front",
  /// Foreshortening of the receding radius for `projection: "top"`. Match the
  /// supporting polyhedron's value so their face and base coincide.
  /// -> int | float
  depth-scale: 0.5,
  /// Whether the flat circular base is filled as a visible face.
  /// -> bool
  base-face: false,
  /// Local rendering mode, or `none` to inherit the canvas default.
  /// -> str | none
  mode: none,
  /// Partial overrides for `default-colors`.
  /// -> dictionary
  colors: (:),
  /// Optional CeTZ element name used to reference this solid's anchors.
  /// -> str | none
  name: none,
  /// Name of the solid anchor that is placed at `position`.
  /// -> str
  anchor: "center",
) = {
  assert(projection in ("front", "top"),
    message: "projection must be \"front\" or \"top\"")
  let f = _colors(colors)
  let r = radius
  let e = if ellipse == auto { 0.24 * r } else { ellipse }
  let c = 0.55 * r
  let k = 0.5523 * r
  let quarter-k = 0.5523
  let depth-vector = if projection == "top" {
    _depth-vector(r, depth-scale)
  } else {
    (0, e)
  }
  let vx = depth-vector.at(0)
  let vy = depth-vector.at(1)
  let left = (-r, 0)
  let right = (r, 0)
  let projection-x = 0.83 * depth-scale
  let projection-y = 0.56 * depth-scale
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
    if projection == "top" {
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

      merge-path(close: true, fill: if outline { none } else { f.accent }, stroke: none, {
        bezier(at(tangent-left), at(top), at(top-left-c1), at(top-left-c2))
        bezier(at(top), at(tangent-right), at(top-right-c1), at(top-right-c2))
        bezier(at(tangent-right), at(base-front), at(front-right-c1), at(front-right-c2))
        bezier(at(base-front), at(tangent-left), at(front-left-c1), at(front-left-c2))
      })
      if not outline and base-face {
        merge-path(close: true, fill: f.light, stroke: none, {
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
      merge-path(close: true, fill: if outline { none } else { f.accent }, stroke: none, {
        bezier(at((-r, 0)), at((0, r)), at((-r, k)), at((-k, r)))
        bezier(at((0, r)), at((r, 0)), at((k, r)), at((r, k)))
        bezier(at(right), at(left), at((c, -e)), at((-c, -e)))
      })
      if not outline and base-face {
        merge-path(close: true, fill: f.light, stroke: none, {
          bezier(at(left), at(right), at((-c, e)), at((c, e)))
          bezier(at(right), at(left), at((c, -e)), at((-c, -e)))
        })
      }
      bezier(at((-r, 0)), at((0, r)), at((-r, k)), at((-k, r)), stroke: s)
      bezier(at((0, r)), at((r, 0)), at((k, r)), at((r, k)), stroke: s)
      bezier(at(left), at(right), at((-c, e)), at((c, e)), stroke: _hidden(f))
      bezier(at(left), at(right), at((-c, -e)), at((c, -e)), stroke: s)
    }
  }, mode)
}

/// Draws a cuboid as a native CeTZ element.
///
/// `depth-scale` controls the foreshortening of receding edges. Anchors use
/// explicit 3D topology names: one direction for face centres, two for edge
/// centres, and three for vertices.
#let cuboid(
  /// CeTZ coordinate at which the selected `anchor` is placed.
  /// -> coordinate
  position,
  /// East-west length of the front face in canvas units.
  /// -> int | float
  width: 3,
  /// North-south height of the front face in canvas units.
  /// -> int | float
  height: 2,
  /// True front-back depth before projection.
  /// -> int | float
  depth: 1.8,
  /// Foreshortening applied to receding edges. `0.5` draws them at half their
  /// geometric depth while preserving the topology anchor positions.
  /// -> int | float
  depth-scale: 0.5,
  /// Local rendering mode, or `none` to inherit the canvas default.
  /// -> str | none
  mode: none,
  /// Partial overrides for `default-colors`.
  /// -> dictionary
  colors: (:),
  /// Optional CeTZ element name used to reference faces, edges, and vertices.
  /// -> str | none
  name: none,
  /// Name of the topology anchor that is placed at `position`.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(colors)
  let (dx, dy) = _depth-vector(depth, depth-scale)
  let a = (0, 0)
  let b = (width, 0)
  let c = (width, height)
  let d = (0, height)
  let aa = (dx, dy)
  let bb = (width + dx, dy)
  let cc = (width + dx, height + dy)
  let dd = (dx, height + dy)
  let s = _stroke(f)
  let volume-center = (width / 2 + dx / 2, height / 2 + dy / 2)
  let anchors = (
    default: volume-center,
    center: volume-center,

    // Face centres.
    north-face: (width / 2 + dx / 2, height + dy / 2),
    south-face: (width / 2 + dx / 2, dy / 2),
    east-face: (width + dx / 2, height / 2 + dy / 2),
    west-face: (dx / 2, height / 2 + dy / 2),
    front-face: (width / 2, height / 2),
    back-face: (width / 2 + dx, height / 2 + dy),

    // Edge centres.
    north-front-edge: (width / 2, height),
    north-back-edge: (width / 2 + dx, height + dy),
    north-east-edge: (width + dx / 2, height + dy / 2),
    north-west-edge: (dx / 2, height + dy / 2),
    south-front-edge: (width / 2, 0),
    south-back-edge: (width / 2 + dx, dy),
    south-east-edge: (width + dx / 2, dy / 2),
    south-west-edge: (dx / 2, dy / 2),
    east-front-edge: (width, height / 2),
    east-back-edge: (width + dx, height / 2 + dy),
    west-front-edge: (0, height / 2),
    west-back-edge: (dx, height / 2 + dy),

    // Vertices.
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
      merge-path(close: true, fill: f.front, stroke: none, {
        line(at(a), at(b)); line(at(b), at(c)); line(at(c), at(d)); line(at(d), at(a))
      })
      merge-path(close: true, fill: f.light, stroke: none, {
        line(at(d), at(c)); line(at(c), at(cc)); line(at(cc), at(dd)); line(at(dd), at(d))
      })
      merge-path(close: true, fill: f.dark, stroke: none, {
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
  }, mode)
}

/// Draws a cube as a native CeTZ element.
#let cube(
  /// CeTZ coordinate at which the selected `anchor` is placed.
  /// -> coordinate
  position,
  /// Common geometric width, height, and depth of the cube.
  /// -> int | float
  edge-length: 2.5,
  /// Foreshortening applied to the cube's receding edges.
  /// -> int | float
  depth-scale: 0.5,
  /// Local rendering mode, or `none` to inherit the canvas default.
  /// -> str | none
  mode: none,
  /// Partial overrides for `default-colors`.
  /// -> dictionary
  colors: (:),
  /// Optional CeTZ element name used to reference faces, edges, and vertices.
  /// -> str | none
  name: none,
  /// Name of the topology anchor that is placed at `position`.
  /// -> str
  anchor: "center",
) = cuboid(
  position,
  width: edge-length,
  height: edge-length,
  depth: edge-length,
  depth-scale: depth-scale,
  mode: mode,
  colors: colors,
  name: name,
  anchor: anchor,
)

/// Draws a square pyramid as a native CeTZ element.
#let pyramid(
  /// CeTZ coordinate at which the selected `anchor` is placed.
  /// -> coordinate
  position,
  /// East-west length of the square south face.
  /// -> int | float
  width: 3,
  /// Perpendicular height from the south-face centre to `north-point`.
  /// -> int | float
  height: 2.8,
  /// True front-back length of the square south face before projection.
  /// -> int | float
  depth: 2,
  /// Foreshortening applied to the south face's receding edges.
  /// -> int | float
  depth-scale: 0.5,
  /// Local rendering mode, or `none` to inherit the canvas default.
  /// -> str | none
  mode: none,
  /// Partial overrides for `default-colors`.
  /// -> dictionary
  colors: (:),
  /// Optional CeTZ element name used to reference topology anchors.
  /// -> str | none
  name: none,
  /// Name of the topology anchor that is placed at `position`.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(colors)
  let (dx, dy) = _depth-vector(depth, depth-scale)
  let a = (0, 0)
  let b = (width, 0)
  let c = (width + dx, dy)
  let d = (dx, dy)
  let apex = ((width + dx) / 2, height + dy / 2)
  let s = _stroke(f)
  let base-center = (width / 2 + dx / 2, dy / 2)
  let volume-center = (
    base-center.at(0) + (apex.at(0) - base-center.at(0)) / 4,
    base-center.at(1) + (apex.at(1) - base-center.at(1)) / 4,
  )
  let anchors = (
    default: volume-center,
    center: volume-center,

    // Face centres.
    south-face: base-center,
    front-face: ((a.at(0) + b.at(0) + apex.at(0)) / 3,
      (a.at(1) + b.at(1) + apex.at(1)) / 3),
    east-face: ((b.at(0) + c.at(0) + apex.at(0)) / 3,
      (b.at(1) + c.at(1) + apex.at(1)) / 3),
    back-face: ((c.at(0) + d.at(0) + apex.at(0)) / 3,
      (c.at(1) + d.at(1) + apex.at(1)) / 3),
    west-face: ((d.at(0) + a.at(0) + apex.at(0)) / 3,
      (d.at(1) + a.at(1) + apex.at(1)) / 3),

    // Edge centres.
    south-front-edge: ((a.at(0) + b.at(0)) / 2, (a.at(1) + b.at(1)) / 2),
    south-east-edge: ((b.at(0) + c.at(0)) / 2, (b.at(1) + c.at(1)) / 2),
    south-back-edge: ((c.at(0) + d.at(0)) / 2, (c.at(1) + d.at(1)) / 2),
    south-west-edge: ((d.at(0) + a.at(0)) / 2, (d.at(1) + a.at(1)) / 2),
    north-east-front-edge: ((apex.at(0) + b.at(0)) / 2, (apex.at(1) + b.at(1)) / 2),
    north-west-front-edge: ((apex.at(0) + a.at(0)) / 2, (apex.at(1) + a.at(1)) / 2),
    north-east-back-edge: ((apex.at(0) + c.at(0)) / 2, (apex.at(1) + c.at(1)) / 2),
    north-west-back-edge: ((apex.at(0) + d.at(0)) / 2, (apex.at(1) + d.at(1)) / 2),

    // Vertices.
    north-point: apex,
    south-east-front-point: b,
    south-west-front-point: a,
    south-east-back-point: c,
    south-west-back-point: d,
  )

  _solid(position, name, anchor, anchors, (at, outline) => {
    import cetz.draw: *
    if not outline {
      merge-path(close: true, fill: f.front, stroke: none, {
        line(at(a), at(b)); line(at(b), at(apex)); line(at(apex), at(a))
      })
      merge-path(close: true, fill: f.dark, stroke: none, {
        line(at(b), at(c)); line(at(c), at(apex)); line(at(apex), at(b))
      })
    }
    line(at(a), at(d), stroke: _hidden(f))
    line(at(d), at(c), stroke: _hidden(f))
    line(at(d), at(apex), stroke: _hidden(f))
    for edge in ((a, b), (b, c), (a, apex), (b, apex), (c, apex)) {
      line(at(edge.at(0)), at(edge.at(1)), stroke: s)
    }
  }, mode)
}

/// Draws a right triangular prism as a native CeTZ element.
#let prism(
  /// CeTZ coordinate at which the selected `anchor` is placed.
  /// -> coordinate
  position,
  /// Width of each triangular end face.
  /// -> int | float
  width: 2.5,
  /// Height of each triangular end face.
  /// -> int | float
  height: 2.2,
  /// True separation between the front and back triangular faces.
  /// -> int | float
  depth: 2,
  /// Foreshortening applied to edges running from front to back.
  /// -> int | float
  depth-scale: 0.5,
  /// Local rendering mode, or `none` to inherit the canvas default.
  /// -> str | none
  mode: none,
  /// Partial overrides for `default-colors`.
  /// -> dictionary
  colors: (:),
  /// Optional CeTZ element name used to reference topology anchors.
  /// -> str | none
  name: none,
  /// Name of the topology anchor that is placed at `position`.
  /// -> str
  anchor: "center",
) = {
  let f = _colors(colors)
  let (dx, dy) = _depth-vector(depth, depth-scale)
  let a = (0, 0)
  let b = (width, 0)
  let c = (width / 2, height)
  let aa = (dx, dy)
  let bb = (width + dx, dy)
  let cc = (width / 2 + dx, height + dy)
  let s = _stroke(f)
  let volume-center = (
    (a.at(0) + b.at(0) + c.at(0) + aa.at(0) + bb.at(0) + cc.at(0)) / 6,
    (a.at(1) + b.at(1) + c.at(1) + aa.at(1) + bb.at(1) + cc.at(1)) / 6,
  )
  let anchors = (
    default: volume-center,
    center: volume-center,

    // Face centres.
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

    // Edge centres.
    south-front-edge: ((a.at(0) + b.at(0)) / 2, (a.at(1) + b.at(1)) / 2),
    east-front-edge: ((b.at(0) + c.at(0)) / 2, (b.at(1) + c.at(1)) / 2),
    west-front-edge: ((c.at(0) + a.at(0)) / 2, (c.at(1) + a.at(1)) / 2),
    south-back-edge: ((aa.at(0) + bb.at(0)) / 2, (aa.at(1) + bb.at(1)) / 2),
    east-back-edge: ((bb.at(0) + cc.at(0)) / 2, (bb.at(1) + cc.at(1)) / 2),
    west-back-edge: ((cc.at(0) + aa.at(0)) / 2, (cc.at(1) + aa.at(1)) / 2),
    south-west-edge: ((a.at(0) + aa.at(0)) / 2, (a.at(1) + aa.at(1)) / 2),
    south-east-edge: ((b.at(0) + bb.at(0)) / 2, (b.at(1) + bb.at(1)) / 2),
    north-edge: ((c.at(0) + cc.at(0)) / 2, (c.at(1) + cc.at(1)) / 2),

    // Vertices.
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
      merge-path(close: true, fill: f.front, stroke: none, {
        line(at(a), at(b)); line(at(b), at(c)); line(at(c), at(a))
      })
      merge-path(close: true, fill: f.light, stroke: none, {
        line(at(c), at(b)); line(at(b), at(bb)); line(at(bb), at(cc)); line(at(cc), at(c))
      })
    }
    line(at(a), at(aa), stroke: _hidden(f))
    line(at(aa), at(bb), stroke: _hidden(f))
    line(at(aa), at(cc), stroke: _hidden(f))
    for edge in ((a, b), (b, c), (c, a), (b, bb), (bb, cc), (cc, c)) {
      line(at(edge.at(0)), at(edge.at(1)), stroke: s)
    }
  }, mode)
}
