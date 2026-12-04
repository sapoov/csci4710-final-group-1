// slides.typ — project presentation. Styles and slide helpers live in
// slide-template-tufte.typ.
//
// Compile from the repository root (the ER diagram lives in a sibling folder,
// so the root has to be `docs`):
//
//   typst compile --root docs docs/presentation/slides.typ

#import "slide-template-tufte.typ": *

// The accent colours match the table kinds in docs/er-diagram/diagram.typ.
#let kaggle = rgb("#56949f")   // tables from the Kaggle export
#let ours = rgb("#d7827e")     // tables added by us

// Table numbers, in the order the README lists the schema. Queries name the
// tables they read and get "TB 1, 3, 4" from this list.
#let table-names = ("track", "track_features", "artist", "track_artist",
  "album", "genre", "track_genre", "user", "play")
#let tnum(name) = {
  let i = table-names.position(t => t == name)
  assert(i != none, message: "unknown table `" + name + "`")
  i + 1
}
#let tb(..names) = [TB #names.pos().map(tnum).sorted().map(str).join(", ")]
// A table name with its number, for the schema slide.
#let tn(name) = [#text(fill: muted, size: 0.8em, str(tnum(name)))#h(0.25em)#tbl(name)]
// The key shown on each query slide.
#let table-key = table-names.enumerate().map(((i, t)) =>
  [#str(i + 1)#h(0.2em)#tbl(t)]).join(h(0.6em))

#show: tufte-slides.with(
  title: "Music Recommendation Database",
  author: "CSCI 4710 Group 1",
  running-head: [music recommendation database],
)

// ---------------------------------------------------------------- 1. title
#title-slide(
  eyebrow: "CSCI 4710 · Final project · Group 1",
  [Music Recommendation Database],
  subtitle: [
    Database design and implementation for a music streaming and
    audio features analysis platform.
  ],
)

// ---------------------------------------------------------------- 2. the idea
#slide(
  title: [CSV to database],
  margin: [
    #note(1)[Maharshi Pandya. _Spotify Tracks Dataset_. Kaggle.
    doi:10.34740/KAGGLE/DSV/4372070]

    #v(0.4cm)
    Audio features are Spotify's own scores, mostly on a 0–1 scale:
    danceability, energy, valence (happiness), acousticness, speechiness,
    instrumentalness, liveness. Tempo is in BPM, loudness in dB.
  ],
)[
  We start from a Kaggle export of Spotify tracks spanning
  *114 genres*, roughly 114,000 rows.#super[1]
  Every row repeats its artist, album and genre, so the same facts appear
  over and over.

  We split it into a normalized #link("https://www.sqlite.org/")[SQLite]
  database that supports recommendation queries over audio features ---
  danceability, energy, valence, tempo --- and over a simulated listening
  history.

  #v(0.4cm)
  #grid(
    columns: (auto, 1fr), column-gutter: 0.6cm, row-gutter: 0.35cm,
    text(fill: muted)[in], [`data/dataset.csv` --- raw Kaggle export],
    text(fill: muted)[build], [`notebook.ipynb` --- clean, create schema, load, simulate, query],
    text(fill: muted)[out], [`data/spotify.db` --- the SQLite database],
  )
]

// ---------------------------------------------------------------- 3. ER diagram
#figure-slide(
  image("../er-diagram/diagram-slide.pdf", width: 100%, height: 100%, fit: "contain"))

// ---------------------------------------------------------------- 4. schema
// Row counts, with a thin bar for scale (all bars share one axis).
#let counts = (
  ("track / track_features", 89740, kaggle),
  ("album", 46589, kaggle),
  ("artist", 29858, kaggle),
  ("genre", 114, kaggle),
  ("play", 79743, ours),
  ("user", 1000, ours),
)
#let max-count = 89740

#slide(
  title: [Tables],
  margin: [
    The Kaggle export has no users or plays. #text(fill: ours)[`user`] and
    #text(fill: ours)[`play`] are ours, generated so the database has a
    listening history to recommend from.

    #v(0.4cm)
    Bars share one axis: the 114 genres are barely a mark next to
    about 90k tracks.
  ],
)[
  #text(fill: kaggle)[From the Kaggle export]
  #v(-0.2cm)
  - #tn("track"), #tn("track_features") --- one-to-one; features include
    derived #tbl("mood") and #tbl("is_instrumental")
  - #tn("artist"), #tn("track_artist") --- many-to-many, ordered by #tbl("position")
  - #tn("album")
  - #tn("genre"), #tn("track_genre") --- many-to-many

  #text(fill: ours)[Added by us]
  #v(-0.2cm)
  - #tn("user"), #tn("play") --- listening events, with derived #tbl("completion_ratio")

  #v(0.3cm)
  #set text(size: 11pt)
  #grid(
    columns: (5.2cm, 1.7cm, 1fr), column-gutter: 0.3cm, row-gutter: 0.22cm,
    align: (left, right, left + horizon),
    ..counts.map(((name, n, c)) => (
      tbl(name),
      text(number-width: "tabular", {
        let s = str(n)
        if n >= 1000 { s.slice(0, s.len() - 3) + "," + s.slice(s.len() - 3) } else { s }
      }),
      box(width: 100%, line(length: calc.max(n / max-count, 0.004) * 100%, stroke: 3pt + c)),
    )).flatten(),
  )
]

// ---------------------------------------------------------------- 5. cleaning
#slide(
  title: [What we cleaned, and what we kept],
  margin: [
    Keeping one row per track (by highest popularity) is what lets
    #tbl("track_id") be a primary key; the genres it lost are not lost,
    they move to #tbl("track_genre").
  ],
)[
  *Dropped:* rows missing artist, album or track name.

  *Deduplicated:* a track listed under several genres is kept once ---
  its highest-popularity row --- and linked to each genre through
  #tbl("track_genre").

  *Kept apart on purpose:* the same song on different compilation albums
  has different #tbl("track_id")s, so these stay separate tracks.

  *Derived:* #tbl("is_instrumental") is #tbl("instrumentalness > 0.5")\;
  #tbl("mood") splits valence and energy at 0.5.
]

// ---------------------------------------------------------------- 7. synthetic
#slide(
  title: [A simulated listening history],
  margin: [
    The generating code was AI-generated. A fixed seed makes every run of
    the notebook produce the same users and plays.
  ],
)[
  We use a small python script to generate 

  #v(0.2cm)
  #grid(
    columns: (auto, 1fr), column-gutter: 0.8cm, row-gutter: 0.45cm,
    text(size: 26pt)[1,000], [users, each with their own *genre tastes*],
    text(size: 26pt)[79,743], [plays, choosing tracks *weighted by popularity*,
      at *evening-heavy* times of day],
    text(size: 26pt)[4710], [the random seed],
  )

  #v(0.3cm)
  Each play records #tbl("ms_played")\; #tbl("completion_ratio") derives
  how much of the track was heard.
]

// ---------------------------------------------------------------- query chart
// Table usage follows the TB annotations in CSCI4710 Final Project.pdf.
// Names are mapped to this presentation's table order, not the PDF's numbering.
#let query-chart-rows = (
  ("track",), // Q1
  ("track", "track_artist", "artist"), // Q2
  ("track", "track_genre", "genre"), // Q3
  ("track", "album"), // Q4
  ("track", "track_features"), // Q5
  ("track", "track_features", "track_genre", "genre"), // Q6
  ("track",), // Q7
  ("track", "track_genre", "genre", "user", "play"), // Q8
  ("track", "track_genre", "genre", "track_artist", "artist"), // Q9
  ("track", "play"), // Q10
  ("track", "track_features"), // Q11
  ("track", "track_genre", "genre"), // Q12
  ("track", "track_artist", "artist", "album"), // Q13
  ("track", "track_features", "user", "play"), // Q14
  ("track", "track_artist", "artist"), // Q15: actual SQL lookup
 )

#slide(title: [Query Chart \#1], {
  set text(size: 9pt)
  let headers = table-names.map(name => text(size: 8pt, fill: muted, tbl(name)))
  table(
    columns: (1fr, ..table-names.map(_ => 1fr)),
    rows: 12pt,
    align: center + horizon,
    inset: (x: 2pt, y: 1pt),
    stroke: none,
    table.header(text(fill: muted)[Query], ..headers),
    table.hline(stroke: 0.5pt + muted),
    ..query-chart-rows.enumerate().map(((i, names)) => (
      [Q#str(i + 1)],
      ..table-names.map(name => if name in names {
        box(width: 6pt, height: 6pt, radius: 1pt,
          fill: if name in ("user", "play") { ours } else { kaggle })
      } else { [] }),
      table.hline(stroke: if i == 9 or i == 14 { 0.5pt + muted } else { 0.3pt + hair }),
    )).flatten(),
  )
  v(0.12cm)
  text(size: 9pt, fill: muted)[Filled cells indicate tables listed in the project PDF, with Q15 updated to its actual SQL lookup.
    Q1–10: static queries; Q11–15: dynamic queries.]
})

// ---------------------------------------------------------------- query chart, variant 2
// The same query-to-table relationships, grouped by table.
#slide(title: [Query Chart \#2], {
  set text(size: 11pt)
  table(
    columns: (1.6fr, 5fr),
    rows: 20pt,
    align: (left + horizon, left + horizon),
    inset: (x: 8pt, y: 2pt),
    stroke: none,
    table.header(text(fill: muted)[Table], text(fill: muted)[Queries using the table]),
    table.hline(stroke: 0.5pt + muted),
    ..table-names.map(name => {
      let c = if name in ("user", "play") { ours } else { kaggle }
      let queries = query-chart-rows.enumerate().filter(((i, names)) => name in names)
      (
        text(fill: c, tbl(name)),
        queries.map(((i, names)) => [Q#str(i + 1)]).join([, ]),
        table.hline(stroke: if name in ("track_genre", "play") { 0.5pt + muted } else { 0.3pt + hair }),
      )
    }).flatten(),
  )
  v(0.12cm)
  text(size: 9pt, fill: muted)[Same table usage as Query Chart \#1, grouped by table.
    Q1–10: static queries; Q11–15: dynamic queries.]
})

// ---------------------------------------------------------------- 8–10. queries
// Queries in order, four to a slide. A query with a comment gets a
// superscript; the comment is set as a footnote at the foot of its slide.
// Each query is tagged with the tables it reads; the key is on the title line.

#query-slide([Queries 1–4], aside: table-key, (
  query(1, [Top 10 most popular tracks across all genres.],
```sql
SELECT track_name FROM track
ORDER BY popularity DESC
LIMIT 10
```, tables: tb("track")),
  query(2, [The 5 artists with the highest average track popularity.],
```sql
SELECT artist_name, AVG(popularity) as avg_popularity
FROM artist
JOIN track_artist ON artist.artist_id = track_artist.artist_id
JOIN track ON track_artist.track_id = track.track_id
GROUP BY artist_name
ORDER BY avg_popularity DESC
LIMIT 5
```, tables: tb("artist", "track_artist", "track")),
  query(3, [Average song duration, in minutes, for each genre.],
```sql
SELECT genre_name, AVG(duration_ms / 60000) as dur_min
FROM genre
JOIN track_genre ON genre.genre_id = track_genre.genre_id
JOIN track ON track_genre.track_id = track.track_id
GROUP BY genre_name
ORDER BY dur_min DESC
```, tables: tb("genre", "track_genre", "track")),
  query(4, [Albums containing more than 10 tracks.],
```sql
SELECT album.album_name, COUNT(track.track_id) as track_count
FROM album
JOIN track ON album.album_id = track.album_id
GROUP BY album.album_name
HAVING track_count > 10
ORDER BY track_count DESC
```, tables: tb("album", "track")),
))

#query-slide([Queries 5–8], aside: table-key, (
  query(5, [The 5 most danceable tracks with energy above 0.8.#super[2]],
```sql
SELECT DISTINCT track_name, danceability, energy
FROM track
JOIN track_features ON track.track_id = track_features.track_id
WHERE energy > 0.8
ORDER BY danceability DESC
LIMIT 5
```, tables: tb("track", "track_features")),
  query(6, [The genre with the highest average valence (happiness).],
```sql
SELECT genre_name, AVG(valence) AS avg_happiness
FROM genre
JOIN track_genre ON track_genre.genre_id = genre.genre_id
JOIN track ON track_genre.track_id = track.track_id
JOIN track_features ON track_features.track_id = track.track_id
GROUP BY track_genre.genre_id
ORDER BY avg_happiness DESC
LIMIT 5
```, tables: tb("genre", "track_genre", "track", "track_features")),
  query(7, [The 5 longest tracks in the database.],
```sql
SELECT track_name, duration_ms
FROM track
ORDER BY duration_ms DESC
LIMIT 5
```, tables: tb("track")),
  query(8, [The genres users listen to most.],
```sql
SELECT genre_name, COUNT(*) as play_count
FROM play
JOIN track_genre ON play.track_id = track_genre.track_id
JOIN genre ON genre.genre_id = track_genre.genre_id
GROUP BY genre_name
ORDER BY play_count DESC
LIMIT 5
```, tables: tb("play", "track_genre", "genre")),
), notes: (
  ("2", [The same track on different compilation albums has different
    #tbl("track_id")s. We leave these in on purpose: they tell a
    recommender which albums a track appears on.]),
))

#query-slide([Queries 9–11], aside: table-key, (
  query(9, [Artists with tracks in more than 3 distinct genres.],
```sql
SELECT artist_name, COUNT(DISTINCT genre_id) as GENRE_COUNT
FROM artist
JOIN track_artist ON track_artist.artist_id = artist.artist_id
JOIN track_genre ON track_genre.track_id = track_artist.track_id
GROUP BY artist_name
HAVING GENRE_COUNT > 3
ORDER BY GENRE_COUNT DESC
```, tables: tb("artist", "track_artist", "track_genre")),
  query(10, [The songs most prevalent in user plays.],
```sql
SELECT track.track_name, COUNT(play.play_id) AS play_count
FROM play
JOIN track ON play.track_id = track.track_id
GROUP BY track.track_id
ORDER BY play_count DESC
LIMIT 10
```, tables: tb("play", "track")),
  query(11, [Tracks whose tempo falls in a user-specified range.#super[3]],
```sql
SELECT DISTINCT track_name, tempo
FROM track
JOIN track_features ON track.track_id = track_features.track_id
WHERE tempo BETWEEN :min AND :max
```, tables: tb("track", "track_features")),
), notes: (
  ("3", [#tbl(":min") and #tbl(":max") are tempo bounds in BPM, bound as
    query parameters; the notebook uses 120 to 130.]),
))

// ---------------------------------------------------------------- 11. Q12–13
// Q12–14 are in the notebook only, not the README.
#query-slide([Queries 12–13], aside: table-key, (
  query(12, [The 10 songs a user-specified user played most recently.#super[4]],
```sql
SELECT track.track_name, play.played_at
FROM play
JOIN track ON play.track_id = track.track_id
WHERE play.user_id = :user_id
ORDER BY play.played_at DESC
LIMIT 10
```, tables: tb("play", "track")),
  query(13, [All tracks, with their albums, by a user-specified artist.#super[5]],
```sql
SELECT DISTINCT track.track_name, album.album_name,
                artist.artist_name
FROM track
JOIN track_artist ON track.track_id = track_artist.track_id
JOIN artist ON track_artist.artist_id = artist.artist_id
JOIN album ON track.album_id = album.album_id
WHERE artist.artist_name LIKE :artist_name
ORDER BY album.album_name, track.track_name
```, tables: tb("track", "track_artist", "artist", "album")),
), notes: (
  ("4", [#tbl(":user_id") is a query parameter; the notebook uses user 1.]),
  ("5", [The notebook binds #tbl(":artist_name") as #tbl("%Coldplay%"), so
    #tbl("LIKE") matches any artist name containing it: 16 tracks. The same
    song shows up once per compilation album it appears on.]),
))

// ---------------------------------------------------------------- 12. Q14
// The recommendation query gets a slide of its own: the SQL is set in two
// columns, each part labelled with what it does, next to its result.
#let step(n, body) = text(size: 10.5pt, fill: muted, style: "italic")[#n. #body]

#slide(title: [Query 14: recommendation], aside: table-key, {
  set text(size: 15pt)
  show raw.where(block: true): set text(size: 8pt)
  query(14, [Tracks a user would like, based on the energy, danceability,
    valence and popularity of their recent plays.#super[6]],
    tables: tb("play", "track", "track_features"),
    grid(
      columns: (1fr, 1fr), column-gutter: 1.2cm, row-gutter: 0.25cm,
      {
        step(1)[Their last 50 plays, weighted by recency]
        v(0.1cm)
```sql
WITH recent AS (
  SELECT p.track_id,
    1.0 / (1 + julianday((SELECT MAX(played_at)
                          FROM play WHERE user_id = :user_id))
             - julianday(p.played_at)) AS w
  FROM play p
  WHERE p.user_id = :user_id
  ORDER BY p.played_at DESC
  LIMIT 50
),
```
        v(0.2cm)
        step(2)[Their taste: weighted average of each feature]
        v(0.1cm)
```sql
profile AS (
  SELECT SUM(r.w * f.danceability)       / SUM(r.w) AS dance,
         SUM(r.w * f.energy)             / SUM(r.w) AS energy,
         SUM(r.w * f.valence)            / SUM(r.w) AS valence,
         SUM(r.w * t.popularity / 100.0) / SUM(r.w) AS pop
  FROM recent r
  JOIN track t          ON t.track_id = r.track_id
  JOIN track_features f ON f.track_id = r.track_id
)
```
      },
      {
        step(3)[Score every unplayed track by closeness to that taste]
        v(0.1cm)
```sql
SELECT t.track_name,
  ROUND(1 - (ABS(f.danceability - p.dance)
           + ABS(f.energy       - p.energy)
           + ABS(f.valence      - p.valence)
           + ABS(t.popularity / 100.0 - p.pop)) / 4, 4) AS score
FROM track t
JOIN track_features f ON f.track_id = t.track_id
JOIN profile p
WHERE t.track_id NOT IN
  (SELECT track_id FROM play WHERE user_id = :user_id)
ORDER BY score DESC
LIMIT 10;
```
        v(0.35cm)
        text(size: 10.5pt, fill: muted, style: "italic")[Result: top 5 for user 1, from the notebook]
        v(0.1cm)
        set text(size: 11pt)
        grid(
          columns: (1fr, auto), row-gutter: 0.18cm,
          align: (left, right),
          ..(
            ("Zezé Da Recaída - Ao Vivo", "0.9926"),
            ("Don’t Tell Me", "0.9907"),
            ("Ramblin' Man", "0.9898"),
            ("RudeBoy - Remix", "0.9898"),
            ("Golden (feat. Blondfire)", "0.9882"),
          ).map(((name, s)) => (name, text(number-width: "tabular", s))).flatten(),
        )
      },
    ),
  )
  footnotes((
    ("6", [Weight #tbl("w") is 1 / (1 + days before the user's latest play):
      the latest play counts 1, a play 19 days earlier about 0.05. The taste
      profile leans heavily on the last few plays.]),
  ))
})

// ---------------------------------------------------------------- 13. Q15
#slide(title: [Query 15: song recommendation], aside: table-key, {
  set text(size: 15pt)
  query(15, [Recommend similar songs from a selected track or a list of recently played songs.],
    tables: tb("track", "track_artist", "artist"),
    grid(
      columns: (1fr, 1.15fr), column-gutter: 0.9cm,
      {
        set text(size: 12pt)
        set par(leading: 0.42em)
        step(1)[Represent each song numerically]
        v(0.08cm)
        [Use 12 features, including tempo, energy, danceability, duration and popularity. Standardize them so large numerical scales do not dominate.]
        v(0.23cm)
        step(2)[Build a musical profile]
        v(0.08cm)
        [For one song, use its standardized features. For multiple songs, average their features with larger weights for more recent songs (1, 2, 3, …).]
        v(0.23cm)
        step(3)[Find the nearest songs]
        v(0.08cm)
        [Compare the profile to every song using cosine distance. Return the closest matches, excluding the input songs.]
        v(0.23cm)
        step(4)[Retrieve the database records]
        v(0.08cm)
        [SQL joins #tbl("track"), #tbl("track_artist") and #tbl("artist"), matching song title and artist without regard to case.]
      },
      {
        text(size: 10.5pt, fill: muted, style: "italic")[Example: “Hey Jude” — 10 requested recommendations]
        v(0.15cm)
        set text(size: 10pt)
        table(
          columns: (auto, 1.65fr, 1fr),
          align: (right, left, left),
          inset: (x: 3pt, y: 3pt), stroke: none,
          table.header(text(fill: muted)[\#], text(fill: muted)[Track], text(fill: muted)[Artist]),
          table.hline(stroke: 0.5pt + muted),
          ..(
            ("The Blessing", "Kari Jobe"),
            ("Do I Have To Say The Words?", "Bryan Adams"),
            ("Cemetery Gates", "Pantera"),
            ("I Believe - Live", "Bethel Music"),
            ("No Longer Slaves (Spontaneous) - Live", "Bethel Music"),
            ("Our Father", "Bethel Music"),
            ("Touch Of Heaven - Live", "Hillsong Worship"),
            ("Child in Time - 1995 Remaster", "Deep Purple"),
            ("Aqualung", "Jethro Tull"),
            ("Don't Know What You Got (Till It's Gone)", "Cinderella"),
          ).enumerate().map(((i, (name, artist))) => (
            str(i + 1), name, artist, table.hline(stroke: 0.3pt + hair),
          )).flatten(),
        )
        v(0.1cm)
        text(size: 9pt, fill: muted)[Actual notebook output; track and artist columns shown. The SQL result also includes track IDs, album IDs, duration, explicit status and popularity.]
      },
    ),
  )
})

// ---------------------------------------------------------------- 14. data citations
#slide(
  title: [Data citations],
  margin: [
    Tables 1–7 are built entirely from the Kaggle export; tables 8 and 9
    are generated. No real listening data is used anywhere in the project.
  ],
)[
  #let src(body, note) = [#body #v(0.1cm) #text(size: 11pt, fill: muted, note)]
  #grid(
    columns: (1.2em, 1fr), row-gutter: 0.6cm,
    text(fill: muted)[1.],
    src[
      Maharshi Pandya. (n.d.). _Spotify Tracks Dataset_ \[Data set\]. Kaggle.
      #link("https://doi.org/10.34740/KAGGLE/DSV/4372070")[doi.org/10.34740/KAGGLE/DSV/4372070]
    ][
      Source of every track, artist, album, genre and audio feature:
      #tn("track") through #tn("track_genre"). Raw export at
      #tbl("data/dataset.csv").
    ]
  )
]
