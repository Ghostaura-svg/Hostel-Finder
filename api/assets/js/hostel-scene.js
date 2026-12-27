/**
 * Hostel Finder — Interactive Hand-Drawn Architectural Scene Controller
 * Powers:
 *  - Sun/Moon celestial arc positioning & glow intensity
 *  - Nighttime twinkling stars
 *  - Drifting hand-drawn clouds
 *  - Staggered warm hostel window lighting (evening/night)
 *  - Gentle wind-driven tree/leaf sway
 *  - 4 articulated hand-drawn birds (flying, gliding, landing, sitting, looking, hopping, sleeping w/ Zzz)
 *  - Smooth hover lift & depth-based mouse/touch parallax (transform-only, 60 FPS)
 *  - Automatic pause when tab hidden / hero offscreen + reduced-motion respect
 */
(function () {
  'use strict';

  const prefersReduced = () =>
    window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  function initScene() {
    const wrap = document.getElementById('hostelSceneWrap');
    const svg = document.getElementById('hostelSceneSvg');
    if (!wrap || !svg) return;

    const sunGroup = svg.getElementById('sceneSun');
    const sunGlow = svg.getElementById('sceneSunGlow');
    const moonGroup = svg.getElementById('sceneMoon');
    const starsGroup = svg.getElementById('sceneStars');
    const cloudLayer = svg.getElementById('layerClouds');
    const celestialLayer = svg.getElementById('layerCelestial');
    const buildingLayer = svg.getElementById('layerBuilding');
    const treesLayer = svg.getElementById('layerTrees');
    const groundLayer = svg.getElementById('layerGround');
    const windowLights = Array.from(svg.querySelectorAll('.win-lit'));
    const starEls = Array.from(svg.querySelectorAll('.star-pt'));
    const cloudEls = Array.from(svg.querySelectorAll('.cloud-item'));
    const birdEls = Array.from(svg.querySelectorAll('.bird-actor'));
    const treeFoliage = Array.from(svg.querySelectorAll('.tree-foliage'));

    // Exact branch perch anchors matching the left & right hand-drawn trees
    const PERCHES = [
      { x: 186, y: 244 }, // Left tree upper left branch
      { x: 224, y: 228 }, // Left tree top crown
      { x: 632, y: 242 }, // Right tree upper left
      { x: 676, y: 256 }, // Right tree right branch
    ];

    // Window activation thresholds (staggered organically so windows don't switch on together)
    const WIN_THRESHOLDS = [0.12, 0.24, 0.36, 0.48, 0.60, 0.72, 0.20, 0.42, 0.66, 0.80, 0.30, 0.56];

    // Bird simulation state
    const birds = birdEls.map((el, i) => ({
      el,
      wingL: el.querySelector('.wing-l'),
      wingR: el.querySelector('.wing-r'),
      eyeOpen: el.querySelector('.eye-open'),
      eyeClosed: el.querySelector('.eye-closed'),
      zzz: el.querySelector('.bird-zzz'),
      perchIdx: i % PERCHES.length,
      x: PERCHES[i % PERCHES.length].x,
      y: PERCHES[i % PERCHES.length].y,
      state: 'sitting', // flying | sitting | sleeping | hopping
      timer: 1.5 + i * 1.4,
      t: 0,
      dur: 3.2,
      startX: PERCHES[i % PERCHES.length].x,
      startY: PERCHES[i % PERCHES.length].y,
      ctrlX: 380,
      ctrlY: 120,
      endX: PERCHES[(i + 1) % PERCHES.length].x,
      endY: PERCHES[(i + 1) % PERCHES.length].y,
      facing: i < 2 ? 1 : -1,
      flapPhase: i * 1.7,
      blinkTimer: 2 + i * 1.3,
      lookX: 0,
    }));

    let env = (window.HF_TIME_THEME && window.HF_TIME_THEME.getState()) || {
      phase: 'day',
      sunOpacity: 1,
      moonOpacity: 0,
      starOpacity: 0,
      litLevel: 0,
      wind: 0.5,
      birdMode: 'relaxed',
      sunPos: { x: 430, y: 185 },
      moonPos: { x: 455, y: 145 },
    };

    // Mouse/pointer parallax targets (smoothly eased inside RAF)
    let pTargetX = 0;
    let pTargetY = 0;
    let pCurX = 0;
    let pCurY = 0;
    let isHovered = false;
    let treeBoost = 0;
    let visible = true;
    let rafId = 0;
    let lastTs = 0;

    // Cloud horizontal offsets
    const cloudOffsets = cloudEls.map((_, i) => ({ x: 0, speed: 6 + i * 2.6, dir: i % 2 === 0 ? 1 : -1 }));

    function applyEnvVisuals(e) {
      env = e;
      if (sunGroup) {
        sunGroup.style.opacity = String(e.sunOpacity.toFixed(2));
        sunGroup.setAttribute(
          'transform',
          'translate(' + e.sunPos.x.toFixed(1) + ' ' + e.sunPos.y.toFixed(1) + ')'
        );
      }
      if (sunGlow) {
        sunGlow.style.opacity = String((e.sunOpacity * 0.72).toFixed(2));
      }
      if (moonGroup) {
        moonGroup.style.opacity = String(e.moonOpacity.toFixed(2));
        moonGroup.setAttribute(
          'transform',
          'translate(' + e.moonPos.x.toFixed(1) + ' ' + e.moonPos.y.toFixed(1) + ')'
        );
      }
      if (starsGroup) {
        starsGroup.style.opacity = String(e.starOpacity.toFixed(2));
      }
      windowLights.forEach((el, idx) => {
        const thresh = WIN_THRESHOLDS[idx % WIN_THRESHOLDS.length];
        const strength = Math.max(0, Math.min(1, (e.litLevel - thresh * 0.7) / 0.35));
        el.style.opacity = strength.toFixed(2);
      });

      // Sync bird mode smoothly
      birds.forEach((b) => {
        if (e.birdMode === 'sleeping') {
          b.state = 'sleeping';
          b.x = PERCHES[b.perchIdx].x;
          b.y = PERCHES[b.perchIdx].y;
        } else if (b.state === 'sleeping') {
          b.state = e.birdMode === 'active' ? 'flying' : 'sitting';
          b.timer = 0.6 + Math.random() * 2.2;
          if (b.state === 'flying') launchBird(b);
        }
      });
    }

    function launchBird(b) {
      const choices = PERCHES.map((_, idx) => idx).filter((idx) => idx !== b.perchIdx);
      const nextIdx = choices[Math.floor(Math.random() * choices.length)];
      b.startX = b.x;
      b.startY = b.y;
      b.endX = PERCHES[nextIdx].x;
      b.endY = PERCHES[nextIdx].y;
      b.ctrlX = (b.startX + b.endX) / 2 + (Math.random() - 0.5) * 160;
      b.ctrlY = Math.min(b.startY, b.endY) - (65 + Math.random() * 90);
      b.facing = b.endX >= b.startX ? 1 : -1;
      b.perchIdx = nextIdx;
      b.t = 0;
      b.dur = 2.6 + Math.random() * 1.4;
      b.state = 'flying';
    }

    function updateBird(b, dt, nowSec) {
      b.flapPhase += dt * (b.state === 'flying' ? 16 : 2);
      const isSleeping = b.state === 'sleeping';

      // Eyes open vs closed
      if (b.eyeOpen && b.eyeClosed) {
        b.blinkTimer -= dt;
        const blinking = !isSleeping && b.blinkTimer < 0.14;
        if (b.blinkTimer <= 0) b.blinkTimer = 2.5 + Math.random() * 3.5;
        b.eyeOpen.style.opacity = isSleeping || blinking ? '0' : '1';
        b.eyeClosed.style.opacity = isSleeping || blinking ? '1' : '0';
      }

      // Sleeping Zzz animation
      if (b.zzz) {
        b.zzz.style.opacity = isSleeping ? '1' : '0';
        if (isSleeping) {
          b.zzz.classList.add('is-sleeping');
        } else {
          b.zzz.classList.remove('is-sleeping');
        }
      }

      if (b.state === 'flying') {
        b.t += dt / b.dur;
        const u = Math.min(1, b.t);
        // Smooth ease-in-out along quadratic Bézier curve
        const ease = u < 0.5 ? 2 * u * u : 1 - Math.pow(-2 * u + 2, 2) / 2;
        const inv = 1 - ease;
        const nx = inv * inv * b.startX + 2 * inv * ease * b.ctrlX + ease * ease * b.endX;
        const ny = inv * inv * b.startY + 2 * inv * ease * b.ctrlY + ease * ease * b.endY;
        const dx = nx - b.x;
        const dy = ny - b.y;
        b.x = nx;
        b.y = ny;

        // Gliding near apex, flapping on climb/descent
        const glide = u > 0.35 && u < 0.62;
        const flap = glide ? 12 : Math.sin(b.flapPhase) * 34;
        if (b.wingL) b.wingL.setAttribute('transform', 'rotate(' + flap.toFixed(1) + ' 0 0)');
        if (b.wingR) b.wingR.setAttribute('transform', 'rotate(' + (-flap * 0.85).toFixed(1) + ' 0 0)');

        const tilt = Math.max(-18, Math.min(18, dy * 1.8));
        b.facing = dx >= -0.02 ? 1 : -1;
        b.el.setAttribute(
          'transform',
          'translate(' + b.x.toFixed(1) + ' ' + b.y.toFixed(1) + ') scale(' + b.facing + ' 1) rotate(' + tilt.toFixed(1) + ')'
        );

        if (u >= 1) {
          b.state = env.birdMode === 'sleeping' ? 'sleeping' : 'sitting';
          b.x = b.endX;
          b.y = b.endY;
          b.timer = env.birdMode === 'active' ? 1.8 + Math.random() * 2.5 : 5.5 + Math.random() * 7.5;
        }
      } else {
        // Sitting or Sleeping on branch with subtle breathing
        const breath = Math.sin(nowSec * (isSleeping ? 1.3 : 2.1) + b.flapPhase) * (isSleeping ? 0.8 : 1.1);
        const hop = b.state === 'hopping' ? -Math.abs(Math.sin(b.t * Math.PI)) * 6 : 0;
        if (b.state === 'hopping') {
          b.t += dt * 3.2;
          if (b.t >= 1) {
            b.state = 'sitting';
            b.t = 0;
          }
        }
        if (b.wingL) b.wingL.setAttribute('transform', 'rotate(0 0 0)');
        if (b.wingR) b.wingR.setAttribute('transform', 'rotate(0 0 0)');

        const headTilt = isSleeping ? -8 : b.lookX * 6;
        b.el.setAttribute(
          'transform',
          'translate(' + (b.x + (isHovered ? pCurX * 2 : 0)).toFixed(1) + ' ' + (b.y + breath + hop).toFixed(1) + ') scale(' + b.facing + ' 1) rotate(' + headTilt.toFixed(1) + ')'
        );

        if (!isSleeping) {
          b.timer -= dt;
          if (b.timer <= 0) {
            if (env.birdMode === 'active' && Math.random() < 0.72) {
              launchBird(b);
            } else if (env.birdMode === 'relaxed' && Math.random() < 0.35) {
              launchBird(b);
            } else if (env.birdMode === 'returning' && Math.random() < 0.2) {
              launchBird(b);
            } else {
              b.state = 'hopping';
              b.t = 0;
              b.timer = 2.6 + Math.random() * 4.0;
            }
          }
        }
      }
    }

    function frame(ts) {
      if (!visible || document.hidden || prefersReduced()) {
        rafId = 0;
        return;
      }
      if (!lastTs) lastTs = ts;
      const dt = Math.min(0.05, Math.max(0.001, (ts - lastTs) / 1000));
      lastTs = ts;
      const nowSec = ts * 0.001;

      // Smooth cursor parallax easing
      pCurX += (pTargetX - pCurX) * 0.08;
      pCurY += (pTargetY - pCurY) * 0.08;
      treeBoost += ((isHovered ? 0.45 : 0) - treeBoost) * 0.06;

      if (cloudLayer) {
        cloudLayer.setAttribute('transform', 'translate(' + (pCurX * 6).toFixed(2) + ' ' + (pCurY * 4).toFixed(2) + ')');
      }
      if (celestialLayer) {
        celestialLayer.setAttribute('transform', 'translate(' + (pCurX * 3).toFixed(2) + ' ' + (pCurY * 3).toFixed(2) + ')');
      }
      if (buildingLayer) {
        buildingLayer.setAttribute('transform', 'translate(' + (pCurX * 4).toFixed(2) + ' ' + (pCurY * 3).toFixed(2) + ')');
      }
      if (treesLayer) {
        treesLayer.setAttribute('transform', 'translate(' + (pCurX * 8).toFixed(2) + ' ' + (pCurY * 4).toFixed(2) + ')');
      }
      if (groundLayer) {
        groundLayer.setAttribute('transform', 'translate(' + (pCurX * 4).toFixed(2) + ' ' + (pCurY * 2).toFixed(2) + ')');
      }

      // Drift clouds slowly across sky
      cloudEls.forEach((c, i) => {
        const st = cloudOffsets[i];
        st.x = ((st.x + dt * st.speed * st.dir + 42) % 84) - 42;
        c.setAttribute('transform', 'translate(' + st.x.toFixed(2) + ' 0)');
      });

      // Gentle breeze tree foliage sway
      const swayAmp = (env.wind * 1.6 + treeBoost * 1.8);
      treeFoliage.forEach((g, i) => {
        const angle = Math.sin(nowSec * (1.2 + i * 0.35) + i) * swayAmp;
        const px = g.getAttribute('data-pivot-x') || '196';
        const py = g.getAttribute('data-pivot-y') || '360';
        g.setAttribute('transform', 'rotate(' + angle.toFixed(2) + ' ' + px + ' ' + py + ')');
      });

      // Subtle randomized star twinkling at night
      if (env.starOpacity > 0.05) {
        starEls.forEach((s, i) => {
          const tw = 0.45 + 0.55 * Math.sin(nowSec * (1.8 + (i % 4) * 0.6) + i * 2.1);
          s.style.opacity = tw.toFixed(2);
        });
      }

      // Update articulated birds
      birds.forEach((b) => updateBird(b, dt, nowSec));

      rafId = requestAnimationFrame(frame);
    }

    function startLoop() {
      if (!rafId && visible && !document.hidden && !prefersReduced()) {
        lastTs = 0;
        rafId = requestAnimationFrame(frame);
      }
    }

    // Hover & cursor parallax
    wrap.addEventListener('pointerenter', () => {
      isHovered = true;
      wrap.classList.add('is-hovered');
    });
    wrap.addEventListener('pointerleave', () => {
      isHovered = false;
      pTargetX = 0;
      pTargetY = 0;
      wrap.classList.remove('is-hovered');
      birds.forEach((b) => { b.lookX = 0; });
    });
    wrap.addEventListener('pointermove', (ev) => {
      if (prefersReduced()) return;
      const rect = wrap.getBoundingClientRect();
      if (rect.width < 1 || rect.height < 1) return;
      const nx = ((ev.clientX - rect.left) / rect.width) * 2 - 1;
      const ny = ((ev.clientY - rect.top) / rect.height) * 2 - 1;
      pTargetX = Math.max(-1, Math.min(1, nx));
      pTargetY = Math.max(-1, Math.min(1, ny));
      birds.forEach((b) => {
        if (b.state === 'sitting') {
          b.lookX = pTargetX;
        }
      });
    });

    // Daytime perched bird hops/flies briefly when tapped or hovered directly
    birds.forEach((b) => {
      b.el.addEventListener('pointerenter', () => {
        if (env.birdMode !== 'sleeping' && b.state === 'sitting') {
          if (Math.random() < 0.55) launchBird(b);
          else { b.state = 'hopping'; b.t = 0; }
        }
      });
    });

    document.addEventListener('hf:time-theme', (ev) => {
      if (ev.detail) applyEnvVisuals(ev.detail);
    });

    document.addEventListener('visibilitychange', () => {
      if (document.hidden && rafId) {
        cancelAnimationFrame(rafId);
        rafId = 0;
      } else {
        startLoop();
      }
    });

    if ('IntersectionObserver' in window) {
      const io = new IntersectionObserver((entries) => {
        visible = Boolean(entries[0] && entries[0].isIntersecting);
        if (!visible && rafId) {
          cancelAnimationFrame(rafId);
          rafId = 0;
        } else {
          startLoop();
        }
      });
      io.observe(wrap);
    }

    applyEnvVisuals(env);
    startLoop();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initScene);
  } else {
    initScene();
  }
})();
