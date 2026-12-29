# Lehrerreferenz

Alle Beispiele verwenden `#import "@preview/mathora:0.1.0": analysis as a,
algebra, geometrie as g, stochastik as s, bereiche as b, ergebnisse as e,
unterricht as u, plot2d, plot3d`. Die Module sind auch einzeln importierbar.

## Eine Rechnung, drei Lösungsformen

```typst
#let f = a.steckbrief(grad: 3,
  a.punkt(0, 10), a.steigung(0, 0), a.punkt(20, 5), a.kruemmung(20),
)
#a.loesung(f)                         // Selbstkontrolle
#a.schritt(f, "gleichungssystem")     // Inhalt eines Bewertungskriteriums
#a.rechenweg(f)                       // Musterlösung
```

Neue Rechnungsergebnisse enthalten `.wert` (Typst-Inhalt), `.schritte`
(geordnet: `id`, `titel`, `inhalt`), `.exakt`, `.voraussetzungen` und
`.pruefung`. Berechnung und Zeichnung haben getrennte Prüfstände. Funktionen
behalten `.formel`, `.graph`, `.name` und `.variable`. Punktdaten behalten
exakte `.x`/`.y` und numerische `.koordinaten`. Skalare der bisherigen API
bleiben darstellbare Mathematik; `a.zahl` liefert den numerischen Funktionswert.

## Lösungen schreiben

| Verb | Ergebnis |
| --- | --- |
| `a.zeige(f, ableitung: 0, an: none, name: auto, vorzeichen: false, stellen: none, block: false)` | Funktionsgleichung, Funktionswert (`an:`) oder Punkt `T(x \| y)`; `vorzeichen: true` hängt `< 0`/`> 0` an, `stellen:` rundet mit ≈ |
| `a.art(f, x)` | `"Hochpunkt"`, `"Tiefpunkt"`, `"Wendepunkt"`, `"Sattelpunkt"` oder `none` |
| `a.bedingungen(sb, block: false)` | Steckbriefbedingungen im Fließtext oder als LGS |
| `a.gleichungen(sb, ..lgs-optionen)` | das lineare Gleichungssystem |
| `a.koeffizienten(sb)` | „a = …, b = …“ |
| `a.probe(sb)` | Bedingungen mit eingesetzter Funktion |
| `a.runde(wert, stellen: 3, prozent: false, einheit: none, naeherung: true)` | gerundete Anzeige mit Dezimalkomma |
| `a.extrempunkte(f, art: none, bei: none)`, `a.wendepunkte(...)` | `art:` filtert, `bei:` liefert genau einen Punkt |

Punktbedingungen nehmen `x, y`, ein Paar `(x, y)` oder nur `x`:
`a.punkt((2, 5))`, `a.hochpunkt(2, 5)`, `a.hochpunkt(2)`.
`a.steckbrief(..., dezimal: true)` zeigt abbrechende Zahlen in Funktion,
Bedingungen, LGS, Koeffizienten und Probe als Dezimalzahl.

`loesung`, `schritt` und `rechenweg` stehen auch in `algebra`, `geometrie`,
`stochastik` und `ergebnisse` bereit. Verfügbare Schrittnamen sind in
`result.schritte.map(s => s.id)` nachlesbar. Unbekannte Namen werden gemeldet.
Punkte, AFB, Sachdeutung und zulässige Alternativwege legt die Lehrkraft fest.

```typst
#assessio.expectation(points: 2, label: [II])[
  #a.schritt(f, "gleichungssystem")
]
```

`u.aufgabe(frage, result, ausgabe: ..., kriterien: ..., registrieren: ...)`
trennt `aufgaben`, `selbstkontrolle`, `erwartungshorizont`, `musterloesung`.
`u.kriterium("eindeutige-id", "schritt-id", punkte: 2, afb: "II")` bindet
Kriterien an tatsächliche Schritte. Doppelte IDs innerhalb einer Aufgabe
werden abgewiesen. `registrieren` ist eine Funktion mit drei Argumenten:
`(punkte, afb, beschreibung) => assessio.expectation(...)`. Sie wird im
Assessio-Kontext von Aufgabe/Teilaufgabe verwendet; `show-points` benötigt
die konkrete `task:`- und `part:`-Zuordnung. Vollständiges Beispiel:
[examples/klausur.typ](examples/klausur.typ). Mathora importiert Assessio nicht.

Für kurze Prozentantworten kann die Ausgabe angepasst werden; gerechnet wird
weiter mit demselben ungerundeten Ergebnis:

```typst
#let P = s.wahrscheinlichkeit(s.binomial(n:20,p:0.3), mindestens:5)
#u.aufgabe([Berechnen Sie die Trefferwahrscheinlichkeit.], P,
  ausgabe:"selbstkontrolle",
  loesung:r => [$P$ #e.runde(r.zahl, stellen:2, prozent:true)],
)
```

## Analysis und Algebra

| Aufruf | Ergebnis / Voraussetzung |
| --- | --- |
| `a.funktion($x^2$, bereich: b.intervall(von: 0))` | Ein Term für Ausgabe, Rechnung und Graph; Bereich optional; `dezimal: true` zeigt abbrechende Koeffizienten in `.formel` als Dezimalzahl (0,0012 statt 3/2500), auch in Ableitungen |
| `a.wertetabelle(f, stellen: (0, 1, 2))` | Exakte Werte und tatsächliche Variablennamen |
| `a.nullstellen(f, intervall: (0, 20))` | Vollständig gesicherte reelle Nullstellen; Sinus/Kosinus benötigen ein endliches Intervall |
| `a.nullstellendaten(f)` | Polynomnullstellen mit Vielfachheit und Vorzeichenwechsel |
| `a.schnittpunkte(f, g, intervall: (0, 20))` | `.status`, `.punkte`; identische Graphen gesondert |
| `a.extrempunkte(f, intervall: (0, 20))` / `wendepunkte` | Lokale Punkte; höhere Ableitungen prüfen auch x⁴ und x⁵ |
| `a.minimum(f, intervall: (0, 20))` / `maximum` | Alle Rand-/inneren Kandidaten und alle gleich guten Punkte; `.ueberall` für konstante Funktionen |
| `a.tangente(f, x0)` / `normale` | Symbolische Gerade; vertikale Normale: `.vertikal`, `.x` |
| `a.sekante(f, a, b)` / `mittlere-aenderungsrate` | Verschiedene Stellen erforderlich |
| `a.steigungswinkel(f, x0, grad: true)` | Näherung in Grad; `grad: false` für Bogenmaß |
| `a.stammfunktion(f, konstante: 0, an: none)` | Ableitungsprobe; Integrationsregelspur als Schritte; `an:` wählt etwa die negative Branche von 1/x |
| `a.alle-stammfunktionen(f)` / `stammfunktion-durch(f, x, y)` | Freies C bzw. vorgegebener Punkt |
| `a.integral(f, a, b)` | Orientiert; Intervalle werden auf Definitionslücken/Polstellen geprüft |
| `a.integralfunktion(f, start: a)` | Feste untere Grenze |
| `a.mittelwert(f, a, b)` / `mittelwertdaten(f, a, b)` | Intervallmittelwert; `mittelwertdaten` liefert Integral und Division als Schritte, auch stückweise |
| `a.bestandsfunktion(rate, start: a, bestand: b)` | Anfangsbestand und Teilstammfunktionen geprüft, auch stückweise |
| `a.integralgrenze(f, start: 0, ziel: 9, intervall: (0, 10))` | Alle gesicherten Grenzen im Suchintervall |
| `a.flaeche(f, a, b, zwischen: g)` | Beträge der Teilintegrale; `zwischen` optional |
| `a.flaechendaten(f, zwischen: g)` | Grenzen automatisch aus gesicherten Schnittstellen; `.teile`, `.exaktwert`, `.zahl`; explizite `von:`/`bis:` möglich |
| `a.produktsumme(f, a, b, anzahl: 10, stuetzstelle: "rechts")` | Exakte Summe und `.rechtecke`; links/rechts/mitte/oben/unten; Ober-/Untersummen brauchen gesicherte Teiloptima |
| `a.konvergenztabelle(f, a, b, anzahl: (10,20,40))` | Mehrere Produktsummen aus denselben Daten |
| `a.stueckweise(((0,2,f),(2,4,g)))` | Lückenlose Teile; links geschlossen/rechts offen, letzter Teil rechts geschlossen; Übergänge geprüft |
| `a.tabellenfunktion(stellen: (...), werte: (...))` | Ausdrücklich lineare Interpolation; keine ungenannte Modellannahme |
| `a.numerische-nullstelle(f, intervall: (1,2), toleranz: 1e-8)` | Monotones Isolationsintervall, Bisektion, Residuum/Fehlergrenze; keine Behauptung aller Nullstellen |
| `a.numerisches-integral(f, a, b, anzahl: 100)` | Simpson, gerade Teilzahl; analytische Schranke über vierte Ableitung; Rundungsfehler separat |
| `a.definitionsbereich(f)` | Intervallvereinigung und ausgeschlossene Stellen, auch nach Kürzen |
| `a.umkehrfunktion(f, bereich: b.intervall(von: 0))` | Affine/quadratische, affine Wurzel-, exp-/ln-Funktionen; monotone Branche und Bildbereich |
| `a.transformiere(f, horizontal: 2, vertikal: 1, x-faktor: 3, y-faktor: -1)` | Verschieben, Strecken, Spiegeln, einschließlich Bereich |
| `a.zusammensetzen(f, g)` | Äußere Funktion ohne zusätzlich eingeschränkten Bereich; Radikanden/Nenner bleiben erhalten |
| `a.zeitfenster(f, breite: 7, art: "differenz")` | Rollierende Differenz oder Quotient, einschließlich verschobener Ausschlüsse |
| `a.grenzintervalle(f, grenze: 5, intervall: (0,20), vergleich: "groesser")` | Intervalle/Dauer; auch kleiner/mindestens/hoechstens; isolierte Gleichheitsstellen |
| `a.grenzwert(f, richtung: "plus")` | Polynome, rationale Funktionen, Polynom·exp; explizite unterstützte Fälle |
| `a.untersuche(f, intervall: (-5,5), teile: (...))` | Gebiet, Symmetrie, Nullstellen, Extrema, Wende, Monotonie, Randwerte; `grenzwerte` optional |

Die vollständige Nullstellensuche unterstützt gesicherte algebraische Fälle,
Polynom·exp mit affinem Exponenten sowie affine exp-/sin-/cos-Funktionen.
Additive Mischungen wie `exp(x)-x^2` können die exakte Vollständigkeit überschreiten.
Dann wird abgebrochen; eine einzelne numerische Nullstelle ist ausdrücklich
zu wählen. Ableitungs-/Integrationsregeln hängen zusätzlich vom Symbolica-Rechenkern ab.
Es gibt keine stillschweigende Suche mit Rasterpunkten oder geratene Lösungen.
Umkehrproben kombinieren die jeweilige Familienregel, die gewählte Branche
und zusätzliche numerische Einsetzproben; eine allgemeine symbolische
Identitätsprüfung für beliebige Funktionen wird nicht behauptet.

### Modelle und Scharen

```typst
#let wachstum = a.exponentiell(anfang: 50, verdopplungszeit: 3)
#let zerfall = a.exponentiell(anfang: 100, halbwertszeit: 5)
#let messung = a.exponentiell(punkte: ((2,10),(5,20)))
#let begrenzt = a.begrenztes-wachstum(grenze: 100, anfang: 20, rate: 0.5)
#let schar = a.schar($a x^2$, annahmen: (a: "reell"))
#a.loesung(a.einsetzen(schar, parameter: (a: 2)))
#a.rechenweg(a.parameterfaelle(schar))
#a.rechenweg(a.parameter-bestimmen(schar, a.punkt(2,8)))
```

`exponentiell` wählt genau eine Angabe aus `faktor:`, `rate:`, `punkte:`,
`verdopplungszeit:`, `halbwertszeit:`; `start:` ist optional. `begrenztes-wachstum`
wählt `rate:` oder `messpunkt:`. `halbwertszeit`, `verdopplungszeit` und
`zeitpunkt(model, ziel)` melden konstante/unmögliche/asymptotische Fälle.
Scharannahmen sind positiv/negativ/ungleich-null/reell. `parameterfaelle`
untersucht ausdrücklich λ(a−a₀)xⁿ+c; `scharfaelle(..., werte: (...))` untersucht
konkrete Werte anderer Familien, `gemeinsame-punkte` affine Parameterabhängigkeit.

`tangentenbedingung(x,t)` und `anschluss(x,g,ordnung:1)` liefern Arrays von
Bedingungen: `a.steckbrief(..a.tangentenbedingung(2,t), ...)`.
`steckbrief-minimal(...,max-grad:8)` sucht den kleinsten eindeutig bestimmten
passenden Grad; ein nicht eindeutig bestimmter Ansatz wird nicht willkürlich gewählt.

`algebra.gauss(gleichungen, variablen: ($x$,$y$))` liefert keine/eine/unendlich
viele Lösungen, Rang, freie Parameter, erweiterte Matrix, echte Zeilenoperationen
und Probe aller Originalgleichungen. `algebra.loese` ergänzt vollständige
endliche nichtlineare Mengen; bei einer Gleichung mit einer Variablen zeigt es
`x = 4` bzw. `L = {−3; 3}` statt eines Gleichungssystems mit Strichen (`.werte.x`
bleibt erreichbar). `a.loese` bleibt streng eindeutig.
`vereinfachen`, `ausmultiplizieren`, `faktorisieren`, `quadratisch` und
`pruefe-umformung(..., faktor: ...)` prüfen ihre Umformungen. `quadratisch`
liefert Scheitel, reelle Nullstellen, quadratische Ergänzung und pq-Schritt.
`vereinfachen` radiziert Wurzeln teilweise (√108/√3 = 6, √8 + √2 = 3√2,
√(3x)·√(12x³) = 6x²; Variablen unter der Wurzel gelten als nicht negativ, bestätigt
wird über das Quadrat). `faktorisieren` zeigt jeden Faktor in Schulform:
3x(2x − 3), (x − 2)(x + 2), (x − 3)².

Eingaben: `12 : 3 dot 2` teilt von links nach rechts (= 8); Zahlen aus `str(-1)`
mit Unicode-Minus werden gelesen. **Indizes** wie `x_1` unterscheidet der Rechner
nicht (x₁ + 2x₂ würde zu 3x) – sie werden deshalb abgewiesen; verschiedene Buchstaben
verwenden. Produkte aus Polynom und e-Funktion werden zusammengefasst angezeigt
(f′(x) = −x · e^(1−x)), ihre Nullstellen über den Polynomfaktor bestimmt.

## Geometrie

`verbindungsvektor`, `laenge`, `skalarprodukt`, `kreuzprodukt`, `parallel`,
`orthogonal`, `winkel` verwenden zwei/drei Komponenten; Kreuzprodukt und
Ebenen drei. Nullrichtungen/kollineare Ebenen werden abgewiesen.
`gerade(stuetzpunkt:...,richtung:...)`, `gerade-durch(A,B)`,
`ebene(stuetzpunkt:...,spannvektoren:...)`, `ebene-durch(A,B,C)` und
`koordinatenebene(normal:...,wert:...)` liefern exakt weiterverwendbare Daten.
`vektor(v)` zeigt einen Vektor als Spalte, auch das Ergebnis von
`verbindungsvektor`/`kreuzprodukt` (die Arrays lassen sich direkt weiterverwenden).
`laenge` radiziert teilweise (2√30); die Koordinatenform schreibt x₁, x₂, x₃.
`punktprobedaten(objekt, P, name: $P$)` liefert die Punktprobe mit Rechenweg
(Parameter je Koordinate bzw. Einsetzen in die Koordinatenform), `wert` als
Antwortsatz und `liegt` als Wahrheitswert; `punktprobe` bleibt der reine Test.

`koordinatenform`, `parameterform`, `punktprobe`, `spurpunkte`, `spurgeraden`,
`lage`/`schnitt`, `schnittwinkel`, `projektion(P,E,richtung:...)` und
`schattenpunkt(P,E,lichtquelle:...)` behandeln alle Lagefälle. Spurresultate
können „enthalten“ sein; ein Schattenstrahl muss hinter dem beleuchteten Punkt
treffen. Vektorwinkel laufen von 0° bis 180°, Winkel zwischen Richtungen sind
spitz. `schnittwinkel` verlangt für zwei Geraden einen tatsächlichen Schnitt;
`nur-bei-schnitt:false` wählt ausdrücklich den räumlichen Richtungswinkel.
`flaechenprobe(P,A,B,C,art:"dreieck"/"parallelogramm")` prüft die Parametergrenzen.

`dreieck`, `viereck`, `pythagoras`, `rechtwinklig`, `aehnlichkeit` und
`koerper("quader",a:2,b:3,c:4)` ergänzen Maße. Körper: Würfel/Quader,
Kugel/Halbkugel, Zylinder/Kegel, Prisma/Pyramide; Prisma/Pyramide brauchen
Grundfläche und **senkrechte** Höhe. Für die vollständige Oberfläche sind
Grundumfang bzw. Mantelfläche nötig. Zeichnungsgrößen aus `solids` sind
keine physikalischen Maße.

## Daten und Wahrscheinlichkeit

`s.daten((...))`, `haeufigkeiten(werte:...,anzahl:...)` geben Mittelwert,
empirische Varianz (n), σ, Median, Quartile, Spannweite, alle Modi und Tabelle.
`korrigiert:true` wählt n−1 und bezeichnet die Streuung mit s²/s. Quartile: Median der Teilhälften; bei ungeradem
n Gesamtmedian auslassen; n=1 alle Quartile gleich. Boxplot-Whisker: Min/Max.
`s.verteilung(werte:...,wahrscheinlichkeiten:...)` ist ein anderes Modell:
E(X), V(X), σ, Modi, Tabelle. `gewinn(X,einsatz:...)` zieht den Einsatz ab.

`urne(anzahl:(rot:2,blau:1),ziehen:2,zuruecklegen:false)` liefert vollständige
Pfade/Zweige. `ereignisbaum` nimmt Zweige mit `ereignis`, `wahrscheinlichkeit`,
optional `kinder`. `wahrscheinlichkeit(U,ereignis:pfad=>...)` summiert
passende Pfade; optional `gegeben:` als zweites Pfadprädikat.
`pfadregel`, `summenregel`, `gegenereignis`, `laplace` und `kombinationen`
ergänzen die Grundregeln. Summenregel setzt disjunkte Ereignisse voraus.

`vierfelder(ab:...,a-nicht-b:...,nicht-a-b:...,nicht-a-nicht-b:...)` akzeptiert
auch Randsummen `a:`, `nicht-a:`, `b:`, `nicht-b:`, `gesamt:` und löst fehlende
Zellen. Widersprüche und Nicht-Eindeutigkeit werden gemeldet.
`wahrscheinlichkeit(T,ereignis:"A",gegeben:"B")`, `unabhaengig(T)`, `bayes`
und `umgekehrter-baum` arbeiten damit. Ereignisse: A/B/nicht A/nicht B/A&B/A|B;
`ereignis`, `und`, `oder`, `nicht` verknüpfen die vier disjunkten Zellen.
`ereignisbaum(umgekehrter-baum(T, zuerst:"B"))` berechnet die Pfade des
umgekehrten Baums; unmögliche Erstzweige haben keine bedingten Nachfolger.

```typst
#let X = s.binomial(n: 20, p: 0.3)
#s.loesung(s.wahrscheinlichkeit(X, mindestens: 5))
#s.schritt(s.wahrscheinlichkeit(X, mindestens: 5), "summe")
#s.loesung(s.mindestversuche(p: 0.5, sicherheit: 0.99))
```

Genau eine Ereigniswahl: genau/hoechstens/mindestens/mehr-als/weniger-als/
zwischen. Vergleiche gelten für die tatsächlich erreichbaren ganzen k, auch
bei nichtganzzahligen Grenzen. Leere/unmögliche Ereignisse haben P=0.
`verteilungstabelle(X,kumuliert:true)` und `histogramm(X,auswahl:(mindestens:5))`
verwenden dieselbe Verteilung. μ/Varianz/σ und alle Modi sind Datenfelder.

`mindestversuche(...,erfolge:r)` prüft n und n−1; `p-grenze`, `k-grenze` und
`binomial-aus-kennwerten` ergänzen Parameterfragen. `prognoseintervall`
wählt den kleinsten Radius um μ mit der geforderten Deckung; eingeschlossen
sind alle ganzen k mit |k−μ|≤r. Bei nichtganzzahligem μ liegen die ganzzahligen
Endpunkte unterschiedlich weit entfernt. `sigma-intervall` setzt σ>3 voraus,
rundet nach außen und prüft die tatsächliche binomiale Deckung.

Bis n=60 standardmäßig exakte Brüche; `exakt:true` bis n=300. Größere n
bis 10000 verwenden eine stabile Rekurrenz um den Modus, inklusive direkter
Berechnung kleiner oberer Restwahrscheinlichkeiten. Gleitkommaresultate sind
Näherungen; unterschrittene positive Wahrscheinlichkeiten lösen einen Fehler aus.
Allgemeine `p-grenze` verwendet numerische Bisektion; für einen Erfolg gibt
es die exakte Formel. Sehr nahe numerische Schwellen sind entsprechend ihrer
Genauigkeit zu beurteilen, nicht als exakter Beweis auszugeben.

`simuliere(X,anzahl:100,seed:42)` liefert reproduzierbare Binomial-/Urnendaten;
`stichprobe(...,seed:...)` zieht aus einer Liste. Empirische Simulation und
theoretische Verteilung bleiben getrennt. `boxplot`, `diagramm(...,art:
"saeulen"/"kreis"/"streifen")` ergänzen Datenbilder.

## Zeichnungen, Formatierung und Prüfung

`plot2d.diagramm(x-bereich:, y-bereich:, x-schritt:, y-schritt:, gitter:
"beide"/"haupt"/"kein", feinschritt:, achsen: "schulbuch"/"kasten"/"links"/"keine",
rahmen:, x-beschriftung:, y-beschriftung:, x-einheit:, y-einheit:, size:)` ist
das Koordinatensystem. `plot2d.graph(f, bereich:, farbe:, gestrichelt:, dicke:,
beschriftung:, stuetzstellen:, fuellen:)` verwendet das Plotfenster; Teilgraphen
werden an erhaltenen Definitionslücken und stückweisen Grenzen getrennt.
Offene/ausgeschlossene Ränder brauchen ein ausdrückliches y-Fenster.
`plot2d.punkte(...,funktion:f, beschriftung:, farbe:, marke:, groesse:)` prüft
exakte Zugehörigkeit und Pflichtpunkt-Sichtbarkeit; `pflicht:false`
kennzeichnet absichtliche Ausschnitte. `plot2d.tangente` verwendet für Mathora-
Funktionen die symbolische Ableitung, `plot2d.normale` behandelt vertikale
Geraden. `plot2d.flaeche(f,a,b,zwischen:g)` und `plot2d.produktsumme` verwenden
Rechendaten; `plot2d.waagerechte(y)` und `plot2d.senkrechte(x)` ziehen Hilfslinien.
Variable, `x-einheit:` und `y-einheit:` werden an den Achsen geführt; eine
widersprüchliche Variablenbeschriftung wird gemeldet.
`gleiche-einheiten:true` passt die Zeichnung in `size:` ein und verwendet
auf beiden Achsen dieselbe Länge pro Einheit. Dafür `y-bereich:` ausdrücklich
angeben, etwa für geometrische Winkel-/Längenbilder. Gitterschritte müssen
positiv und endlich sein.

`plot3d.diagramm(x-min:, x-max:, …, gitter: "haupt"/"fein"/"beide"/"kein",
gitterweite:, feingitterweite:, schritt:, size:)` ist das räumliche
Koordinatensystem; `plot3d.punkt`, `plot3d.strecke(von:, bis:)` und
`plot3d.vektor(v, von:)` zeichnen Zahlentupel. `plot3d.gerade`, `plot3d.ebene`,
`plot3d.schnittpunkt`, `plot3d.winkel` nehmen mathematische Objekte. Ebenenausschnitte und Geradensegmente sind ausdrücklich
begrenzt; Pflichtobjekte werden gegen das 3D-Fenster geprüft. Das Schrägbild
bewahrt räumliche Winkel/Längen nicht; Winkelbeschriftungen kommen aus der Rechnung.

`e.runde(0.12345,stellen:2,prozent:true,einheit:none)` (auch als `a.runde`) rundet nur bei der
Anzeige, mit Dezimalkomma und ≈. `e.umrechnen(1,von:"l",nach:"cm³")` rechnet
über exakte Faktoren; `exakt:true` gibt Mathematik zurück. Dimensionen müssen
übereinstimmen. Monat/Jahr brauchen `tage-pro-monat:`/`tage-pro-jahr:`.

Prüfungen laufen auch ohne sichtbare Lösung. Ein „geprüft“-Status bezieht
sich auf die jeweilige Rechnung/konkrete Zeichnungsaussage, nicht auf didaktische
Eignung oder die Vollständigkeit des gesamten Dokuments. Endgültige Layouts
bleiben Gegenstand einer Sichtprüfung. Alle Buchbeispiele sind eigene Übungen.

```sh
python3 tests/check.py --manual
typst compile --root . --input ausgabe=aufgaben examples/klausur.typ klausur.pdf
typst compile --root . --input ausgabe=musterloesung examples/klausur.typ loesung.pdf
typst compile --root . --input kapitel=2 --input ausgabe=selbstkontrolle examples/kapitel.typ integralrechnung.pdf
```

Die Klausur nimmt außerdem `--input amplitude=2 --input hoehe=4
--input versuche=10 --input erfolgsanteil=0.5 --input schwelle=3` an.
Diese Vorgaben ändern Aufgaben, Rechnungen und Zeichnungen zusammen.
