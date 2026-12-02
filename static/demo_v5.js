(function () {
  'use strict';

  var $ = function (sel, root) { return (root || document).querySelector(sel); };
  var $$ = function (sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); };
  var app;

  function toast(message, isError) {
    var host = $('#dxToasts');
    if (!host) { return; }
    var el = document.createElement('div');
    el.className = 'dx-toast' + (isError ? ' err' : '');
    el.innerHTML = '<i></i><span></span>';
    el.lastChild.textContent = message;
    host.appendChild(el);
    setTimeout(function () {
      el.classList.add('out');
      setTimeout(function () { el.remove(); }, 400);
    }, isError ? 4200 : 2800);
  }

  function call(process, data, ok, fail) {
    apex.server.process(process, data, {
      dataType: 'json',
      success: function (res) {
        if (res && res.ok) { ok(res); }
        else { (fail || function (r) { toast((r && r.message) || 'Something went wrong.', true); })(res); }
      },
      error: function (xhr, status, err) {
        var detail = '';
        try {
          detail = String((xhr && xhr.responseText) || err || status || '')
            .replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 180);
        } catch (ignore) { detail = ''; }
        toast('Server error' + (xhr && xhr.status ? ' ' + xhr.status : '') + (detail ? ': ' + detail : '. Please try again.'), true);
        if (fail) { fail(null, true); }
      }
    });
  }

  function countUp(el) {
    var to = parseFloat(el.getAttribute('data-count')) || 0;
    var pre = el.getAttribute('data-prefix') || '';
    var suf = el.getAttribute('data-suffix') || '';
    var dec = parseInt(el.getAttribute('data-dec'), 10) || 0;
    var dur = 900, t0 = performance.now();
    function fmt(v) {
      return pre + v.toLocaleString('en-US', { minimumFractionDigits: dec, maximumFractionDigits: dec }) + suf;
    }
    if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      el.textContent = fmt(to);
      return;
    }
    function frame(t) {
      var p = Math.min(1, (t - t0) / dur);
      el.textContent = fmt(to * (1 - Math.pow(1 - p, 4)));
      if (p < 1) { requestAnimationFrame(frame); }
    }
    requestAnimationFrame(frame);
  }

  function setTheme(t) {
    app.setAttribute('data-theme', t);
    try { localStorage.setItem('dxTheme', t); } catch (ignore) {  }
  }
  function toggleTheme() {
    setTheme(app.getAttribute('data-theme') === 'dark' ? 'light' : 'dark');
  }

  function moveThumb(seg, btn, instant) {
    var thumb = $('.dx-seg-thumb', seg);
    if (!thumb || !btn) { return; }
    if (instant) { thumb.style.transition = 'none'; }
    thumb.style.width = btn.offsetWidth + 'px';
    thumb.style.transform = 'translateX(' + btn.offsetLeft + 'px)';
    if (instant) { void thumb.offsetWidth; thumb.style.transition = ''; }
  }

  function switchRole(role) {
    call('SET_ROLE', { x01: role }, function () {
      setTimeout(function () { window.location.reload(); }, 300);
    });
  }

  function initRoleSwitch() {
    var seg = $('#dxRoleSwitch');
    if (!seg) { return; }
    moveThumb(seg, $('button.is-on', seg) || $('button', seg), true);
    window.addEventListener('resize', function () { moveThumb(seg, $('button.is-on', seg), true); });
    if (document.fonts && document.fonts.ready) {
      document.fonts.ready.then(function () { moveThumb(seg, $('button.is-on', seg), true); });
    }
    seg.addEventListener('click', function (e) {
      var btn = e.target.closest('button[data-role]');
      if (!btn || btn.classList.contains('is-on')) { return; }
      var prev = $('button.is-on', seg);
      $$('button', seg).forEach(function (b) { b.classList.remove('is-on'); });
      btn.classList.add('is-on');
      moveThumb(seg, btn, false);
      call('SET_ROLE', { x01: btn.getAttribute('data-role') }, function () {
        setTimeout(function () { window.location.reload(); }, 300);
      }, function (res, netErr) {
        $$('button', seg).forEach(function (b) { b.classList.remove('is-on'); });
        if (prev) { prev.classList.add('is-on'); moveThumb(seg, prev, false); }
        if (!netErr) { toast((res && res.message) || 'Could not change the role.', true); }
      });
    });
  }

  function openModal(id) {
    var m = document.getElementById(id);
    if (!m) { return; }
    closePops();
    m.classList.add('is-open');
    m.setAttribute('aria-hidden', 'false');
    var first = $('input, textarea', m);
    if (first) { setTimeout(function () { first.focus(); }, 80); }
    if (id === 'dxCmd') { renderPalette(''); }
    if (id === 'dxNew') { updateRoute(); }
  }
  function closeModals() {
    $$('.dx-modal.is-open').forEach(function (m) {
      m.classList.remove('is-open');
      m.setAttribute('aria-hidden', 'true');
    });
  }
  function closePops() { $$('.dx-pop.is-open').forEach(function (p) { p.classList.remove('is-open'); }); }
  function anyModalOpen() { return !!$('.dx-modal.is-open'); }

  function markBad(input) {
    var f = input.closest('.dx-field');
    if (f) {
      f.classList.add('is-bad');
      setTimeout(function () { f.classList.remove('is-bad'); }, 1800);
    }
    input.focus();
  }

  var pendingRejectId = null;

  function setBusy(on) {
    $$('[data-act], [data-bulk], [data-comment]').forEach(function (b) {
      if (on) { b.setAttribute('disabled', 'disabled'); } else { b.removeAttribute('disabled'); }
    });
  }

  function doAct(id, action, comment, card) {
    setBusy(true);
    call('ACT', { x01: id, x02: action, x03: comment || '' }, function (res) {
      toast(action === 'APPROVE' ? 'Approved. Now: ' + res.status : 'Request rejected.');
      if (card) { card.classList.add('is-out'); }
      setTimeout(function () { window.location.reload(); }, card ? 650 : 800);
    }, function (res, netErr) {
      setBusy(false);
      if (!netErr) { toast((res && res.message) || 'Something went wrong.', true); }
    });
  }

  function bulkApprove(ids) {
    var done = 0, failed = 0, i = 0;
    setBusy(true);
    (function next() {
      if (i >= ids.length) {
        toast(done + ' approved' + (failed ? ', ' + failed + ' failed' : '') + '.', failed > 0);
        setTimeout(function () { window.location.reload(); }, 900);
        return;
      }
      call('ACT', { x01: ids[i++], x02: 'APPROVE', x03: '' }, function () { done++; next(); },
        function () { failed++; next(); });
    }());
  }

  function selectedIds() {
    return $$('.dx-sel:checked').map(function (c) { return c.getAttribute('data-id'); });
  }
  function refreshBulk() {
    var bar = $('#dxBulk');
    if (!bar) { return; }
    var n = selectedIds().length;
    $('#dxBulkN').textContent = n;
    bar.classList.toggle('is-on', n > 0);
    $$('.dx-ticket').forEach(function (t) {
      var c = $('.dx-sel', t);
      t.classList.toggle('is-picked', !!(c && c.checked));
    });
  }
  function clearSelection() {
    $$('.dx-sel').forEach(function (c) { c.checked = false; });
    var all = $('#dxSelAll');
    if (all) { all.checked = false; }
    refreshBulk();
  }

  function initTable() {
    var table = $('#dxList');
    if (!table) { return; }
    var chips = $('#dxChips'), search = $('#dxSearch'), dept = $('#dxDept'), empty = $('#dxEmpty');
    var filter = 'ALL';
    var rows = function () { return $$('.dx-tr', table); };

    function apply() {
      var q = search ? (search.value || '').trim().toLowerCase() : '';
      var d = dept ? dept.value : '';
      var shown = 0;
      rows().forEach(function (row) {
        var okS = filter === 'ALL' || row.getAttribute('data-status') === filter;
        var okT = !q || (row.getAttribute('data-q') || '').indexOf(q) > -1;
        var okD = !d || row.getAttribute('data-dept') === d;
        var show = okS && okT && okD;
        row.classList.toggle('is-gone', !show);
        if (show) { shown++; }
      });
      if (empty) { empty.hidden = shown !== 0; }
    }

    if (chips) {
      chips.addEventListener('click', function (e) {
        var b = e.target.closest('button[data-filter]');
        if (!b) { return; }
        $$('button', chips).forEach(function (x) { x.classList.remove('is-on'); });
        b.classList.add('is-on');
        filter = b.getAttribute('data-filter');
        apply();
      });
    }
    if (search) { search.addEventListener('input', apply); }
    if (dept) { dept.addEventListener('change', apply); }

    var sortKey = null, sortDir = 1;
    $$('.dx-th button[data-sort]', table).forEach(function (btn) {
      btn.addEventListener('click', function () {
        var key = btn.getAttribute('data-sort');
        sortDir = (sortKey === key) ? -sortDir : 1;
        sortKey = key;
        $$('.dx-th button', table).forEach(function (b) { b.classList.remove('asc', 'desc'); });
        btn.classList.add(sortDir === 1 ? 'asc' : 'desc');
        var numeric = ['prio', 'amt', 'st', 'sla', 'age'].indexOf(key) > -1;
        var list = rows().sort(function (a, b) {
          var x = a.getAttribute('data-' + key) || '', y = b.getAttribute('data-' + key) || '';
          if (numeric) { return (parseFloat(x) - parseFloat(y)) * sortDir; }
          return x < y ? -sortDir : (x > y ? sortDir : 0);
        });
        var anchor = empty || null;
        list.forEach(function (r) { table.insertBefore(r, anchor); });
      });
    });

    table.addEventListener('click', function (e) {
      if (e.target.closest('input, a, button')) { return; }
      var row = e.target.closest('.dx-tr');
      if (row && row.getAttribute('data-href')) { window.location.href = row.getAttribute('data-href'); }
    });

    var all = $('#dxSelAll');
    if (all) {
      all.addEventListener('change', function () {
        rows().forEach(function (r) {
          var c = $('.dx-sel', r);
          if (c && !r.classList.contains('is-gone')) { c.checked = all.checked; }
        });
        refreshBulk();
      });
    }
    table.addEventListener('change', function (e) {
      if (e.target.classList && e.target.classList.contains('dx-sel')) { refreshBulk(); }
    });
  }

  function exportCsv(tableId) {
    var table = document.getElementById(tableId);
    if (!table) { return; }
    var lines = [];
    $$('.dx-tr', table).forEach(function (r) {
      if (r.classList.contains('is-gone')) { return; }
      var cells = (r.getAttribute('data-csv') || '').split('|').map(function (c) {
        return '"' + c.replace(/"/g, '""') + '"';
      });
      lines.push(cells.join(','));
    });
    if (!lines.length) { toast('Nothing to export.', true); return; }
    var blob = new Blob([lines.join('\n')], { type: 'text/csv;charset=utf-8;' });
    var a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = 'procura-export.csv';
    document.body.appendChild(a);
    a.click();
    setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 300);
    toast(lines.length + ' rows exported.');
  }

  function updateRoute() {
    var form = document.getElementById('dxNewForm');
    var box = document.getElementById('dxRoute');
    if (!form || !box) { return; }
    var limit = parseFloat(form.getAttribute('data-limit')) || 5000;
    var amt = parseFloat(String(($('#dxAmount') || {}).value || '').replace(/,/g, '')) || 0;
    var big = amt >= limit;
    box.textContent = big
      ? 'Route: manager, then finance (amount is at or above $' + limit.toLocaleString('en-US') + ').'
      : 'Route: manager approval is final (under $' + limit.toLocaleString('en-US') + ').';
  }

  function initNewForm() {
    var form = document.getElementById('dxNewForm');
    if (!form) { return; }
    var amount = $('#dxAmount');
    if (amount) { amount.addEventListener('input', updateRoute); }
    form.addEventListener('click', function (e) {
      var submit = e.target.closest('[data-submit="new"]');
      if (!submit) { return; }
      var title = $('#dxTitle'), desc = $('#dxDesc');
      if (!title.value.trim()) { markBad(title); return; }
      var amt = parseFloat(String(amount.value).replace(/,/g, ''));
      if (!amt || amt <= 0) { markBad(amount); return; }
      submit.setAttribute('disabled', 'disabled');
      call('CREATE_REQUEST', {
        x01: title.value.trim(), x02: desc.value.trim(), x03: String(amt),
        x04: $('#dxDept').value, x05: $('#dxPrio').value, x06: $('#dxCat').value
      }, function (res) {
        toast('Request submitted for approval.');
        setTimeout(function () {
          if (res.url) { window.location.href = res.url; } else { window.location.reload(); }
        }, 700);
      }, function (res, netErr) {
        submit.removeAttribute('disabled');
        if (!netErr) { toast((res && res.message) || 'Could not submit the request.', true); }
      });
    });
  }

  var palItems = [], palSel = 0;

  function buildPaletteData() {
    var items = [];
    var navs = $$('.dx-nav');
    navs.forEach(function (n) {
      items.push({ g: 'Go to', t: n.textContent.replace(/\d+$/, '').trim(), s: '', run: function () { window.location.href = n.getAttribute('href'); } });
    });
    items.push({ g: 'Actions', t: 'New purchase request', s: 'N', run: function () { closeModals(); openModal('dxNew'); } });
    items.push({ g: 'Actions', t: 'Toggle light / dark theme', s: 'T', run: toggleTheme });
    ['REQUESTER', 'MANAGER', 'FINANCE'].forEach(function (r) {
      items.push({ g: 'Switch role', t: 'View as ' + r.charAt(0) + r.slice(1).toLowerCase(), s: '', run: function () { switchRole(r); } });
    });
    items.push({ g: 'Help', t: 'Keyboard shortcuts', s: '?', run: function () { closeModals(); openModal('dxKeys'); } });
    $$('#dxIndex a').forEach(function (a) {
      items.push({ g: 'Requests', t: a.getAttribute('data-t'), s: a.getAttribute('data-s'), run: function () { window.location.href = a.getAttribute('href'); } });
    });
    return items;
  }

  function renderPalette(q) {
    var list = $('#dxCmdList');
    if (!list) { return; }
    if (!palItems.length) { palItems = buildPaletteData(); }
    q = (q || '').trim().toLowerCase();
    var shown = palItems.filter(function (i) { return !q || (i.t + ' ' + i.s).toLowerCase().indexOf(q) > -1; }).slice(0, 14);
    palSel = 0;
    list.innerHTML = '';
    if (!shown.length) {
      list.innerHTML = '<div class="dx-pal-empty">No results.</div>';
      list._shown = [];
      return;
    }
    var last = '';
    shown.forEach(function (it, idx) {
      if (it.g !== last) {
        var g = document.createElement('div');
        g.className = 'dx-pal-g'; g.textContent = it.g;
        list.appendChild(g);
        last = it.g;
      }
      var row = document.createElement('div');
      row.className = 'dx-pal-i' + (idx === 0 ? ' is-sel' : '');
      var t = document.createElement('span'); t.textContent = it.t;
      var s = document.createElement('small'); s.textContent = it.s;
      row.appendChild(t); row.appendChild(s);
      row.addEventListener('click', function () { closeModals(); it.run(); });
      row.addEventListener('mousemove', function () { selectPal(idx); });
      list.appendChild(row);
    });
    list._shown = shown;
  }

  function selectPal(idx) {
    var rows = $$('.dx-pal-i', $('#dxCmdList'));
    if (!rows.length) { return; }
    palSel = (idx + rows.length) % rows.length;
    rows.forEach(function (r, i) { r.classList.toggle('is-sel', i === palSel); });
    rows[palSel].scrollIntoView({ block: 'nearest' });
  }

  function initPalette() {
    var input = $('#dxCmdInput');
    if (!input) { return; }
    input.addEventListener('input', function () { renderPalette(input.value); });
    input.addEventListener('keydown', function (e) {
      if (e.key === 'ArrowDown') { e.preventDefault(); selectPal(palSel + 1); }
      else if (e.key === 'ArrowUp') { e.preventDefault(); selectPal(palSel - 1); }
      else if (e.key === 'Enter') {
        e.preventDefault();
        e.stopPropagation();
        var shown = $('#dxCmdList')._shown || [];
        if (shown[palSel]) { closeModals(); shown[palSel].run(); }
      }
    });
    input.value = '';
  }

  var gPending = false, gTimer = null;
  function typing(e) {
    var t = e.target;
    return t && (t.tagName === 'INPUT' || t.tagName === 'TEXTAREA' || t.tagName === 'SELECT' || t.isContentEditable);
  }
  function goKey(k) {
    var a = $('.dx-nav[data-key="' + k + '"]');
    if (a) { window.location.href = a.getAttribute('href'); }
  }

  function initKeys() {
    document.addEventListener('keydown', function (e) {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        if ($('#dxCmd').classList.contains('is-open')) { closeModals(); } else { closeModals(); openModal('dxCmd'); }
        return;
      }
      if (e.key === 'Escape') { closeModals(); closePops(); return; }

      if (e.key === 'Enter' && e.target && e.target.tagName === 'INPUT' && e.target.closest('.dx-app')) {
        e.preventDefault();
        var sheet = e.target.closest('.dx-sheet');
        var go = sheet && sheet.querySelector('[data-submit]');
        if (go) { go.click(); }
        return;
      }

      if (typing(e) || anyModalOpen() || e.ctrlKey || e.metaKey || e.altKey) { return; }
      var k = e.key.toLowerCase();
      if (gPending) {
        gPending = false; clearTimeout(gTimer);
        if (['d', 'r', 'i', 'a', 'l'].indexOf(k) > -1) { goKey(k); e.preventDefault(); }
        return;
      }
      if (k === 'g') { gPending = true; gTimer = setTimeout(function () { gPending = false; }, 1200); }
      else if (k === 'n') { e.preventDefault(); openModal('dxNew'); }
      else if (k === 't') { toggleTheme(); }
      else if (e.key === '?') { openModal('dxKeys'); }
    });
  }

  function initClicks() {
    document.addEventListener('click', function (e) {
      var pop = e.target.closest('[data-pop]');
      if (pop) {
        var p = document.getElementById(pop.getAttribute('data-pop'));
        var was = p.classList.contains('is-open');
        closePops();
        if (!was) { p.classList.add('is-open'); }
        return;
      }
      if (!e.target.closest('.dx-pop')) { closePops(); }

      if (e.target.closest('#dxTheme')) { toggleTheme(); return; }

      var open = e.target.closest('[data-open]');
      if (open) { openModal(open.getAttribute('data-open')); return; }
      if (e.target.closest('[data-close]')) { closeModals(); return; }

      var exp = e.target.closest('[data-export]');
      if (exp) { exportCsv(exp.getAttribute('data-export')); return; }

      var bulk = e.target.closest('[data-bulk]');
      if (bulk) {
        var kind = bulk.getAttribute('data-bulk');
        if (kind === 'clear') { clearSelection(); }
        else if (kind === 'all') {
          var boxes = $$('.dx-sel');
          var every = boxes.length && boxes.every(function (c) { return c.checked; });
          boxes.forEach(function (c) { c.checked = !every; });
          refreshBulk();
        } else if (kind === 'approve') {
          var ids = selectedIds();
          if (ids.length) { bulkApprove(ids); }
        }
        return;
      }

      var cm = e.target.closest('[data-comment]');
      if (cm) {
        var box = $('#dxComment');
        if (!box.value.trim()) { markBad(box); return; }
        setBusy(true);
        call('ACT', { x01: cm.getAttribute('data-comment'), x02: 'COMMENT', x03: box.value.trim() }, function () {
          toast('Comment posted.');
          setTimeout(function () { window.location.reload(); }, 500);
        }, function (res, netErr) {
          setBusy(false);
          if (!netErr) { toast((res && res.message) || 'Could not post the comment.', true); }
        });
        return;
      }

      var act = e.target.closest('[data-act]');
      if (!act) { return; }
      var id = act.getAttribute('data-id');
      var action = act.getAttribute('data-act');
      var inline = act.getAttribute('data-inline') === '1';
      var card = act.closest('.dx-ticket');

      if (action === 'approve') {
        doAct(id, 'APPROVE', inline ? ($('#dxNote') || {}).value : '', card);
      } else if (inline) {
        var noteEl = $('#dxNote');
        if (!noteEl.value.trim()) { markBad(noteEl); toast('Please add a comment before rejecting.', true); return; }
        doAct(id, 'REJECT', noteEl.value.trim(), null);
      } else {
        pendingRejectId = id;
        var rn = $('#dxRejectNote');
        if (rn) { rn.value = ''; }
        openModal('dxReject');
      }
    });

    var rf = document.getElementById('dxRejectForm');
    if (rf) {
      rf.addEventListener('click', function (e) {
        if (!e.target.closest('[data-submit="reject"]')) { return; }
        var rn = $('#dxRejectNote');
        if (!rn.value.trim()) { markBad(rn); return; }
        var id = pendingRejectId;
        closeModals();
        doAct(id, 'REJECT', rn.value.trim(), document.querySelector('.dx-ticket[data-id="' + id + '"]'));
      });
    }
  }

  function init() {
    app = $('.dx-app');
    if (!app) { return; }
    try { app.setAttribute('data-theme', localStorage.getItem('dxTheme') || 'light'); } catch (ignore) {  }
    $$('[data-count]').forEach(countUp);
    initRoleSwitch();
    initTable();
    initNewForm();
    initPalette();
    initKeys();
    initClicks();
  }

  if (document.readyState === 'loading') { document.addEventListener('DOMContentLoaded', init); }
  else { init(); }
})();
