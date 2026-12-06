// Injects the Savvo Home screen mockup into every <div class="phone" data-w data-h>.
// The Savvo mark (the rising tick), same geometry as branding/logo/savvo-mark.svg.
const mark = (top, bottom) =>
  `<svg viewBox="0 0 64 64" width="100%" height="100%" aria-hidden="true"><path d="M6.165 34.928L24.598 43.343 53.578 17.496A26 26 0 0 0 6.165 34.928Z" fill="${top}"/><path d="M7.409 40.443L25.402 48.657 55.804 21.542A26 26 0 1 1 7.409 40.443Z" fill="${bottom}"/></svg>`;
const markColors = { light: ['#A8E6CF', '#17785A'], white: ['#FFFFFF', '#17785A'], dark: ['#1F5A45', '#A8E6CF'] };
window.savvoMark = mark;

const icon = {
  cart: '<path d="M3 4h2l2 11h10l2-8H6" fill="none" stroke="#1C1C1E" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/><circle cx="9" cy="19" r="1.5" fill="#1C1C1E"/><circle cx="16" cy="19" r="1.5" fill="#1C1C1E"/>',
  car: '<path d="M4 16l2-6h12l2 6M4 16h16v3H4zM7 19v2M17 19v2" fill="none" stroke="#1C1C1E" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
  bill: '<path d="M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6" fill="none" stroke="#1C1C1E" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
  bag: '<path d="M5 8h14l-1 13H6zM9 8V6a3 3 0 0 1 6 0v2" fill="none" stroke="#1C1C1E" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
  home: '<path d="M4 11l8-7 8 7v9h-5v-6H9v6H4z" fill="currentColor"/>',
  list: '<path d="M8 6h12M8 12h12M8 18h12" stroke="currentColor" stroke-width="2" stroke-linecap="round"/><circle cx="4" cy="6" r="1.3" fill="currentColor"/><circle cx="4" cy="12" r="1.3" fill="currentColor"/><circle cx="4" cy="18" r="1.3" fill="currentColor"/>',
  chart: '<path d="M5 20V12M12 20V5M19 20v-9" stroke="currentColor" stroke-width="3" stroke-linecap="round"/>',
  gear: '<circle cx="12" cy="12" r="3.2" fill="none" stroke="currentColor" stroke-width="2"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>',
};
const svg = (p, s = 18) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" aria-hidden="true">${p}</svg>`;
const row = (bg, ic, name, sub, amt) =>
  `<div class="row"><div class="tile" style="background:${bg}">${svg(icon[ic])}</div><div style="flex:1"><div style="font-size:15px">${name}</div><div class="muted" style="font-size:12px">${sub}</div></div><div class="amt">${amt}</div></div>`;

// Mirrors the current Home screen: summary card, review chip, scrubbable
// week chart, latest payments and the floating liquid-glass tab bar.
const bars = [
  ['M', 18], ['T', 30], ['W', 8], ['T', 52], ['F', 100], ['S', 78], ['S', 46, true],
];
const week = () => `
  <div class="week">
    <div class="wk-head"><div><div class="muted" style="font-size:11px">Today</div><div style="font-size:19px;font-weight:700">₹850</div></div>
      <div style="text-align:right"><div class="muted" style="font-size:11px">Last 7 days</div><div style="font-size:13px;font-weight:600;color:#6C6C70">₹5,677</div></div></div>
    <div class="wk-bars">${bars.map(([d, h, on]) => `
      <div class="wk-col"><div class="wk-bar${on ? ' on' : ''}" style="height:${Math.max(h, 6)}%"></div>
      <div class="wk-d${on ? ' on' : ''}">${d}</div></div>`).join('')}</div>
  </div>`;

const screen = () => `
<div class="screen"><div class="island"></div>
  <div class="nav"><div class="lt">Good evening</div><div class="mini-mark">${mark(...markColors.light)}</div></div>
  <div class="card">
    <div style="flex:1"><div class="muted" style="font-size:12px">Spent in November</div><div class="hero">₹18,240</div><div class="muted" style="font-size:11px">₹11,760 left of ₹30,000</div></div>
    <svg width="60" height="60" viewBox="0 0 64 64" aria-hidden="true"><circle cx="32" cy="32" r="27" fill="none" stroke="#E5E5EA" stroke-width="7"/><circle cx="32" cy="32" r="27" fill="none" stroke="#34C759" stroke-width="7" stroke-linecap="round" stroke-dasharray="103 170" transform="rotate(-90 32 32)"/><text x="32" y="36" text-anchor="middle" font-size="12" font-weight="700" fill="#1C1C1E">61%</text></svg>
  </div>
  <span class="chip">✦ 2 need review ›</span>
  ${week()}
  <div class="sec">Latest</div>
  <div class="list">
    ${row('#FFD6BA','cart','Swiggy','Food · 1:10 PM','₹250')}
    ${row('#BFE3FF','car','Uber','Travel · 9:42 AM','₹189')}
    ${row('#FFF1B8','bill','Airtel','Bills · Yesterday','₹399')}
    ${row('#CDB4F6','bag','Myntra','Shopping · Yesterday','₹1,299')}
  </div>
  <div class="glassbar">
    <div class="tab on">${svg(icon.home,20)}Home</div>
    <div class="tab">${svg(icon.list,20)}Activity</div>
    <div class="tab center"><div class="plus">+</div></div>
    <div class="tab">${svg(icon.chart,20)}Insights</div>
    <div class="tab">${svg(icon.gear,20)}Settings</div>
  </div>
</div>`;

document.querySelectorAll('.phone').forEach((el) => {
  el.style.width = el.dataset.w + 'px';
  el.style.height = el.dataset.h + 'px';
  el.innerHTML = screen();
});
document.querySelectorAll('[data-mark]').forEach((el) => {
  el.innerHTML = mark(...(markColors[el.dataset.mark] || markColors.light));
});
