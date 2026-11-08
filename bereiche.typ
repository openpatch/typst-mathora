/// An interval has explicit endpoint ownership and preserved exclusions.
#let intervall(
  von: -calc.inf,
  bis: calc.inf,
  links: true,
  rechts: true,
  ausgeschlossen: (),
) = {
  assert(von <= bis, message: "Intervallgrenzen müssen aufsteigend sein.")
  (
    von: von,
    bis: bis,
    links: links and von != -calc.inf,
    rechts: rechts and bis != calc.inf,
    ausgeschlossen: ausgeschlossen,
  )
}
#let enthaelt(b, x) = {
  (
    (if b.links { x >= b.von } else { x > b.von })
      and (if b.rechts { x <= b.bis } else { x < b.bis })
      and not b.ausgeschlossen.contains(x)
  )
}
#let schnitt(a, b) = {
  let lo = calc.max(a.von, b.von)
  let hi = calc.min(a.bis, b.bis)
  if lo > hi { return none }
  intervall(
    von: lo,
    bis: hi,
    links: enthaelt(a, lo) and enthaelt(b, lo),
    rechts: enthaelt(a, hi) and enthaelt(b, hi),
    ausgeschlossen: (a.ausgeschlossen + b.ausgeschlossen).dedup(),
  )
}
#let darstellung(b) = {
  let left = if b.links { $[$ } else { $($ }
  let right = if b.rechts { $]$ } else { $)$ }
  (
    math.lr(left + $#b.von #text(";") #b.bis$ + right)
      + (
        if b.ausgeschlossen.len() == 0 { [] } else {
          $backslash brace.l #b.ausgeschlossen.join($,$) brace.r$
        }
      )
  )
}
