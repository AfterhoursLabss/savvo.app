// The Savvo mark (the rising tick), same geometry as branding/logo/savvo-mark.svg, drawn into every
// <div data-mark="light|white|dark">.
const mark = (top, bottom) =>
  `<svg viewBox="0 0 64 64" width="100%" height="100%" aria-hidden="true"><path d="M6.165 34.928L24.598 43.343 53.578 17.496A26 26 0 0 0 6.165 34.928Z" fill="${top}"/><path d="M7.409 40.443L25.402 48.657 55.804 21.542A26 26 0 1 1 7.409 40.443Z" fill="${bottom}"/></svg>`;
const markColors = { light: ['#A8E6CF', '#17785A'], white: ['#FFFFFF', '#17785A'], dark: ['#1F5A45', '#A8E6CF'] };
window.savvoMark = mark;

const drawMarks = () => {
  for (const e of document.querySelectorAll('[data-mark]')) e.innerHTML = mark(...markColors[e.dataset.mark]);
};
drawMarks();
