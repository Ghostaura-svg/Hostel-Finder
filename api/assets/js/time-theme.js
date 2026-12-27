/**
 * Hostel Finder — Real-Time Local Day–Night Theme Controller
 * Smoothly interpolates website-wide CSS custom properties & illustration state
 * according to the user's device local system time (no APIs or location needed).
 *
 * Dev-only preview helper activates ONLY on localhost / 127.0.0.1 / file://
 * (strictly disabled on production domains).
 */
(function (global) {
  'use strict';

  const cfg = global.HF_THEME_CONFIG;
  if (!cfg || !Array.isArray(cfg.keyframes) || !cfg.keyframes.length) return;

  const IS_DEV =
    location.hostname === 'localhost' ||
    location.hostname === '127.0.0.1' ||
    location.protocol === 'file:';

  let overrideHour = null;
  let cycleTimer = null;
  let updateTimer = null;
  let lastState = null;

  // Allow query preview strictly in local dev environments
  if (IS_DEV) {
    try {
      const p = new URLSearchParams(location.search).get('__hf_time');
      if (p) {
        const m = /^(\d{1,2}):(\d{2})$/.exec(p.trim());
        if (m) overrideHour = (Number(m[1]) % 24) + (Number(m[2]) % 60) / 60;
        else if (!Number.isNaN(Number(p))) overrideHour = ((Number(p) % 24) + 24) % 24;
      }
    } catch (_) {}
  }

  function parseColor(str) {
    const s = String(str || '').trim();
    if (s[0] === '#') {
      const hex = s.length === 4 ? s[1] + s[1] + s[2] + s[2] + s[3] + s[3] : s.slice(1);
      return [
        parseInt(hex.slice(0, 2), 16) || 0,
        parseInt(hex.slice(2, 4), 16) || 0,
        parseInt(hex.slice(4, 6), 16) || 0,
        1,
      ];
    }
    const m = /rgba?\(([\d.]+)[,\s]+([\d.]+)[,\s]+([\d.]+)(?:[,\s/]+([\d.]+))?\)/i.exec(s);
    if (m) {
      return [Number(m[1]), Number(m[2]), Number(m[3]), m[4] != null ? Number(m[4]) : 1];
    }
    return null;
  }

  function lerp(a, b, t) {
    return a + (b - a) * t;
  }

  function lerpColor(aStr, bStr, t) {
    const a = parseColor(aStr);
    const b = parseColor(bStr);
    if (!a || !b) return t < 0.5 ? aStr : bStr;
    const r = Math.round(lerp(a[0], b[0], t));
    const g = Math.round(lerp(a[1], b[1], t));
    const bl = Math.round(lerp(a[2], b[2], t));
    const al = lerp(a[3], b[3], t);
    if (al >= 0.995) {
      return (
        '#' +
        r.toString(16).padStart(2, '0') +
        g.toString(16).padStart(2, '0') +
        bl.toString(16).padStart(2, '0')
      );
    }
    return 'rgba(' + r + ', ' + g + ', ' + bl + ', ' + al.toFixed(2) + ')';
  }

  function getCurrentHour() {
    if (overrideHour !== null) return ((overrideHour % 24) + 24) % 24;
    const now = new Date();
    return now.getHours() + now.getMinutes() / 60 + now.getSeconds() / 3600;
  }

  function getPhaseForHour(hour) {
    if (hour >= 5.0 && hour < 8.0) return 'morning';
    if (hour >= 8.0 && hour < 16.5) return 'day';
    if (hour >= 16.5 && hour < 19.0) return 'evening';
    return 'night';
  }

  function computeEnvironment(hour) {
    const kfs = cfg.keyframes;
    let a = kfs[kfs.length - 1];
    let b = kfs[0];
    let t = 0;

    for (let i = 0; i < kfs.length; i++) {
      const cur = kfs[i];
      const next = kfs[(i + 1) % kfs.length];
      const curH = cur.hour;
      const nextH = next.hour > curH ? next.hour : next.hour + 24;
      const adjH = hour < curH ? hour + 24 : hour;
      if (adjH >= curH && adjH <= nextH) {
        a = cur;
        b = next;
        const span = Math.max(0.001, nextH - curH);
        t = (adjH - curH) / span;
        break;
      }
    }

    function relLum(colStr) {
      const c = parseColor(colStr);
      if (!c) return 1;
      const ch = [c[0], c[1], c[2]].map((v) => {
        const s = v / 255;
        return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
      });
      return 0.2126 * ch[0] + 0.7152 * ch[1] + 0.0722 * ch[2];
    }

    // Never blend a dark palette halfway into a light palette (prevents slate-gray bg & olive buttons
    // at 5:00-5:15 AM and 6:33-6:48 PM); keep all same-polarity transitions silky continuous.
    const darkA = relLum(a.vars['--background-primary']) < 0.28;
    const darkB = relLum(b.vars['--background-primary']) < 0.28;
    const tColor = darkA !== darkB ? (t < 0.5 ? 0 : 1) : t;

    const vars = {};
    Object.keys(a.vars).forEach((key) => {
      vars[key] = lerpColor(a.vars[key], b.vars[key] || a.vars[key], tColor);
    });

    // Mathematical WCAG contrast guard: secondary safeguard for every minute of the 24h cycle.
    const bgLum = relLum(vars['--background-primary']);
    const isDarkBg = bgLum < 0.28;
    if (!isDarkBg) {
      if (relLum(vars['--text-primary']) > 0.09) vars['--text-primary'] = '#1B1526';
      if (relLum(vars['--text-secondary']) > 0.18) vars['--text-secondary'] = '#40364D';
      if (relLum(vars['--logo-primary']) > 0.09) vars['--logo-primary'] = '#1B1526';
      if (relLum(vars['--stroke-color']) > 0.12) vars['--stroke-color'] = '#1E1826';
      if (relLum(vars['--text-accent']) > 0.42) vars['--text-accent'] = '#B83E10';
    } else {
      if (relLum(vars['--text-primary']) < 0.72) vars['--text-primary'] = '#F5F7FF';
      if (relLum(vars['--text-secondary']) < 0.42) vars['--text-secondary'] = '#C9D3E8';
      if (relLum(vars['--logo-primary']) < 0.72) vars['--logo-primary'] = '#F5F7FF';
      if (relLum(vars['--stroke-color']) < 0.45) vars['--stroke-color'] = '#D7E0F2';
      if (relLum(vars['--text-accent']) < 0.34) vars['--text-accent'] = '#FFB45C';
    }

    // Celestial arc positions inside the 760x540 hero illustration SVG
    // Sun travels smoothly 5:00 -> 19:00 along a serene arc behind the hostel building
    let sunPos = { x: 455, y: 185 };
    if (hour >= 5.0 && hour <= 19.0) {
      const p = (hour - 5.0) / 14.0; // 0 sunrise, 0.5 noon, 1 sunset
      const ang = Math.PI - p * Math.PI;
      sunPos = {
        x: 445 + Math.cos(ang) * -175,
        y: 265 - Math.sin(ang) * 140,
      };
    } else if (hour > 19.0) {
      sunPos = { x: 615, y: 310 };
    } else {
      sunPos = { x: 270, y: 310 };
    }

    // Moon travels smoothly 19:00 -> 5:00
    const nightHour = hour >= 19.0 ? hour - 19.0 : hour + 5.0; // 0..10
    const mp = Math.max(0, Math.min(1, nightHour / 10.0));
    const mang = Math.PI - mp * Math.PI;
    const moonPos = {
      x: 440 + Math.cos(mang) * -160,
      y: 235 - Math.sin(mang) * 125,
    };

    const phase = getPhaseForHour(hour);
    const birdMode =
      phase === 'morning'
        ? 'active'
        : phase === 'day'
        ? 'relaxed'
        : phase === 'evening'
        ? 'returning'
        : 'sleeping';

    return {
      hour,
      phase,
      vars,
      sunOpacity: lerp(a.sunOpacity, b.sunOpacity, t),
      moonOpacity: lerp(a.moonOpacity, b.moonOpacity, t),
      starOpacity: lerp(a.starOpacity, b.starOpacity, t),
      litLevel: lerp(a.litLevel, b.litLevel, t),
      wind: lerp(a.wind, b.wind, t),
      birdMode,
      sunPos,
      moonPos,
    };
  }

  function applyEnvironment(hour) {
    const h = hour != null ? hour : getCurrentHour();
    const env = computeEnvironment(h);
    lastState = env;

    const root = document.documentElement;
    root.setAttribute('data-env-phase', env.phase);
    const bgParsed = parseColor(env.vars['--background-primary']);
    let isDark = env.phase === 'night';
    if (bgParsed) {
      const ch = [bgParsed[0], bgParsed[1], bgParsed[2]].map((v) => {
        const s = v / 255;
        return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
      });
      isDark = 0.2126 * ch[0] + 0.7152 * ch[1] + 0.0722 * ch[2] < 0.28;
    }
    root.setAttribute('data-env-tone', isDark ? 'dark' : 'light');

    Object.keys(env.vars).forEach((k) => {
      root.style.setProperty(k, env.vars[k]);
    });

    const themeMeta = document.querySelector('meta[name="theme-color"]');
    if (themeMeta && env.vars['--background-primary']) {
      themeMeta.setAttribute('content', env.vars['--background-primary']);
    }

    document.dispatchEvent(new CustomEvent('hf:time-theme', { detail: env }));
    return env;
  }

  function start() {
    applyEnvironment();
    clearInterval(updateTimer);
    updateTimer = setInterval(() => {
      if (overrideHour === null && !document.hidden) {
        applyEnvironment();
      }
    }, cfg.updateIntervalMs || 30000);

    document.addEventListener('visibilitychange', () => {
      if (!document.hidden && overrideHour === null) {
        applyEnvironment();
      }
    });
  }

  // Strictly development-only time preview API (never exposed visually on production domain)
  if (IS_DEV) {
    global.HF_TIME_PREVIEW = {
      setHour(h) {
        this.stopCycle();
        overrideHour = h == null ? null : ((Number(h) % 24) + 24) % 24;
        return applyEnvironment(overrideHour);
      },
      reset() {
        this.stopCycle();
        overrideHour = null;
        return applyEnvironment();
      },
      startCycle(stepHours = 0.08, tickMs = 60) {
        this.stopCycle();
        let h = getCurrentHour();
        cycleTimer = setInterval(() => {
          h = (h + stepHours) % 24;
          overrideHour = h;
          applyEnvironment(h);
        }, tickMs);
      },
      stopCycle() {
        if (cycleTimer) {
          clearInterval(cycleTimer);
          cycleTimer = null;
        }
      },
      presets: cfg.presets,
    };
  }

  global.HF_TIME_THEME = {
    getState: () => lastState,
    getCurrentHour,
    isPreviewing: () => overrideHour !== null,
    setPreviewHour(h) {
      if (h == null || Number.isNaN(Number(h))) return this.clearPreview();
      overrideHour = ((Number(h) % 24) + 24) % 24;
      return applyEnvironment(overrideHour);
    },
    clearPreview() {
      overrideHour = null;
      return applyEnvironment();
    },
    setDragging(active) {
      if (active) document.documentElement.setAttribute('data-env-dragging', '1');
      else document.documentElement.removeAttribute('data-env-dragging');
    },
    refresh: () => applyEnvironment(),
    computeEnvironment,
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})(window);
