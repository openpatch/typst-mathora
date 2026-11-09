// equations.typ – Schreibweisen für Gleichungen und Gleichungssysteme,
// wie sie im Mathematikunterricht an deutschen Schulen üblich sind.

/// Akzentfarbe der Hervorhebungen (Metropolis-Orange).
/// -> color
#let akzent = rgb("#eb811b")

/// Helle Tönung von `akzent`, als Hintergrund.
/// -> color
#let akzent-hell = rgb("#fdeedd")

/// Dunkle Tönung von `akzent`, als Schrift auf Weiß oder auf `akzent-hell` lesbar.
/// -> color
#let akzent-dunkel = rgb("#a85c10")

/// Hebt einen Term in einer Formel hervor, z. B. die Variable, die als
/// Nächstes eliminiert wird.
///
/// Im Mathemodus ohne `#` aufrufbar:
///
/// ```example
/// $ hervorheben(2x) + 2y + 3z = 15 $
/// ```
///
/// -> content
#let hervorheben(
  /// Der hervorgehobene Term.
  /// -> content
  term,
  /// Farbe des Terms.
  /// -> color
  fill: akzent-dunkel,
  /// Ob der Term zusätzlich fett gesetzt wird.
  /// -> bool
  fett: true,
) = text(fill: fill, weight: if fett { "bold" } else { "regular" }, term)

/// Setzt eine Anmerkung als getöntes Kästchen – die „`| · 2`“-Notiz, die sagt,
/// was mit einer Gleichung geschieht. Gedacht für die Notizspalte von `lgs`,
/// aber auch allein verwendbar.
///
/// ```example
/// #notiz[$dot 2$, dann $+$ (I)]
/// ```
///
/// -> content
#let notiz(
  /// Inhalt der Anmerkung.
  /// -> content
  body,
  /// Schriftfarbe.
  /// -> color
  fill: akzent-dunkel,
  /// Hintergrundfarbe des Kästchens.
  /// -> color
  hintergrund: akzent-hell,
  /// Schriftgröße im Kästchen.
  /// -> length
  size: 0.85em,
) = box(
  inset: (x: 0.5em, y: 0.28em),
  radius: 3pt,
  fill: hintergrund,
  text(size: size, fill: fill, body),
)

/// Zeichnet eine kleine Nummer im Kreis, um Rechenschritte in der Reihenfolge
/// zu nummerieren, in der sie ausgeführt werden.
///
/// ```example
/// #nummer(1) zuerst, #nummer(2) danach
/// ```
///
/// -> content
#let nummer(
  /// Die Zahl (oder ein anderer kurzer Inhalt) im Kreis.
  /// -> int | content
  n,
  /// Füllfarbe des Kreises.
  /// -> color
  fill: akzent,
  /// Farbe der Zahl.
  /// -> color
  schriftfarbe: white,
) = box(baseline: 0.2em, circle(
  radius: 0.52em,
  fill: fill,
  stroke: none,
  inset: 0pt,
  align(center + horizon, text(size: 0.65em, fill: schriftfarbe, weight: "bold")[#n]),
))

/// Zeichnet einen beschrifteten Doppelpfeil zwischen zwei Stufen einer Rechnung –
/// etwa zwischen einem Gleichungssystem und seiner Umformung.
///
/// ```example
/// #umformung[(II) und (III) verdoppeln, dann jeweils (I) addieren]
/// ```
///
/// -> content
#let umformung(
  /// Beschreibung der Umformung.
  /// -> content
  body,
  /// Farbe des Pfeils.
  /// -> color
  fill: akzent,
  /// Das Pfeilsymbol.
  /// -> symbol | content
  pfeil: sym.arrow.b.double,
  /// Schriftgröße der Beschreibung.
  /// -> length
  size: 0.9em,
) = block(inset: (y: 0.3em), grid(
  columns: (auto, auto),
  column-gutter: 0.7em,
  align: horizon,
  text(size: 1.3em, fill: fill, pfeil),
  text(size: size, fill: luma(35%), body),
))

/// Setzt ein Gleichungssystem in Schulschreibweise: je ein senkrechter Strich
/// links und rechts der untereinander stehenden Gleichungen, ausgerichtet am
/// Relationszeichen – nicht die geschweifte Klammer von `cases`.
///
/// Jede Zeile ist ein Paar `(links, rechts)` der beiden Gleichungsseiten,
/// optional gefolgt von einer Notiz rechts außerhalb des Strichs – meist eine
/// `notiz`, die sagt, wie die Gleichung als Nächstes umgeformt wird.
///
/// ```example
/// #lgs(
///   nummern: true,
///   ($hervorheben(2x) + 2y + 3z$, $15$),
///   ($hervorheben(-x) + y + 2z$, $1$, notiz[$dot 2$, dann $+$ (I)]),
///   ($hervorheben(-x) - 3y - 3z$, $-10$, notiz[$dot 2$, dann $+$ (I)]),
/// )
/// ```
///
/// Die eben umgeformten Zeilen lassen sich hinterlegen, damit ein
/// Rechenbeispiel leicht zu verfolgen ist:
///
/// ```example
/// #lgs(nummern: true, markiert: (1, 2),
///   ($2x + 2y + 3z$, $15$),
///   ($4y + 7z$, $17$),
///   ($-4y - 3z$, $-5$),
/// )
/// ```
///
/// -> content
#let lgs(
  /// Die Gleichungen, je Zeile ein Paar `(links, rechts)` oder
  /// `(links, rechts, notiz)`.
  /// -> array
  ..zeilen,
  /// Nummern vor dem linken Strich: `none` für keine, `true` für (I), (II), …,
  /// ein #link("https://typst.app/docs/reference/model/numbering/")[Nummerierungsmuster]
  /// wie `"(1)"` oder ein Array mit eigenen Inhalten.
  /// -> none | bool | str | array
  nummern: none,
  /// Das Relationszeichen zwischen beiden Seiten.
  /// -> content
  relation: $=$,
  /// Nullbasierte Nummern der Zeilen, die hinterlegt werden.
  /// -> array
  markiert: (),
  /// Hintergrundfarbe der hinterlegten Zeilen.
  /// -> color
  markierung: akzent-hell,
  /// Linie der beiden Striche. `auto` folgt der aktuellen Schriftfarbe.
  /// -> auto | stroke
  strich: auto,
  /// Abstand über und unter jeder Gleichung.
  /// -> length
  zeilenabstand: 0.3em,
  /// Abstand zwischen den Strichen und dem, was daneben steht.
  /// -> length
  strichabstand: 0.65em,
) = context {
  let rows = zeilen.pos()
  let stroke = if strich == auto { 1pt + text.fill } else { strich }
  let pattern = if nummern == true { "(I)" } else { nummern }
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
      left: if x == c0 or x == c0 + 3 { strichabstand } else { 0.25em },
      right: if x == c0 + 2 { strichabstand } else { 0.25em },
      top: zeilenabstand,
      bottom: zeilenabstand,
    ),
    fill: (x, y) => if markiert.contains(y) and x >= c0 and x <= c0 + 2 {
      markierung
    },
    stroke: (x, y) => (
      left: if x == c0 { stroke } else { none },
      right: if x == c0 + 2 { stroke } else { none },
    ),
    ..cells,
  )
}
