"use strict";
(function(){
var API = (window.HH_ADMIN_CONFIG && window.HH_ADMIN_CONFIG.apiBase) || "../api/v1";
var TOKEN_KEY = "hh_admin_token";
var THEME_KEY = "hh_theme";
var VALID_THEMES = ["auto", "day", "morning", "sunset", "night"];
var THEME_LABELS = { auto: "Auto Time", day: "Daytime", morning: "Morning", sunset: "Sunset", night: "Night" };
var THEME_HOURS = { day: 12.0, morning: 7.0, sunset: 17.75, night: 22.0 };
var prefersReduced = function(){ return window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches; };

var P={
 home:'<path d="M3 10.5 12 3l9 7.5"/><path d="M5 9.5V21h14V9.5"/><path d="M9.5 21v-6h5v6"/>',
 pin:'<path d="M12 21s-7-5.6-7-11a7 7 0 1 1 14 0c0 5.4-7 11-7 11Z"/><circle cx="12" cy="10" r="2.6"/>',
 shield:'<path d="M12 3l7 2.6v5.2c0 4.6-3 8-7 10.2-4-2.2-7-5.6-7-10.2V5.6Z"/><path d="m9 11.6 2.2 2.2L15.4 9.6"/>',
 phone:'<rect x="7" y="2.5" width="10" height="19" rx="2.4"/><path d="M11 18.6h2"/>',
 cap:'<path d="m12 4 10 4.5-10 4.5L2 8.5Z"/><path d="M6 11v5c0 1.7 2.7 3 6 3s6-1.3 6-3v-5"/><path d="M22 8.5V15"/>',
 building:'<rect x="5" y="3" width="14" height="18" rx="1.5"/><path d="M9 7h2m2 0h2M9 11h2m2 0h2M9 15h2m2 0h2"/><path d="M10 21v-3h4v3"/>',
 eye:'<path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12Z"/><circle cx="12" cy="12" r="3"/>',
 grid:'<rect x="3.5" y="3.5" width="7" height="7" rx="1.6"/><rect x="13.5" y="3.5" width="7" height="7" rx="1.6"/><rect x="3.5" y="13.5" width="7" height="7" rx="1.6"/><rect x="13.5" y="13.5" width="7" height="7" rx="1.6"/>',
 chev:'<path d="m9 5 7 7-7 7"/>',
 search:'<circle cx="11" cy="11" r="7"/><path d="m20.5 20.5-4.6-4.6"/>',
 bell:'<path d="M6 16v-5a6 6 0 1 1 12 0v5l1.6 3H4.4Z"/><path d="M10 21a2.2 2.2 0 0 0 4 0"/>',
 sliders:'<path d="M4 7h9m4 0h3M4 17h3m4 0h9"/><circle cx="15" cy="7" r="2.2"/><circle cx="9" cy="17" r="2.2"/>',
 heart:'<path d="M12 20.5S3.5 15.4 3.5 9.6A4.6 4.6 0 0 1 12 6.7a4.6 4.6 0 0 1 8.5 2.9c0 5.8-8.5 10.9-8.5 10.9Z"/>',
 star:'<path d="m12 3.5 2.6 5.3 5.9.9-4.3 4.1 1 5.8-5.2-2.7-5.2 2.7 1-5.8L3.5 9.7l5.9-.9Z"/>',
 user:'<circle cx="12" cy="8" r="4"/><path d="M4.5 20.5c1.4-3.4 4.2-5 7.5-5s6.1 1.6 7.5 5"/>',
 users:'<circle cx="9" cy="8.5" r="3.5"/><path d="M2.8 20c1.1-3 3.4-4.5 6.2-4.5s5.1 1.5 6.2 4.5"/><path d="M16 5.4a3.5 3.5 0 0 1 0 6.2M18.4 15.8c1.3.7 2.3 2 2.9 4.2"/>',
 file:'<path d="M6 2.5h8L19 7.5v14H6Z"/><path d="M13.5 2.5v5.5H19"/><path d="M9 13h6M9 17h6"/>',
 wallet:'<rect x="2.5" y="6" width="19" height="13" rx="2.5"/><path d="M2.5 10h19"/><circle cx="17" cy="15" r="1.1"/>',
 check:'<path d="m4.5 12.5 5 5 10-11"/>',
 x:'<path d="M5 5l14 14M19 5 5 19"/>',
 flag:'<path d="M5 21V4"/><path d="M5 4.5c4-2 7 2 12 0v9c-5 2-8-2-12 0"/>',
 message:'<path d="M21 12a8 8 0 0 1-8 8H4l2.2-2.9A8 8 0 1 1 21 12Z"/><path d="M8.5 11h7M8.5 14.5h4"/>',
 gear:'<circle cx="12" cy="12" r="3.2"/><path d="M12 2.8v3M12 18.2v3M2.8 12h3M18.2 12h3M5.5 5.5l2.1 2.1M16.4 16.4l2.1 2.1M18.5 5.5l-2.1 2.1M7.6 16.4l-2.1 2.1"/>',
 logout:'<path d="M9 21H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h3"/><path d="m16 17 5-5-5-5M21 12H9"/>',
 clock:'<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3.5 2"/>',
 chart:'<path d="M4 20V10M10 20V4M16 20v-8M22 20H2"/>',
 pause:'<path d="M9 5v14M15 5v14"/>',
 play:'<path d="M7 4.5v15l13-7.5Z"/>',
 trash:'<path d="M4 7h16M9 7V4h6v3M6.5 7l1 13.5h9l1-13.5"/><path d="M10 11v6M14 11v6"/>',
 plus:'<path d="M12 5v14M5 12h14"/>',
 download:'<path d="M12 3v12m0 0 4.5-4.5M12 15 7.5 10.5"/><path d="M4 19.5h16"/>',
 badge:'<circle cx="12" cy="10" r="6.5"/><path d="m9.2 10 2 2 3.6-3.8"/><path d="m8.5 15.5-1.8 5 5.3-2.6 5.3 2.6-1.8-5"/>',
 mega:'<path d="m3 11 14-6v14L3 13Z"/><path d="M7 13.5V19a1.8 1.8 0 0 0 3.6 0v-4.2"/><path d="M20.5 9.5a4 4 0 0 1 0 5"/>',
 bed:'<path d="M3 18v-8M3 14h18v4M3 16h18"/><circle cx="7.5" cy="11.5" r="2"/><path d="M21 14v-2.5A2.5 2.5 0 0 0 18.5 9H12v5"/>',
 call:'<path d="M5 3.5h4l1.5 5-2.5 2a13 13 0 0 0 5.5 5.5l2-2.5 5 1.5v4a2 2 0 0 1-2.2 2A17.5 17.5 0 0 1 3 5.7 2 2 0 0 1 5 3.5Z"/>',
 lock:'<rect x="5" y="10.5" width="14" height="10" rx="2"/><path d="M8 10.5V7.5a4 4 0 0 1 8 0v3"/><circle cx="12" cy="15.5" r="1.4"/>',
 mail:'<rect x="3" y="5.5" width="18" height="13" rx="2"/><path d="m3.5 7 8.5 6 8.5-6"/>',
 alert:'<path d="M10.29 3.86 1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0Z"/><line x1="12" y1="9" x2="12" y2="13"/><line x1="12" y1="17" x2="12.01" y2="17"/>'
};

function ic(n,s){s=s||19;return '<svg width="'+s+'" height="'+s+'" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'+(P[n]||"")+'</svg>'}
document.querySelectorAll("[data-ic]").forEach(function(el){el.innerHTML=ic(el.dataset.ic,18)});
var notifBtnEl=document.getElementById("notifBtn");
if(notifBtnEl) notifBtnEl.innerHTML=ic("bell",19)+'<span class="dot" id="notifDot" style="display:none"></span>';

var SEEKER_TYPES=["Student","Working person","Other seeker"];
var CITIES=[];
var hostels=[], seekers=[], owners=[], applications=[], payments=[], verifReqs=[], promotions=[], reports=[], reviews=[], supportTickets=[], cities=[], activity=[];
var settings={commission:0,verification:2500,promotion:1500,autoApprove:false,maintenance:false,banner:""};
var rangeStats={apps:0,revenue:0,dues:0,contacts:0,totalCalls:0,totalContacts:0};
var chartMonths=["Jul","Aug","Sep","Oct","Nov","Dec"];
var chartRevenue=[0,0,0,0,0,0];
var chartApps=[0,0,0,0,0,0];
var adminUser={name:"Admin",email:""};
var forgotStep=1;
var syncInterval=null;
var receiptTimer=null;
var lastFocusedBeforeModal=null;
var activeHoldCleanup=null;
var activeDocBlobUrls=[];

var state={
  view:"admin-login",
  adminAuthed:false,
  adminPage:"overview",
  query:"",
  fCity:"All cities",
  fStatus:"All statuses",
  fVerified:"All",
  fSeekerType:"All types",
  fAppType:"All types",
  range:"This month",
  highlightKey:null
};

function $(s){return document.querySelector(s)}
function esc(s){return String(s==null?"":s).replace(/[&<>"']/g,function(c){return{"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]})}
function money(n){return "Rs "+Number(n||0).toLocaleString("en-PK")}
function hostel(id){return hostels.find(function(h){return h.id===id})}
function initials(n){return String(n||"A").trim().split(/\s+/).map(function(w){return w[0]}).slice(0,2).join("").toUpperCase()}

var toastTimer;
function toast(msg){
  var t=$("#toast");
  if(!t) return;
  t.textContent=msg;
  t.classList.add("show");
  clearTimeout(toastTimer);
  toastTimer=setTimeout(function(){t.classList.remove("show")},3000);
}

/* ================= 01 · Live Day-Night Time Theme Picker ================= */
function updateLiveTimePills(){
  var now = new Date();
  var h = now.getHours();
  var m = String(now.getMinutes()).padStart(2, "0");
  var period = h >= 12 ? "PM" : "AM";
  var h12 = h % 12 === 0 ? 12 : h % 12;
  var txt = h12 + ":" + m + " " + period;
  document.querySelectorAll("[data-live-time]").forEach(function(el){
    el.textContent = txt;
  });
}

function applyTheme(theme, preserveExistingOverride){
  var t = VALID_THEMES.indexOf(theme) !== -1 ? theme : "auto";
  var engine = window.HF_TIME_THEME;
  if(t === "auto"){
    if(!preserveExistingOverride && engine && typeof engine.clearPreview === "function") engine.clearPreview();
  } else if(engine && typeof engine.setPreviewHour === "function"){
    engine.setPreviewHour(THEME_HOURS[t]);
  }
  document.querySelectorAll("[data-theme-opt]").forEach(function(btn){
    btn.setAttribute("aria-checked", btn.getAttribute("data-theme-opt") === t ? "true" : "false");
  });
  var labelText = THEME_LABELS[t] || "Auto Time";
  document.querySelectorAll("[data-theme-label]").forEach(function(el){
    el.textContent = labelText;
  });
  if(state.adminAuthed && state.adminPage === "overview") renderAdmin();
}

function initThemePickers(){
  updateLiveTimePills();
  setInterval(updateLiveTimePills, 15000);
  // Default ALWAYS to live Auto Time on load/reload (without clobbering localhost ?__hf_time= dev test param)
  applyTheme("auto", true);
  document.querySelectorAll("[data-theme-wrap]").forEach(function(wrap){
    var trig = wrap.querySelector("[data-theme-trigger]");
    var pop = wrap.querySelector("[data-theme-popover]");
    if(!trig || !pop) return;
    trig.addEventListener("click", function(e){
      e.stopPropagation();
      var willOpen = pop.hidden;
      document.querySelectorAll("[data-theme-popover]").forEach(function(p){ p.hidden = true; });
      document.querySelectorAll("[data-theme-trigger]").forEach(function(b){ b.setAttribute("aria-expanded","false"); });
      var np = document.getElementById("notifPanel");
      if(np) np.hidden = true;
      pop.hidden = !willOpen;
      trig.setAttribute("aria-expanded", willOpen ? "true" : "false");
    });
    pop.addEventListener("click", function(e){
      var opt = e.target.closest("[data-theme-opt]");
      if(!opt) return;
      var picked = opt.getAttribute("data-theme-opt") || "auto";
      applyTheme(picked);
      pop.hidden = true;
      trig.setAttribute("aria-expanded", "false");
      toast("Theme switched to " + (THEME_LABELS[picked] || picked));
    });
  });
  document.addEventListener("click", function(e){
    if(!e.target.closest("[data-theme-wrap]")){
      document.querySelectorAll("[data-theme-popover]").forEach(function(p){ p.hidden = true; });
      document.querySelectorAll("[data-theme-trigger]").forEach(function(b){ b.setAttribute("aria-expanded","false"); });
    }
  });
}

/* ================= 05 · Subtle Clipped Particle Chain ================= */
function initParticles(canvasId){
  var canvas = document.getElementById(canvasId);
  if(!canvas || prefersReduced()) return;
  var ctx = canvas.getContext("2d");
  if(!ctx) return;

  var nodes = [];
  for(var i=0;i<12;i++){
    nodes.push({ bx:(0.06+(i*0.078)%0.88), by:(0.18+(i*0.31)%0.68), phase:i*1.2, speed:0.22+(i%3)*0.09, r:i%3===0?1.9:1.3 });
  }
  var rafId=0, visible=true, width=0, height=0;

  function resize(){
    var rect = canvas.getBoundingClientRect();
    width = rect.width; height = rect.height;
    if(width < 2 || height < 2) return;
    var dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.round(width*dpr);
    canvas.height = Math.round(height*dpr);
    ctx.setTransform(dpr,0,0,dpr,0,0);
  }
  function draw(ts){
    if(!visible || document.hidden || prefersReduced()){ rafId=0; return; }
    if(width < 2 || height < 2){ resize(); }
    var t = ts * 0.0004;
    ctx.clearRect(0,0,width,height);
    var pts = nodes.map(function(n){
      return {
        x: n.bx * width + Math.sin(t * n.speed * 4 + n.phase) * 10,
        y: n.by * height + Math.cos(t * n.speed * 3 + n.phase) * 7,
        a: 0.18 + 0.34 * (0.5 + 0.5 * Math.sin(t * 4.5 + n.phase)),
        r: n.r
      };
    });
    ctx.strokeStyle = "rgba(255,255,255,0.12)";
    ctx.lineWidth = 1;
    for(var j=0;j<pts.length-1;j++){
      var dx=pts[j+1].x-pts[j].x, dy=pts[j+1].y-pts[j].y;
      if(dx*dx+dy*dy < 260*260){
        ctx.beginPath(); ctx.moveTo(pts[j].x, pts[j].y); ctx.lineTo(pts[j+1].x, pts[j+1].y); ctx.stroke();
      }
    }
    pts.forEach(function(p){
      ctx.fillStyle = "rgba(255,255,255,"+p.a.toFixed(2)+")";
      ctx.beginPath(); ctx.arc(p.x,p.y,p.r,0,Math.PI*2); ctx.fill();
    });
    rafId = requestAnimationFrame(draw);
  }
  function start(){ if(!rafId && visible && !document.hidden && !prefersReduced()) rafId = requestAnimationFrame(draw); }
  resize();
  window.addEventListener("resize", resize, {passive:true});
  document.addEventListener("visibilitychange", function(){
    if(document.hidden && rafId){ cancelAnimationFrame(rafId); rafId=0; } else start();
  });
  if("IntersectionObserver" in window){
    var io = new IntersectionObserver(function(entries){
      visible = Boolean(entries[0] && entries[0].isIntersecting);
      if(!visible && rafId){ cancelAnimationFrame(rafId); rafId=0; } else { resize(); start(); }
    });
    io.observe(canvas);
  }
  start();
}

/* ================= 10 · Specific Confirmation Receipt Banner ================= */
function showReceipt(msg){
  var el = $("#receiptBanner");
  if(!el) return;
  el.innerHTML =
    '<svg class="receipt-check" viewBox="0 0 28 28" aria-hidden="true"><circle cx="14" cy="14" r="12"/><path d="M8.5 14.5l3.8 3.8L20 10.5"/></svg>' +
    '<span>' + esc(msg) + '</span>';
  el.hidden = false;
  clearTimeout(receiptTimer);
  receiptTimer = setTimeout(function(){ el.hidden = true; }, 5400);
}

/* ================= Auth Storage & API ================= */
function getToken(){return localStorage.getItem(TOKEN_KEY) || sessionStorage.getItem(TOKEN_KEY) || ""}
function setToken(tok, remember){
  localStorage.removeItem(TOKEN_KEY);
  sessionStorage.removeItem(TOKEN_KEY);
  if(tok){ (remember ? localStorage : sessionStorage).setItem(TOKEN_KEY, tok); }
}

async function apiFetch(path, opts){
  opts = opts || {};
  var headers = Object.assign({"Accept":"application/json"}, opts.headers || {});
  var tok = getToken();
  if(tok) headers["Authorization"] = "Bearer " + tok;
  if(opts.body && !(opts.body instanceof FormData)){
    headers["Content-Type"] = "application/json";
    opts.body = JSON.stringify(opts.body);
  }
  var res = await fetch(API + path, Object.assign({credentials:"include"}, opts, {headers:headers}));
  var data = {};
  try { data = await res.json(); } catch(_) {}
  if(res.status === 401 && path !== "/admin/login" && path !== "/admin/forgot-password" && path !== "/admin/reset-password"){
    setToken("", false);
    state.adminAuthed = false;
    show("admin-login");
    throw new Error(data.message || "Session expired — please sign in again.");
  }
  if(!res.ok){
    throw new Error(data.message || ("Request failed (" + res.status + ")"));
  }
  return data;
}

function hydrateData(d){
  if(d.admin){
    adminUser = d.admin;
    var ini = initials(adminUser.name);
    var iniEl = $("#topAdminInitials");
    var nameEl = $("#topAdminName");
    var avBtn = $("#topAdminAvatar");
    if(iniEl) iniEl.textContent = ini;
    if(nameEl) nameEl.textContent = (adminUser.name || "Admin").split(" ")[0];
    if(avBtn) avBtn.title = adminUser.name + " — Super Admin";
  }
  if(d.settings) settings = d.settings;
  cities = d.cities || [];
  CITIES = cities.map(function(c){return c.name});
  hostels = d.hostels || [];
  seekers = d.seekers || [];
  owners = d.owners || [];
  applications = d.applications || [];
  payments = d.payments || [];
  verifReqs = d.verifReqs || [];
  promotions = d.promotions || [];
  reports = d.reports || [];
  reviews = d.reviews || [];
  supportTickets = d.supportTickets || [];
  activity = d.activity || [];
  if(d.rangeStats) rangeStats = d.rangeStats;
  if(d.chart){
    chartMonths = d.chart.months || chartMonths;
    chartRevenue = d.chart.revenue || chartRevenue;
    chartApps = d.chart.apps || chartApps;
  }
}

async function loadOverview(){
  var q = "?range=" + encodeURIComponent(state.range || "This month");
  var data = await apiFetch("/admin/overview" + q);
  hydrateData(data);
  renderAdmin();
}

function startLiveSync(){
  if(syncInterval) clearInterval(syncInterval);
  syncInterval = setInterval(function(){
    if(!state.adminAuthed || document.hidden) return;
    if($("#modalRoot").innerHTML.trim() !== "") return;
    var active = document.activeElement;
    if(active && (active.tagName === "INPUT" || active.tagName === "TEXTAREA" || active.tagName === "SELECT")) return;
    loadOverview().catch(function(){});
  }, 20000);
}

function statusPill(s){
 var map={approved:["green","Approved"],pending:["amber","Pending approval"],paused:["grey","Paused"],rejected:["red","Rejected"],removed:["red","Removed"],
 active:["green","Active"],suspended:["red","Suspended"],placed:["green","Placed"],accepted:["blue","Accepted"],due:["amber","Due"],paid:["green","Paid"],
 open:["amber","Open"],resolved:["green","Resolved"],dismissed:["grey","Dismissed"],reported:["amber","Reported"],published:["green","Published"],
 hidden:["grey","Hidden"],expired:["grey","Expired"],unpaid:["red","Fee unpaid"]};
 var m=map[s]||["grey",s];return '<span class="pill '+m[0]+'">'+m[1]+'</span>';
}
function verifiedPill(h){return h.verified?'<span class="pill teal">'+ic("shield",13)+' Verified</span>':'<span class="pill grey">Not verified</span>'}
function seekerDetailLabel(type){
 return type==="Student"?"University":type==="Working person"?"Organization":"Reason for stay";
}
function seekerTypePill(type){
 var cls=type==="Student"?"blue":type==="Working person"?"teal":"amber";
 return '<span class="pill '+cls+'">'+esc(type)+'</span>';
}
function appSeeker(a){
 return {name:a.seeker,type:a.seekerType||"Student",detail:a.seekerDetail||"—"};
}
function seekerTypeOptions(cur){
 return ["All types"].concat(SEEKER_TYPES).map(function(t){
  return '<option'+(t===cur?" selected":"")+'>'+t+'</option>'}).join("");
}

/* ================= Modal Focus Trap & 11 · Hold-to-Confirm Destructive Dialog ================= */
function closeModal(){
  if(activeHoldCleanup){ activeHoldCleanup(); activeHoldCleanup=null; }
  while(activeDocBlobUrls.length){ try{ URL.revokeObjectURL(activeDocBlobUrls.pop()); }catch(_){} }
  $("#modalRoot").innerHTML="";
  if(lastFocusedBeforeModal && typeof lastFocusedBeforeModal.focus === "function"){
    try { lastFocusedBeforeModal.focus(); } catch(_) {}
  }
  lastFocusedBeforeModal = null;
}

function docStatusPill(st){
  var s = String(st || "none").toLowerCase();
  if(s==="approved") return '<span class="pill teal">'+ic("check",12)+' Doc approved</span>';
  if(s==="pending") return '<span class="pill amber">Doc pending</span>';
  if(s==="rejected") return '<span class="pill red">Doc rejected</span>';
  return '<span class="pill grey">No doc</span>';
}

async function openProtectedDocModal(title, subtitle, docs, footerHtml){
  var bodySlots = docs.map(function(d, idx){
    return '<div style="margin-bottom:14px">' +
      '<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:6px">' +
        '<b style="font-size:13px;color:var(--ink)">'+esc(d.label)+'</b>' +
        '<span id="docMeta'+idx+'" class="mut small">Loading…</span>' +
      '</div>' +
      '<div id="docSlot'+idx+'" style="min-height:140px;border:1px solid var(--line);border-radius:12px;background:var(--subtle-color,rgba(0,0,0,.03));display:flex;align-items:center;justify-content:center;overflow:hidden;padding:8px">' +
        '<span class="mut small">Fetching secure document…</span>' +
      '</div>' +
    '</div>';
  }).join("");

  openModal(
    '<button type="button" class="icon-btn x" data-action="close-modal" aria-label="Close">'+ic("x",17)+'</button>' +
    '<h3>'+esc(title)+'</h3>' +
    (subtitle ? '<p class="mut" style="margin-bottom:14px">'+subtitle+'</p>' : '<div style="height:12px"></div>') +
    bodySlots +
    (footerHtml || '<div class="modal-actions"><button type="button" class="btn ghost" data-action="close-modal">Close</button></div>'),
    true
  );

  for(var i=0;i<docs.length;i++){
    (async function(idx, doc){
      var slot = document.getElementById("docSlot"+idx);
      var meta = document.getElementById("docMeta"+idx);
      try {
        var headers = {};
        var tok = getToken();
        if(tok) headers["Authorization"] = "Bearer " + tok;
        var res = await fetch(API + doc.path, { headers: headers, credentials: "include" });
        if(!res.ok) throw new Error("Unable to load document ("+res.status+")");
        var blob = await res.blob();
        var url = URL.createObjectURL(blob);
        activeDocBlobUrls.push(url);
        if(!slot) return;
        var isPdf = (blob.type || "").indexOf("pdf") !== -1;
        if(meta) meta.innerHTML = '<a href="'+url+'" download="'+esc(doc.filename||"document")+'" style="color:var(--accent,var(--text-accent));font-weight:700;text-decoration:none">Download</a>';
        if(isPdf){
          slot.innerHTML = '<iframe src="'+url+'" style="width:100%;height:420px;border:0;border-radius:8px;background:#fff" title="'+esc(doc.label)+'"></iframe>';
        } else {
          slot.innerHTML = '<img src="'+url+'" alt="'+esc(doc.label)+'" style="max-width:100%;max-height:420px;object-fit:contain;border-radius:8px;display:block">';
        }
      } catch(err){
        if(meta) meta.textContent = "Error";
        if(slot) slot.innerHTML = '<span style="color:var(--red,#dc2626);font-size:13px;font-weight:600">'+esc(err.message||"Failed to load document")+'</span>';
      }
    })(i, docs[i]);
  }
}

function openModal(html, wide){
  lastFocusedBeforeModal = document.activeElement;
  $("#modalRoot").innerHTML='<div class="overlay" data-action="overlay"><div class="modal'+(wide?" wide":"")+'" role="dialog" aria-modal="true">'+html+'</div></div>';
  var dialog = $("#modalRoot .modal");
  if(dialog){
    var safeBtn = dialog.querySelector("[data-focus-safe]") || dialog.querySelector("button");
    if(safeBtn) safeBtn.focus();
  }
}

function openHoldConfirmModal(opts){
  var title = opts.title || "Confirm permanent action";
  var itemName = opts.itemName || "";
  var consequence = opts.consequence || "This action cannot be easily undone.";
  var holdLabel = opts.holdLabel || "Hold to delete · 2s";
  var busyLabel = opts.busyLabel || "Processing…";
  var altLabel = opts.altLabel || "Confirm permanently";
  var onCommit = opts.onCommit;

  openModal(
    '<button class="icon-btn x" data-action="close-modal" aria-label="Close">' + ic("x", 17) + '</button>' +
    '<div class="danger-head"><span class="danger-icon">' + ic("alert", 20) + '</span><h3>' + esc(title) + '</h3></div>' +
    '<p style="margin-bottom:8px;font-weight:700">' + esc(itemName) + '</p>' +
    '<p class="mut" style="font-size:14px;line-height:1.55">' + esc(consequence) + '</p>' +
    '<div class="login-error" id="holdError" role="alert" hidden style="margin-top:14px"></div>' +
    '<div class="modal-actions">' +
      '<button type="button" class="btn ghost" data-action="close-modal" data-focus-safe>Cancel</button>' +
      '<button type="button" class="hold-btn" id="holdConfirmBtn" aria-describedby="holdHint">' +
        '<span class="hold-fill" id="holdFill"></span>' +
        '<span class="hold-label" id="holdText">' + esc(holdLabel) + '</span>' +
      '</button>' +
    '</div>' +
    '<div class="hold-alt" id="holdHint">' +
      '<label><input type="checkbox" id="holdAltCheck"> Unable to hold? Tick to unlock explicit confirmation button</label>' +
      '<div id="holdAltWrap" hidden style="margin-top:10px">' +
        '<button type="button" class="btn danger sm" id="holdAltCommit">' + esc(altLabel) + '</button>' +
      '</div>' +
    '</div>'
  );

  var btn = $("#holdConfirmBtn");
  var fill = $("#holdFill");
  var txt = $("#holdText");
  var errBox = $("#holdError");
  var altCheck = $("#holdAltCheck");
  var altWrap = $("#holdAltWrap");
  var altBtn = $("#holdAltCommit");
  if(!btn || !fill || !txt) return;

  var DURATION = 2000;
  var startTs = 0;
  var rafId = 0;
  var holding = false;
  var committed = false;
  var locked = false;

  function resetHold(){
    if(rafId){ cancelAnimationFrame(rafId); rafId = 0; }
    holding = false;
    startTs = 0;
    if(!locked){
      fill.style.transform = "scaleX(0)";
      btn.classList.remove("holding");
      txt.textContent = holdLabel;
    }
  }

  async function triggerCommit(){
    if(committed || locked) return;
    committed = true;
    locked = true;
    if(rafId){ cancelAnimationFrame(rafId); rafId = 0; }
    fill.style.transform = "scaleX(1)";
    btn.classList.add("holding");
    btn.disabled = true;
    if(altBtn) altBtn.disabled = true;
    txt.textContent = busyLabel;
    if(errBox) errBox.hidden = true;
    try {
      await onCommit();
    } catch(err){
      committed = false;
      locked = false;
      btn.disabled = false;
      if(altBtn) altBtn.disabled = false;
      resetHold();
      if(errBox){
        errBox.textContent = (err && err.message) ? err.message + " — the item was kept. You can retry." : "Request failed — the item was kept.";
        errBox.hidden = false;
      }
    }
  }

  function step(now){
    if(!holding || locked) return;
    var elapsed = now - startTs;
    var p = Math.min(1, Math.max(0, elapsed / DURATION));
    fill.style.transform = "scaleX(" + p.toFixed(4) + ")";
    var rem = Math.max(0, (DURATION - elapsed) / 1000);
    if(p < 1){
      txt.textContent = "Hold… " + rem.toFixed(1) + "s";
      rafId = requestAnimationFrame(step);
    } else {
      triggerCommit();
    }
  }

  function beginHold(e){
    if(locked || committed) return;
    if(e.type === "pointerdown" && e.button !== 0) return;
    if(e.type === "keydown"){
      if(e.repeat || (e.key !== " " && e.key !== "Enter")) return;
      e.preventDefault();
    }
    if(holding) return;
    holding = true;
    startTs = performance.now();
    btn.classList.add("holding");
    if(e.type === "pointerdown" && btn.setPointerCapture){
      try { btn.setPointerCapture(e.pointerId); } catch(_) {}
    }
    rafId = requestAnimationFrame(step);
  }

  function onVis(){ if(document.hidden) resetHold(); }

  btn.addEventListener("pointerdown", beginHold);
  btn.addEventListener("pointerup", resetHold);
  btn.addEventListener("pointerleave", resetHold);
  btn.addEventListener("pointercancel", resetHold);
  btn.addEventListener("lostpointercapture", resetHold);
  btn.addEventListener("keydown", beginHold);
  btn.addEventListener("keyup", resetHold);
  btn.addEventListener("blur", resetHold);
  // Prevent ordinary click from bypassing the 2-second hold
  btn.addEventListener("click", function(e){ e.preventDefault(); e.stopPropagation(); });
  document.addEventListener("visibilitychange", onVis);

  if(altCheck && altWrap && altBtn){
    altCheck.addEventListener("change", function(){
      altWrap.hidden = !altCheck.checked;
    });
    altBtn.addEventListener("click", function(){
      if(altCheck.checked) triggerCommit();
    });
  }

  activeHoldCleanup = function(){
    resetHold();
    document.removeEventListener("visibilitychange", onVis);
  };
}

/* ================= 07 · Mirrored Sliding Auth Transition ================= */
var curtainTimer = null;
function setForgotMode(on){
  clearLoginMessages();
  forgotStep = 1;
  $("#resetCodeFields").hidden = true;
  $("#resendCodeBtn").hidden = true;
  $("#forgotSubmit").textContent = "Send reset link";
  $("#resetCode").value = "";
  $("#resetNewPass").value = "";

  var stage = $("#authStage");
  var loginPane = $("#loginPane");
  var resetPane = $("#resetPane");
  var inner = $("#curtainInner");
  var badge = $("#curtainBadge");
  var title = $("#curtainTitle");
  var copy = $("#curtainCopy");
  var swBtn = $("#curtainSwitchBtn");

  if(on){
    $("#forgotEmail").value = $("#loginEmail").value.trim();
  }

  if(stage) stage.setAttribute("data-mode", on ? "reset" : "login");
  if(loginPane) loginPane.inert = !!on;
  if(resetPane) resetPane.inert = !on;

  if(inner && !prefersReduced()){
    clearTimeout(curtainTimer);
    inner.style.setProperty("--dir-x", on ? "-22px" : "22px");
    inner.classList.add("departing");
    curtainTimer = setTimeout(function(){
      if(badge) badge.textContent = on ? "Password Recovery" : "Hostel Finder Control";
      if(title) title.textContent = on ? "Remembered your password?" : "Need to recover access?";
      if(copy) copy.textContent = on
        ? "Return to admin sign-in to manage hostel approvals, owner identity verification, and platform settings."
        : "Request a secure email reset link or 6-digit verification code to update your admin password safely.";
      if(swBtn) swBtn.textContent = on ? "Back to sign in" : "Reset password";
      inner.style.setProperty("--dir-x", on ? "22px" : "-22px");
      requestAnimationFrame(function(){ inner.classList.remove("departing"); });
    }, 290);
  } else {
    if(badge) badge.textContent = on ? "Password Recovery" : "Hostel Finder Control";
    if(title) title.textContent = on ? "Remembered your password?" : "Need to recover access?";
    if(copy) copy.textContent = on
      ? "Return to admin sign-in to manage hostel approvals, owner identity verification, and platform settings."
      : "Request a secure email reset link or 6-digit verification code to update your admin password safely.";
    if(swBtn) swBtn.textContent = on ? "Back to sign in" : "Reset password";
  }

  setTimeout(function(){
    var target = on ? $("#forgotEmail") : $("#loginEmail");
    if(target) target.focus();
  }, prefersReduced() ? 20 : 420);
}

function show(view){
  if(view==="admin" && !state.adminAuthed) view="admin-login";
  state.view = view;
  $("#adminLogin").hidden = view !== "admin-login";
  $("#adminView").hidden = view !== "admin";
  if(view === "admin"){
    requestAnimationFrame(positionAdminPill);
  }
  window.scrollTo(0,0);
}

async function adminLogout(){
  closeModal();
  $("#notifPanel").hidden = true;
  try { await apiFetch("/admin/logout", {method:"POST"}); } catch(_) {}
  setToken("", false);
  state.adminAuthed = false;
  $("#loginPassword").value = "";
  clearLoginMessages();
  setForgotMode(false);
  show("admin-login");
  toast("Signed out — sign in again to open the admin dashboard");
}

function clearLoginMessages(){
  ["#loginError","#loginInfo","#resetError","#resetInfo","#emailErr","#passwordErr"].forEach(function(sel){
    var el = $(sel); if(el) el.hidden = true;
  });
  $("#loginEmail").removeAttribute("aria-invalid");
  $("#loginPassword").removeAttribute("aria-invalid");
}
function loginError(msg, inReset){
  var box = $(inReset ? "#resetError" : "#loginError");
  var info = $(inReset ? "#resetInfo" : "#loginInfo");
  if(box){ box.innerHTML = ic("flag",16) + "<span>" + esc(msg) + "</span>"; box.hidden = false; }
  if(info) info.hidden = true;
}
function loginInfo(msg, inReset){
  var box = $(inReset ? "#resetInfo" : "#loginInfo");
  var err = $(inReset ? "#resetError" : "#loginError");
  if(box){ box.innerHTML = ic("mail",16) + "<span>" + esc(msg) + "</span>"; box.hidden = false; }
  if(err) err.hidden = true;
}

$("#pwToggle").addEventListener("click",function(){
  var pw=$("#loginPassword"),showPw=pw.type==="password";
  pw.type=showPw?"text":"password";
  this.textContent=showPw?"Hide":"Show";
  this.setAttribute("aria-label",showPw?"Hide password":"Show password");
  this.setAttribute("aria-pressed",showPw?"true":"false");
  pw.focus();
});
$("#forgotBtn").addEventListener("click",function(){ setForgotMode(true); });
$("#backToLoginBtn").addEventListener("click",function(){ setForgotMode(false); });
$("#curtainSwitchBtn").addEventListener("click",function(){
  var isReset = $("#authStage").getAttribute("data-mode") === "reset";
  setForgotMode(!isReset);
});
$("#resetPwToggle").addEventListener("click",function(){
  var pw=$("#resetNewPass"),showPw=pw.type==="password";
  pw.type=showPw?"text":"password";
  this.textContent=showPw?"Hide":"Show";
  this.setAttribute("aria-pressed",showPw?"true":"false");
});

async function requestAdminResetCode(){
  clearLoginMessages();
  var email=$("#forgotEmail").value.trim().toLowerCase();
  if(!email||!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)){
    loginError("Enter a valid admin email address.", true); return;
  }
  var btn=$("#forgotSubmit");
  btn.disabled=true; btn.textContent="Sending link…";
  try{
    var res=await apiFetch("/admin/forgot-password",{method:"POST",body:{email:email}});
    forgotStep=2;
    $("#resetCodeFields").hidden=false;
    $("#resendCodeBtn").hidden=false;
    btn.textContent="Save new password";
    loginInfo(res.message||"Reset link sent to your email.", true);
    $("#resetCode").focus();
  }catch(err){
    loginError(err.message||"Could not send reset link.", true);
    btn.textContent=forgotStep===2?"Save new password":"Send reset link";
  }finally{
    btn.disabled=false;
  }
}
$("#resendCodeBtn").addEventListener("click",requestAdminResetCode);
$("#forgotForm").addEventListener("submit",async function(e){
  e.preventDefault();
  if(forgotStep===1){ await requestAdminResetCode(); return; }
  clearLoginMessages();
  var email=$("#forgotEmail").value.trim().toLowerCase();
  var code=$("#resetCode").value.trim();
  var password=$("#resetNewPass").value;
  if(!/^\d{6}$/.test(code)){ loginError("Enter the 6-digit verification code from your email.", true); return; }
  if(password.length<6){ loginError("New password must be at least 6 characters.", true); return; }
  var btn=$("#forgotSubmit");
  btn.disabled=true; btn.textContent="Saving…";
  try{
    var res=await apiFetch("/admin/reset-password",{method:"POST",body:{email:email,code:code,password:password}});
    $("#loginEmail").value=email;
    setForgotMode(false);
    setTimeout(function(){ loginInfo(res.message||"Password updated. Sign in with your new password.", false); }, 120);
  }catch(err){
    loginError(err.message||"Invalid or expired code.", true);
  }finally{
    btn.disabled=false;
    if(forgotStep===2) btn.textContent="Save new password";
  }
});

["loginEmail","loginPassword"].forEach(function(id){
  $("#"+id).addEventListener("input",function(){
    $("#loginError").hidden=true;
    var err=$(id==="loginEmail"?"#emailErr":"#passwordErr");
    err.hidden=true; this.removeAttribute("aria-invalid");
  });
});

$("#loginForm").addEventListener("submit",async function(e){
  e.preventDefault();
  clearLoginMessages();
  var email=$("#loginEmail").value.trim().toLowerCase();
  var password=$("#loginPassword").value;
  var valid=true;
  if(!email){
    $("#emailErr").textContent="Enter your email address."; $("#emailErr").hidden=false;
    $("#loginEmail").setAttribute("aria-invalid","true"); valid=false;
  }else if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)){
    $("#emailErr").textContent="Enter a valid email address."; $("#emailErr").hidden=false;
    $("#loginEmail").setAttribute("aria-invalid","true"); valid=false;
  }
  if(!password){
    $("#passwordErr").textContent="Enter your password."; $("#passwordErr").hidden=false;
    $("#loginPassword").setAttribute("aria-invalid","true"); valid=false;
  }
  if(!valid){ loginError("Fix the highlighted fields and try again.", false); return; }

  var btn=$("#loginSubmit");
  btn.disabled=true; btn.textContent="Signing in…";
  try {
    var res = await apiFetch("/admin/login", {method:"POST", body:{email:email, password:password}});
    setToken(res.token, $("#rememberMe").checked);
    state.adminAuthed=true;
    $("#loginPassword").value="";
    await loadOverview();
    startLiveSync();
    show("admin");
    var first = (adminUser.name || "Admin").split(" ")[0];
    showReceipt("Signed in as " + first + " — workspace synced");
  } catch(err){
    $("#loginPassword").setAttribute("aria-invalid","true");
    loginError(err.message || "Incorrect email or password. Check your details and try again.", false);
    $("#loginPassword").select();
  } finally {
    btn.disabled=false; btn.textContent="Sign in";
  }
});

/* ================= 06 · Floating Segmented Pill Navigation ================= */
var ADMIN_PAGES=[
 ["overview","grid","Overview","Platform performance at a glance"],
 ["approvals","check","Approvals","Review new hostels before they go live"],
 ["hostels","building","Hostels","All listings on the platform"],
 ["seekers","users","Seekers","Students, working people and other seekers"],
 ["owners","shield","Owners","Hostel owner accounts & identity verification"],
 ["applications","file","Applications","Seeker applications (zero placement commission)"],
 ["payments","wallet","Payments","Verification badge and featured promotion fees"],
 ["verification","badge","Verification","Badges, featured listings and pricing"],
 ["reports","flag","Reports","User reports and support tickets"],
 ["reviews","star","Reviews","Moderate seeker reviews"],
 ["cities","pin","Cities","Launch cities and coverage"],
 ["settings","gear","Settings","Fees, approvals and admin account"]
];
function pendingDocsCount(){return hostels.filter(function(h){return h.docStatus==="pending"}).length}
function pendingOwnersCount(){return owners.filter(function(o){return o.verificationStatus==="pending"}).length}
function pendingCount(){return hostels.filter(function(h){return h.status==="pending"}).length + pendingDocsCount()}
function openReports(){return reports.filter(function(r){return r.status==="open"}).length + supportTickets.filter(function(t){return t.status==="open"}).length}

function positionAdminPill(){
  var nav = $("#adminPillNav");
  var ind = $("#adminPillIndicator");
  if(!nav || !ind) return;
  var activeBtn = nav.querySelector(".pill-btn.on");
  if(!activeBtn) return;
  var navRect = nav.getBoundingClientRect();
  var btnRect = activeBtn.getBoundingClientRect();
  var x = btnRect.left - navRect.left + nav.scrollLeft - 5;
  ind.style.width = Math.round(btnRect.width) + "px";
  ind.style.transform = "translateX(" + Math.round(x) + "px)";
  if(activeBtn.scrollIntoView){
    try { activeBtn.scrollIntoView({inline:"nearest", block:"nearest", behavior: prefersReduced() ? "auto" : "smooth"}); } catch(_) {}
  }
}

function renderPillNav(){
  var root = $("#sbNav");
  if(!root) return;
  root.innerHTML = ADMIN_PAGES.map(function(p){
    var bdg="";
    if(p[0]==="approvals" && pendingCount()) bdg='<span class="bdg">'+pendingCount()+'</span>';
    if(p[0]==="owners" && pendingOwnersCount()) bdg='<span class="bdg">'+pendingOwnersCount()+'</span>';
    if(p[0]==="reports" && openReports()) bdg='<span class="bdg">'+openReports()+'</span>';
    var isOn = state.adminPage === p[0];
    return '<button type="button" class="pill-btn'+(isOn?" on":"")+'" data-action="admin-page" data-page="'+p[0]+'" aria-current="'+(isOn?"page":"false")+'">'+ic(p[1],16)+'<span>'+p[2]+'</span>'+bdg+'</button>';
  }).join("");
  var dot=$("#notifDot");
  if(dot) dot.style.display = (pendingCount()+pendingOwnersCount()+openReports()) ? "" : "none";
  requestAnimationFrame(positionAdminPill);
}

window.addEventListener("resize", positionAdminPill, {passive:true});
if(document.fonts && document.fonts.ready){ document.fonts.ready.then(positionAdminPill); }

$("#adminPillNav").addEventListener("keydown", function(e){
  if(e.key !== "ArrowRight" && e.key !== "ArrowLeft") return;
  var btns = Array.from(document.querySelectorAll("#sbNav .pill-btn"));
  var idx = btns.indexOf(document.activeElement);
  if(idx === -1) return;
  e.preventDefault();
  var next = btns[(idx + (e.key === "ArrowRight" ? 1 : -1) + btns.length) % btns.length];
  next.focus();
  next.click();
});

/* ================= Pages ================= */
function renderAdmin(){
  if(!state.adminAuthed){ show("admin-login"); return; }
  renderPillNav();
  var p=ADMIN_PAGES.find(function(x){return x[0]===state.adminPage}) || ADMIN_PAGES[0];
  $("#pageTitle").textContent=p[2];
  $("#pageSub").textContent=p[3]+(state.adminPage==="overview"?" · "+state.range.toLowerCase():"");
  var fn={overview:pgOverview,approvals:pgApprovals,hostels:pgHostels,seekers:pgSeekers,owners:pgOwners,
   applications:pgApplications,payments:pgPayments,verification:pgVerification,reports:pgReports,
   reviews:pgReviews,cities:pgCities,settings:pgSettings}[state.adminPage];
  $("#adminPage").innerHTML=(settings.maintenance?'<div class="banner">Maintenance mode is ON — seekers see a maintenance notice. Turn it off in Settings.</div>':"")+fn();
}

function matchesQ(text){return !state.query||String(text||"").toLowerCase().includes(state.query.toLowerCase())}
function emptyRow(cols,msg){return '<tr><td colspan="'+cols+'" class="no-label" style="text-align:center;color:var(--muted);padding:34px 16px">'+esc(msg)+'</td></tr>'}

function chartSvg(){
 var cs = getComputedStyle(document.documentElement);
 var hlColor = cs.getPropertyValue("--hl").trim() || "#205DE2";
 var inkColor = cs.getPropertyValue("--ink").trim() || "#07090D";
 var W=640,H=244,padL=40,padB=30,padT=14;
 var maxR=Math.max.apply(null,chartRevenue.concat([40]));
 var maxA=Math.max.apply(null,chartApps.concat([20]));
 var step=(W-padL-16)/Math.max(1,chartMonths.length),bw=32;
 var bars="",line="",dots="",labels="",grid="";
 for(var g=0;g<=4;g++){
   var y=padT+(H-padB-padT)*g/4;
   grid+='<line x1="'+padL+'" y1="'+y+'" x2="'+(W-8)+'" y2="'+y+'" stroke="rgba(7,9,13,0.08)"/><text x="'+(padL-7)+'" y="'+(y+4)+'" font-size="11" fill="#64748B" text-anchor="end">'+Math.round(maxR*(4-g)/4)+'k</text>';
 }
 chartMonths.forEach(function(m,i){
  var x=padL+step*i+step/2;
  var bh=(H-padB-padT)*(chartRevenue[i]||0)/maxR;
  bars+='<rect x="'+(x-bw/2)+'" y="'+(H-padB-bh)+'" width="'+bw+'" height="'+bh+'" rx="6" fill="'+hlColor+'" opacity="0.88"><title>'+m+': Rs '+Math.round((chartRevenue[i]||0)*1000).toLocaleString("en-PK")+' revenue</title></rect>';
  var ly=H-padB-(H-padB-padT)*(chartApps[i]||0)/maxA;
  line+=(i?"L":"M")+x+" "+ly+" ";
  dots+='<circle cx="'+x+'" cy="'+ly+'" r="4" fill="'+inkColor+'"><title>'+m+': '+(chartApps[i]||0)+' applications</title></circle>';
  labels+='<text x="'+x+'" y="'+(H-9)+'" font-size="12" fill="#525B6B" text-anchor="middle">'+esc(m)+'</text>';
 });
 return '<svg viewBox="0 0 '+W+' '+H+'" width="100%" role="img" aria-label="Revenue bars and applications line">'+grid+bars+'<path d="'+line+'" fill="none" stroke="'+inkColor+'" stroke-width="2.4" stroke-linecap="round"/>'+dots+labels+'</svg>';
}

function pgOverview(){
 var live=hostels.filter(function(h){return h.status==="approved"}).length;
 var revenue=state.range==="All time"?payments.filter(function(p){return p.status==="paid"}).reduce(function(s,p){return s+p.amount},0):rangeStats.revenue;
 var dues=state.range==="All time"?payments.filter(function(p){return p.status==="pending"}).reduce(function(s,p){return s+p.amount},0):rangeStats.dues;
 var appsCount=state.range==="All time"?applications.length:rangeStats.apps;
 var contactsCount=state.range==="All time"?(rangeStats.totalContacts||0):(rangeStats.contacts||0);
 var byType=function(t){return seekers.filter(function(s){return s.type===t}).length};
 var kpis=[
  ["building",live,"Live hostels",hostels.length+" total listings","hostels",""],
  ["clock",pendingCount(),"Pending approvals","Waiting for review","approvals","warn"],
  ["call",contactsCount,"Contact clicks",(rangeStats.totalCalls||0)+" direct calls · "+(rangeStats.totalContacts||0)+" total","hostels",""],
  ["users",seekers.length,"Seekers",byType("Student")+" students · "+byType("Working person")+" working","seekers",""],
  ["file",appsCount,"Applications",state.range+" ("+applications.length+" total)","applications",""],
  ["wallet",money(revenue),"Upgrade revenue",money(dues)+" due · verification & promos","payments","warn"]
 ];
 var maxCity=Math.max.apply(null,cities.map(function(c){return hostels.filter(function(h){return h.city===c.name&&h.status!=="removed"}).length}).concat([1]));
 return '<div class="kpis">'+kpis.map(function(k){
   return '<button type="button" class="kpi" data-action="admin-page" data-page="'+k[4]+'"><span class="ic">'+ic(k[0],18)+'</span><div class="n">'+k[1]+'</div><div class="l">'+k[2]+'</div><div class="d '+k[5]+'">'+k[3]+'</div></button>';
  }).join("")+'</div>'+
 '<div class="grid-2"><div class="card"><div class="card-head"><div><h3>Revenue &amp; applications</h3><p class="card-sub">Last 6 months</p></div>'+
  '<div class="legend"><span><i style="background:var(--hl)"></i>Revenue</span><span><i style="background:var(--ink)"></i>Applications</span></div></div>'+chartSvg()+'</div>'+
 '<div class="card"><div class="card-head"><div><h3>Listings by city</h3><p class="card-sub">All submitted hostels</p></div></div>'+
  cities.map(function(c){var n=hostels.filter(function(h){return h.city===c.name&&h.status!=="removed"}).length;
   return '<div class="city-row"><span class="b">'+esc(c.name)+'</span><span class="bar"><i style="width:'+Math.round(n/maxCity*100)+'%"></i></span><span class="mut">'+n+'</span></div>'}).join("")+
  '<button type="button" class="btn ghost sm" style="margin-top:16px" data-action="admin-page" data-page="cities">Manage cities</button></div></div>'+
 '<div class="grid-2"><div class="card"><div class="card-head"><div><h3>Pending approvals</h3><p class="card-sub">Newest first — approve to publish</p></div>'+
  '<button type="button" class="btn ghost sm" data-action="admin-page" data-page="approvals">View all</button></div>'+
  (pendingCount()?hostels.filter(function(h){return h.status==="pending"}).slice(0,3).map(function(h){
    return '<div class="act-row"><img src="'+esc(h.img)+'" alt="" style="width:52px;height:42px;object-fit:cover;border-radius:9px;flex:none"><div><b>'+esc(h.name)+'</b><br><span class="mut">'+esc(h.area)+', '+esc(h.city)+' · '+money(h.price)+'/month · by '+esc(h.owner)+'</span></div>'+
    '<span style="margin-left:auto;display:flex;gap:7px"><button type="button" class="btn sm" data-action="approve" data-id="'+h.id+'">Approve</button><button type="button" class="btn sm ghost" data-action="view-listing" data-id="'+h.id+'">View</button></span></div>';
   }).join(""):'<p class="mut">All caught up. No listings waiting for approval.</p>')+'</div>'+
 '<div class="card"><div class="card-head"><div><h3>Recent activity</h3><p class="card-sub">Latest platform events</p></div></div>'+
  (activity.length ? activity.slice(0,5).map(function(a){return '<div class="act-row"><span class="ic">'+ic(a.icon,17)+'</span><div>'+a.text+'</div><time>'+esc(a.time)+'</time></div>'}).join("") : '<p class="mut">No activity logged yet.</p>')+
 '</div></div>';
}

function listingRow(h,actions){
 var hl = state.highlightKey === "hostel-"+h.id ? ' class="row-highlight"' : "";
 return '<tr'+hl+'><td data-label="Hostel"><div class="cell-main"><img src="'+esc(h.img)+'" alt=""><div><b>'+esc(h.name)+'</b><small>'+esc(h.area)+', '+esc(h.city)+' · '+esc(h.type)+' · '+esc(h.room)+'</small></div></div></td>'+
 '<td data-label="Owner">'+esc(h.owner)+'</td><td data-label="Price" style="white-space:nowrap"><b>'+money(h.price)+'</b><span class="mut">/mo</span></td>'+
 '<td data-label="Submitted">'+esc(h.submitted)+'</td><td data-label="Status">'+statusPill(h.status)+'</td>'+
 '<td class="no-label"><div class="row-actions">'+actions+'</div></td></tr>';
}

function pgApprovals(){
 var pendingListings=hostels.filter(function(h){return h.status==="pending"&&matchesQ(h.name+" "+h.owner+" "+h.city)});
 var pendingDocs=hostels.filter(function(h){return h.docStatus==="pending"&&matchesQ(h.name+" "+h.owner+" "+h.city)});
 var docTable='<div class="card" style="margin-bottom:18px"><div class="card-head"><div><h3>Hostel documents pending review</h3><p class="card-sub">These hostels are already LIVE — review each uploaded document to verify the hostel is legitimate.</p></div><span class="pill amber">'+pendingDocs.length+' waiting</span></div>'+
 '<div class="tbl-card" style="margin:0;border:0;box-shadow:none"><table><thead><tr><th>Hostel</th><th>Owner</th><th>Uploaded</th><th>Listing</th><th>Document</th><th></th></tr></thead><tbody>'+
 (pendingDocs.length?pendingDocs.map(function(h){
   var hl=state.highlightKey==="hostel-"+h.id?' class="row-highlight"':"";
   return '<tr'+hl+'><td data-label="Hostel"><div class="cell-main"><img src="'+esc(h.img)+'" alt=""><div><b>'+esc(h.name)+'</b><small>'+esc(h.area)+', '+esc(h.city)+'</small></div></div></td>'+
   '<td data-label="Owner">'+esc(h.owner)+'</td>'+
   '<td data-label="Uploaded">'+esc(h.docUploadedAt||"—")+'</td>'+
   '<td data-label="Listing">'+statusPill(h.status)+'</td>'+
   '<td data-label="Document">'+docStatusPill(h.docStatus)+'</td>'+
   '<td class="no-label"><div class="row-actions">'+
     '<button type="button" class="btn sm ghost" data-action="view-hostel-doc" data-id="'+h.id+'">'+ic("file",14)+' Review doc</button>'+
     '<button type="button" class="btn sm" data-action="approve-hostel-doc" data-id="'+h.id+'">'+ic("check",14)+' Approve</button>'+
     '<button type="button" class="btn sm danger" data-action="reject-hostel-doc-open" data-id="'+h.id+'">Flag</button>'+
   '</div></td></tr>';
 }).join(""):emptyRow(6,"All uploaded hostel documents have been reviewed."))+
 '</tbody></table></div></div>';

 var legacyHtml = pendingListings.length
   ? '<div class="toolbar"><span class="mut"><b style="color:var(--ink)">'+pendingListings.length+'</b> older listing(s) waiting for manual approval.</span></div>'+
     '<div class="tbl-card"><table><thead><tr><th>Hostel</th><th>Owner</th><th>Price</th><th>Submitted</th><th>Status</th><th></th></tr></thead><tbody>'+
     pendingListings.map(function(h){return listingRow(h,
       '<button type="button" class="btn sm ghost" data-action="view-listing" data-id="'+h.id+'">View details</button>'+
       '<button type="button" class="btn sm" data-action="approve" data-id="'+h.id+'">'+ic("check",14)+' Approve</button>'+
       '<button type="button" class="btn sm danger" data-action="reject-open" data-id="'+h.id+'">Reject</button>')}).join("")+
     '</tbody></table></div>'
   : '';
 return docTable + legacyHtml;
}

function pgHostels(){
 var list=hostels.filter(function(h){
  if(h.status==="removed")return false;
  if(state.fCity!=="All cities"&&h.city!==state.fCity)return false;
  if(state.fStatus!=="All statuses"&&h.status!==state.fStatus)return false;
  if(state.fVerified==="Verified"&&!h.verified)return false;
  if(state.fVerified==="Not verified"&&h.verified)return false;
  return matchesQ(h.name+" "+h.owner+" "+h.city+" "+h.area);
 });
 function opts(vals,cur){return vals.map(function(v){return '<option'+(v===cur?" selected":"")+'>'+esc(v)+'</option>'}).join("")}
 return '<div class="toolbar">'+
  '<select id="fCity" aria-label="Filter by city">'+opts(["All cities"].concat(CITIES),state.fCity)+'</select>'+
  '<select id="fStatus" aria-label="Filter by status">'+opts(["All statuses","approved","pending","paused","rejected"],state.fStatus)+'</select>'+
  '<select id="fVerified" aria-label="Filter by verification">'+opts(["All","Verified","Not verified"],state.fVerified)+'</select>'+
  '<span class="sp"></span><span class="mut small">'+list.length+' hostel(s)</span></div>'+
 '<div class="tbl-card"><table><thead><tr><th>Hostel</th><th>Owner</th><th>Price</th><th>Occupancy</th><th>Contacts</th><th>Document</th><th>Verified</th><th>Status</th><th></th></tr></thead><tbody>'+
 (list.length?list.map(function(h){
   var hl = state.highlightKey === "hostel-"+h.id ? ' class="row-highlight"' : "";
   var acts='<button type="button" class="btn sm ghost" data-action="view-listing" data-id="'+h.id+'">View</button>';
   if(h.hasDoc)acts+='<button type="button" class="btn sm ghost" data-action="view-hostel-doc" data-id="'+h.id+'">'+ic("file",14)+' Doc</button>';
   if(h.status==="approved")acts+='<button type="button" class="btn sm ghost" data-action="pause-hostel" data-id="'+h.id+'">'+ic("pause",14)+' Pause</button>';
   if(h.status==="paused")acts+='<button type="button" class="btn sm" data-action="activate-hostel" data-id="'+h.id+'">'+ic("play",14)+' Activate</button>';
   if(h.status==="pending")acts+='<button type="button" class="btn sm" data-action="approve" data-id="'+h.id+'">Approve</button>';
   acts+='<button type="button" class="btn sm ghost" data-action="toggle-verified" data-id="'+h.id+'">'+(h.verified?"Remove badge":"Mark verified")+'</button>';
   acts+='<button type="button" class="btn sm danger" data-action="delete-open" data-id="'+h.id+'" aria-label="Remove '+esc(h.name)+'">'+ic("trash",14)+'</button>';
   return '<tr'+hl+'><td data-label="Hostel"><div class="cell-main"><img src="'+esc(h.img)+'" alt=""><div><b>'+esc(h.name)+'</b><small>'+esc(h.area)+', '+esc(h.city)+' · '+h.views.toLocaleString()+' views</small></div></div></td>'+
   '<td data-label="Owner">'+esc(h.owner)+'</td><td data-label="Price" style="white-space:nowrap"><b>'+money(h.price)+'</b><span class="mut">/mo</span></td>'+
   '<td data-label="Occupancy">'+h.filled+' / '+h.beds+' beds</td>'+
   '<td data-label="Contacts"><b>'+(h.contactClicks||0)+'</b> <small class="mut">('+(h.callClicks||0)+' calls)</small></td>'+
   '<td data-label="Document">'+docStatusPill(h.docStatus)+'</td>'+
   '<td data-label="Verified">'+verifiedPill(h)+'</td>'+
   '<td data-label="Status">'+statusPill(h.status)+'</td><td class="no-label"><div class="row-actions">'+acts+'</div></td></tr>';
  }).join(""):emptyRow(9, state.query ? "No hostels match your search." : "No hostels match these filters."))+
 '</tbody></table></div>';
}

function pgSeekers(){
 var list=seekers.filter(function(s){
  if(state.fSeekerType!=="All types"&&s.type!==state.fSeekerType)return false;
  return matchesQ(s.name+" "+s.city+" "+s.type+" "+s.detail);
 });
 var counts=SEEKER_TYPES.map(function(t){
  return seekers.filter(function(s){return s.type===t}).length+" "+(t==="Student"?"students":t==="Working person"?"working people":"other seekers");
 }).join(" · ");
 return '<div class="toolbar">'+
  '<select id="fSeekerType" aria-label="Filter seekers by type">'+seekerTypeOptions(state.fSeekerType)+'</select>'+
  '<span class="mut small">'+list.length+' seeker(s) shown · '+counts+'</span></div>'+
 '<div class="tbl-card"><table><thead><tr><th>Seeker</th><th>Type</th><th>University / Organization / Reason</th><th>City &amp; phone</th><th>Applications</th><th>Status</th><th></th></tr></thead><tbody>'+
 (list.length?list.map(function(s){
   var hl = state.highlightKey === "user-"+s.id ? ' class="row-highlight"' : "";
   var n=applications.filter(function(a){return a.seeker===s.name}).length;
   return '<tr'+hl+'><td data-label="Seeker"><div class="cell-main"><span class="cell-av">'+initials(s.name)+'</span><div><b>'+esc(s.name)+'</b><small>Joined '+esc(s.joined)+'</small></div></div></td>'+
   '<td data-label="Type">'+seekerTypePill(s.type)+'</td>'+
   '<td data-label="'+seekerDetailLabel(s.type)+'"><small class="mut detail-label" style="display:block">'+seekerDetailLabel(s.type)+'</small>'+esc(s.detail)+'</td>'+
   '<td data-label="City & phone">'+esc(s.city)+'<small class="mut" style="display:block;white-space:nowrap">'+esc(s.phone)+'</small></td><td data-label="Applications">'+n+'</td>'+
   '<td data-label="Status">'+statusPill(s.status)+'</td>'+
   '<td class="no-label"><div class="row-actions">'+(s.status==="active"
     ?'<button type="button" class="btn sm danger" data-action="suspend-seeker" data-id="'+s.id+'">Suspend</button>'
     :'<button type="button" class="btn sm" data-action="activate-seeker" data-id="'+s.id+'">Activate</button>')+'</div></td></tr>';
  }).join(""):emptyRow(7,"No seekers match this type and search."))+
 '</tbody></table></div>';
}

function pgOwners(){
 var list=owners.filter(function(o){return matchesQ(o.name+" "+o.city+" "+(o.email||"")+" "+(o.verificationStatus||""))});
 return '<div class="tbl-card"><table><thead><tr><th>Owner</th><th>City</th><th>Phone</th><th>Listings</th><th>Identity</th><th>Status</th><th></th></tr></thead><tbody>'+
 (list.length?list.map(function(o){
   var hl = state.highlightKey === "user-"+o.id ? ' class="row-highlight"' : "";
   var n=hostels.filter(function(h){return h.owner===o.name&&h.status!=="removed"}).length;
   var vs=o.verificationStatus||(o.verified?"verified":"not_verified");
   var idPill=vs==="verified"
     ?'<span class="pill teal">'+ic("shield",13)+' Verified</span>'
     :(vs==="pending"
       ?'<span class="pill amber">Pending review</span>'
       :(vs==="rejected"?'<span class="pill red">Rejected</span>':'<span class="pill grey">Not verified</span>'));
   if(o.verificationNote&&vs!=="verified"){idPill+='<small class="mut" style="display:block;margin-top:3px;max-width:190px">'+esc(o.verificationNote)+'</small>';}
   var acts="";
   if(o.hasCnicFront||o.hasCnicBack)acts+='<button type="button" class="btn sm ghost" data-action="view-owner-cnic" data-id="'+o.id+'">'+ic("file",14)+' View CNIC</button>';
   if(vs!=="verified")acts+='<button type="button" class="btn sm ghost" data-action="verify-owner" data-id="'+o.id+'">'+ic("shield",14)+' Verify owner</button>';
   if(vs==="pending")acts+='<button type="button" class="btn sm danger" data-action="reject-owner-open" data-id="'+o.id+'">Reject</button>';
   acts+=o.status==="active"
     ?'<button type="button" class="btn sm danger" data-action="suspend-owner" data-id="'+o.id+'">Suspend</button>'
     :'<button type="button" class="btn sm" data-action="activate-owner" data-id="'+o.id+'">Activate</button>';
   return '<tr'+hl+'><td data-label="Owner"><div class="cell-main"><span class="cell-av">'+initials(o.name)+'</span><div><b>'+esc(o.name)+'</b><small>Joined '+esc(o.joined)+(o.cnic&&o.cnic!=="—"?' · CNIC '+esc(o.cnic):'')+'</small></div></div></td>'+
   '<td data-label="City">'+esc(o.city)+'</td><td data-label="Phone">'+esc(o.phone)+'</td><td data-label="Listings">'+n+'</td>'+
   '<td data-label="Identity">'+idPill+'</td>'+
   '<td data-label="Status">'+statusPill(o.status)+'</td><td class="no-label"><div class="row-actions">'+acts+'</div></td></tr>';
  }).join(""):emptyRow(7,"No owners match your search."))+
 '</tbody></table></div>';
}

function pgApplications(){
 var list=applications.filter(function(a){
  var h=hostel(a.hostelId)||{name:"Hostel",city:"",owner:""},sk=appSeeker(a);
  if(state.fAppType!=="All types"&&sk.type!==state.fAppType)return false;
  return matchesQ(a.seeker+" "+sk.type+" "+sk.detail+" "+h.name+" "+h.owner+" "+a.status);
 });
 return '<div class="toolbar">'+
  '<select id="fAppType" aria-label="Filter applications by seeker type">'+seekerTypeOptions(state.fAppType)+'</select>'+
  '<span class="mut">Direct seeker-to-owner applications — <b style="color:var(--ink)">zero placement commission</b>.</span></div>'+
 '<div class="tbl-card"><table><thead><tr><th>Seeker</th><th>Seeker type &amp; detail</th><th>Hostel &amp; owner</th><th>Move-in</th><th>Status</th></tr></thead><tbody>'+
 (list.length?list.map(function(a){var h=hostel(a.hostelId)||{name:"Hostel",city:"",owner:""},sk=appSeeker(a);
   return '<tr><td data-label="Seeker"><div class="cell-main"><span class="cell-av">'+initials(a.seeker)+'</span><div><b>'+esc(a.seeker)+'</b><small>#'+a.id+' · '+esc(a.date)+'</small></div></div></td>'+
   '<td data-label="Seeker type">'+seekerTypePill(sk.type)+'<small class="mut" style="display:block;margin-top:4px">'+seekerDetailLabel(sk.type)+': '+esc(sk.detail)+'</small></td>'+
   '<td data-label="Hostel & owner"><b>'+esc(h.name)+'</b><br><small class="mut">'+esc(h.city)+' · Owner: '+esc(h.owner)+'</small></td>'+
   '<td data-label="Move-in" style="white-space:nowrap">'+esc(a.moveIn)+'</td>'+
   '<td data-label="Status">'+statusPill(a.status)+'</td></tr>';
  }).join(""):emptyRow(5,"No applications match this seeker type and search."))+
 '</tbody></table></div>';
}

function pgPayments(){
 var paid=payments.filter(function(p){return p.status==="paid"});
 var byType=function(t){return paid.filter(function(p){return p.type===t}).reduce(function(s,p){return s+p.amount},0)};
 var dues=payments.filter(function(p){return p.status==="pending"}).reduce(function(s,p){return s+p.amount},0);
 var cards=[["wallet",money(paid.reduce(function(s,p){return s+p.amount},0)),"Total collected"],
  ["badge",money(byType("Verification fee")),"Verification fees"],
  ["mega",money(byType("Promotion fee")),"Promotion fees"],
  ["clock",money(dues),"Pending dues"]];
 var list=payments.filter(function(p){return matchesQ(p.payer+" "+p.type+" "+p.detail+" "+p.id)});
 return '<div class="kpis kpis-4">'+cards.map(function(c){
   return '<div class="kpi"><span class="ic">'+ic(c[0],18)+'</span><div class="n">'+c[1]+'</div><div class="l">'+c[2]+'</div></div>'}).join("")+'</div>'+
 '<div class="toolbar"><span class="mut small">'+list.length+' transaction(s)</span><span class="sp"></span>'+
 '<button type="button" class="btn ghost" data-action="export-csv">'+ic("download",16)+' Export CSV</button></div>'+
 '<div class="tbl-card"><table><thead><tr><th>Transaction</th><th>Payer</th><th>Type</th><th>Amount</th><th>Method</th><th>Status</th><th></th></tr></thead><tbody>'+
 (list.length?list.map(function(p){
   var hl = state.highlightKey === "pay-"+p.id ? ' class="row-highlight"' : "";
   return '<tr'+hl+'><td data-label="Transaction"><b>'+esc(p.id)+'</b><br><small class="mut">'+esc(p.date)+' · '+esc(p.detail)+'</small></td>'+
   '<td data-label="Payer">'+esc(p.payer)+'</td><td data-label="Type">'+esc(p.type)+'</td>'+
   '<td data-label="Amount"><b>'+money(p.amount)+'</b></td><td data-label="Method">'+esc(p.method)+'</td>'+
   '<td data-label="Status">'+statusPill(p.status)+'</td>'+
   '<td class="no-label"><div class="row-actions">'+(p.status==="pending"
     ?'<button type="button" class="btn sm" data-action="payment-paid" data-id="'+esc(p.id)+'">Mark paid</button>':"")+'</div></td></tr>';
  }).join(""):emptyRow(7,"No transactions match your search."))+
 '</tbody></table></div>';
}

function pgVerification(){
 var reqs=verifReqs.filter(function(r){return r.status==="pending"});
 return '<div class="grid-2"><div class="card"><div class="card-head"><div><h3>Verification requests</h3>'+
  '<p class="card-sub">Owners pay '+money(settings.verification)+' for the Verified badge after document check</p></div></div>'+
  (reqs.length?reqs.map(function(r){var h=hostel(r.hostelId)||{name:"Hostel",city:"",img:""};
    return '<div class="act-row"><img src="'+esc(h.img)+'" alt="" style="width:52px;height:42px;object-fit:cover;border-radius:9px;flex:none"><div><b>'+esc(h.name)+'</b><br><span class="mut">'+esc(r.owner)+' · '+esc(h.city)+' · '+esc(r.date)+'</span><br><span class="small">'+esc(r.docs)+' · </span>'+statusPill(r.fee)+'</div>'+
    '<span style="margin-left:auto;display:flex;gap:7px;flex-wrap:wrap;justify-content:flex-end"><button type="button" class="btn sm" data-action="verif-approve" data-id="'+r.id+'">Approve badge</button><button type="button" class="btn sm danger" data-action="verif-reject" data-id="'+r.id+'">Reject</button></span></div>';
   }).join(""):'<p class="mut">No verification requests waiting.</p>')+'</div>'+
 '<div class="card"><div class="card-head"><div><h3>Pricing</h3><p class="card-sub">Optional owner upgrades (listing &amp; applications are free)</p></div></div>'+
  '<div class="set-row"><div class="tx"><b>Verification badge</b><p>One-time fee per hostel</p></div><input type="number" id="priceVerif" value="'+settings.verification+'" min="0" aria-label="Verification price"></div>'+
  '<div class="set-row"><div class="tx"><b>Promotion — 7 days featured</b><p>Listing shown at the top of its city</p></div><input type="number" id="pricePromo" value="'+settings.promotion+'" min="0" aria-label="Promotion price"></div>'+
  '<button type="button" class="btn" style="margin-top:16px" data-action="save-pricing">Save pricing</button></div></div>'+
 '<div class="card"><div class="card-head"><div><h3>Promotions</h3><p class="card-sub">Featured listings owners paid for</p></div></div>'+
 '<div class="tbl-card" style="box-shadow:none"><table><thead><tr><th>Hostel</th><th>Plan</th><th>Started</th><th>Days left</th><th>Status</th><th></th></tr></thead><tbody>'+
 (promotions.length ? promotions.map(function(pr){var h=hostel(pr.hostelId)||{name:"Hostel",city:"",owner:"",img:""};
   return '<tr><td data-label="Hostel"><div class="cell-main"><img src="'+esc(h.img)+'" alt=""><div><b>'+esc(h.name)+'</b><small>'+esc(h.city)+' · '+esc(h.owner)+'</small></div></div></td>'+
   '<td data-label="Plan">'+esc(pr.plan)+'</td><td data-label="Started">'+esc(pr.start)+'</td><td data-label="Days left">'+pr.daysLeft+'</td>'+
   '<td data-label="Status">'+statusPill(pr.status)+'</td>'+
   '<td class="no-label"><div class="row-actions">'+(pr.status==="active"
     ?'<button type="button" class="btn sm ghost" data-action="promo-pause" data-id="'+pr.id+'">Pause</button>'
     :pr.status==="paused"?'<button type="button" class="btn sm" data-action="promo-resume" data-id="'+pr.id+'">Resume</button>':"")+'</div></td></tr>';
 }).join("") : emptyRow(6,"No promotions yet."))+'</tbody></table></div></div>';
}

function pgReports(){
 var list=reports.filter(function(r){var h=hostel(r.hostelId)||{name:"Hostel"};return matchesQ(r.type+" "+h.name+" "+r.reporter+" "+r.status)});
 var tList=supportTickets.filter(function(t){return matchesQ(t.user+" "+t.subject+" "+t.message+" "+t.status)});
 return '<div class="toolbar"><span class="mut"><b style="color:var(--ink)">'+openReports()+'</b> open report(s) &amp; support ticket(s). Act fast to keep seeker trust high.</span></div>'+
 '<div class="tbl-card"><table><thead><tr><th>Report</th><th>Hostel</th><th>Reported by</th><th>Date</th><th>Status</th><th></th></tr></thead><tbody>'+
 (list.length?list.map(function(r){var h=hostel(r.hostelId)||{name:"Removed hostel",city:"",status:"removed"};
   var acts="";
   if(r.status==="open"){
     acts='<button type="button" class="btn sm" data-action="report-resolve" data-id="'+r.id+'">Resolve</button>'+
          '<button type="button" class="btn sm ghost" data-action="report-dismiss" data-id="'+r.id+'">Dismiss</button>'+
          '<button type="button" class="btn sm danger" data-action="report-remove" data-id="'+r.id+'">Remove listing</button>';
   }
   return '<tr><td data-label="Report"><b>'+esc(r.type)+'</b><br><small class="mut">'+esc(r.detail)+'</small></td>'+
   '<td data-label="Hostel"><b>'+esc(h.name)+'</b><br><small class="mut">'+esc(h.city)+' · '+statusPill(h.status)+'</small></td>'+
   '<td data-label="Reported by">'+esc(r.reporter)+'</td><td data-label="Date">'+esc(r.date)+'</td>'+
   '<td data-label="Status">'+statusPill(r.status)+'</td><td class="no-label"><div class="row-actions">'+acts+'</div></td></tr>';
  }).join(""):emptyRow(6,"No hostel reports match your search."))+
 '</tbody></table></div>'+
 '<div class="card" style="margin-top:20px"><div class="card-head"><div><h3>Help &amp; Support requests</h3><p class="card-sub">Direct inquiries submitted from the Hostel Finder app</p></div></div>'+
 '<div class="tbl-card" style="box-shadow:none"><table><thead><tr><th>User</th><th>Subject &amp; message</th><th>Date</th><th>Status</th><th></th></tr></thead><tbody>'+
 (tList.length?tList.map(function(t){
   return '<tr><td data-label="User"><b>'+esc(t.user)+'</b><br><small class="mut">'+esc(t.role)+' · '+esc(t.contact)+'</small></td>'+
   '<td data-label="Request"><b>'+esc(t.subject)+'</b><br><small class="mut">'+esc(t.message)+'</small></td>'+
   '<td data-label="Date">'+esc(t.date)+'</td><td data-label="Status">'+statusPill(t.status)+'</td>'+
   '<td class="no-label"><div class="row-actions">'+(t.status==="open"?'<button type="button" class="btn sm" data-action="support-resolve" data-id="'+t.id+'">Mark resolved</button>':"")+'</div></td></tr>';
  }).join(""):emptyRow(5,"No support requests yet."))+
 '</tbody></table></div></div>';
}

function pgReviews(){
 var list=reviews.filter(function(r){var h=hostel(r.hostelId)||{name:"Hostel"};return matchesQ(r.seeker+" "+h.name+" "+r.status)});
 return '<div class="toolbar"><span class="mut">Reported reviews stay visible until you hide them. Approving clears the report.</span></div>'+
 (list.length?list.map(function(r){var h=hostel(r.hostelId)||{name:"Hostel"};
   return '<div class="rev-card"><div style="display:flex;gap:12px;align-items:flex-start;flex-wrap:wrap"><span class="cell-av">'+initials(r.seeker)+'</span>'+
   '<div style="flex:1;min-width:200px"><b>'+esc(r.seeker)+'</b> <span class="mut small">on '+esc(h.name)+' · '+esc(r.date)+'</span>'+
   '<div class="stars" aria-label="'+r.rating+' out of 5 stars">'+"★".repeat(r.rating)+"☆".repeat(5-r.rating)+'</div>'+
   '<p style="margin-top:6px">'+esc(r.text)+'</p></div>'+statusPill(r.status)+'</div>'+
   '<div style="display:flex;gap:8px;margin-top:14px;flex-wrap:wrap">'+
   (r.status!=="published"?'<button type="button" class="btn sm" data-action="review-approve" data-id="'+r.id+'">'+ic("check",14)+' Approve review</button>':"")+
   (r.status!=="hidden"?'<button type="button" class="btn sm danger" data-action="review-hide" data-id="'+r.id+'">Hide review</button>':"")+
   '</div></div>';
  }).join(""):'<div class="card"><p class="mut">No reviews match your search.</p></div>');
}

function pgCities(){
 return '<div class="grid-2"><div class="tbl-card"><table><thead><tr><th>City</th><th>Hostels</th><th>Seekers</th><th>Owners</th><th>Status</th><th></th></tr></thead><tbody>'+
 cities.map(function(c){
  var hl = state.highlightKey === "city-"+String(c.name||"").toLowerCase() ? ' class="row-highlight"' : "";
  var nh=hostels.filter(function(h){return h.city===c.name&&h.status!=="removed"}).length;
  var ns=seekers.filter(function(s){return s.city===c.name}).length;
  var no=owners.filter(function(o){return o.city===c.name}).length;
  return '<tr'+hl+'><td data-label="City"><b>'+esc(c.name)+'</b></td><td data-label="Hostels">'+nh+'</td><td data-label="Seekers">'+ns+'</td><td data-label="Owners">'+no+'</td>'+
  '<td data-label="Status">'+(c.enabled?'<span class="pill green">Live</span>':'<span class="pill grey">Disabled</span>')+'</td>'+
  '<td class="no-label"><div class="row-actions"><label class="switch" aria-label="Enable '+esc(c.name)+'"><input type="checkbox" data-city-toggle="'+c.id+'"'+(c.enabled?" checked":"")+'><i></i></label></div></td></tr>';
 }).join("")+'</tbody></table></div>'+
 '<div class="card"><div class="card-head"><div><h3>Add a city</h3><p class="card-sub">Expand Hostel Finder to a new city</p></div></div>'+
 '<div class="field"><label for="newCity">City name</label><input id="newCity" type="text" placeholder="e.g. Peshawar"></div>'+
 '<button type="button" class="btn" style="margin-top:14px" data-action="add-city">'+ic("plus",16)+' Add city</button>'+
 '<p class="mut small" style="margin-top:14px">Disabling a city hides its hostels from seekers until you enable it again. Listings and accounts are kept.</p></div></div>';
}

function pgSettings(){
 return '<div class="card" style="max-width:860px;margin-bottom:20px"><div class="card-head"><div><h3>Platform settings</h3><p class="card-sub">Verification, promotion pricing, and platform controls</p></div></div>'+
 '<div class="set-row"><div class="tx"><b>Verification badge price (Rs)</b><p>One-time fee per hostel for the Verified badge.</p></div><input type="number" id="setVerif" value="'+settings.verification+'" min="0"></div>'+
 '<div class="set-row"><div class="tx"><b>Promotion price — 7 days (Rs)</b><p>Featured listing at the top of its city.</p></div><input type="number" id="setPromo" value="'+settings.promotion+'" min="0"></div>'+
 '<div class="set-row"><div class="tx"><b>Auto-approve new listings</b><p>Publish owner listings without admin review. Not recommended while building trust.</p></div><label class="switch"><input type="checkbox" id="setAuto"'+(settings.autoApprove?" checked":"")+'><i></i></label></div>'+
 '<div class="set-row"><div class="tx"><b>Maintenance mode</b><p>Seekers see a maintenance notice instead of listings.</p></div><label class="switch"><input type="checkbox" id="setMaint"'+(settings.maintenance?" checked":"")+'><i></i></label></div>'+
 '<div class="set-row"><div class="tx"><b>Announcement banner</b><p>Short message shown on the seeker home screen. Leave empty for none.</p></div><input type="text" id="setBanner" value="'+esc(settings.banner)+'" placeholder="e.g. New hostels added in Lahore"></div>'+
 '<button type="button" class="btn" style="margin-top:18px;min-height:44px;padding:10px 22px" data-action="save-settings">Save settings</button></div>'+
 '<div class="card" style="max-width:860px"><div class="card-head"><div><h3>Admin account &amp; recovery email</h3><p class="card-sub">Password reset codes are delivered to this email address</p></div></div>'+
 '<div class="set-row"><div class="tx"><b>Admin name</b><p>Shown in the dashboard header and audit log.</p></div><input type="text" id="admName" value="'+esc(adminUser.name)+'"></div>'+
 '<div class="set-row"><div class="tx"><b>Admin email</b><p>Use a real inbox so Forgot password codes reach you immediately.</p></div><input type="email" id="admEmail" value="'+esc(adminUser.email)+'"></div>'+
 '<div class="set-row"><div class="tx"><b>Current password</b><p>Required only if setting a new password below.</p></div><input type="password" id="admCurPass" placeholder="Leave blank to keep password"></div>'+
 '<div class="set-row"><div class="tx"><b>New password</b><p>At least 6 characters.</p></div><input type="password" id="admNewPass" placeholder="Optional new password"></div>'+
 '<button type="button" class="btn" style="margin-top:18px;min-height:44px;padding:10px 22px" data-action="save-admin-profile">Save admin account</button></div>';
}

function listingDrawer(id){
 var h=hostel(id);if(!h)return;
 var owner=owners.find(function(o){return h.owner_id?o.id===h.owner_id:o.name===h.owner});
 lastFocusedBeforeModal = document.activeElement;
 $("#modalRoot").innerHTML='<div class="drawer-wrap" data-action="overlay"><aside class="drawer" role="dialog" aria-modal="true">'+
 '<button type="button" class="icon-btn x" style="float:right" data-action="close-modal" aria-label="Close">'+ic("x",17)+'</button>'+
 '<h3 style="font-size:20px;letter-spacing:-.02em;padding-right:48px">'+esc(h.name)+'</h3>'+
 '<p class="mut">'+esc(h.area)+', '+esc(h.city)+'</p>'+
 '<img class="hero" src="'+esc(h.img)+'" alt="'+esc(h.name)+'">'+
 '<p style="display:flex;gap:8px;flex-wrap:wrap">'+statusPill(h.status)+verifiedPill(h)+'<span class="pill grey">'+esc(h.type)+' hostel</span></p>'+
 '<div class="kv"><div><small>Monthly rent</small><b>'+money(h.price)+'</b></div><div><small>Room type</small><b>'+esc(h.room)+'</b></div>'+
 '<div><small>Beds</small><b>'+h.filled+' / '+h.beds+' filled</b></div><div><small>Submitted</small><b>'+esc(h.submitted)+'</b></div>'+
 '<div><small>Rating</small><b>'+(h.rating?h.rating.toFixed(1)+" ("+h.reviews+" reviews)":"No reviews yet")+'</b></div><div><small>Views &amp; contacts</small><b>'+h.views.toLocaleString()+' views · '+(h.contactClicks||0)+' contacts ('+(h.callClicks||0)+' calls)</b></div></div>'+
 '<h4 style="margin-bottom:8px">Facilities</h4><div class="fac">'+h.fac.map(function(f){return "<span>"+esc(f)+"</span>"}).join("")+'</div>'+
 '<h4 style="margin:16px 0 8px">Hostel document</h4>'+
 '<div class="list-row" style="margin:0;align-items:center;gap:10px;flex-wrap:wrap"><div class="grow">'+docStatusPill(h.docStatus)+
 (h.docUploadedAt?' <small class="mut" style="margin-left:6px">Uploaded '+esc(h.docUploadedAt)+'</small>':'')+
 (h.docNote?'<p class="mut small" style="margin-top:4px">'+esc(h.docNote)+'</p>':'')+'</div>'+
 (h.hasDoc?'<button type="button" class="btn sm ghost" data-action="view-hostel-doc" data-id="'+h.id+'">'+ic("file",14)+' Review doc</button>':'')+
 '</div>'+
 '<h4 style="margin:16px 0 8px">Owner</h4><div class="list-row" style="margin:0"><span class="cell-av">'+initials(h.owner)+'</span><div class="grow"><h4>'+esc(h.owner)+'</h4><p class="mut small">'+(owner?esc(owner.phone)+" · "+(owner.verified?"Identity verified":"Identity not verified"):"")+'</p></div>'+(owner&&(owner.hasCnicFront||owner.hasCnicBack)?'<button type="button" class="btn sm ghost" data-action="view-owner-cnic" data-id="'+owner.id+'">View CNIC</button>':'')+'</div>'+
 (h.status==="pending"
  ?'<div class="modal-actions" style="justify-content:stretch"><button type="button" class="btn danger" style="flex:1" data-action="reject-open" data-id="'+h.id+'">Reject</button><button type="button" class="btn" style="flex:1" data-action="approve" data-id="'+h.id+'">'+ic("check",15)+' Approve &amp; publish</button></div>'
  :'<div class="modal-actions"><button type="button" class="btn ghost" data-action="close-modal">Close</button></div>')+
 '</aside></div>';
}

function renderNotifs(){
 var items=[];
 if(pendingOwnersCount())items.push(["owners","shield",pendingOwnersCount()+" owner CNIC verification(s) waiting"]);
 if(pendingDocsCount())items.push(["approvals","file",pendingDocsCount()+" hostel document(s) pending review"]);
 var legacyPend=hostels.filter(function(h){return h.status==="pending"}).length;
 if(legacyPend)items.push(["approvals","clock",legacyPend+" listing(s) waiting for approval"]);
 if(openReports())items.push(["reports","flag",openReports()+" open report(s) need action"]);
 var dues=payments.filter(function(p){return p.status==="pending"}).length;
 if(dues)items.push(["payments","wallet",dues+" payment(s) pending — "+money(payments.filter(function(p){return p.status==="pending"}).reduce(function(s,p){return s+p.amount},0))+" due"]);
 var vr=verifReqs.filter(function(r){return r.status==="pending"}).length;
 if(vr)items.push(["verification","badge",vr+" verification request(s) to review"]);
 $("#notifPanel").innerHTML='<h4>Notifications</h4>'+(items.length?items.map(function(n){
   return '<button type="button" data-action="admin-page" data-page="'+n[0]+'">'+ic(n[1],17)+'<span>'+n[2]+'</span></button>'}).join("")
  :'<p class="mut small" style="padding:8px 10px">All caught up. Nothing needs attention.</p>');
}

async function runAction(fn, receiptText, highlightKey){
 try {
   var res = await fn();
   closeModal();
   state.highlightKey = highlightKey || null;
   await loadOverview();
   var msg = receiptText || (res && res.message) || "Saved";
   showReceipt(msg);
 } catch(err){
   toast(err.message || "Action failed");
 }
}

/* ================= Actions ================= */
document.addEventListener("click",function(e){
 var el=e.target.closest("[data-action]");
 if(!el){if(!e.target.closest(".notif-wrap"))$("#notifPanel").hidden=true;return}
 var a=el.dataset.action,id=el.dataset.id;
 if(a==="overlay"){if(e.target===el)closeModal();return}
 if(a==="close-modal"){closeModal();return}
 if(a==="exit-admin"){adminLogout();return}
 if(a==="admin-page"){
   state.highlightKey = null;
   state.adminPage = el.dataset.page;
   $("#notifPanel").hidden = true;
   renderAdmin();
   window.scrollTo(0,0);
   return;
 }
 if(a==="view-listing"){listingDrawer(+id);return}

 if(a==="approve"){runAction(function(){return apiFetch("/admin/hostels/"+id+"/approve",{method:"POST"})}, null, "hostel-"+id);return}
 if(a==="reject-open"){
   var h4=hostel(+id);
   openModal('<button type="button" class="icon-btn x" data-action="close-modal" aria-label="Close">'+ic("x",17)+'</button><h3>Reject this listing?</h3>'+
   '<p class="mut" style="margin-bottom:16px"><b style="color:var(--ink)">'+esc(h4.name)+'</b> will not be published. The owner sees your reason and can fix and resubmit.</p>'+
   '<div class="field"><label for="rejectReason">Reason</label><select id="rejectReason"><option>Photos are unclear or copied</option><option>Price or details look wrong</option><option>Location could not be verified</option><option>Duplicate listing</option><option>Other</option></select></div>'+
   '<div class="modal-actions"><button type="button" class="btn ghost" data-action="close-modal" data-focus-safe>Cancel</button><button type="button" class="btn danger" data-action="reject-confirm" data-id="'+h4.id+'">Reject listing</button></div>');
   return;
 }
 if(a==="reject-confirm"){
   var reason=$("#rejectReason").value;
   runAction(function(){return apiFetch("/admin/hostels/"+id+"/reject",{method:"POST",body:{reason:reason}})}, null, "hostel-"+id);return;
 }
 if(a==="pause-hostel"){runAction(function(){return apiFetch("/admin/hostels/"+id+"/pause",{method:"POST"})}, null, "hostel-"+id);return}
 if(a==="activate-hostel"){runAction(function(){return apiFetch("/admin/hostels/"+id+"/activate",{method:"POST"})}, null, "hostel-"+id);return}
 if(a==="toggle-verified"){runAction(function(){return apiFetch("/admin/hostels/"+id+"/verify",{method:"POST"})}, null, "hostel-"+id);return}

 /* 2-Second Hold-to-Confirm for Permanent / High-Impact Destructive Actions */
 if(a==="delete-open"){
   var h7=hostel(+id);
   if(!h7) return;
   openHoldConfirmModal({
     title: "Remove this hostel listing?",
     itemName: h7.name + " (" + h7.area + ", " + h7.city + ")",
     consequence: "This listing will be permanently removed from Hostel Finder and hidden from seekers. Active references will no longer appear in search results.",
     holdLabel: "Hold to delete · 2s",
     busyLabel: "Removing…",
     altLabel: "Confirm listing removal",
     onCommit: async function(){
       var res = await apiFetch("/admin/hostels/"+h7.id+"/remove",{method:"POST"});
       closeModal();
       await loadOverview();
       showReceipt((res && res.message) || (h7.name + " removed"));
     }
   });
   return;
 }
 if(a==="report-remove"){
   var rep = reports.find(function(r){ return String(r.id) === String(id); });
   var rh = rep ? (hostel(rep.hostelId) || {name:"Reported hostel"}) : {name:"Reported hostel"};
   openHoldConfirmModal({
     title: "Remove reported listing?",
     itemName: rh.name,
     consequence: "Removing this reported listing hides it permanently from seekers and resolves the open report.",
     holdLabel: "Hold to delete · 2s",
     busyLabel: "Removing…",
     altLabel: "Confirm listing removal",
     onCommit: async function(){
       var res = await apiFetch("/admin/reports/"+id+"/remove-listing",{method:"POST"});
       closeModal();
       await loadOverview();
       showReceipt((res && res.message) || (rh.name + " removed"));
     }
   });
   return;
 }
 if(a==="suspend-seeker" || a==="suspend-owner"){
   var pool = a==="suspend-seeker" ? seekers : owners;
   var u = pool.find(function(x){ return String(x.id) === String(id); }) || {name:"This account"};
   openHoldConfirmModal({
     title: "Suspend account?",
     itemName: u.name,
     consequence: "This user will be locked out immediately and their public listings will be hidden until an admin reactivates the account.",
     holdLabel: "Hold to suspend · 2s",
     busyLabel: "Suspending…",
     altLabel: "Confirm account suspension",
     onCommit: async function(){
       var res = await apiFetch("/admin/users/"+id+"/suspend",{method:"POST"});
       closeModal();
       state.highlightKey = "user-"+id;
       await loadOverview();
       showReceipt((res && res.message) || (u.name + " suspended"));
     }
   });
   return;
 }

 if(a==="activate-seeker"||a==="activate-owner"){runAction(function(){return apiFetch("/admin/users/"+id+"/activate",{method:"POST"})}, null, "user-"+id);return}
 if(a==="verify-owner"){runAction(function(){return apiFetch("/admin/users/"+id+"/verify-owner",{method:"POST"})}, null, "user-"+id);return}
 if(a==="reject-owner-open"){
   var owr=owners.find(function(x){return String(x.id)===String(id)});
   if(!owr)return;
   openModal('<button type="button" class="icon-btn x" data-action="close-modal" aria-label="Close">'+ic("x",17)+'</button><h3>Reject owner verification?</h3>'+
   '<p class="mut" style="margin-bottom:16px"><b style="color:var(--ink)">'+esc(owr.name)+'</b> will see your reason and can upload clear CNIC photos/PDFs to resubmit.</p>'+
   '<div class="field"><label for="ownerRejectReason">Reason</label><select id="ownerRejectReason"><option>CNIC photo is blurry or unreadable</option><option>CNIC number does not match the uploaded document</option><option>CNIC side is cropped or missing</option><option>Invalid or expired identity document</option><option>Other — please re-upload clear CNIC proof</option></select></div>'+
   '<div class="modal-actions"><button type="button" class="btn ghost" data-action="close-modal" data-focus-safe>Cancel</button><button type="button" class="btn danger" data-action="reject-owner-confirm" data-id="'+owr.id+'">Reject verification</button></div>');
   return;
 }
 if(a==="reject-owner-confirm"){
   var orReason=$("#ownerRejectReason")?$("#ownerRejectReason").value:"CNIC or verification details could not be confirmed. Please re-upload clearly.";
   runAction(function(){return apiFetch("/admin/users/"+id+"/reject-owner",{method:"POST",body:{reason:orReason}})}, null, "user-"+id);
   return;
 }
 if(a==="view-owner-cnic"){
   var ow=owners.find(function(x){return String(x.id)===String(id)});
   if(!ow)return;
   var cDocs=[];
   if(ow.hasCnicFront)cDocs.push({label:"CNIC Front",path:"/admin/documents/owner/"+ow.id+"/front",filename:"owner-"+ow.id+"-cnic-front"});
   if(ow.hasCnicBack)cDocs.push({label:"CNIC Back",path:"/admin/documents/owner/"+ow.id+"/back",filename:"owner-"+ow.id+"-cnic-back"});
   if(!cDocs.length){toast("No CNIC photo uploaded for this owner yet.");return}
   var owFooter='<div class="modal-actions">'+
     '<button type="button" class="btn ghost" data-action="close-modal">Close</button>'+
     (ow.verificationStatus==="pending"?'<button type="button" class="btn danger" data-action="reject-owner-open" data-id="'+ow.id+'">Reject</button>':'')+
     (ow.verificationStatus!=="verified"?'<button type="button" class="btn" data-action="verify-owner" data-id="'+ow.id+'">'+ic("shield",15)+' Verify owner</button>':'')+
     '</div>';
   openProtectedDocModal("Owner CNIC — "+ow.name, "CNIC: "+esc(ow.cnic||"—")+(ow.cnicUploadedAt?" · Uploaded "+esc(ow.cnicUploadedAt):""), cDocs, owFooter);
   return;
 }
 if(a==="view-hostel-doc"){
   var hd=hostel(+id);
   if(!hd||!hd.hasDoc){toast("No document uploaded for this hostel yet.");return}
   var hFooter='<div class="modal-actions">'+
     '<button type="button" class="btn ghost" data-action="close-modal">Close</button>'+
     (hd.status==="approved"?'<button type="button" class="btn danger" data-action="pause-hostel" data-id="'+hd.id+'">'+ic("pause",14)+' Pause listing</button>':'')+
     '<button type="button" class="btn danger" data-action="reject-hostel-doc-open" data-id="'+hd.id+'">Flag / Reject doc</button>'+
     (hd.docStatus!=="approved"?'<button type="button" class="btn" data-action="approve-hostel-doc" data-id="'+hd.id+'">'+ic("check",14)+' Approve doc</button>':'')+
     '</div>';
   openProtectedDocModal("Hostel Document — "+hd.name, esc(hd.area+", "+hd.city)+" · Owner: "+esc(hd.owner)+" · "+docStatusPill(hd.docStatus), [{label:"Uploaded Hostel Document",path:"/admin/documents/hostel/"+hd.id,filename:"hostel-"+hd.id+"-document"}], hFooter);
   return;
 }
 if(a==="approve-hostel-doc"){
   runAction(function(){return apiFetch("/admin/hostels/"+id+"/document/approve",{method:"POST"})}, null, "hostel-"+id);
   return;
 }
 if(a==="reject-hostel-doc-open"){
   var hdr=hostel(+id);
   if(!hdr)return;
   openModal('<button type="button" class="icon-btn x" data-action="close-modal" aria-label="Close">'+ic("x",17)+'</button><h3>Flag this hostel document?</h3>'+
   '<p class="mut" style="margin-bottom:16px">The owner of <b style="color:var(--ink)">'+esc(hdr.name)+'</b> will be notified to upload a clearer document. You can also pause the listing separately if needed.</p>'+
   '<div class="field"><label for="docRejectReason">Reason</label><select id="docRejectReason"><option>Document image is blurry or unreadable</option><option>Name or address does not match listing</option><option>Incomplete document uploaded</option><option>Expired or invalid proof document</option><option>Other — please re-upload clear hostel proof</option></select></div>'+
   '<div class="modal-actions"><button type="button" class="btn ghost" data-action="close-modal" data-focus-safe>Cancel</button><button type="button" class="btn danger" data-action="reject-hostel-doc-confirm" data-id="'+hdr.id+'">Flag document</button></div>');
   return;
 }
 if(a==="reject-hostel-doc-confirm"){
   var drReason=$("#docRejectReason")?$("#docRejectReason").value:"Document requires re-upload";
   runAction(function(){return apiFetch("/admin/hostels/"+id+"/document/reject",{method:"POST",body:{reason:drReason}})}, null, "hostel-"+id);
   return;
 }

 if(a==="commission-paid"){runAction(function(){return apiFetch("/admin/applications/"+id+"/mark-commission-paid",{method:"POST"})});return}
 if(a==="payment-paid"){runAction(function(){return apiFetch("/admin/payments/"+encodeURIComponent(id)+"/mark-paid",{method:"POST"})}, null, "pay-"+id);return}
 if(a==="export-csv"){
   var rows=[["Transaction","Date","Payer","Type","Detail","Amount (Rs)","Method","Status"]].concat(
     payments.map(function(p){return[p.id,p.date,p.payer,p.type,p.detail,p.amount,p.method,p.status]}));
   var csv=rows.map(function(r){return r.map(function(v){return '"'+String(v).replace(/"/g,'""')+'"'}).join(",")}).join("\n");
   var url=URL.createObjectURL(new Blob([csv],{type:"text/csv"}));
   var link=document.createElement("a");link.href=url;link.download="hostel-finder-payments.csv";document.body.appendChild(link);link.click();link.remove();
   setTimeout(function(){URL.revokeObjectURL(url)},2000);showReceipt("Payments CSV exported");return;
 }

 if(a==="verif-approve"){runAction(function(){return apiFetch("/admin/verification-requests/"+id+"/approve",{method:"POST"})});return}
 if(a==="verif-reject"){runAction(function(){return apiFetch("/admin/verification-requests/"+id+"/reject",{method:"POST"})});return}
 if(a==="promo-pause"){runAction(function(){return apiFetch("/admin/promotions/"+id+"/pause",{method:"POST"})});return}
 if(a==="promo-resume"){runAction(function(){return apiFetch("/admin/promotions/"+id+"/resume",{method:"POST"})});return}
 if(a==="save-pricing"){
   var body={verification:+$("#priceVerif").value||settings.verification, promotion:+$("#pricePromo").value||settings.promotion};
   runAction(function(){return apiFetch("/admin/settings",{method:"PUT",body:body})}, "Pricing updated — new prices apply from now");return;
 }

 if(a==="report-resolve"){runAction(function(){return apiFetch("/admin/reports/"+id+"/resolve",{method:"POST"})});return}
 if(a==="report-dismiss"){runAction(function(){return apiFetch("/admin/reports/"+id+"/dismiss",{method:"POST"})});return}
 if(a==="support-resolve"){runAction(function(){return apiFetch("/admin/support/"+id+"/resolve",{method:"POST"})});return}
 if(a==="review-approve"){runAction(function(){return apiFetch("/admin/reviews/"+id+"/approve",{method:"POST"})});return}
 if(a==="review-hide"){runAction(function(){return apiFetch("/admin/reviews/"+id+"/hide",{method:"POST"})});return}

 if(a==="add-city"){
   var cn=$("#newCity").value.trim();
   if(!cn){toast("Type a city name first");return}
   runAction(function(){return apiFetch("/admin/cities",{method:"POST",body:{name:cn}})}, "Added " + cn + " to Hostel Finder cities", "city-"+cn.toLowerCase());return;
 }
 if(a==="save-settings"){
   var sb={
     verification:+$("#setVerif").value||settings.verification,
     promotion:+$("#setPromo").value||settings.promotion,
     autoApprove:$("#setAuto").checked,
     maintenance:$("#setMaint").checked,
     banner:$("#setBanner").value.trim()
   };
   runAction(function(){return apiFetch("/admin/settings",{method:"PUT",body:sb})}, "Platform settings saved");return;
 }
 if(a==="save-admin-profile"){
   var pb={
     name:$("#admName").value.trim(),
     email:$("#admEmail").value.trim().toLowerCase(),
     current_password:$("#admCurPass").value,
     new_password:$("#admNewPass").value
   };
   runAction(function(){return apiFetch("/admin/profile",{method:"PUT",body:pb})}, "Admin account updated");return;
 }
});

document.addEventListener("change",function(e){
 var t=e.target;
 if(t.id==="fCity"){state.fCity=t.value;renderAdmin()}
 if(t.id==="fStatus"){state.fStatus=t.value;renderAdmin()}
 if(t.id==="fVerified"){state.fVerified=t.value;renderAdmin()}
 if(t.id==="fSeekerType"){state.fSeekerType=t.value;renderAdmin()}
 if(t.id==="fAppType"){state.fAppType=t.value;renderAdmin()}
 if(t.dataset&&t.dataset.cityToggle){
   var cid=t.dataset.cityToggle, enabled=t.checked;
   runAction(function(){return apiFetch("/admin/cities/"+cid+"/toggle",{method:"POST",body:{enabled:enabled}})});
 }
});

var searchInp = $("#globalSearch");
var clearSearchBtn = $("#searchClearBtn");
if(searchInp){
  searchInp.addEventListener("input",function(e){
    state.query = e.target.value;
    if(clearSearchBtn) clearSearchBtn.hidden = !state.query.trim();
    if(["overview","settings","cities","verification"].indexOf(state.adminPage)>=0) state.adminPage="hostels";
    renderAdmin();
  });
}
if(clearSearchBtn){
  clearSearchBtn.addEventListener("click", function(){
    state.query = "";
    if(searchInp){ searchInp.value = ""; searchInp.focus(); }
    clearSearchBtn.hidden = true;
    renderAdmin();
  });
}

$("#dateRange").addEventListener("change",async function(e){
 state.range=e.target.value;
 try{
  await loadOverview();
  toast("Showing: "+state.range);
 }catch(err){
  toast(err.message||"Failed to load range");
 }
});

document.addEventListener("visibilitychange",function(){
 if(!document.hidden && state.adminAuthed){
  loadOverview().catch(function(){});
 }
});

$("#notifBtn").addEventListener("click",function(e){
 e.stopPropagation();renderNotifs();
 document.querySelectorAll("[data-theme-popover]").forEach(function(tp){ tp.hidden=true; });
 document.querySelectorAll("[data-theme-trigger]").forEach(function(tb){ tb.setAttribute("aria-expanded","false"); });
 var p=$("#notifPanel");p.hidden=!p.hidden;
});

document.addEventListener("keydown",function(e){
 if(e.key==="Escape"){
   closeModal();
   $("#notifPanel").hidden=true;
   document.querySelectorAll("[data-theme-popover]").forEach(function(p){ p.hidden=true; });
 }
 // Trap Tab focus inside open modal dialog
 if(e.key==="Tab"){
   var dialog = $("#modalRoot .modal, #modalRoot .drawer");
   if(!dialog) return;
   var focusables = Array.from(dialog.querySelectorAll('button:not(:disabled), [href], input:not(:disabled), select:not(:disabled), textarea:not(:disabled), [tabindex]:not([tabindex="-1"])')).filter(function(el){ return !el.hidden && el.offsetParent !== null; });
   if(!focusables.length) return;
   var first = focusables[0], last = focusables[focusables.length - 1];
   if(e.shiftKey && document.activeElement === first){ e.preventDefault(); last.focus(); }
   else if(!e.shiftKey && document.activeElement === last){ e.preventDefault(); first.focus(); }
 }
});

initThemePickers();
initParticles("loginParticles");
initParticles("adminParticles");

// Resume existing admin session if already authenticated
(async function boot(){
 if(!getToken()){ show("admin-login"); return; }
 try {
   await loadOverview();
   state.adminAuthed = true;
   startLiveSync();
   show("admin");
 } catch(_) {
   setToken("", false);
   show("admin-login");
 }
})();
})();
