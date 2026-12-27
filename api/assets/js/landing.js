/* Hostel Finder — Public Interactive Listing, Process Stage & Menu Controller */
(function () {
  'use strict';

  const boot = window.HH_PUBLIC_DATA || {
    hostels: [],
    cities: [],
    initialCity: 'all',
    apkAvailable: false,
    apkUrl: '/downloads/Hostel-Finder.apk',
    apkSizeLabel: '',
  };
  const urlParams = new URLSearchParams(window.location.search || '');

  const state = {
    hostels: Array.isArray(boot.hostels) ? boot.hostels.slice() : [],
    q: (urlParams.get('q') || '').trim(),
    city: urlParams.get('city') || boot.initialCity || 'all',
    category: 'all',
    roomType: 'all',
    maxPrice: 45000,
    sort: 'recommended',
    photoIndex: {},
    savedIds: loadSavedIds(),
    modalHostel: null,
    processRole: 'seeker',
    processStep: 0,
  };

  let fetchController = null;
  let searchTimer = null;

  function loadSavedIds() {
    try {
      const raw = localStorage.getItem('hh_public_shortlist');
      const parsed = raw ? JSON.parse(raw) : [];
      return new Set(Array.isArray(parsed) ? parsed.map(Number).filter(Boolean) : []);
    } catch (_) {
      return new Set();
    }
  }

  function persistSavedIds() {
    try {
      localStorage.setItem('hh_public_shortlist', JSON.stringify(Array.from(state.savedIds)));
    } catch (_) {}
  }

  function esc(str) {
    return String(str == null ? '' : str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function formatRs(amount) {
    return 'Rs ' + (Number(amount) || 0).toLocaleString('en-PK');
  }

  let toastTimer = null;
  function showToast(msg) {
    const el = document.getElementById('hhToast');
    if (!el) return;
    el.textContent = msg;
    el.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('show'), 3200);
  }

  /* ================= Mobile Nav & Active Section Link ================= */
  function initNavigation() {
    const btn = document.getElementById('mobileMenuBtn');
    const menu = document.getElementById('mobileNav');
    if (btn && menu) {
      btn.addEventListener('click', () => {
        const open = menu.classList.toggle('open');
        btn.setAttribute('aria-expanded', open ? 'true' : 'false');
      });
      menu.querySelectorAll('a').forEach((a) => {
        a.addEventListener('click', () => {
          menu.classList.remove('open');
          btn.setAttribute('aria-expanded', 'false');
        });
      });
    }

    const navLinks = Array.from(document.querySelectorAll('.hf-nav a[href^="#"]'));
    const pairs = navLinks
      .map((a) => ({ a, el: document.querySelector(a.getAttribute('href') || '') }))
      .filter((p) => p.el);

    if ('IntersectionObserver' in window && pairs.length) {
      const io = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting) {
              const hit = pairs.find((p) => p.el === entry.target);
              if (hit) {
                navLinks.forEach((l) => l.classList.toggle('is-active', l === hit.a));
              }
            }
          });
        },
        { rootMargin: '-30% 0px -55% 0px', threshold: 0.01 }
      );
      pairs.forEach((p) => io.observe(p.el));
    }
  }

  /* ================= Interactive Process Stage ================= */
  const PROCESS_STEPS = {
    seeker: [
      {
        tag: 'Step 1 · Discover',
        title: 'Filter by city, room type & rent',
        text: 'Compare verified boys and girls hostels, single rooms, and shared beds across Islamabad, Lahore, Multan, Karachi, and Faisalabad.',
        caption: 'Step 1 of 3 — Set your city, budget, and single or shared room preference.',
      },
      {
        tag: 'Step 2 · Inspect',
        title: 'Check rooms, facilities & reviews',
        text: 'Inspect real room photos, separate single-room and shared-bed availability, monthly rent, and resident ratings inside the app.',
        caption: 'Step 2 of 3 — Review independent room facilities and verified availability before applying.',
      },
      {
        tag: 'Step 3 · Connect',
        title: 'Apply or call the owner directly',
        text: 'Submit your booking request in one tap, or call and send SMS to the hostel owner directly — 100% free with zero seeker commission.',
        caption: 'Step 3 of 3 — Connect directly with the hostel owner and confirm your stay.',
      },
    ],
    owner: [
      {
        tag: 'Step 1 · Register',
        title: 'Create & verify your owner account',
        text: 'Register with your name, email, CNIC, and mobile number, verify your email via OTP, and complete quick owner verification.',
        caption: 'Step 1 of 3 — Verify your email and owner account to unlock hostel management.',
      },
      {
        tag: 'Step 2 · Configure',
        title: 'Add single & shared rooms independently',
        text: 'List Single Rooms (tracked by rooms) and Shared Rooms (tracked by beds) with independent rent, availability, and facilities.',
        caption: 'Step 2 of 3 — Set exact room/bed counts, pricing, and facilities in one listing.',
      },
      {
        tag: 'Step 3 · Manage',
        title: 'Review bookings & track calls live',
        text: 'Accept or decline student applications with zero placement commission and monitor live listing views and contact clicks.',
        caption: 'Step 3 of 3 — Manage incoming bookings and keep availability accurate automatically.',
      },
    ],
  };

  function renderProcessStage() {
    const nodesRoot = document.getElementById('processNodes');
    const captionEl = document.getElementById('processCaption');
    const prevBtn = document.getElementById('procPrev');
    const nextBtn = document.getElementById('procNext');
    if (!nodesRoot) return;

    const steps = PROCESS_STEPS[state.processRole] || PROCESS_STEPS.seeker;
    const cur = Math.max(0, Math.min(steps.length - 1, state.processStep));
    state.processStep = cur;

    nodesRoot.innerHTML = steps
      .map((st, idx) => {
        const cls = idx === cur ? 'active' : idx < cur ? 'done' : '';
        return (
          '<button type="button" class="process-node ' + cls + '" data-proc-idx="' + idx + '" aria-current="' + (idx === cur ? 'step' : 'false') + '">' +
          '<div class="node-head"><span class="step-num">' + (idx < cur ? '&#10003;' : idx + 1) + '</span><span class="node-tag">' + esc(st.tag) + '</span></div>' +
          '<h3>' + esc(st.title) + '</h3>' +
          '<p>' + esc(st.text) + '</p>' +
          '</button>'
        );
      })
      .join('');

    if (captionEl) captionEl.textContent = steps[cur].caption;
    if (prevBtn) prevBtn.disabled = cur === 0;
    if (nextBtn) nextBtn.textContent = cur === steps.length - 1 ? 'Replay' : 'Next step';
  }

  /* ================= Live Search & Hostels Grid ================= */
  function updateSavedCounters() {
    const count = state.savedIds.size;
    document.querySelectorAll('[data-saved-count]').forEach((el) => {
      el.textContent = String(count);
    });
  }

  function syncCustomDropdown(key, value) {
    const root = document.querySelector('.hf-dd[data-dd="' + key + '"]');
    if (!root) return;
    const nextVal = value || 'all';
    root.setAttribute('data-dd-value', nextVal);
    let matchedText = '';
    root.querySelectorAll('[data-dd-opt]').forEach((opt) => {
      const active = opt.getAttribute('data-dd-opt') === nextVal;
      opt.classList.toggle('is-selected', active);
      opt.setAttribute('aria-selected', active ? 'true' : 'false');
      if (active) {
        const span = opt.querySelector('span');
        matchedText = span ? span.textContent || '' : opt.textContent || '';
      }
    });
    const label = root.querySelector('.hf-dd-label');
    if (label && matchedText) label.textContent = matchedText;
  }

  function closeAllDropdowns(except) {
    document.querySelectorAll('.hf-dd.is-open').forEach((dd) => {
      if (dd === except) return;
      dd.classList.remove('is-open');
      const btn = dd.querySelector('.hf-dd-trigger');
      const menu = dd.querySelector('.hf-dd-menu');
      if (btn) btn.setAttribute('aria-expanded', 'false');
      if (menu) menu.hidden = true;
    });
  }

  function syncInputsFromState() {
    const heroQ = document.getElementById('heroSearchInput');
    if (heroQ && heroQ.value !== state.q) heroQ.value = state.q;
    syncCustomDropdown('city', state.city);
    syncCustomDropdown(
      'category',
      ['boys', 'girls', 'verified'].includes(state.category) ? state.category : 'all'
    );
    syncCustomDropdown('roomType', state.roomType || 'all');
  }

  function buildApiQuery() {
    const params = new URLSearchParams();
    params.set('per_page', '50');
    if (state.city && state.city !== 'all') params.set('city', state.city);
    if (state.q.trim()) params.set('q', state.q.trim());
    if (state.category === 'boys' || state.category === 'girls') params.set('gender', state.category);
    if (state.category === 'verified') params.set('verified', '1');
    let effectiveMax = state.maxPrice < 45000 ? state.maxPrice : null;
    if (state.category === 'under15k') effectiveMax = effectiveMax ? Math.min(effectiveMax, 15000) : 15000;
    if (effectiveMax !== null) params.set('max_price', String(effectiveMax));
    if (state.roomType && state.roomType !== 'all') params.set('room_type', state.roomType);
    if (state.sort && state.sort !== 'recommended') params.set('sort', state.sort);
    return params.toString();
  }

  async function fetchLiveHostels() {
    if (fetchController) fetchController.abort();
    fetchController = new AbortController();

    const loadingEl = document.getElementById('loadingBar');
    if (loadingEl) loadingEl.classList.add('show');

    try {
      const res = await fetch('/v1/hostels?' + buildApiQuery(), {
        headers: { Accept: 'application/json' },
        signal: fetchController.signal,
      });
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const json = await res.json();
      if (Array.isArray(json.data)) {
        state.hostels = json.data;
        renderGrid();
      }
    } catch (err) {
      if (err && err.name === 'AbortError') return;
      renderGrid();
    } finally {
      if (loadingEl) loadingEl.classList.remove('show');
    }
  }

  function getDisplayedHostels() {
    let list = state.hostels.slice();
    if (state.category === 'saved') {
      list = list.filter((h) => state.savedIds.has(Number(h.id)));
    }
    return list;
  }

  function renderGrid() {
    const grid = document.getElementById('hostelsGrid');
    const countEl = document.getElementById('resultCount');
    if (!grid) return;

    const list = getDisplayedHostels();
    if (countEl) {
      countEl.textContent = list.length === 1 ? '1 hostel found' : list.length + ' hostels found';
    }

    if (list.length === 0) {
      const isSavedEmpty = state.category === 'saved';
      grid.innerHTML =
        '<div class="empty-box">' +
        '<h3>' + (isSavedEmpty ? 'No shortlisted hostels yet' : 'No hostels match your search') + '</h3>' +
        '<p>' +
        (isSavedEmpty
          ? 'Tap the heart button on any hostel card to shortlist it while comparing stays.'
          : 'Try clearing your search text, widening your monthly budget, or switching cities.') +
        '</p>' +
        '<button type="button" class="btn btn-primary" data-reset-filters>Show all hostels</button>' +
        '</div>';
      return;
    }

    grid.innerHTML = list
      .map((h) => {
        const id = Number(h.id);
        const photos = Array.isArray(h.photos) && h.photos.length ? h.photos : [h.cover_photo || 'uploads/hostels/hostel_01.jpg'];
        const activeIdx = Math.min(state.photoIndex[id] || 0, photos.length - 1);
        const isSaved = state.savedIds.has(id);
        const rating = Number(h.rating || 4.5).toFixed(1);
        const reviewsCount = Number(h.reviews_count || 0);

        const navHtml =
          photos.length > 1
            ? '<button type="button" class="photo-nav photo-prev" data-photo-step="-1" data-id="' + id + '" aria-label="Previous photo">&#8249;</button>' +
              '<button type="button" class="photo-nav photo-next" data-photo-step="1" data-id="' + id + '" aria-label="Next photo">&#8250;</button>' +
              '<div class="photo-dots">' +
              photos.map((_, i) => '<span class="' + (i === activeIdx ? 'active' : '') + '"></span>').join('') +
              '</div>'
            : '';

        return (
          '<article class="card" data-hostel-id="' + id + '" data-open-modal="' + id + '">' +
          '<div class="photo">' +
          '<img src="' + esc(photos[activeIdx]) + '" alt="' + esc(h.name) + '" loading="lazy">' +
          '<div class="badges-top-left">' +
          (h.is_verified
            ? '<span class="tag-v"><svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>Verified</span>'
            : '') +
          (h.is_promoted ? '<span class="tag-p">Featured</span>' : '') +
          '</div>' +
          '<button type="button" class="save-btn ' + (isSaved ? 'saved' : '') + '" data-toggle-save="' + id + '" aria-label="' + (isSaved ? 'Remove from shortlist' : 'Shortlist hostel') + '">' +
          '<svg width="17" height="17" viewBox="0 0 24 24" fill="' + (isSaved ? 'currentColor' : 'none') + '" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78l1.06 1.06L12 21.23l7.78-7.78 1.06-1.06a5.5 5.5 0 0 0 0-7.78z"/></svg>' +
          '</button>' +
          navHtml +
          '<div class="badges-bottom">' +
          '<span class="tag-t">' + esc(h.type || 'Boys Hostel') + '</span>' +
          '</div></div>' +
          '<div class="body">' +
          '<div class="top"><h3>' + esc(h.name) + '</h3>' +
          '<span class="rate"><span class="star">&#9733;</span> ' + esc(rating) + (reviewsCount > 0 ? ' <small>(' + reviewsCount + ')</small>' : '') + '</span></div>' +
          '<div class="loc">' + esc(h.area) + ', ' + esc(h.city) + '</div>' +
          '</div></article>'
        );
      })
      .join('');
  }

  function openModal(hostelId) {
    const h = state.hostels.find((item) => Number(item.id) === Number(hostelId));
    if (!h) return;
    state.modalHostel = h;

    const backdrop = document.getElementById('hostelModal');
    const mainImg = document.getElementById('modalMainPhoto');
    const thumbs = document.getElementById('modalThumbs');
    const title = document.getElementById('modalTitle');
    const meta = document.getElementById('modalMeta');

    const photos = Array.isArray(h.photos) && h.photos.length ? h.photos : [h.cover_photo || 'uploads/hostels/hostel_01.jpg'];
    if (mainImg) { mainImg.src = photos[0]; mainImg.alt = h.name || 'Hostel photo'; }
    if (thumbs) {
      thumbs.innerHTML = photos.length > 1
        ? photos.map((url, i) => '<img src="' + esc(url) + '" alt="Photo ' + (i + 1) + '" class="' + (i === 0 ? 'active' : '') + '" data-modal-thumb="' + esc(url) + '">').join('')
        : '';
    }
    if (title) title.textContent = h.name || '';
    if (meta) {
      const parts = [
        esc(h.area) + ', ' + esc(h.city),
        esc(h.type || ''),
        '&#9733; ' + Number(h.rating || 4.5).toFixed(1) + ' (' + Number(h.reviews_count || 0) + ' reviews)',
      ];
      if (h.is_verified) parts.unshift('<strong style="color:var(--ok-color)">Verified</strong>');
      meta.innerHTML = parts.join(' &middot; ');
    }
    if (backdrop) {
      backdrop.classList.add('open');
      document.body.style.overflow = 'hidden';
      const closeBtn = document.getElementById('modalCloseBtn');
      if (closeBtn) closeBtn.focus();
    }
  }

  function closeModal() {
    const backdrop = document.getElementById('hostelModal');
    if (backdrop) backdrop.classList.remove('open');
    document.body.style.overflow = '';
    state.modalHostel = null;
  }

  function resetAllFilters() {
    state.q = '';
    state.city = 'all';
    state.category = 'all';
    state.roomType = 'all';
    state.maxPrice = 45000;
    state.sort = 'recommended';
    syncInputsFromState();
    fetchLiveHostels();
  }

  function scheduleFetch() {
    clearTimeout(searchTimer);
    searchTimer = setTimeout(fetchLiveHostels, 220);
  }

  function bindEvents() {
    // 3D Glassy Hero Search Pill — custom theme-styled dropdowns + live AJAX filtering (zero page reload)
    const heroForm = document.getElementById('heroSearchForm');
    const heroQ = document.getElementById('heroSearchInput');
    if (heroForm) {
      heroForm.addEventListener('submit', (e) => {
        e.preventDefault();
        closeAllDropdowns();
        if (heroQ) state.q = heroQ.value.trim();
        fetchLiveHostels();
        const targetSec = document.getElementById('hostels');
        if (targetSec) targetSec.scrollIntoView({ behavior: 'smooth', block: 'start' });
      });
    }
    if (heroQ) {
      heroQ.addEventListener('input', () => {
        state.q = heroQ.value;
        scheduleFetch();
      });
    }

    document.querySelectorAll('.hf-dd').forEach((dd) => {
      const key = dd.getAttribute('data-dd');
      const trigger = dd.querySelector('.hf-dd-trigger');
      const menu = dd.querySelector('.hf-dd-menu');
      if (!key || !trigger || !menu) return;

      trigger.addEventListener('click', (e) => {
        e.stopPropagation();
        const willOpen = !dd.classList.contains('is-open');
        closeAllDropdowns(willOpen ? dd : null);
        dd.classList.toggle('is-open', willOpen);
        trigger.setAttribute('aria-expanded', willOpen ? 'true' : 'false');
        menu.hidden = !willOpen;
        if (willOpen) {
          const sel = menu.querySelector('.is-selected') || menu.querySelector('[data-dd-opt]');
          if (sel) sel.focus();
        }
      });

      menu.addEventListener('click', (e) => {
        const opt = e.target instanceof Element ? e.target.closest('[data-dd-opt]') : null;
        if (!opt) return;
        e.stopPropagation();
        const val = opt.getAttribute('data-dd-opt') || 'all';
        if (key === 'city') state.city = val;
        else if (key === 'category') state.category = val;
        else if (key === 'roomType') state.roomType = val;
        syncInputsFromState();
        closeAllDropdowns();
        trigger.focus();
        fetchLiveHostels();
      });

      menu.addEventListener('keydown', (e) => {
        const opts = Array.from(menu.querySelectorAll('[data-dd-opt]'));
        const idx = opts.indexOf(document.activeElement);
        if (e.key === 'ArrowDown') {
          e.preventDefault();
          const next = opts[(idx + 1) % opts.length];
          if (next) next.focus();
        } else if (e.key === 'ArrowUp') {
          e.preventDefault();
          const prev = opts[(idx - 1 + opts.length) % opts.length];
          if (prev) prev.focus();
        } else if (e.key === 'Escape') {
          e.preventDefault();
          closeAllDropdowns();
          trigger.focus();
        }
      });
    });

    document.addEventListener('click', (e) => {
      if (!(e.target instanceof Element) || !e.target.closest('.hf-dd')) {
        closeAllDropdowns();
      }
    });

    const grid = document.getElementById('hostelsGrid');
    if (grid) {
      grid.addEventListener('click', (e) => {
        const target = e.target;
        if (!(target instanceof Element)) return;
        if (target.closest('[data-reset-filters]')) { resetAllFilters(); return; }
        const stepBtn = target.closest('[data-photo-step]');
        if (stepBtn) {
          e.stopPropagation();
          const id = Number(stepBtn.getAttribute('data-id'));
          const step = Number(stepBtn.getAttribute('data-photo-step'));
          const hostel = state.hostels.find((x) => Number(x.id) === id);
          if (!hostel || !Array.isArray(hostel.photos) || hostel.photos.length < 2) return;
          const cur = state.photoIndex[id] || 0;
          state.photoIndex[id] = (cur + step + hostel.photos.length) % hostel.photos.length;
          renderGrid();
          return;
        }
        const saveBtn = target.closest('[data-toggle-save]');
        if (saveBtn) {
          e.stopPropagation();
          const id = Number(saveBtn.getAttribute('data-toggle-save'));
          if (state.savedIds.has(id)) {
            state.savedIds.delete(id);
            showToast('Removed from shortlist');
          } else {
            state.savedIds.add(id);
            showToast('Added to shortlist');
          }
          persistSavedIds();
          updateSavedCounters();
          renderGrid();
          return;
        }
        const openEl = target.closest('[data-open-modal]');
        if (openEl) openModal(Number(openEl.getAttribute('data-open-modal')));
      });
    }

    const modalBackdrop = document.getElementById('hostelModal');
    if (modalBackdrop) {
      modalBackdrop.addEventListener('click', (e) => {
        if (e.target === modalBackdrop) { closeModal(); return; }
        const thumb = e.target instanceof Element ? e.target.closest('[data-modal-thumb]') : null;
        if (thumb) {
          const url = thumb.getAttribute('data-modal-thumb');
          const mainImg = document.getElementById('modalMainPhoto');
          if (mainImg && url) mainImg.src = url;
          modalBackdrop.querySelectorAll('[data-modal-thumb]').forEach((img) => img.classList.toggle('active', img === thumb));
        }
      });
    }
    const modalClose = document.getElementById('modalCloseBtn');
    if (modalClose) modalClose.addEventListener('click', closeModal);
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        closeAllDropdowns();
        closeModal();
      }
    });

    document.querySelectorAll('[data-role-tab]').forEach((tab) => {
      tab.addEventListener('click', () => {
        state.processRole = tab.getAttribute('data-role-tab') || 'seeker';
        state.processStep = 0;
        document.querySelectorAll('[data-role-tab]').forEach((t) => {
          const on = t === tab;
          t.classList.toggle('active', on);
          t.setAttribute('aria-selected', on ? 'true' : 'false');
        });
        renderProcessStage();
      });
    });

    const procNodes = document.getElementById('processNodes');
    if (procNodes) {
      procNodes.addEventListener('click', (e) => {
        const node = e.target instanceof Element ? e.target.closest('[data-proc-idx]') : null;
        if (!node) return;
        state.processStep = Number(node.getAttribute('data-proc-idx')) || 0;
        renderProcessStage();
      });
    }
    const procPrev = document.getElementById('procPrev');
    if (procPrev) procPrev.addEventListener('click', () => { state.processStep = Math.max(0, state.processStep - 1); renderProcessStage(); });
    const procNext = document.getElementById('procNext');
    if (procNext) {
      procNext.addEventListener('click', () => {
        const steps = PROCESS_STEPS[state.processRole] || PROCESS_STEPS.seeker;
        state.processStep = (state.processStep + 1) % steps.length;
        renderProcessStage();
      });
    }

    document.querySelectorAll('[data-faq-btn]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const item = btn.closest('.faq-item');
        if (!item) return;
        const wasOpen = item.classList.contains('open');
        document.querySelectorAll('.faq-item.open').forEach((openItem) => {
          openItem.classList.remove('open');
          const b = openItem.querySelector('[data-faq-btn]');
          if (b) b.setAttribute('aria-expanded', 'false');
        });
        if (!wasOpen) {
          item.classList.add('open');
          btn.setAttribute('aria-expanded', 'true');
        }
      });
    });

    document.querySelectorAll('[data-apk-download]').forEach((link) => {
      link.addEventListener('click', (e) => {
        if (!boot.apkAvailable) {
          e.preventDefault();
          showToast('Android APK build is being published. Check back shortly.');
          return;
        }
        showToast('Downloading Hostel-Finder.apk…');
      });
    });
  }

  initNavigation();
  renderProcessStage();
  updateSavedCounters();
  syncInputsFromState();
  renderGrid();
  bindEvents();
  if (state.q) fetchLiveHostels();
})();
