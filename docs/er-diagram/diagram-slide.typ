// diagram-slide.typ — diagram.typ laid out for a 16:9 slide.
// Same tables and relations; the legend moves to the right of the tables
// (instead of below), and rows and text are a little larger, so the diagram
// is about as wide as the slide is.
//
//   typst compile docs/er-diagram/diagram-slide.typ

#import "er-template-tufte.typ": er-diagram, er-table, er-rel

#let theme = (
  bg: rgb("#faf4ed"),
  kinds: (
    default: (fill: rgb("#56949f"), text: white, label: "from the Kaggle export"),
    app: (fill: rgb("#d7827e"), text: white, label: "added by us"),
  ),
  keymap: (
    pk: (label: "PK", color: rgb("#b4637a"), desc: "primary key"),
    fk: (label: "FK", color: rgb("#286983"), desc: "foreign key"),
    uq: (label: "UQ", color: rgb("#ea9d34"), desc: "unique"),
    drv: (label: " *", color: rgb("#907aa9"), desc: "derived")
  ),
)

// A table on the left sits one row below its partner on the right, so the
// key it is joined on (its row 0) lines up with the partner's FK (row 1)
// and the connector runs straight across.
//
// Table numbers follow the README schema order; the slides tag each query
// with the numbers of the tables it reads.
#let rh = 0.58
#let track-genre-y = 3.9
#let play-y = 7.1

#er-diagram(
  standalone: true,
  theme: theme,
  size: 11pt,
  table-width: 5.0,
  header-height: 0.8,
  row-height: rh,
  gap: 1.2,
  margin: 0.8cm,
  eyebrow: "ER DIAGRAM",
  title: "Music Recommendation Database",
  legend: (24.4, 0.5),
  (

    // kaggle stuff

    er-table("artist", num: 3, at: (col: 0, y: rh),
      cols: ("artist_id pk", "artist_name")),
    er-table("track_artist", num: 4, at: (col: 1, y: 0),
      cols: ("track_id pk fk", "artist_id pk fk", "position")),
    er-table("track", num: 1, at: (col: 2, y: 0),
      cols: ("track_id pk", "track_name", "album_id fk", "duration_ms", "explicit", "popularity")),
    er-table("track_features", num: 2, at: (col: 3, y: 0),
      cols: ("track_id pk fk", "danceability", "energy", "key", "mode", "loudness",
             "speechiness", "acousticness", "instrumentalness", "liveness",
             "valence", "tempo", "time_signature", "mood drv", "is_instrumental drv")),

    er-table("genre", num: 6, at: (col: 0, y: track-genre-y + rh),
      cols: ("genre_id pk", "genre_name uq")),
    er-table("track_genre", num: 7, at: (col: 1, y: track-genre-y),
      cols: ("track_id pk fk", "genre_id pk fk")),

    er-table("album", num: 5, at: (col: 2),
      cols: ("album_id pk", "album_name")),

    // added by us stuff..

    er-table("play", num: 9, at: (col: 1, y: play-y), kind: "app",
      cols: ("play_id pk", "user_id fk", "track_id fk", "played_at", "ms_played", "completion_ratio drv")),
    er-table("user", num: 8, at: (col: 0, y: play-y + rh), kind: "app",
      cols: ("user_id pk", "created_at")),
  ),
  relations: (
    er-rel("artist.artist_id", "track_artist.artist_id", kinds: ("one", "many")),
    er-rel("track.track_id", "track_artist.track_id", kinds: ("one", "many")),
    er-rel("track.track_id", "track_features.track_id", kinds: ("one", "one")),
    er-rel("genre.genre_id", "track_genre.genre_id", kinds: ("one", "many")),
    er-rel("track.track_id", "track_genre.track_id", kinds: ("one", "many")),
    er-rel("track.track_id", "play.track_id", kinds: ("one", "zero-many")),
    er-rel("user.user_id", "play.user_id", kinds: ("one", "zero-many")),
    er-rel("album.album_id", "track.album_id", kinds: ("one", "one")),
  ),
)


