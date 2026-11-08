// equations.typ - notation helpers for equations and systems of equations
// as they are written in German maths lessons.

/// Accent colour used by the highlighting helpers (metropolis orange).
/// -> color
#let accent = rgb("#eb811b")

/// Light tint of `accent`, used as a background fill.
/// -> color
#let accent-light = rgb("#fdeedd")

/// Dark shade of `accent`, readable as text on white or on
/// `accent-light`.
/// -> color
#let accent-dark = rgb("#a85c10")

/// Highlights a single term inside a formula, e.g. the variable that is about
/// to be eliminated.
///
/// Callable from math mode, where the term is passed without a `#`:
///
/// ```example
/// $ mark(2x) + 2y + 3z = 15 $
/// ```
///
/// -> content
#let mark(
  /// The term to highlight.
  /// -> content
  term,
  /// Colour of the highlighted term.
  /// -> color
  fill: accent-dark,
  /// Whether the term is also set in bold.
  /// -> bool
  bold: true,
) = text(fill: fill, weight: if bold { "bold" } else { "regular" }, term)

/// Sets an annotation as a tinted chip — the "`| · 2`" note that says what is
/// done to an equation. Meant for the note column of `lgs`, but
/// usable on its own.
///
/// ```example
/// #note[$dot 2$, dann $+$ (I)]
/// ```
///
/// -> content
#let note(
  /// Content of the annotation.
  /// -> content
  body,
  /// Text colour.
  /// -> color
  fill: accent-dark,
  /// Background colour of the chip.
  /// -> color
  background: accent-light,
  /// Text size inside the chip.
  /// -> length
  size: 0.85em,
) = box(
  inset: (x: 0.5em, y: 0.28em),
  radius: 3pt,
  fill: background,
  text(size: size, fill: fill, body),
)

/// Draws a small numbered badge, for putting calculation steps in the order in
/// which they are carried out.
///
/// ```example
/// #badge(1) zuerst, #badge(2) danach
/// ```
///
/// -> content
#let badge(
  /// The number (or any short content) shown inside the badge.
  /// -> int | content
  n,
  /// Fill colour of the badge.
  /// -> color
  fill: accent,
  /// Colour of the number.
  /// -> color
  text-fill: white,
) = box(baseline: 0.2em, circle(
  radius: 0.52em,
  fill: fill,
  stroke: none,
  inset: 0pt,
  align(center + horizon, text(size: 0.65em, fill: text-fill, weight: "bold")[#n]),
))

/// Draws a labelled double arrow, used between two stages of a calculation —
/// for instance between a system of equations and its transformed successor.
///
/// ```example
/// #transform-arrow[(II) und (III) verdoppeln, dann jeweils (I) addieren]
/// ```
///
/// -> content
#let transform-arrow(
  /// Description of the transformation.
  /// -> content
  body,
  /// Colour of the arrow.
  /// -> color
  fill: accent,
  /// The arrow symbol.
  /// -> symbol | content
  arrow: sym.arrow.b.double,
  /// Text size of the description.
  /// -> length
  size: 0.9em,
) = block(inset: (y: 0.3em), grid(
  columns: (auto, auto),
  column-gutter: 0.7em,
  align: horizon,
  text(size: 1.3em, fill: fill, arrow),
  text(size: size, fill: luma(35%), body),
))

/// Sets a system of equations the way it is written in German schools: one
/// vertical bar to the left and one to the right of the stacked equations,
/// aligned at the relation symbol. This is the school notation for a
/// *lineares Gleichungssystem* — not the curly brace that `cases` produces.
///
/// Each row is a tuple `(left, right)` of the two sides of the equation,
/// optionally followed by a note that is set outside the right bar — typically
/// a `note` chip saying how the equation is transformed next.
///
/// ```example
/// #lgs(
///   labels: true,
///   ($mark(2x) + 2y + 3z$, $15$),
///   ($mark(-x) + y + 2z$, $1$, note[$dot 2$, dann $+$ (I)]),
///   ($mark(-x) - 3y - 3z$, $-10$, note[$dot 2$, dann $+$ (I)]),
/// )
/// ```
///
/// Rows produced by the last transformation can be shaded, which makes a
/// worked example easy to follow:
///
/// ```example
/// #lgs(labels: true, highlight: (1, 2),
///   ($2x + 2y + 3z$, $15$),
///   ($4y + 7z$, $17$),
///   ($-4y - 3z$, $-5$),
/// )
/// ```
///
/// -> content
#let lgs(
  /// The equations, one array `(left, right)` or `(left, right, note)` per row.
  /// -> array
  ..rows,
  /// Equation labels in front of the left bar: `none` for no labels, `true`
  /// for `(I)`, `(II)`, …, a #link("https://typst.app/docs/reference/model/numbering/")[numbering pattern]
  /// such as `"(1)"` for a different one, or an array of contents used as is.
  /// -> none | bool | str | array
  labels: none,
  /// The relation symbol separating both sides.
  /// -> content
  relation: $=$,
  /// Zero-based indices of the rows that are shaded.
  /// -> array
  highlight: (),
  /// Background colour of the shaded rows.
  /// -> color
  highlight-fill: accent-light,
  /// Stroke of the two bars. `auto` follows the current text colour.
  /// -> auto | stroke
  bar: auto,
  /// Vertical padding above and below each equation.
  /// -> length
  row-inset: 0.3em,
  /// Gap between the bars and what sits next to them.
  /// -> length
  bar-inset: 0.65em,
) = context {
  let rows = rows.pos()
  let stroke = if bar == auto { 1pt + text.fill } else { bar }
  let pattern = if labels == true { "(I)" } else { labels }
  let with-labels = pattern != none and pattern != false
  let with-notes = rows.any(row => row.len() > 2)

  // Column layout: [label] left relation right [note]
  let c0 = if with-labels { 1 } else { 0 }
  let columns = if with-labels { (auto,) } else { () }
  columns += (auto, auto, auto)
  if with-notes { columns += (auto,) }

  let label-cell(i) = {
    if type(pattern) == array {
      pattern.at(i, default: [])
    } else {
      text(size: 0.75em, fill: luma(45%), numbering(pattern, i + 1))
    }
  }

  let cells = ()
  for (i, row) in rows.enumerate() {
    if with-labels { cells.push(label-cell(i)) }
    cells.push(row.at(0))
    cells.push(relation)
    cells.push(row.at(1))
    if with-notes { cells.push(row.at(2, default: [])) }
  }

  grid(
    columns: columns,
    align: (x, y) => if x == c0 { right + horizon } else { left + horizon },
    inset: (x, y) => (
      left: if x == c0 or x == c0 + 3 { bar-inset } else { 0.25em },
      right: if x == c0 + 2 { bar-inset } else { 0.25em },
      top: row-inset,
      bottom: row-inset,
    ),
    fill: (x, y) => if highlight.contains(y) and x >= c0 and x <= c0 + 2 {
      highlight-fill
    },
    stroke: (x, y) => (
      left: if x == c0 { stroke } else { none },
      right: if x == c0 + 2 { stroke } else { none },
    ),
    ..cells,
  )
}
