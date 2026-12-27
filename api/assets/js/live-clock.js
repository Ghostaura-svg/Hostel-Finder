/**
 * Hostel Finder — Live Round Analog Wall Clock & Ephemeral Preview Controller
 *
 * Strict behavior:
 * - Default & ALWAYS on page refresh: LIVE mode synced to local device time (new Date()).
 * - While in LIVE mode, clock needles are LOCKED and cannot be dragged or changed.
 * - Clicking "Set Time" unlocks interactive mouse/touch dragging of the clock needles
 *   (and the AM/PM toggle) purely for live visual preview: rotating the hands scrubs
 *   the entire website's day-night sky, colors, lighting, sun/moon, and birds in real time.
 * - Clicking "Current" locks the needles again and snaps everything back to real live time.
 * - ZERO persistence (never writes to localStorage/sessionStorage/URL).
 */
(function () {
  'use strict';

  function initClock() {
    const card = document.getElementById('hfClockCard');
    const dial = document.getElementById('hfClockDial');
    const hourHand = document.getElementById('clkHourHand');
    const minHand = document.getElementById('clkMinuteHand');
    const secHand = document.getElementById('clkSecondHand');
    const digitalEl = document.getElementById('clkDigital');
    const periodEl = document.getElementById('clkDialPeriod');
    const modeLabelEl = document.getElementById('clkModeLabel');
    const hintEl = document.getElementById('clkHint');
    const btnCurrent = document.getElementById('btnClkCurrent');
    const btnSet = document.getElementById('btnClkSet');
    const btnAm = document.getElementById('btnClkAm');
    const btnPm = document.getElementById('btnClkPm');

    if (!card || !dial || !hourHand || !minHand || !secHand) return;

    const theme = window.HF_TIME_THEME;
    let previewMode = false;
    let previewHour = 12; // fractional 0..24
    let dragging = false;
    let dragTarget = 'hour'; // 'hour' | 'minute'
    let lastPointerAngle = null; // 0..360 deg
    let liveTimer = null;
    let pendingRaf = 0;

    function norm24(h) {
      return ((h % 24) + 24) % 24;
    }

    function realFractionalHour() {
      const n = new Date();
      return n.getHours() + n.getMinutes() / 60 + n.getSeconds() / 3600;
    }

    function formatTimeParts(fracHour) {
      const totalMins = Math.round(norm24(fracHour) * 60) % 1440;
      const h24 = Math.floor(totalMins / 60);
      const mins = totalMins % 60;
      const period = h24 >= 12 ? 'PM' : 'AM';
      const h12 = h24 % 12 === 0 ? 12 : h24 % 12;
      return {
        h24,
        h12,
        mins,
        period,
        label: h12 + ':' + String(mins).padStart(2, '0'),
      };
    }

    function renderHands(fracHour, seconds) {
      const h = norm24(fracHour);
      const h12 = h % 12;
      const mins = (h - Math.floor(h)) * 60;
      const hourDeg = h12 * 30;
      const minDeg = mins * 6;
      const secDeg = (seconds || 0) * 6;

      hourHand.setAttribute('transform', 'rotate(' + hourDeg.toFixed(2) + ' 80 80)');
      minHand.setAttribute('transform', 'rotate(' + minDeg.toFixed(2) + ' 80 80)');
      secHand.setAttribute('transform', 'rotate(' + secDeg.toFixed(2) + ' 80 80)');
      secHand.style.opacity = previewMode ? '0.28' : '1';

      const parts = formatTimeParts(h);
      if (digitalEl) digitalEl.textContent = parts.label;
      if (periodEl) periodEl.textContent = parts.period;
      if (btnAm && btnPm) {
        const isAm = parts.period === 'AM';
        btnAm.classList.toggle('is-on', isAm);
        btnPm.classList.toggle('is-on', !isAm);
        btnAm.setAttribute('aria-pressed', String(isAm));
        btnPm.setAttribute('aria-pressed', String(!isAm));
        btnAm.disabled = !previewMode;
        btnPm.disabled = !previewMode;
      }
    }

    function syncLive() {
      if (previewMode) return;
      const now = new Date();
      // Respect dev-only ?__hf_time override on localhost/file:// if explicitly set before interaction
      if (theme && typeof theme.isPreviewing === 'function' && theme.isPreviewing()) {
        renderHands(theme.getCurrentHour(), 0);
        return;
      }
      renderHands(
        now.getHours() + now.getMinutes() / 60 + now.getSeconds() / 3600,
        now.getSeconds()
      );
    }

    function applyModeUi() {
      card.classList.toggle('is-previewing', previewMode);
      dial.setAttribute('aria-disabled', String(!previewMode));
      dial.setAttribute('tabindex', previewMode ? '0' : '-1');
      if (btnCurrent) {
        btnCurrent.classList.toggle('is-active', !previewMode);
        btnCurrent.setAttribute('aria-pressed', String(!previewMode));
      }
      if (btnSet) {
        btnSet.classList.toggle('is-active', previewMode);
        btnSet.setAttribute('aria-pressed', String(previewMode));
      }
      if (modeLabelEl) {
        modeLabelEl.textContent = previewMode ? 'Custom' : 'Live';
      }
      if (hintEl) {
        hintEl.textContent = previewMode ? 'Drag needle' : 'Live time';
      }
    }

    function pushPreviewTheme() {
      if (!previewMode || !theme || typeof theme.setPreviewHour !== 'function') return;
      if (pendingRaf) return;
      pendingRaf = requestAnimationFrame(() => {
        pendingRaf = 0;
        if (previewMode) {
          theme.setPreviewHour(previewHour);
        }
      });
    }

    function enterPreviewMode() {
      if (previewMode) return;
      previewMode = true;
      previewHour =
        theme && typeof theme.getCurrentHour === 'function'
          ? theme.getCurrentHour()
          : realFractionalHour();
      applyModeUi();
      renderHands(previewHour, 0);
      if (theme && typeof theme.setPreviewHour === 'function') {
        theme.setPreviewHour(previewHour);
      }
    }

    function enterCurrentMode() {
      previewMode = false;
      dragging = false;
      lastPointerAngle = null;
      card.classList.remove('is-dragging');
      if (theme && typeof theme.setDragging === 'function') theme.setDragging(false);
      if (theme && typeof theme.clearPreview === 'function') theme.clearPreview();
      applyModeUi();
      syncLive();
    }

    function pointerAngleDeg(ev) {
      const rect = dial.getBoundingClientRect();
      const cx = rect.left + rect.width / 2;
      const cy = rect.top + rect.height / 2;
      const rad = Math.atan2(ev.clientY - cy, ev.clientX - cx);
      let deg = (rad * 180) / Math.PI + 90;
      if (deg < 0) deg += 360;
      return { deg, dist: Math.hypot(ev.clientX - cx, ev.clientY - cy), radius: rect.width / 2 };
    }

    function shortestAngleDelta(fromDeg, toDeg) {
      let d = toDeg - fromDeg;
      if (d > 180) d -= 360;
      if (d < -180) d += 360;
      return d;
    }

    function onPointerDown(ev) {
      if (!previewMode) return; // strictly locked in live mode
      if (ev.button !== undefined && ev.button !== 0 && ev.pointerType === 'mouse') return;

      const { deg, dist, radius } = pointerAngleDeg(ev);
      const minDeg = ((previewHour - Math.floor(previewHour)) * 60) * 6;
      const diffMin = Math.abs(shortestAngleDelta(minDeg, deg));
      // Grabbing close to outer minute needle rotates minutes smoothly; otherwise rotates hour directly
      dragTarget = dist > radius * 0.42 && diffMin < 18 ? 'minute' : 'hour';

      dragging = true;
      lastPointerAngle = deg;
      card.classList.add('is-dragging');
      if (theme && typeof theme.setDragging === 'function') theme.setDragging(true);

      try {
        dial.setPointerCapture(ev.pointerId);
      } catch (_) {}

      if (dragTarget === 'hour') {
        // Immediate intuitive jump to tapped clock hour while keeping current AM/PM half-day
        const isPm = norm24(previewHour) >= 12;
        const target12 = deg / 30;
        previewHour = norm24((isPm ? 12 : 0) + target12);
        renderHands(previewHour, 0);
        pushPreviewTheme();
      }
      ev.preventDefault();
    }

    function onPointerMove(ev) {
      if (!dragging || !previewMode) return;
      const { deg } = pointerAngleDeg(ev);
      if (lastPointerAngle === null) {
        lastPointerAngle = deg;
        return;
      }

      const deltaDeg = shortestAngleDelta(lastPointerAngle, deg);
      lastPointerAngle = deg;

      if (dragTarget === 'minute') {
        // 360° of minute hand = 1 hour (naturally crosses AM/PM at midnight/noon)
        previewHour = norm24(previewHour + deltaDeg / 360);
      } else {
        // 360° of hour hand = 12 hours (naturally crosses AM/PM at 12 o'clock)
        previewHour = norm24(previewHour + deltaDeg / 30);
      }

      renderHands(previewHour, 0);
      pushPreviewTheme();
    }

    function onPointerUp(ev) {
      if (!dragging) return;
      dragging = false;
      lastPointerAngle = null;
      card.classList.remove('is-dragging');
      if (theme && typeof theme.setDragging === 'function') theme.setDragging(false);
      try {
        if (ev && ev.pointerId != null) dial.releasePointerCapture(ev.pointerId);
      } catch (_) {}
      // Final exact theme sync
      if (previewMode && theme && typeof theme.setPreviewHour === 'function') {
        theme.setPreviewHour(previewHour);
      }
    }

    function setPeriod(targetPeriod) {
      if (!previewMode) return;
      const cur = norm24(previewHour);
      const isPm = cur >= 12;
      if (targetPeriod === 'AM' && isPm) previewHour = norm24(cur - 12);
      else if (targetPeriod === 'PM' && !isPm) previewHour = norm24(cur + 12);
      else return;
      renderHands(previewHour, 0);
      if (theme && typeof theme.setPreviewHour === 'function') {
        theme.setPreviewHour(previewHour);
      }
    }

    // Bind UI controls
    if (btnSet) btnSet.addEventListener('click', enterPreviewMode);
    if (btnCurrent) btnCurrent.addEventListener('click', enterCurrentMode);
    if (btnAm) btnAm.addEventListener('click', () => setPeriod('AM'));
    if (btnPm) btnPm.addEventListener('click', () => setPeriod('PM'));

    // Bind pointer drag on clock dial
    dial.addEventListener('pointerdown', onPointerDown);
    dial.addEventListener('pointermove', onPointerMove);
    dial.addEventListener('pointerup', onPointerUp);
    dial.addEventListener('pointercancel', onPointerUp);

    // Keyboard accessibility when in Set Time mode
    dial.addEventListener('keydown', (ev) => {
      if (!previewMode) return;
      const step = ev.shiftKey ? 1 : 0.25;
      if (ev.key === 'ArrowRight' || ev.key === 'ArrowUp') {
        ev.preventDefault();
        previewHour = norm24(previewHour + step);
        renderHands(previewHour, 0);
        pushPreviewTheme();
      } else if (ev.key === 'ArrowLeft' || ev.key === 'ArrowDown') {
        ev.preventDefault();
        previewHour = norm24(previewHour - step);
        renderHands(previewHour, 0);
        pushPreviewTheme();
      } else if (ev.key === 'Escape') {
        enterCurrentMode();
      }
    });

    // Live tick every second (always starts fresh in Current/Live mode on refresh)
    applyModeUi();
    syncLive();
    clearInterval(liveTimer);
    liveTimer = setInterval(syncLive, 1000);

    document.addEventListener('visibilitychange', () => {
      if (!document.hidden && !previewMode) {
        syncLive();
      }
    });

    // If dev preview query/console updates theme externally while in non-drag live mode
    document.addEventListener('hf:time-theme', (ev) => {
      if (!previewMode && ev.detail && theme && typeof theme.isPreviewing === 'function' && theme.isPreviewing()) {
        renderHands(ev.detail.hour, 0);
      }
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initClock);
  } else {
    initClock();
  }
})();
