# Launch film

A 45 second upright video for Reels, Shorts, LinkedIn and X. A ₹20 chai knocks over a samosa, that knocks over an auto,
and it ends in a ₹28,997 month. Then every reason for Savvo knocks over the next one.

Everything is drawn in code, in the app's own colours, fonts and flat city. The skyline is the one on the app's Home
screen, building for building, so the camera can pull back from it into the real app.

| File | What it does |
| --- | --- |
| `src/timing.js` | When everything happens, in beats. The picture and the sound both read it |
| `src/shots.js` | The scenes |
| `src/art.js` | The drawing kit: colours, words, city, dominoes, logo |
| `src/film.html` | Shows any moment: `?t=12.5` one frame, `?sheet=0,8,16&cols=3` a storyboard (times in beats) |
| `sound.mjs` | Cuts the music to the picture and makes the clacks and thuds |
| `render.mjs` | Renders it all |

## Render it

It needs Google Chrome, ffmpeg and Node 20 or later. Download the music first (9 MB, not kept in this repo):

```sh
cd promo/launch
curl -Lo music/Inspired.mp3 --create-dirs https://incompetech.com/music/royalty-free/mp3-royaltyfree/Inspired.mp3
node render.mjs music/Inspired.mp3 out
```

That makes four files: 9:16 and 4:5, each ending in "Coming soon on Google Play" or "Get it on Google Play".

To look at it while changing something, serve the repo (`python3 -m http.server 3160` in its root) and open
`http://localhost:3160/promo/launch/src/film.html?sheet=0,8,16,24,32,40&cols=6`.

## Music

"Inspired" by Kevin MacLeod (incompetech.com), licensed under
[Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/). It's free to use, but **the credit has to
stay**: it's on the last frame, and should go in the caption too.

The track is cut: 1:12 to 1:50, then 4:30 to the end. The other sounds are made by `sound.mjs` and need no credit.

## Keep it true

- Payments, names and bank messages are made up. The month's total is the one in the store screenshots.
- Only claim what the app does. It says "Savvo asks" about payments with no SMS, because it can't log those by itself.
- Words and pictures that matter stay between y 260 and 1590, or the 4:5 version cuts them off.
