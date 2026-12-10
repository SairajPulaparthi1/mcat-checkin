// Shared art for the moon + medicine theme.
let _moonId = 0;

// A moon lit by `pct` (0 = new moon, 1 = full). `cross` adds the little medical star.
window.moonSVG = function (pct = 1, cls = "", cross = false) {
  const id = "m" + (++_moonId);
  const shadowX = 50 - 100 * Math.max(0, Math.min(1, pct)); // dark disc slides off as pct grows
  return `<svg class="${cls}" viewBox="0 0 100 100" aria-hidden="true">
    <defs>
      <radialGradient id="${id}g" cx="38%" cy="35%" r="70%">
        <stop offset="0" stop-color="#fffdf3"/><stop offset=".6" stop-color="#f3edd7"/><stop offset="1" stop-color="#cfc39a"/>
      </radialGradient>
      <clipPath id="${id}c"><circle cx="50" cy="50" r="40"/></clipPath>
    </defs>
    <circle cx="50" cy="50" r="40" fill="url(#${id}g)"/>
    <g fill="#c9bd93" opacity=".55">
      <circle cx="36" cy="38" r="7"/><circle cx="60" cy="62" r="9"/><circle cx="62" cy="32" r="4"/>
      <circle cx="40" cy="66" r="4"/><circle cx="72" cy="48" r="3"/>
    </g>
    <circle clip-path="url(#${id}c)" cx="${shadowX}" cy="50" r="41" fill="#0b1030" opacity=".93"/>
    <circle cx="50" cy="50" r="40" fill="none" stroke="rgba(243,237,215,.35)" stroke-width="1"/>
    ${cross ? `<g transform="translate(86 14)" fill="#5eead4"><rect x="-2" y="-8" width="4" height="16" rx="1.5"/><rect x="-8" y="-2" width="16" height="4" rx="1.5"/></g>` : ""}
  </svg>`;
};

// Heartbeat (ECG) line drawn across the header.
window.ecgSVG = function () {
  return `<svg class="ecg" viewBox="0 0 480 34" preserveAspectRatio="none" aria-hidden="true">
    <path d="M0 20 H150 l8 -6 l8 6 H190 l6 4 l8 -22 l9 30 l7 -12 l5 0 H290 l8 -5 l8 5 H480"/>
  </svg>`;
};
