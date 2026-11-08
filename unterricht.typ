// Presentation boundary. Point counts and AFB remain decisions of the teacher.
#import "ergebnisse.typ" as e
#let varianten = (
  "aufgaben",
  "selbstkontrolle",
  "erwartungshorizont",
  "musterloesung",
)
#let variante(wert: sys.inputs.at("ausgabe", default: "aufgaben")) = {
  assert(wert in varianten, message: "Unbekannte Dokumentvariante.")
  wert
}
#let kriterium(id, schritt, punkte: 1, afb: none, text: []) = {
  assert(
    type(punkte) in (int, float)
      and punkte >= 0
      and calc.abs(punkte) != calc.inf,
    message: "Nichtnegative Kriterienpunkte wählen.",
  )
  assert(afb in (none, "I", "II", "III"), message: "AFB I, II oder III wählen.")
  (id: id, schritt: schritt, punkte: punkte, afb: afb, text: text)
}
/// registrar is an optional callback: `(punkte, afb, beschreibung) => ...`.
/// Pass Assessio's expectation from inside its task/subtask context.
#let aufgabe(
  frage,
  ergebnis,
  ausgabe: variante(),
  kriterien: (),
  registrieren: none,
  skizze: none,
  aufgabenbild: none,
  loesung: e.loesung,
  rechenweg: e.rechenweg,
) = {
  let _ = variante(wert: ausgabe)
  assert(
    kriterien.map(k => k.id).dedup().len() == kriterien.len(),
    message: "Ein Kriterium darf pro Aufruf nur einmal registriert werden.",
  )
  let descriptions = kriterien.map(k => k.text + e.schritt(ergebnis, k.schritt))
  let registrations = if registrieren == none { [] } else {
    kriterien
      .zip(descriptions)
      .map(pair => registrieren(
        pair.first().punkte,
        pair.first().afb,
        pair.last(),
      ))
      .join()
  }
  // Registration data are never used as ordinary question content.
  registrations
  frage
  if aufgabenbild != none { aufgabenbild() }
  if ausgabe == "selbstkontrolle" {
    block(breakable: true)[
      #block(sticky: skizze != none)[
        *Selbstkontrolle*
        #parbreak()
        #loesung(ergebnis)
      ]
      #if skizze != none {
        parbreak()
        skizze()
      }
    ]
  }
  if ausgabe == "musterloesung" {
    block(breakable: true)[
      #block(sticky: true)[*Musterlösung*]
      #rechenweg(ergebnis)
      #if skizze != none {
        parbreak()
        skizze()
      }
    ]
  }
  if ausgabe == "erwartungshorizont" and registrieren == none {
    for (k, description) in kriterien.zip(descriptions) {
      block[ #k.punkte Pkt. #if k.afb != none [AFB #k.afb] #parbreak() #description ]
    }
  }
}
