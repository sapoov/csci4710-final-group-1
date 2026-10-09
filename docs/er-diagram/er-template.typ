// erdiagram.typ — small, dependency-free ER diagram library for Typst.
//
//   #import "erdiagram.typ": er-diagram, er-table, er-rel
//
//   #er-diagram(
//     (
//       er-table("author", at: (0, 0), cols: ("author_id pk", "name uq")),
//       er-table("book",   at: (5.2, 0), cols: ("book_id pk", "author_id fk", "title")),
//     ),
//     relations: (er-rel("author.author_id", "book.author_id"),),
//   )
//
// Units: all positions and sizes are in cm. Tables are 4.4 wide by default,
// so a column pitch of ~5.2 leaves room for connectors.

// ---------------------------------------------------------------- theme
#let default-theme = (
  bg: rgb("#F3F1EC"),      // page / background
  card: rgb("#FAF9F5"),    // table body
  ink: rgb("#1B2133"),     // text
  line: rgb("#4F5670"),    // borders and connectors
  muted: rgb("#6B7185"),
  accent: rgb("#B5482A"),  // eyebrow text
  // Header styles. Any table can use any kind by name; entries with a `label`
  // appear in the legend.
  kinds: (
    default: (fill: rgb("#3B5BA5"), text: white, label: "from the export"),
    added: (fill: rgb("#E0894F"), text: rgb("#1B2133"), label: "added by us"),
  ),
  // Column markers. Used in column specs, e.g. "case_number pk fk".
  keymap: (
    pk: (label: "PK", color: rgb("#B5482A"), desc: "primary key"),
    fk: (label: "FK", color: rgb("#2F5FB3"), desc: "foreign key"),
    uq: (label: "UQ", color: rgb("#6B7185"), desc: "unique"),
    drv: (label: "*", color: rgb("#6B7185"), desc: "derived column"),
  ),
)

// ---------------------------------------------------------------- constructors

/// A table.
/// - name: table name (also the id used in relations)
/// - at: (x, y) in cm, or (col: n) to place it in column n. Tables in the same
///   column stack top to bottom in declaration order, `row-gap` apart. Optional
///   extras: `(col: n, dy: cm)` nudges the table down from its stacked position,
///   `(col: n, y: cm)` pins the y position exactly.
/// - kind: header style, a key of `theme.kinds` ("default", "added", ...)
/// - cols: column specs, either "name key key" strings or ("name", "key key") pairs
#let er-table(name, at: (0, 0), kind: "default", cols: ()) = (
  name: name, pos: at, kind: kind, cols: cols,
)

/// A relationship between two endpoints.
/// Endpoints are "table.column" (attaches to that row's edge, side chosen
/// automatically) or "table@side" / "table@side:0.4" with side one of
/// left, right, top, bottom and an optional position along the edge (0 to 1).
/// - kinds: end symbols for (a, b): "one", "one-many" (one or more), "many",
///   "zero-one" (optional), "zero-many" (zero or more)
/// - label: optional text (used for self-references)
/// - bend: where the elbow's middle segment sits, as a fraction of the distance
///   from a to b (default 0.5). Give parallel connectors different values so
///   their vertical runs don't overlap.
/// For left/right edges the fraction after `:` is the height along the edge.
/// For a self-reference (same table on both ends) a is the referenced column
/// (drawn left), b the referencing column (drawn right), above the table.
#let er-rel(a, b, kinds: ("one", "many"), label: none, bend: 0.5) = (
  a: a, b: b, kinds: kinds, label: label, bend: bend,
)

// ---------------------------------------------------------------- internals
#let _parse-col(c) = {
  if type(c) == str {
    let p = c.split(" ").filter(s => s != "")
    (name: p.first(), keys: p.slice(1))
  } else {
    (name: c.at(0), keys: c.at(1, default: "").split(" ").filter(s => s != ""))
  }
}

#let _tname(s) = s.split(regex("[.@]")).first()

#let _kinds-ok = ("one", "1", "many", "n", "*", "one-many", "zero-one", "zero-many")

// End symbols the legend can explain, in display order: (kind, label).
#let _end-labels = (
  ("one", "one"),
  ("one-many", "one or many"),
  ("zero-one", "zero or one"),
  ("zero-many", "zero or many"),
  ("many", "many"),
)
#let _norm-kind(k) = if k == "1" { "one" } else if k in ("n", "*") { "many" } else { k }

// ---------------------------------------------------------------- main
#let er-diagram(
  tables,
  relations: (),
  title: none,
  eyebrow: none,
  legend: none,        // (x, y) in cm to show a legend there, or none
  theme: (:),          // override any key of `default-theme`
  font: ("Andale Mono"),
  size: 9pt,
  table-width: 4.4,
  header-height: 0.75,
  row-height: 0.5,
  gap: 0.8,            // horizontal gap between columns
  row-gap: 1.0,        // vertical gap between tables stacked in a column
  width: auto,         // a length scales the whole diagram to that width
  standalone: false,   // true: emit a page sized to the diagram (for `typst compile`)
  margin: 1.4cm,
) = {
  let th = default-theme + theme
  let tw = table-width
  let hh = header-height
  let rh = row-height
  let st = (paint: th.line, thickness: 0.9pt, cap: "round")

  // --- normalise tables
  let tbls = ()
  let col-bottom = (:)   // column number -> y where its last table ends
  for t in tables {
    let p = t.pos
    let cols = t.cols.map(_parse-col)
    let h = hh + rh * cols.len() + 0.2
    let x = 0
    let y = 0
    if type(p) == dictionary {
      let key = str(p.col)
      x = p.col * (tw + gap)
      let below = col-bottom.at(key, default: none)
      let base = if "y" in p { p.y } else if below == none { 0 } else { below + row-gap }
      y = base + p.at("dy", default: 0)
      col-bottom.insert(key, y + h)
    } else {
      x = p.at(0)
      y = p.at(1)
    }
    tbls.push((name: t.name, kind: t.kind, x: x, y: y, cols: cols))
  }
  let T = (:)
  for t in tbls { T.insert(t.name, t) }
  let get(name) = {
    let t = T.at(name, default: none)
    if t == none { panic("er-diagram: unknown table `" + name + "`") }
    t
  }
  let tbl-h(t) = hh + rh * t.cols.len() + 0.2

  // --- vertical room for title and self-reference loops
  let has-self = relations.any(r => _tname(r.a) == _tname(r.b))
  let head = (if title != none or eyebrow != none { 2.6 } else { 0.0 }) + (if has-self { 0.9 } else { 0.0 })

  // --- legend size
  let kind-labels = th.kinds.pairs().filter(p => p.at(1).at("label", default: none) != none)
  let used-ends = relations.map(r => r.kinds.map(_norm-kind)).flatten()
  let ends = _end-labels.filter(e => e.at(0) in used-ends)
  if ends.len() == 0 { ends = (_end-labels.at(0), _end-labels.last()) }
  let keys-y = 0.6 * ends.len() + 0.7
  let leg-h = keys-y + 0.5 * (th.keymap.len() - 1) + 0.92 + 0.7 * calc.max(kind-labels.len() - 1, 0) + 0.3

  // --- overall extent
  let W = calc.max(..tbls.map(t => t.x + tw))
  let H = calc.max(..tbls.map(t => head + t.y + tbl-h(t)))
  if legend != none {
    W = calc.max(W, legend.at(0) + 4)
    H = calc.max(H, head + legend.at(1) + leg-h)
  }

  // --- drawing primitives (coordinates in cm, origin top-left)
  let ln(a, b) = place(top + left, line(
    start: (a.at(0) * 1cm, a.at(1) * 1cm),
    end: (b.at(0) * 1cm, b.at(1) * 1cm),
    stroke: st))

  let txt(x, y, body) = place(top + left, dx: x * 1cm, dy: (y - 0.2) * 1cm,
    block(height: 0.4cm, align(horizon + left, body)))

  // deg: direction the line runs away from the table (0 right, 180 left, 90 down, -90 up)
  let sym(kind, p, deg) = {
    assert(kind in _kinds-ok, message: "er-rel: unknown end kind `" + repr(kind) + "`")
    let d = (calc.cos(deg * 1deg), calc.sin(deg * 1deg))
    let n = (-d.at(1), d.at(0))
    let pt(k, s) = (p.at(0) + d.at(0) * k + n.at(0) * s, p.at(1) + d.at(1) * k + n.at(1) * s)
    if kind in ("one", "1", "zero-one") {
      ln(pt(0.3, -0.14), pt(0.3, 0.14))
    }
    if kind in ("many", "n", "*", "zero-many", "one-many") {
      ln(pt(0.32, 0), pt(0, 0.16))
      ln(pt(0.32, 0), pt(0, -0.16))
      ln(pt(0.32, 0), pt(0, 0))
    }
    if kind == "one-many" {
      ln(pt(0.5, -0.14), pt(0.5, 0.14))
    }
    if kind in ("zero-one", "zero-many") {
      let c = pt(0.55, 0)
      place(top + left, dx: (c.at(0) - 0.09) * 1cm, dy: (c.at(1) - 0.09) * 1cm,
        circle(radius: 0.09cm, fill: th.card, stroke: st))
    }
  }

  // --- tables
  let key-cell(keys) = {
    let items = keys.map(k => {
      let d = th.keymap.at(k, default: (label: upper(k), color: th.muted))
      text(fill: d.color, d.label)
    })
    [#items.join(h(0.3em))]
  }

  let draw-table(t) = {
    let k = th.kinds.at(t.kind)
    place(top + left, dx: t.x * 1cm, dy: (head + t.y) * 1cm,
      block(
        width: tw * 1cm, height: tbl-h(t) * 1cm,
        fill: th.card, stroke: (paint: th.line, thickness: 0.9pt), radius: 4pt, clip: true, {
          block(width: 100%, height: hh * 1cm, fill: k.fill, inset: (left: 0.2cm),
            align(horizon + left, text(size: 11pt, weight: "bold", fill: k.text, t.name)))
          pad(top: 0.05cm, grid(
            columns: (tw * 1cm - 1.3cm, 1.1cm),
            rows: (rh * 1cm,) * t.cols.len(),
            align: horizon + left,
            inset: (left: 0.2cm),
            ..t.cols.map(c => (c.name, key-cell(c.keys))).flatten()))
        }))
  }

  // --- anchors
  let row-y(t, col) = {
    let i = t.cols.position(c => c.name == col)
    if i == none { panic("er-diagram: no column `" + col + "` in table `" + t.name + "`") }
    head + t.y + hh + 0.05 + rh * (i + 0.5)
  }

  let parse-ep(s) = {
    if "@" in s {
      let parts = s.split("@")
      let rest = parts.at(1).split(":")
      (t: get(parts.at(0)), col: none, side: rest.at(0),
       frac: if rest.len() > 1 { float(rest.at(1)) } else { 0.5 })
    } else {
      let parts = s.split(".")
      (t: get(parts.at(0)), col: parts.at(1), side: auto, frac: 0.5)
    }
  }

  let edge-pt(ep, side) = {
    let t = ep.t
    let mid-y = if ep.col != none { row-y(t, ep.col) } else { head + t.y + ep.frac * tbl-h(t) }
    if side == "right" { (t.x + tw, mid-y) }
    else if side == "left" { (t.x, mid-y) }
    else if side == "top" { (t.x + ep.frac * tw, head + t.y) }
    else { (t.x + ep.frac * tw, head + t.y + tbl-h(t)) }
  }

  let auto-sides(ta, tb) = {
    if ta.x + tw <= tb.x + 0.001 { ("right", "left") }
    else if tb.x + tw <= ta.x + 0.001 { ("left", "right") }
    else if ta.y <= tb.y { ("bottom", "top") }
    else { ("top", "bottom") }
  }

  let ang(side) = (right: 0, left: 180, bottom: 90, top: -90).at(side)
  let horiz(s) = s in ("left", "right")

  // --- relationships
  let draw-rel(r) = {
    let ea = parse-ep(r.a)
    let eb = parse-ep(r.b)
    if ea.t.name == eb.t.name {
      // self-reference loop above the table
      let ty = head + ea.t.y
      let x1 = ea.t.x + 0.27 * tw
      let x2 = ea.t.x + 0.73 * tw
      ln((x1, ty), (x1, ty - 0.5))
      ln((x1, ty - 0.5), (x2, ty - 0.5))
      ln((x2, ty - 0.5), (x2, ty))
      sym(r.kinds.at(0), (x1, ty), -90)
      sym(r.kinds.at(1), (x2, ty), -90)
      if r.label != none { txt(x2 + 0.2, ty - 0.5, r.label) }
    } else {
      let auto-s = auto-sides(ea.t, eb.t)
      let sa = if ea.side == auto { auto-s.at(0) } else { ea.side }
      let sb = if eb.side == auto { auto-s.at(1) } else { eb.side }
      let pa = edge-pt(ea, sa)
      let pb = edge-pt(eb, sb)
      if horiz(sa) and horiz(sb) {
        let facing-r = sa == "right" and sb == "left" and pa.at(0) <= pb.at(0)
        let facing-l = sa == "left" and sb == "right" and pa.at(0) >= pb.at(0)
        let facing = facing-r or facing-l
        let xm = if facing { pa.at(0) + (pb.at(0) - pa.at(0)) * r.bend }
          else if sa == "right" { calc.max(pa.at(0), pb.at(0)) + 0.6 }
          else { calc.min(pa.at(0), pb.at(0)) - 0.6 }
        ln(pa, (xm, pa.at(1)))
        ln((xm, pa.at(1)), (xm, pb.at(1)))
        ln((xm, pb.at(1)), pb)
      } else if horiz(sa) {
        ln(pa, (pb.at(0), pa.at(1)))
        ln((pb.at(0), pa.at(1)), pb)
      } else if horiz(sb) {
        ln(pa, (pa.at(0), pb.at(1)))
        ln((pa.at(0), pb.at(1)), pb)
      } else {
        let ym = pa.at(1) + (pb.at(1) - pa.at(1)) * r.bend
        ln(pa, (pa.at(0), ym))
        ln((pa.at(0), ym), (pb.at(0), ym))
        ln((pb.at(0), ym), pb)
      }
      sym(r.kinds.at(0), pa, ang(sa))
      sym(r.kinds.at(1), pb, ang(sb))
    }
  }

  // --- legend
  let draw-legend() = {
    let lx = legend.at(0)
    let ly = head + legend.at(1)
    txt(lx, ly, text(weight: "bold", fill: th.muted, tracking: 0.1em)[HOW TO READ IT])
    for (i, (k, label)) in ends.enumerate() {
      let yy = ly + 0.6 * (i + 1)
      ln((lx, yy), (lx + 1.1, yy)); sym(k, (lx + 1.1, yy), 180); txt(lx + 1.5, yy, label)
    }
    for (i, (k, d)) in th.keymap.pairs().enumerate() {
      txt(lx, ly + keys-y + 0.5 * i, [#text(fill: d.color)[#d.label] #d.desc])
    }
    let y0 = ly + keys-y + 0.5 * (th.keymap.len() - 1) + 0.92
    for (i, (k, d)) in kind-labels.enumerate() {
      place(top + left, dx: lx * 1cm, dy: (y0 + 0.7 * i - 0.22) * 1cm,
        rect(width: 0.45cm, height: 0.45cm, radius: 2pt, fill: d.fill))
      txt(lx + 0.65, y0 + 0.7 * i, d.label)
    }
  }

  // --- assemble
  let body = block(width: W * 1cm, height: H * 1cm, {
    if eyebrow != none {
      txt(0, 0.2, text(size: 12pt, weight: "bold", fill: th.accent, tracking: 0.08em, eyebrow))
    }
    if title != none {
      txt(0, 1.3, text(size: 30pt, weight: "bold", title))
    }
    for t in tbls { draw-table(t) }
    for r in relations { draw-rel(r) }
    if legend != none { draw-legend() }
  })

  let scaled = if width == auto { body } else {
    scale(width / (W * 1cm) * 100%, reflow: true, body)
  }

  let styled = {
    set text(font: font, size: size, fill: th.ink)
    set block(spacing: 0pt)
    scaled
  }

  if standalone {
    page(width: auto, height: auto, margin: margin, fill: th.bg, styled)
  } else {
    block(fill: th.bg, inset: 1.2cm, radius: 4pt, styled)
  }
}
