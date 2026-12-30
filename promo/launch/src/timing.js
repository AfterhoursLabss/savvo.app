// When everything happens, in beats of the music (120 a minute: a beat is half a second, a bar is 4). The picture
// (shots.js) and the sound (../sound.mjs) both read this, so a hit you see is a hit you hear.
const TIMING = {
  beat: 0.5,
  end: 90,
  /** When each tile of the opening is knocked: the coin hits the first, that one the second, and so on. */
  tiles: [1, 2, 3, 4, 5, 5.5, 6, 6.5, 7, 7.5, 8],
  /** When the giant tile lands. */
  slam: 12,
  tick: 15, reveal: 16, name: 18, line: 20,
  /** When each scene is knocked by the one before it. */
  scenes: { sms: 24, asks: 32, city: 40, notices: 48, recaps: 56, privacy: 60, list: 66, finale: 76 },
  /** Bank messages landing in the list, in beats since that scene began. */
  messages: [2, 4, 6],
  /** Four things it notices, each a bar's half; then the recap cards going over, in beats since that scene began. */
  notices: 2, cards: [0.5, 1, 1.5, 2, 2.5],
  /** "Did you pay?": the two taps, in beats since that scene began. */
  taps: [4, 6],
  /** The six reasons falling, in beats since that scene began, and when the last one lies flat. */
  reasons: [0.25, 0.75, 1.25, 1.75, 2.25, 2.75], flat: 4,
  /** The last chord. */
  chord: 80,
};
if (typeof module !== "undefined") module.exports = TIMING;
