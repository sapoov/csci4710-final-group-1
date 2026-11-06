// slide-template-tufte.typ — 16:9 slides set after Edward Tufte.
//
//   #import "slide-template-tufte.typ": *
//   #show: tufte-slides.with(title: "…", author: "…", running-head: "…")
//
// Style: ET Book on warm paper, a main column with a margin column for
// sidenotes, rules instead of boxes, muted grey for everything secondary.
// The paper matches docs/er-diagram/diagram.typ so a diagram placed on a
// slide sits without a seam.

// ---------------------------------------------------------------- theme
#let paper = rgb("#faf4ed")
#let ink = rgb("#111111")
#let muted = rgb("#6e6a86")
#let hair = rgb("#c9c2bb")

/// Page, type and code styles for the whole deck.
/// - running-head: small caps text in the footer, left of the page number.
///   The footer is left off the first page.
#let tufte-slides(title: none, author: (), running-head: none, body) = {
  set document(title: title, author: author)
  set page(
    paper: "presentation-16-9",
    fill: paper,
    margin: (left: 1.8cm, right: 1.8cm, top: 1.5cm, bottom: 1.3cm),
    footer: context {
      let n = counter(page).get().first()
      if n > 1 {
        set text(size: 9pt, fill: muted)
        if running-head != none { smallcaps(running-head) }
        h(1fr)
        str(n)
      }
    },
  )
  set text(font: "ETBookOT", size: 15pt, fill: ink)
  set par(leading: 0.62em, justify: false)
  show raw: set text(font: "JetBrainsMono NF", size: 8.5pt)
  show raw.where(block: true): set par(leading: 0.5em)
  set raw(theme: none)
  body
}

// ---------------------------------------------------------------- helpers

#let eyebrow(s) = text(size: 11pt, fill: muted, tracking: 0.04em, smallcaps(lower(s)))
#let tbl(s) = text(font: "JetBrainsMono NF", size: 0.78em, s)
#let note(n, body) = [#super(str(n)) #body]

// The opening slide: eyebrow, large italic title, a short muted subtitle.
#let title-slide(eyebrow: none, title, subtitle: none) = page(footer: none, {
  v(1fr)
  if eyebrow != none {
    text(size: 11pt, fill: muted, tracking: 0.04em, smallcaps(lower(eyebrow)))
    v(0.3cm)
  }
  text(size: 40pt, style: "italic", title)
  if subtitle != none {
    v(0.4cm)
    block(width: 62%, text(size: 17pt, fill: muted, subtitle))
  }
  v(1fr)
})

// A slide: italic title, a main column, and an optional margin column.
// `aside` is set small and muted on the title line, flush right.
#let slide(title: none, margin: none, aside: none, body) = {
  pagebreak(weak: true)
  if title != none {
    grid(
      columns: (1fr, auto), align: (left + bottom, right + bottom),
      text(size: 24pt, style: "italic", title),
      if aside != none { set text(size: 9.5pt, fill: muted); aside },
    )
    v(0.6cm)
  }
  if margin == none {
    body
  } else {
    grid(
      columns: (1fr, 7.2cm),
      column-gutter: 1.2cm,
      body,
      { set text(size: 10.5pt, fill: muted); set par(leading: 0.5em); margin },
    )
  }
}

// A full-bleed slide for a figure (e.g. a PDF diagram with its own margin).
#let figure-slide(body) = {
  pagebreak()
  page(margin: 0cm, footer: none, align(center + horizon, body))
}

// A query: question in the main text, SQL set small beneath a hairline.
// `tables` (e.g. [TB 1, 3, 4]) is set muted at the right of the question.
#let query(n, question, sql, tables: none) = block(breakable: false, {
  grid(
    columns: (1fr, auto), column-gutter: 0.5cm, align: (left, right + top),
    text(fill: muted)[Q#n.] + h(0.4em) + question,
    if tables != none { text(size: 9.5pt, fill: muted, tables) },
  )
  v(0.15cm)
  line(length: 100%, stroke: 0.4pt + hair)
  v(0.1cm)
  sql
})

#let two(a, b) = grid(columns: (1fr, 1fr), column-gutter: 1.2cm, a, b)

// Queries two to a row. `notes` is a list of (marker, body) pairs, set as
// footnotes at the foot of the slide; put #super[marker] in the question.
// Footnotes at the foot of a slide: a list of (marker, body) pairs.
#let footnotes(notes) = if notes.len() > 0 {
  place(bottom + left, dy: -0.15cm, block(width: 100%, {
    line(length: 4cm, stroke: 0.4pt + hair)
    v(0.12cm)
    set text(size: 9.5pt, fill: muted)
    set par(leading: 0.45em)
    for (m, body) in notes { [#super(m) #body \ ] }
  }))
}

#let query-slide(title, qs, notes: (), aside: none) = slide(title: title, aside: aside, {
  for (i, row) in qs.chunks(2).enumerate() {
    if i > 0 { v(0.45cm) }
    two(row.at(0), row.at(1, default: []))
  }
  footnotes(notes)
})
