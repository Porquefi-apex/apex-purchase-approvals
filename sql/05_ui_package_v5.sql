create or replace package demo_ui as
  function f_dashboard return clob;
  function f_requests  return clob;
  function f_inbox     return clob;
  function f_detail    return clob;
  function f_analytics return clob;
  function f_audit     return clob;

  procedure ajax_set_role;
  procedure ajax_create;
  procedure ajax_act;
end demo_ui;
/

create or replace package body demo_ui as

  g_i   pls_integer := 0;
  g_buf clob;

  c_ic_grid  constant varchar2(1000) := '<svg viewBox="0 0 24 24"><rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/></svg>';
  c_ic_list  constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/></svg>';
  c_ic_inbox constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.5 5.1 2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.5-6.9A2 2 0 0 0 16.7 4H7.3a2 2 0 0 0-1.8 1.1z"/></svg>';
  c_ic_chart constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/></svg>';
  c_ic_shield constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M12 3l8 3v6c0 4.5-3.2 8-8 9-4.8-1-8-4.5-8-9V6z"/><path d="M9 12l2 2 4-4"/></svg>';
  c_ic_plus  constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M12 5v14M5 12h14"/></svg>';
  c_ic_check constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M5 12l5 5L20 7"/></svg>';
  c_ic_x     constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M6 6l12 12M18 6L6 18"/></svg>';
  c_ic_chev  constant varchar2(1000) := '<svg class="dx-chev" viewBox="0 0 24 24"><path d="M9 6l6 6-6 6"/></svg>';
  c_ic_bell  constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M6 8a6 6 0 0 1 12 0c0 7 3 8 3 8H3s3-1 3-8"/><path d="M10.3 20a1.9 1.9 0 0 0 3.4 0"/></svg>';
  c_ic_sun   constant varchar2(1000) := '<svg class="dx-i-sun" viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/></svg>';
  c_ic_moon  constant varchar2(1000) := '<svg class="dx-i-moon" viewBox="0 0 24 24"><path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/></svg>';
  c_ic_dl    constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M12 4v11M7 11l5 5 5-5M4 20h16"/></svg>';
  c_ic_srch  constant varchar2(1000) := '<svg viewBox="0 0 24 24"><circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/></svg>';
  c_ic_back  constant varchar2(1000) := '<svg viewBox="0 0 24 24"><path d="M15 6l-6 6 6 6"/></svg>';
  c_ic_clock constant varchar2(1000) := '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>';

  procedure wr(p_text varchar2) is
  begin
    if p_text is not null then
      dbms_lob.writeappend(g_buf, length(p_text), p_text);
    end if;
  end;

  function e(p varchar2) return varchar2 is
  begin
    return apex_escape.html(p);
  end;

  function nx return varchar2 is
  begin
    g_i := g_i + 1;
    return ' style="--i:' || g_i || '"';
  end;

  function n2(p number) return varchar2 is
  begin
    return to_char(round(nvl(p, 0), 2), 'FM9999990.00', 'nls_numeric_characters=''.,''');
  end;

  function fmtn(p number, p_dec number default 0) return varchar2 is
  begin
    return to_char(nvl(p, 0),
                   case when p_dec > 0 then 'FM999,999,990.0' else 'FM999,999,990' end,
                   'nls_numeric_characters=''.,''');
  end;

  function cur_role return varchar2 is
    l_role varchar2(30) := upper(nvl(v('APP_ROLE'), 'REQUESTER'));
  begin
    if l_role not in ('REQUESTER','MANAGER','FINANCE') then
      l_role := 'REQUESTER';
    end if;
    return l_role;
  end;

  function cur_user(p_role varchar2 default null) return varchar2 is
    l_role varchar2(30) := nvl(p_role, cur_role);
  begin
    return case l_role
             when 'MANAGER' then 'Bilal Ahmed'
             when 'FINANCE' then 'Sara Malik'
             else 'Ayesha Khan'
           end;
  end;

  function role_label(p_role varchar2) return varchar2 is
  begin
    return case p_role when 'MANAGER' then 'Manager' when 'FINANCE' then 'Finance' else 'Requester' end;
  end;

  function first_name(p_name varchar2) return varchar2 is
  begin
    return case when instr(p_name, ' ') > 0 then substr(p_name, 1, instr(p_name, ' ') - 1) else p_name end;
  end;

  function initials(p_name varchar2) return varchar2 is
  begin
    return upper(substr(p_name, 1, 1) ||
                 case when instr(p_name, ' ') > 0 then substr(p_name, instr(p_name, ' ') + 1, 1) end);
  end;

  function role_needs(p_role varchar2) return varchar2 is
  begin
    return case p_role when 'MANAGER' then 'PENDING_MANAGER' when 'FINANCE' then 'PENDING_FINANCE' else null end;
  end;

  function m(p number) return varchar2 is
  begin
    return '$' || to_char(nvl(p, 0), 'FM999,999,990', 'nls_numeric_characters=''.,''');
  end;

  function st_label(p varchar2) return varchar2 is
  begin
    return case p
             when 'PENDING_MANAGER' then 'Awaiting manager'
             when 'PENDING_FINANCE' then 'Awaiting finance'
             when 'APPROVED'        then 'Approved'
             when 'REJECTED'        then 'Rejected'
             when 'SUBMITTED'       then 'Submitted'
             else p
           end;
  end;

  function st_class(p varchar2) return varchar2 is
  begin
    return case p
             when 'PENDING_MANAGER' then 'pm'
             when 'PENDING_FINANCE' then 'pf'
             when 'APPROVED'        then 'ok'
             when 'SUBMITTED'       then 'pf'
             else 'no'
           end;
  end;

  function st_order(p varchar2) return number is
  begin
    return case p when 'PENDING_MANAGER' then 1 when 'PENDING_FINANCE' then 2 when 'APPROVED' then 3 else 4 end;
  end;

  function pill(p_status varchar2) return varchar2 is
  begin
    return '<span class="dx-pill dx-' || st_class(p_status) || '"><i></i>' || st_label(p_status) || '</span>';
  end;

  function prio_rank(p varchar2) return number is
  begin
    return case p when 'URGENT' then 1 when 'HIGH' then 2 when 'MEDIUM' then 3 else 4 end;
  end;

  function prio_pill(p varchar2) return varchar2 is
  begin
    return '<span class="dx-prio dx-p-' || lower(p) || '"><i></i>' || initcap(p) || '</span>';
  end;

  function sla_hours(p varchar2) return number is
  begin
    return case p when 'URGENT' then 24 when 'HIGH' then 48 when 'MEDIUM' then 96 else 168 end;
  end;

  function dept_idx(p varchar2) return number is
  begin
    return case p when 'Engineering' then 1 when 'Design' then 2 when 'Marketing' then 3
                  when 'Operations' then 4 when 'People' then 5 else 6 end;
  end;

  function ago(p_ts timestamp) return varchar2 is
    l_min number := round((sysdate - cast(p_ts as date)) * 1440);
  begin
    if l_min < 1 then
      return 'just now';
    elsif l_min < 60 then
      return l_min || 'm ago';
    elsif l_min < 1440 then
      return round(l_min / 60) || 'h ago';
    else
      return round(l_min / 1440) || 'd ago';
    end if;
  end;

  function dur(p_hours number) return varchar2 is
  begin
    return case when p_hours < 1 then '<1h'
                when p_hours < 48 then round(p_hours) || 'h'
                else round(p_hours / 24) || 'd' end;
  end;

  function sla_left(p_created timestamp, p_status varchar2, p_prio varchar2) return number is
  begin
    if p_status not like 'PENDING%' then
      return 99999999;
    end if;
    return round(((cast(p_created as date) + sla_hours(p_prio) / 24) - sysdate) * 1440);
  end;

  function sla_chip(p_created timestamp, p_status varchar2, p_prio varchar2) return varchar2 is
    l_left number := sla_left(p_created, p_status, p_prio);
  begin
    if p_status not like 'PENDING%' then
      return '<span class="dx-sla is-done">Closed</span>';
    elsif l_left < 0 then
      return '<span class="dx-sla is-late">Overdue ' || dur(-l_left / 60) || '</span>';
    elsif l_left < 720 then
      return '<span class="dx-sla is-soon">Due in ' || dur(l_left / 60) || '</span>';
    else
      return '<span class="dx-sla is-ok">Due in ' || dur(l_left / 60) || '</span>';
    end if;
  end;

  function epoch_min(p_ts timestamp) return number is
  begin
    return round((cast(p_ts as date) - date '1970-01-01') * 1440);
  end;

  function detail_url(p_id number) return varchar2 is
  begin
    return apex_page.get_url(p_page => 4, p_items => 'P4_ID', p_values => to_char(p_id));
  end;

  function avatar(p_name varchar2, p_small boolean default false) return varchar2 is
  begin
    return '<span class="dx-avatar' || case when p_small then ' s' end || ' dx-a' ||
           (mod(ascii(substr(p_name, 1, 1)), 5) + 1) || '">' || initials(p_name) || '</span>';
  end;

  procedure nav(p_active number, p_page number, p_icon varchar2, p_label varchar2, p_key varchar2, p_badge number default 0) is
  begin
    wr('<a class="dx-nav' || case when p_page = p_active then ' is-active' end ||
          '" href="' || apex_page.get_url(p_page => p_page) || '" data-key="' || p_key || '">' ||
          p_icon || '<span>' || p_label || '</span>' ||
          case when p_badge > 0 then '<b class="dx-badge">' || p_badge || '</b>' end || '</a>');
  end;

  procedure shell_open(p_active number, p_title varchar2) is
    l_role    varchar2(30) := cur_role;
    l_user    varchar2(100) := cur_user;
    l_need    varchar2(30)  := role_needs(l_role);
    l_pending number := 0;
    l_late    number := 0;
    l_bell    number := 0;
    l_any     boolean := false;
  begin
    g_i := 0;
    if l_need is not null then
      select count(*) into l_pending from demo_purchase_requests where status = l_need;
    end if;

    wr('<div class="dx-app" data-role="' || l_role || '" data-theme="light">');
    wr(q'[<script>(function(){try{var t=localStorage.getItem('dxTheme')||'light';var a=document.querySelector('.dx-app');if(a){a.setAttribute('data-theme',t);}}catch(e){}})();</script>]');

    wr('<aside class="dx-side">');
    wr('<div class="dx-brand"><span class="dx-logo"><svg viewBox="0 0 24 24"><path d="M5 12l4.5 4.5L19 7"/></svg></span><div><b>Procura</b><small>Purchase approvals</small></div></div>');
    wr('<div class="dx-side-label">Workspace</div><nav class="dx-navlist">');
    nav(p_active, 1, c_ic_grid,   'Dashboard',      'd');
    nav(p_active, 2, c_ic_list,   'Requests',       'r');
    nav(p_active, 3, c_ic_inbox,  'Approval inbox', 'i', l_pending);
    wr('</nav><div class="dx-side-label">Insights</div><nav class="dx-navlist">');
    nav(p_active, 5, c_ic_chart,  'Analytics',      'a');
    nav(p_active, 6, c_ic_shield, 'Audit log',      'l');
    wr('</nav>');
    wr('<div class="dx-policy"><b>Approval policy</b><p>Under ' || m(demo_pr_workflow.c_finance_limit) ||
          ': manager approval is final. ' || m(demo_pr_workflow.c_finance_limit) || ' and above: finance signs off too.</p></div>');
    wr('<div class="dx-side-foot">' || avatar(l_user) ||
          '<div><b>' || e(l_user) || '</b><small>' || role_label(l_role) || '</small></div></div>');
    wr('</aside>');

    wr('<div class="dx-main">');

    wr('<header class="dx-top">');
    wr('<div class="dx-crumb"><span>Procura</span><i></i><b>' || e(p_title) || '</b></div>');
    wr('<button type="button" class="dx-cmdbtn" data-open="dxCmd">' || c_ic_srch || '<span>Search or jump to...</span><kbd>Ctrl K</kbd></button>');
    wr('<div class="dx-top-r">');

    if l_need is not null then
      select count(*) into l_bell from demo_purchase_requests where status = l_need;
    else
      select count(*) into l_bell
        from demo_request_history h join demo_purchase_requests p on p.id = h.request_id
       where p.requested_by = l_user and h.action in ('APPROVED','REJECTED')
         and h.acted_at > systimestamp - interval '7' day;
    end if;
    wr('<div class="dx-popwrap"><button type="button" class="dx-icon-btn" data-pop="dxBellPop" aria-label="Notifications">' || c_ic_bell ||
          case when l_bell > 0 then '<i class="dx-dot-n">' || least(l_bell, 99) || '</i>' end || '</button>');
    wr('<div class="dx-pop" id="dxBellPop"><div class="dx-pop-h"><b>Notifications</b><small>' ||
          case when l_need is not null then l_bell || ' waiting for you' else 'Decisions on your requests' end || '</small></div>');
    if l_need is not null then
      for r in (select id, title, amount, priority, created_at from demo_purchase_requests
                 where status = l_need
                 order by case priority when 'URGENT' then 1 when 'HIGH' then 2 when 'MEDIUM' then 3 else 4 end, created_at
                 fetch first 5 rows only) loop
        l_any := true;
        wr('<a class="dx-pop-i" href="' || detail_url(r.id) || '"><div><b>' || e(r.title) || '</b><small>' ||
              m(r.amount) || ' &middot; ' || initcap(r.priority) || ' priority &middot; ' || ago(r.created_at) || '</small></div></a>');
      end loop;
    else
      for r in (select p.id, p.title, h.action, h.acted_by, h.acted_at
                  from demo_request_history h join demo_purchase_requests p on p.id = h.request_id
                 where p.requested_by = l_user and h.action in ('APPROVED','REJECTED')
                 order by h.acted_at desc, h.id desc fetch first 5 rows only) loop
        l_any := true;
        wr('<a class="dx-pop-i" href="' || detail_url(r.id) || '"><div><b>' || e(r.title) || '</b><small>' ||
              e(r.acted_by) || ' ' || lower(st_label(r.action)) || ' &middot; ' || ago(r.acted_at) || '</small></div></a>');
      end loop;
    end if;
    if not l_any then
      wr('<div class="dx-pop-empty">You are all caught up.</div>');
    end if;
    wr('</div></div>');

    wr('<button type="button" class="dx-icon-btn" id="dxTheme" aria-label="Toggle light or dark theme">' || c_ic_sun || c_ic_moon || '</button>');

    wr('<div class="dx-seg" id="dxRoleSwitch" role="tablist" aria-label="Demo role">' ||
          '<span class="dx-seg-thumb"></span>' ||
          '<button type="button" data-role="REQUESTER" class="' || case when l_role = 'REQUESTER' then 'is-on' end || '">Requester</button>' ||
          '<button type="button" data-role="MANAGER" class="'   || case when l_role = 'MANAGER'   then 'is-on' end || '">Manager</button>' ||
          '<button type="button" data-role="FINANCE" class="'   || case when l_role = 'FINANCE'   then 'is-on' end || '">Finance</button>' ||
          '</div>');
    wr('</div></header>');

    wr('<div id="dxIndex" hidden>');
    for r in (select id, title, requested_by, amount from demo_purchase_requests order by created_at desc fetch first 60 rows only) loop
      wr('<a href="' || detail_url(r.id) || '" data-t="' || e(r.title) || '" data-s="' || e(r.requested_by) || ' - ' || m(r.amount) || '"></a>');
    end loop;
    wr('</div>');

    wr('<main class="dx-content">');
  end;

  procedure shell_close is
  begin
    wr('</main></div>');

    wr('<div class="dx-modal dx-modal-top" id="dxCmd" aria-hidden="true"><div class="dx-backdrop" data-close></div>' ||
          '<div class="dx-palette" role="dialog" aria-modal="true"><div class="dx-pal-in">' || c_ic_srch ||
          '<input id="dxCmdInput" placeholder="Type a command or search requests..." autocomplete="off"><kbd>Esc</kbd></div>' ||
          '<div class="dx-pal-list" id="dxCmdList"></div></div></div>');

    wr('<div class="dx-modal" id="dxKeys" aria-hidden="true"><div class="dx-backdrop" data-close></div>' ||
          '<div class="dx-sheet dx-sheet-s" role="dialog" aria-modal="true">' ||
          '<div class="dx-sheet-h"><div><span class="dx-eyebrow">Help</span><h2>Keyboard shortcuts</h2></div>' ||
          '<button type="button" class="dx-x" data-close aria-label="Close">' || c_ic_x || '</button></div>' ||
          '<ul class="dx-keys">' ||
          '<li><span>Command palette</span><span><kbd>Ctrl</kbd><kbd>K</kbd></span></li>' ||
          '<li><span>New request</span><span><kbd>N</kbd></span></li>' ||
          '<li><span>Go to dashboard / requests / inbox</span><span><kbd>G</kbd><kbd>D</kbd> <kbd>G</kbd><kbd>R</kbd> <kbd>G</kbd><kbd>I</kbd></span></li>' ||
          '<li><span>Go to analytics / audit log</span><span><kbd>G</kbd><kbd>A</kbd> <kbd>G</kbd><kbd>L</kbd></span></li>' ||
          '<li><span>Toggle light / dark</span><span><kbd>T</kbd></span></li>' ||
          '<li><span>Show this help</span><span><kbd>?</kbd></span></li></ul></div></div>');

    wr('<div class="dx-toasts" id="dxToasts" aria-live="polite"></div></div>');
  end;

  procedure new_modal is
  begin
    wr('<div class="dx-modal" id="dxNew" aria-hidden="true"><div class="dx-backdrop" data-close></div>' ||
          '<div class="dx-sheet" id="dxNewForm" role="dialog" aria-modal="true" data-limit="' || demo_pr_workflow.c_finance_limit || '">' ||
          '<div class="dx-sheet-h"><div><span class="dx-eyebrow">New</span><h2>Purchase request</h2></div>' ||
          '<button type="button" class="dx-x" data-close aria-label="Close">' || c_ic_x || '</button></div>' ||
          '<label class="dx-field"><span>Title</span><input id="dxTitle" maxlength="200" placeholder="e.g. Standing desks for the design team"></label>' ||
          '<label class="dx-field"><span>Description</span><textarea id="dxDesc" rows="3" maxlength="2000" placeholder="What is it for and why is it needed?"></textarea></label>' ||
          '<div class="dx-cols">' ||
          '<label class="dx-field"><span>Amount (USD)</span><input id="dxAmount" inputmode="decimal" placeholder="0"></label>' ||
          '<label class="dx-field"><span>Priority</span><select id="dxPrio"><option value="LOW">Low</option><option value="MEDIUM" selected>Medium</option><option value="HIGH">High</option><option value="URGENT">Urgent</option></select></label></div>' ||
          '<div class="dx-cols">' ||
          '<label class="dx-field"><span>Department</span><select id="dxDept"><option>Engineering</option><option>Design</option><option>Marketing</option><option selected>Operations</option><option>People</option></select></label>' ||
          '<label class="dx-field"><span>Category</span><select id="dxCat"><option selected>Equipment</option><option>Software</option><option>Services</option><option>Travel</option></select></label></div>' ||
          '<div class="dx-route" id="dxRoute"></div>' ||
          '<div class="dx-sheet-f"><button type="button" class="dx-btn dx-ghost" data-close>Cancel</button>' ||
          '<button type="button" class="dx-btn dx-primary" data-submit="new">Submit for approval</button></div></div></div>');
  end;

  procedure bulk_bar is
  begin
    wr('<div class="dx-bulk" id="dxBulk"><span><b id="dxBulkN">0</b> selected</span>' ||
          '<button type="button" class="dx-btn dx-ghost" data-bulk="clear">Clear</button>' ||
          '<button type="button" class="dx-btn dx-primary" data-bulk="approve">' || c_ic_check || 'Approve selected</button></div>');
  end;

  procedure page_dashboard is
    l_role  varchar2(30) := cur_role;
    l_user  varchar2(100) := cur_user;
    l_need  varchar2(30)  := role_needs(l_role);
    l_total number; l_pm number; l_pf number; l_apr number; l_rej number; l_amt number;
    l_mine  number; l_late number; l_avg number; l_max number;
    l_msg   varchar2(300);
    l_any   boolean := false;

    procedure kpi(p_label varchar2, p_value number, p_prefix varchar2, p_suffix varchar2,
                  p_dec number, p_hint varchar2, p_tone varchar2 default null) is
    begin
      wr('<div class="dx-card dx-kpi dx-in ' || p_tone || '"' || nx || '>' ||
            '<span class="dx-k-label">' || p_label || '</span>' ||
            '<div class="dx-k-val"><span data-count="' || n2(p_value) || '" data-prefix="' || p_prefix ||
            '" data-suffix="' || p_suffix || '" data-dec="' || p_dec || '">' ||
            p_prefix || fmtn(p_value, p_dec) || p_suffix || '</span></div>' ||
            '<small>' || p_hint || '</small></div>');
    end;
  begin
    shell_open(1, 'Dashboard');

    select count(*),
           count(case when status = 'PENDING_MANAGER' then 1 end),
           count(case when status = 'PENDING_FINANCE' then 1 end),
           count(case when status = 'APPROVED' then 1 end),
           count(case when status = 'REJECTED' then 1 end),
           nvl(sum(case when status = 'APPROVED' then amount end), 0),
           count(case when status like 'PENDING%' and
                       cast(created_at as date) + decode(priority, 'URGENT', 1, 'HIGH', 2, 'MEDIUM', 4, 7) < sysdate then 1 end)
      into l_total, l_pm, l_pf, l_apr, l_rej, l_amt, l_late
      from demo_purchase_requests;

    select nvl(avg(hrs), 0) into l_avg from (
      select (cast(max(h.acted_at) as date) - cast(min(h.acted_at) as date)) * 24 hrs
        from demo_request_history h join demo_purchase_requests p on p.id = h.request_id
       where p.status in ('APPROVED','REJECTED')
       group by h.request_id);

    if l_role = 'REQUESTER' then
      select count(*) into l_mine from demo_purchase_requests
       where requested_by = l_user and status like 'PENDING%';
      l_msg := case when l_mine = 0 then 'None of your requests are waiting in review.'
                    else l_mine || case when l_mine = 1 then ' of your requests is' else ' of your requests are' end || ' still in review.' end;
    else
      l_mine := case when l_role = 'MANAGER' then l_pm else l_pf end;
      l_msg := case when l_mine = 0 then 'You are all caught up. Nothing is waiting for you.'
                    else l_mine || case when l_mine = 1 then ' request is' else ' requests are' end || ' waiting for your decision.' end;
    end if;

    wr('<section class="dx-pagehead dx-in"' || nx || '><div><span class="dx-eyebrow">' || to_char(sysdate, 'FMDay, FMDD Month') || '</span>' ||
          '<h1>Welcome back, ' || e(first_name(l_user)) || '</h1><p class="dx-sub">' || l_msg || '</p></div>' ||
          '<div class="dx-head-act">' ||
          '<button type="button" class="dx-btn dx-ghost" data-open="dxNew">' || c_ic_plus || 'New request</button>' ||
          '<a class="dx-btn dx-primary" href="' || apex_page.get_url(p_page => case when l_role = 'REQUESTER' then 2 else 3 end) || '">' ||
          case when l_role = 'REQUESTER' then 'My requests' else 'Open inbox' end || c_ic_chev || '</a></div></section>');

    wr('<section class="dx-kpis">');
    kpi(case when l_role = 'REQUESTER' then 'Your open requests' else 'Awaiting your action' end,
        l_mine, '', '', 0, 'In review right now', 'is-accent');
    kpi('Overdue (SLA)', l_late, '', '', 0, case when l_late = 0 then 'Everything is on time' else 'Past their response target' end,
        case when l_late > 0 then 'is-danger' end);
    kpi('Approved value', l_amt, '$', '', 0, l_apr || ' approved requests');
    kpi('Avg decision time', l_avg, '', 'h', 1, 'From submit to final decision');
    wr('</section>');

    wr('<section class="dx-two">');

    wr('<div class="dx-card dx-in"' || nx || '>' ||
          '<div class="dx-card-h"><b>Pipeline</b><small>' || l_total || ' requests in total</small></div>' ||
          '<div class="dx-bar">' ||
          '<span class="pm" style="--w:' || l_pm  || '"></span>' ||
          '<span class="pf" style="--w:' || l_pf  || '"></span>' ||
          '<span class="ok" style="--w:' || l_apr || '"></span>' ||
          '<span class="no" style="--w:' || l_rej || '"></span></div>' ||
          '<ul class="dx-legend">' ||
          '<li><i class="pm"></i>Awaiting manager<b>' || l_pm  || '</b></li>' ||
          '<li><i class="pf"></i>Awaiting finance<b>' || l_pf  || '</b></li>' ||
          '<li><i class="ok"></i>Approved<b>' || l_apr || '</b></li>' ||
          '<li><i class="no"></i>Rejected<b>' || l_rej || '</b></li></ul></div>');

    select nvl(max(s), 1) into l_max from (
      select sum(amount) s from demo_purchase_requests where status <> 'REJECTED' group by department);
    wr('<div class="dx-card dx-in"' || nx || '><div class="dx-card-h"><b>Spend by department</b><small>Approved and pending value</small></div><ul class="dx-hb">');
    for r in (select department, sum(amount) s from demo_purchase_requests
               where status <> 'REJECTED' group by department order by s desc fetch first 5 rows only) loop
      wr('<li><span>' || e(r.department) || '</span><div class="dx-hbar d' || dept_idx(r.department) ||
            '"><i style="--w:' || n2(r.s / l_max * 100) || '%"></i></div><b>' || m(r.s) || '</b></li>');
    end loop;
    wr('</ul></div></section>');

    wr('<section class="dx-two">');

    wr('<div class="dx-card dx-in"' || nx || '><div class="dx-card-h"><b>' ||
          case when l_role = 'REQUESTER' then 'Your requests in review' else 'Needs your attention' end ||
          '</b><small>Most urgent first</small></div><div class="dx-minis">');
    for r in (select id, title, requested_by, amount, created_at, priority, status
                from demo_purchase_requests
               where (l_need is not null and status = l_need)
                  or (l_need is null and requested_by = l_user and status like 'PENDING%')
               order by case priority when 'URGENT' then 1 when 'HIGH' then 2 when 'MEDIUM' then 3 else 4 end, created_at
               fetch first 5 rows only) loop
      l_any := true;
      wr('<a class="dx-mini"' || ' href="' || detail_url(r.id) || '">' ||
            '<div><b>' || e(r.title) || '</b><small>' || e(r.requested_by) || ' &middot; ' || ago(r.created_at) || '</small></div>' ||
            sla_chip(r.created_at, r.status, r.priority) ||
            '<span class="dx-amt">' || m(r.amount) || '</span>' || c_ic_chev || '</a>');
    end loop;
    if not l_any then
      wr('<div class="dx-empty-s">Nothing here right now.</div>');
    end if;
    wr('</div></div>');

    wr('<div class="dx-card dx-in"' || nx || '><div class="dx-card-h"><b>Recent activity</b><small>Across all requests</small></div><ul class="dx-feed">');
    for r in (select h.action, h.acted_by, h.acted_at, p.id, p.title
                from demo_request_history h
                join demo_purchase_requests p on p.id = h.request_id
               order by h.acted_at desc, h.id desc
               fetch first 7 rows only) loop
      wr('<li class="' || lower(r.action) || '"><i></i><div><span><b>' || e(r.acted_by) || '</b> ' ||
            case r.action when 'SUBMITTED' then 'submitted' when 'APPROVED' then 'approved' else 'rejected' end ||
            ' <a href="' || detail_url(r.id) || '">' || e(r.title) || '</a></span><small>' || ago(r.acted_at) || '</small></div></li>');
    end loop;
    wr('</ul></div></section>');

    new_modal;
    shell_close;
  end page_dashboard;

  procedure page_requests is
    l_role varchar2(30)  := cur_role;
    l_user varchar2(100) := cur_user;
    l_need varchar2(30)  := role_needs(l_role);
    l_all number := 0; l_pend number := 0; l_apr number := 0; l_rej number := 0;
    l_any  boolean := false;
  begin
    shell_open(2, 'Requests');

    select count(*),
           count(case when status like 'PENDING%' then 1 end),
           count(case when status = 'APPROVED' then 1 end),
           count(case when status = 'REJECTED' then 1 end)
      into l_all, l_pend, l_apr, l_rej
      from demo_purchase_requests
     where l_role <> 'REQUESTER' or requested_by = l_user;

    wr('<section class="dx-pagehead dx-in"' || nx || '><div><span class="dx-eyebrow">Requests</span>' ||
          '<h1>' || case when l_role = 'REQUESTER' then 'My requests' else 'All requests' end || '</h1>' ||
          '<p class="dx-sub">Sort by any column, filter, export, or approve several at once.</p></div>' ||
          '<div class="dx-head-act"><button type="button" class="dx-btn dx-ghost" data-export="dxList">' || c_ic_dl || 'Export CSV</button>' ||
          '<button type="button" class="dx-btn dx-primary" data-open="dxNew">' || c_ic_plus || 'New request</button></div></section>');

    wr('<section class="dx-tools dx-in"' || nx || '>' ||
          '<div class="dx-chips" id="dxChips">' ||
          '<button type="button" class="is-on" data-filter="ALL">All <b>' || l_all || '</b></button>' ||
          '<button type="button" data-filter="PENDING">Pending <b>' || l_pend || '</b></button>' ||
          '<button type="button" data-filter="APPROVED">Approved <b>' || l_apr || '</b></button>' ||
          '<button type="button" data-filter="REJECTED">Rejected <b>' || l_rej || '</b></button></div>' ||
          '<div class="dx-tools-r"><select id="dxDept" class="dx-select"><option value="">All departments</option>' ||
          '<option>Engineering</option><option>Design</option><option>Marketing</option><option>Operations</option><option>People</option></select>' ||
          '<label class="dx-search">' || c_ic_srch ||
          '<input type="search" id="dxSearch" placeholder="Search title or requester" autocomplete="off"></label></div></section>');

    wr('<section class="dx-card dx-table dx-in"' || nx || ' id="dxList">');
    wr('<div class="dx-th">' ||
          '<span class="c-sel">' || case when l_need is not null then '<input type="checkbox" class="dx-chk" id="dxSelAll" aria-label="Select all">' end || '</span>' ||
          '<button type="button" class="c-main" data-sort="title">Request</button>' ||
          '<button type="button" class="c-dept" data-sort="dept">Department</button>' ||
          '<button type="button" class="c-prio" data-sort="prio">Priority</button>' ||
          '<button type="button" class="c-amt" data-sort="amt">Amount</button>' ||
          '<button type="button" class="c-st" data-sort="st">Status</button>' ||
          '<button type="button" class="c-sla" data-sort="sla">SLA</button></div>');
    for r in (select id, title, requested_by, amount, status, created_at, department, priority
                from demo_purchase_requests
               where l_role <> 'REQUESTER' or requested_by = l_user
               order by created_at desc) loop
      l_any := true;
      wr('<div class="dx-tr" data-href="' || detail_url(r.id) || '" data-id="' || r.id || '"' ||
            ' data-status="' || case when r.status like 'PENDING%' then 'PENDING' else r.status end || '"' ||
            ' data-dept="' || e(r.department) || '" data-title="' || e(lower(r.title)) || '"' ||
            ' data-prio="' || prio_rank(r.priority) || '" data-amt="' || n2(r.amount) || '"' ||
            ' data-st="' || st_order(r.status) || '" data-sla="' || sla_left(r.created_at, r.status, r.priority) || '"' ||
            ' data-age="' || epoch_min(r.created_at) || '"' ||
            ' data-q="' || e(lower(r.title || ' ' || r.requested_by || ' ' || r.department)) || '"' ||
            ' data-csv="' || e(r.id || '|' || r.title || '|' || r.requested_by || '|' || r.department || '|' || r.priority || '|' || r.amount || '|' || st_label(r.status)) || '">' ||
            '<span class="c-sel">' ||
            case when l_need is not null and r.status = l_need
                 then '<input type="checkbox" class="dx-chk dx-sel" data-id="' || r.id || '" aria-label="Select request">' end || '</span>' ||
            '<div class="c-main"><a href="' || detail_url(r.id) || '"><b>' || e(r.title) || '</b></a><small>' ||
            e(r.requested_by) || ' &middot; ' || ago(r.created_at) || '</small></div>' ||
            '<div class="c-dept"><span class="dx-dept d' || dept_idx(r.department) || '"><i></i>' || e(r.department) || '</span></div>' ||
            '<div class="c-prio">' || prio_pill(r.priority) || '</div>' ||
            '<div class="c-amt">' || m(r.amount) || '</div>' ||
            '<div class="c-st">' || pill(r.status) || '</div>' ||
            '<div class="c-sla">' || sla_chip(r.created_at, r.status, r.priority) || '</div></div>');
    end loop;
    wr('<div class="dx-empty" id="dxEmpty"' || case when l_any then ' hidden' end || '>' ||
          '<b>No requests found</b><small>Try another filter, or create a new request.</small></div>');
    wr('</section>');

    if l_need is not null then
      bulk_bar;
    end if;
    new_modal;
    shell_close;
  end page_requests;

  procedure page_inbox is
    l_role varchar2(30) := cur_role;
    l_need varchar2(30) := role_needs(l_role);
    l_any  boolean := false;
  begin
    shell_open(3, 'Approval inbox');

    wr('<section class="dx-pagehead dx-in"' || nx || '><div><span class="dx-eyebrow">Inbox</span>' ||
          '<h1>Waiting for your decision</h1><p class="dx-sub">Most urgent requests first. Select several to approve in one go.</p></div>' ||
          case when l_need is not null then
            '<div class="dx-head-act"><button type="button" class="dx-btn dx-ghost" data-bulk="all">Select all</button></div>' end ||
          '</section>');

    if l_need is null then
      wr('<section class="dx-card dx-hint dx-in"' || nx || '><b>Requesters do not approve requests</b>' ||
            '<p>Switch the role at the top right to <b>Manager</b> or <b>Finance</b> to see the approval inbox in action.</p></section>');
    else
      wr('<section class="dx-grid" id="dxInbox">');
      for r in (select id, title, description, amount, requested_by, created_at, priority, department, status
                  from demo_purchase_requests
                 where status = l_need
                 order by case priority when 'URGENT' then 1 when 'HIGH' then 2 when 'MEDIUM' then 3 else 4 end, created_at) loop
        l_any := true;
        wr('<article class="dx-card dx-ticket dx-in"' || nx || ' data-id="' || r.id || '">' ||
              '<div class="dx-t-top"><input type="checkbox" class="dx-chk dx-sel" data-id="' || r.id || '" aria-label="Select request">' ||
              prio_pill(r.priority) || sla_chip(r.created_at, r.status, r.priority) || '</div>' ||
              '<a class="dx-t-title" href="' || detail_url(r.id) || '">' || e(r.title) || '</a>' ||
              '<p>' || e(substr(r.description, 1, 130)) || case when length(r.description) > 130 then '...' end || '</p>' ||
              '<div class="dx-t-meta"><span class="dx-t-amt">' || m(r.amount) || '</span>' ||
              '<span class="dx-dept d' || dept_idx(r.department) || '"><i></i>' || e(r.department) || '</span></div>' ||
              '<div class="dx-t-by">' || avatar(r.requested_by, true) || e(r.requested_by) || '<small>' || ago(r.created_at) || '</small></div>' ||
              '<div class="dx-t-act">' ||
              '<button type="button" class="dx-btn dx-ghost dx-danger" data-act="reject" data-id="' || r.id || '">' || c_ic_x || 'Reject</button>' ||
              '<button type="button" class="dx-btn dx-primary" data-act="approve" data-id="' || r.id || '">' || c_ic_check || 'Approve</button>' ||
              '</div></article>');
      end loop;
      wr('</section>');
      if not l_any then
        wr('<section class="dx-card dx-hint dx-in"' || nx || '><b>All caught up</b><p>There is nothing waiting for you right now.</p></section>');
      end if;

      bulk_bar;

      wr('<div class="dx-modal" id="dxReject" aria-hidden="true"><div class="dx-backdrop" data-close></div>' ||
            '<div class="dx-sheet" id="dxRejectForm" role="dialog" aria-modal="true">' ||
            '<div class="dx-sheet-h"><div><span class="dx-eyebrow">Reject</span><h2>Why is it rejected?</h2></div>' ||
            '<button type="button" class="dx-x" data-close aria-label="Close">' || c_ic_x || '</button></div>' ||
            '<label class="dx-field"><span>Comment (required)</span><textarea id="dxRejectNote" rows="3" maxlength="1000" placeholder="Tell the requester what to change"></textarea></label>' ||
            '<div class="dx-sheet-f"><button type="button" class="dx-btn dx-ghost" data-close>Cancel</button>' ||
            '<button type="button" class="dx-btn dx-primary dx-danger-solid" data-submit="reject">Reject request</button></div></div></div>');
    end if;

    new_modal;
    shell_close;
  end page_inbox;

  procedure page_detail is
    l_id    number;
    l_role  varchar2(30) := cur_role;
    l_r     demo_purchase_requests%rowtype;
    l_rej_from varchar2(30);
    l_fin   boolean;
    l_n     number;
    s1 varchar2(10); s2 varchar2(10); s3 varchar2(10); s4 varchar2(10);

    procedure step(p_n number, p_label varchar2, p_sub varchar2, p_state varchar2) is
    begin
      wr('<li class="' || p_state || '"><span class="dx-dot">' ||
            case p_state when 'done' then c_ic_check when 'bad' then c_ic_x else to_char(p_n) end ||
            '</span><div><b>' || p_label || '</b><small>' || p_sub || '</small></div></li>');
    end;
  begin
    shell_open(2, 'Request');

    begin
      l_id := to_number(v('P4_ID'));
      select * into l_r from demo_purchase_requests where id = l_id;
    exception
      when others then
        wr('<section class="dx-card dx-hint dx-in"' || nx || '><b>Request not found</b>' ||
              '<p><a href="' || apex_page.get_url(p_page => 2) || '">Back to requests</a></p></section>');
        shell_close;
        return;
    end;

    select count(*) into l_n from demo_request_history where request_id = l_id and to_status = 'PENDING_FINANCE';
    l_fin := l_r.amount >= demo_pr_workflow.c_finance_limit or l_r.status = 'PENDING_FINANCE' or l_n > 0;

    if l_r.status = 'REJECTED' then
      select max(from_status) keep (dense_rank last order by id)
        into l_rej_from
        from demo_request_history
       where request_id = l_id and action = 'REJECTED';
    end if;

    if l_fin then
      if l_r.status = 'REJECTED' then
        s1 := 'done';
        s2 := case when l_rej_from = 'PENDING_MANAGER' then 'bad' else 'done' end;
        s3 := case when l_rej_from = 'PENDING_FINANCE' then 'bad' else 'todo' end;
        s4 := 'todo';
      else
        s1 := 'done';
        s2 := case l_r.status when 'PENDING_MANAGER' then 'now' else 'done' end;
        s3 := case l_r.status when 'PENDING_MANAGER' then 'todo' when 'PENDING_FINANCE' then 'now' else 'done' end;
        s4 := case l_r.status when 'APPROVED' then 'done' else 'todo' end;
      end if;
    else
      s1 := 'done';
      s2 := case l_r.status when 'PENDING_MANAGER' then 'now' when 'REJECTED' then 'bad' else 'done' end;
      s3 := case l_r.status when 'APPROVED' then 'done' else 'todo' end;
    end if;

    wr('<a class="dx-back dx-in"' || nx || ' href="' || apex_page.get_url(p_page => 2) || '">' || c_ic_back || 'All requests</a>');

    wr('<section class="dx-detail">');
    wr('<div class="dx-detail-main">');

    wr('<div class="dx-card dx-sum dx-in"' || nx || '>' ||
          '<div class="dx-sum-top">' || pill(l_r.status) || prio_pill(l_r.priority) ||
          sla_chip(l_r.created_at, l_r.status, l_r.priority) || '<small>#' || l_r.id || '</small></div>' ||
          '<h1>' || e(l_r.title) || '</h1>' ||
          '<p>' || e(l_r.description) || '</p>' ||
          '<div class="dx-facts">' ||
          '<div><small>Amount</small><b class="dx-big">' || m(l_r.amount) || '</b></div>' ||
          '<div><small>Requested by</small><b class="dx-who">' || avatar(l_r.requested_by, true) || e(l_r.requested_by) || '</b></div>' ||
          '<div><small>Department</small><b><span class="dx-dept d' || dept_idx(l_r.department) || '"><i></i>' || e(l_r.department) || '</span></b></div>' ||
          '<div><small>Category</small><b>' || e(l_r.category) || '</b></div>' ||
          '<div><small>Created</small><b>' || to_char(l_r.created_at, 'DD Mon YYYY') || '</b></div>' ||
          '<div><small>Response target</small><b>' || dur(sla_hours(l_r.priority)) || '</b></div></div></div>');

    wr('<div class="dx-card dx-in"' || nx || '><div class="dx-card-h"><b>Approval chain</b><small>' ||
          case when l_fin then 'Over ' || m(demo_pr_workflow.c_finance_limit - 1) || ': manager then finance'
               else 'Under ' || m(demo_pr_workflow.c_finance_limit) || ': manager approval is final' end ||
          '</small></div><ol class="dx-steps">');
    step(1, 'Submitted', e(l_r.requested_by), s1);
    step(2, case when l_fin then 'Manager review' else 'Manager review (final)' end, 'Bilal Ahmed', s2);
    if l_fin then
      step(3, 'Finance review', 'Sara Malik', s3);
      step(4, 'Approved', 'Ready to purchase', s4);
    else
      step(3, 'Approved', 'Ready to purchase', s3);
    end if;
    wr('</ol></div>');

    if (l_role = 'MANAGER' and l_r.status = 'PENDING_MANAGER')
       or (l_role = 'FINANCE' and l_r.status = 'PENDING_FINANCE') then
      wr('<div class="dx-card dx-act dx-in"' || nx || ' data-id="' || l_r.id || '">' ||
            '<div class="dx-card-h"><b>Your decision</b><small>Acting as ' || role_label(l_role) || '</small></div>' ||
            '<label class="dx-field"><span>Comment</span><textarea id="dxNote" rows="3" maxlength="1000" placeholder="Optional for approval, required for rejection"></textarea></label>' ||
            '<div class="dx-t-act">' ||
            '<button type="button" class="dx-btn dx-ghost dx-danger" data-act="reject" data-id="' || l_r.id || '" data-inline="1">' || c_ic_x || 'Reject</button>' ||
            '<button type="button" class="dx-btn dx-primary" data-act="approve" data-id="' || l_r.id || '" data-inline="1">' || c_ic_check || 'Approve</button>' ||
            '</div></div>');
    elsif l_r.status like 'PENDING%' then
      wr('<div class="dx-card dx-hint dx-in"' || nx || '><b>Waiting for ' ||
            case l_r.status when 'PENDING_MANAGER' then 'the manager' else 'finance' end || '</b>' ||
            '<p>Switch the role at the top right to act on this request.</p></div>');
    end if;

    select count(*) into l_n from demo_request_comments where request_id = l_id;
    wr('<div class="dx-card dx-in"' || nx || '><div class="dx-card-h"><b>Discussion</b><small>' || l_n ||
          case when l_n = 1 then ' comment' else ' comments' end || '</small></div><ul class="dx-cm" id="dxComments">');
    for c in (select author, body, created_at from demo_request_comments where request_id = l_id order by created_at, id) loop
      wr('<li>' || avatar(c.author, true) || '<div><b>' || e(c.author) || '</b><small>' || ago(c.created_at) || '</small><p>' || e(c.body) || '</p></div></li>');
    end loop;
    if l_n = 0 then
      wr('<li class="dx-cm-empty">No comments yet. Start the conversation below.</li>');
    end if;
    wr('</ul><div class="dx-cm-form"><textarea id="dxComment" rows="2" maxlength="1000" placeholder="Write a comment..."></textarea>' ||
          '<button type="button" class="dx-btn dx-primary" data-comment="' || l_r.id || '">Post</button></div></div>');

    wr('</div>');

    wr('<aside class="dx-card dx-in dx-timeline"' || nx || '><div class="dx-card-h"><b>Timeline</b><small>Every action is recorded</small></div><ul class="dx-tl">');
    for h in (select action, acted_by, comments, acted_at
                from demo_request_history
               where request_id = l_id
               order by acted_at, id) loop
      wr('<li class="' || lower(h.action) || '"><i></i><div>' ||
            '<span><b>' || e(h.acted_by) || '</b> ' ||
            case h.action when 'SUBMITTED' then 'submitted the request' when 'APPROVED' then 'approved' else 'rejected' end || '</span>' ||
            case when h.comments is not null then '<blockquote>' || e(h.comments) || '</blockquote>' end ||
            '<small>' || to_char(h.acted_at, 'DD Mon, HH24:MI') || '</small></div></li>');
    end loop;
    wr('</ul></aside>');

    wr('</section>');
    new_modal;
    shell_close;
  end page_detail;

  procedure page_analytics is
    l_apr number; l_rej number; l_open number; l_val number; l_week number; l_avg number;
    l_rate number;
    l_max number; l_tot number; l_cum number := 0; l_pct number;
    l_x number; l_h number; l_i pls_integer := 0;
  begin
    shell_open(5, 'Analytics');

    select count(case when status = 'APPROVED' then 1 end),
           count(case when status = 'REJECTED' then 1 end),
           count(case when status like 'PENDING%' then 1 end),
           nvl(sum(case when status <> 'REJECTED' then amount end), 0),
           count(case when created_at > systimestamp - interval '7' day then 1 end)
      into l_apr, l_rej, l_open, l_val, l_week
      from demo_purchase_requests;

    select nvl(avg(hrs), 0) into l_avg from (
      select (cast(max(h.acted_at) as date) - cast(min(h.acted_at) as date)) * 24 hrs
        from demo_request_history h join demo_purchase_requests p on p.id = h.request_id
       where p.status in ('APPROVED','REJECTED')
       group by h.request_id);

    l_rate := case when l_apr + l_rej = 0 then 0 else round(l_apr / (l_apr + l_rej) * 100) end;

    wr('<section class="dx-pagehead dx-in"' || nx || '><div><span class="dx-eyebrow">Insights</span>' ||
          '<h1>Analytics</h1><p class="dx-sub">How requests move through the approval process.</p></div></section>');

    wr('<section class="dx-kpis">');
    wr('<div class="dx-card dx-kpi dx-in is-accent"' || nx || '><span class="dx-k-label">Approval rate</span><div class="dx-k-val"><span data-count="' || l_rate ||
          '" data-prefix="" data-suffix="%" data-dec="0">' || l_rate || '%</span></div><small>' || l_apr || ' approved, ' || l_rej || ' rejected</small></div>');
    wr('<div class="dx-card dx-kpi dx-in"' || nx || '><span class="dx-k-label">Avg decision time</span><div class="dx-k-val"><span data-count="' || n2(l_avg) ||
          '" data-prefix="" data-suffix="h" data-dec="1">' || fmtn(l_avg, 1) || 'h</span></div><small>Submit to final decision</small></div>');
    wr('<div class="dx-card dx-kpi dx-in"' || nx || '><span class="dx-k-label">Total value requested</span><div class="dx-k-val"><span data-count="' || n2(l_val) ||
          '" data-prefix="$" data-suffix="" data-dec="0">' || m(l_val) || '</span></div><small>Excluding rejected</small></div>');
    wr('<div class="dx-card dx-kpi dx-in"' || nx || '><span class="dx-k-label">New this week</span><div class="dx-k-val"><span data-count="' || l_week ||
          '" data-prefix="" data-suffix="" data-dec="0">' || l_week || '</span></div><small>' || l_open || ' still open</small></div>');
    wr('</section>');

    wr('<section class="dx-two">');

    select nvl(max(n), 1) into l_max from (
      select count(*) n from demo_purchase_requests
       where created_at > systimestamp - interval '14' day
       group by trunc(cast(created_at as date)));
    wr('<div class="dx-card dx-in"' || nx || '><div class="dx-card-h"><b>Requests per day</b><small>Last 14 days</small></div>' ||
          '<svg class="dx-chart" viewBox="0 0 600 220" preserveAspectRatio="none" role="img" aria-label="Requests per day">' ||
          '<line class="dx-gl" x1="0" x2="600" y1="30" y2="30"/><line class="dx-gl" x1="0" x2="600" y1="105" y2="105"/><line class="dx-gl" x1="0" x2="600" y1="180" y2="180"/>');
    for r in (select d.dt, nvl(c.n, 0) n
                from (select trunc(sysdate) - (14 - level) dt from dual connect by level <= 14) d
                left join (select trunc(cast(created_at as date)) dt, count(*) n
                             from demo_purchase_requests group by trunc(cast(created_at as date))) c on c.dt = d.dt
               order by d.dt) loop
      l_i := l_i + 1;
      l_x := 8 + (l_i - 1) * 42;
      l_h := r.n / l_max * 150;
      wr('<rect class="dx-bar-s" style="--d:' || (l_i * 40) || 'ms" x="' || n2(l_x) || '" y="' || n2(180 - l_h) ||
            '" width="28" height="' || n2(l_h) || '" rx="6"><title>' || to_char(r.dt, 'DD Mon') || ': ' || r.n || '</title></rect>');
      if mod(l_i, 2) = 1 then
        wr('<text class="dx-axis" x="' || n2(l_x + 14) || '" y="204" text-anchor="middle">' || to_char(r.dt, 'DD') || '</text>');
      end if;
    end loop;
    wr('</svg></div>');

    select nvl(sum(amount), 1) into l_tot from demo_purchase_requests where status <> 'REJECTED';
    wr('<div class="dx-card dx-in"' || nx || '><div class="dx-card-h"><b>Spend by department</b><small>Excluding rejected</small></div><div class="dx-donut-wrap">' ||
          '<svg class="dx-donut" viewBox="0 0 42 42"><circle class="dx-ds-bg" cx="21" cy="21" r="15.9155"/>');
    for r in (select department, sum(amount) s from demo_purchase_requests
               where status <> 'REJECTED' group by department order by s desc) loop
      l_pct := r.s / l_tot * 100;
      wr('<circle class="dx-ds d' || dept_idx(r.department) || '" cx="21" cy="21" r="15.9155" stroke-dasharray="' ||
            n2(l_pct) || ' ' || n2(100 - l_pct) || '" stroke-dashoffset="' || n2(25 - l_cum) || '"><title>' ||
            e(r.department) || '</title></circle>');
      l_cum := l_cum + l_pct;
    end loop;
    wr('<text x="21" y="21.5" text-anchor="middle" class="dx-ds-t">' || m(l_tot) || '</text></svg><ul class="dx-legend dx-legend-v">');
    for r in (select department, sum(amount) s from demo_purchase_requests
               where status <> 'REJECTED' group by department order by s desc) loop
      wr('<li><i class="d' || dept_idx(r.department) || '"></i>' || e(r.department) || '<b>' || m(r.s) || '</b></li>');
    end loop;
    wr('</ul></div></div></section>');

    wr('<section class="dx-two">');

    select nvl(max(n), 1) into l_max from (select count(*) n from demo_purchase_requests group by priority);
    wr('<div class="dx-card dx-in"' || nx || '><div class="dx-card-h"><b>Requests by priority</b><small>All time</small></div><ul class="dx-hb">');
    for r in (select priority, count(*) n from demo_purchase_requests group by priority
               order by case priority when 'URGENT' then 1 when 'HIGH' then 2 when 'MEDIUM' then 3 else 4 end) loop
      wr('<li><span>' || initcap(r.priority) || '</span><div class="dx-hbar p-' || lower(r.priority) || '"><i style="--w:' ||
            n2(r.n / l_max * 100) || '%"></i></div><b>' || r.n || '</b></li>');
    end loop;
    wr('</ul></div>');

    wr('<div class="dx-card dx-in"' || nx || '><div class="dx-card-h"><b>Approver activity</b><small>Decisions made</small></div><ul class="dx-people">');
    for r in (select acted_by, count(*) n, count(case when action = 'APPROVED' then 1 end) a
                from demo_request_history where action in ('APPROVED','REJECTED')
               group by acted_by order by n desc fetch first 5 rows only) loop
      wr('<li>' || avatar(r.acted_by, true) || '<div><b>' || e(r.acted_by) || '</b><small>' || r.n || ' decisions &middot; ' ||
            round(r.a / r.n * 100) || '% approved</small></div>' ||
            '<div class="dx-hbar ok"><i style="--w:' || n2(r.a / r.n * 100) || '%"></i></div></li>');
    end loop;
    wr('</ul></div></section>');

    new_modal;
    shell_close;
  end page_analytics;

  procedure page_audit is
    l_any boolean := false;
  begin
    shell_open(6, 'Audit log');

    wr('<section class="dx-pagehead dx-in"' || nx || '><div><span class="dx-eyebrow">Compliance</span>' ||
          '<h1>Audit log</h1><p class="dx-sub">Every submit, approval and rejection is recorded and cannot be edited.</p></div>' ||
          '<div class="dx-head-act"><button type="button" class="dx-btn dx-ghost" data-export="dxList">' || c_ic_dl || 'Export CSV</button></div></section>');

    wr('<section class="dx-tools dx-in"' || nx || '>' ||
          '<div class="dx-chips" id="dxChips">' ||
          '<button type="button" class="is-on" data-filter="ALL">All</button>' ||
          '<button type="button" data-filter="SUBMITTED">Submitted</button>' ||
          '<button type="button" data-filter="APPROVED">Approved</button>' ||
          '<button type="button" data-filter="REJECTED">Rejected</button></div>' ||
          '<div class="dx-tools-r"><label class="dx-search">' || c_ic_srch ||
          '<input type="search" id="dxSearch" placeholder="Search person, request or comment" autocomplete="off"></label></div></section>');

    wr('<section class="dx-card dx-table dx-audit dx-in"' || nx || ' id="dxList">');
    wr('<div class="dx-th"><span class="c-sel"></span>' ||
          '<button type="button" class="c-main" data-sort="title">Request</button>' ||
          '<button type="button" class="c-dept" data-sort="dept">Person</button>' ||
          '<button type="button" class="c-prio" data-sort="st">Action</button>' ||
          '<button type="button" class="c-amt" data-sort="amt">Moved to</button>' ||
          '<button type="button" class="c-st" data-sort="age">When</button>' ||
          '<span class="c-sla">Comment</span></div>');
    for h in (select h.id, h.action, h.acted_by, h.acted_at, h.comments, h.to_status, p.id rid, p.title
                from demo_request_history h
                join demo_purchase_requests p on p.id = h.request_id
               order by h.acted_at desc, h.id desc
               fetch first 200 rows only) loop
      l_any := true;
      wr('<div class="dx-tr" data-href="' || detail_url(h.rid) || '" data-status="' || h.action || '"' ||
            ' data-title="' || e(lower(h.title)) || '" data-dept="' || e(lower(h.acted_by)) || '"' ||
            ' data-st="' || st_order(h.to_status) || '" data-amt="' || st_order(h.to_status) || '"' ||
            ' data-age="' || epoch_min(h.acted_at) || '" data-prio="0" data-sla="0"' ||
            ' data-q="' || e(lower(h.title || ' ' || h.acted_by || ' ' || h.comments)) || '"' ||
            ' data-csv="' || e(to_char(h.acted_at, 'YYYY-MM-DD HH24:MI') || '|' || h.acted_by || '|' || h.action || '|' || h.title || '|' || st_label(h.to_status) || '|' || h.comments) || '">' ||
            '<span class="c-sel"></span>' ||
            '<div class="c-main"><a href="' || detail_url(h.rid) || '"><b>' || e(h.title) || '</b></a><small>#' || h.rid || '</small></div>' ||
            '<div class="c-dept"><span class="dx-who">' || avatar(h.acted_by, true) || e(h.acted_by) || '</span></div>' ||
            '<div class="c-prio">' || pill(h.action) || '</div>' ||
            '<div class="c-amt">' || st_label(h.to_status) || '</div>' ||
            '<div class="c-st"><small>' || to_char(h.acted_at, 'DD Mon, HH24:MI') || '</small></div>' ||
            '<div class="c-sla"><small>' || e(substr(h.comments, 1, 70)) || '</small></div></div>');
    end loop;
    wr('<div class="dx-empty" id="dxEmpty"' || case when l_any then ' hidden' end || '>' ||
          '<b>No events</b><small>Nothing matches this filter.</small></div>');
    wr('</section>');

    new_modal;
    shell_close;
  end page_audit;

  function render(p_page number) return clob is
    l_out clob;
  begin
    dbms_lob.createtemporary(g_buf, true);
    case p_page
      when 1 then page_dashboard;
      when 2 then page_requests;
      when 3 then page_inbox;
      when 5 then page_analytics;
      when 6 then page_audit;
      else        page_detail;
    end case;
    l_out := g_buf;
    g_buf := null;
    return l_out;
  end render;

  function f_dashboard return clob is begin return render(1); end;
  function f_requests  return clob is begin return render(2); end;
  function f_inbox     return clob is begin return render(3); end;
  function f_detail    return clob is begin return render(4); end;
  function f_analytics return clob is begin return render(5); end;
  function f_audit     return clob is begin return render(6); end;

  procedure ajax_set_role is
    l_role varchar2(30) := upper(apex_application.g_x01);
  begin
    if l_role in ('REQUESTER','MANAGER','FINANCE') then
      apex_util.set_session_state('APP_ROLE', l_role);
    end if;
    apex_json.open_object;
    apex_json.write('ok', true);
    apex_json.close_object;
  end ajax_set_role;

  procedure ajax_create is
    l_title varchar2(200)  := trim(substr(apex_application.g_x01, 1, 200));
    l_desc  varchar2(2000) := substr(apex_application.g_x02, 1, 2000);
    l_dept  varchar2(40)   := nvl(trim(substr(apex_application.g_x04, 1, 40)), 'Operations');
    l_prio  varchar2(10)   := upper(nvl(trim(apex_application.g_x05), 'MEDIUM'));
    l_cat   varchar2(40)   := nvl(trim(substr(apex_application.g_x06, 1, 40)), 'Equipment');
    l_amt   number;
    l_id    number;
    l_user  varchar2(100)  := cur_user;
    l_url   varchar2(1000);
  begin
    begin
      l_amt := to_number(replace(apex_application.g_x03, ',', ''));
    exception when others then
      l_amt := null;
    end;
    if l_title is null then
      raise_application_error(-20004, 'Please enter a title.');
    end if;
    if l_amt is null or l_amt <= 0 then
      raise_application_error(-20005, 'Please enter a valid amount.');
    end if;
    if l_prio not in ('LOW','MEDIUM','HIGH','URGENT') then
      l_prio := 'MEDIUM';
    end if;

    insert into demo_purchase_requests(title, description, amount, requested_by, status, department, priority, category)
    values (l_title, nvl(l_desc, ' '), l_amt, l_user, 'PENDING_MANAGER', l_dept, l_prio, l_cat)
    returning id into l_id;

    insert into demo_request_history(request_id, action, from_status, to_status, acted_by)
    values (l_id, 'SUBMITTED', null, 'PENDING_MANAGER', l_user);

    begin
      l_url := detail_url(l_id);
    exception when others then
      l_url := null;
    end;

    apex_json.open_object;
    apex_json.write('ok', true);
    apex_json.write('id', l_id);
    apex_json.write('url', l_url);
    apex_json.close_object;
  exception
    when others then
      apex_json.open_object;
      apex_json.write('ok', false);
      apex_json.write('message', regexp_replace(sqlerrm, '^ORA-[0-9]+: ', ''));
      apex_json.close_object;
  end ajax_create;

  procedure ajax_act is
    l_id      number         := to_number(apex_application.g_x01);
    l_action  varchar2(10)   := upper(apex_application.g_x02);
    l_comment varchar2(1000) := trim(substr(apex_application.g_x03, 1, 1000));
    l_role    varchar2(30)   := cur_role;
    l_status  demo_purchase_requests.status%type;
  begin
    select status into l_status from demo_purchase_requests where id = l_id;

    if l_action = 'COMMENT' then
      if l_comment is null then
        raise_application_error(-20007, 'Please write a comment first.');
      end if;
      demo_pr_workflow.add_comment(l_id, cur_user(l_role), l_comment);
      apex_json.open_object;
      apex_json.write('ok', true);
      apex_json.close_object;
      return;
    end if;

    if not ((l_role = 'MANAGER' and l_status = 'PENDING_MANAGER')
         or (l_role = 'FINANCE' and l_status = 'PENDING_FINANCE')) then
      raise_application_error(-20002, 'Your role cannot act on this request right now.');
    end if;
    if l_action not in ('APPROVE','REJECT') then
      raise_application_error(-20006, 'Unknown action.');
    end if;
    if l_action = 'REJECT' and l_comment is null then
      raise_application_error(-20003, 'A comment is required when rejecting.');
    end if;

    demo_pr_workflow.act(l_id, l_action, cur_user(l_role), l_comment);

    select status into l_status from demo_purchase_requests where id = l_id;

    apex_json.open_object;
    apex_json.write('ok', true);
    apex_json.write('status', st_label(l_status));
    apex_json.close_object;
  exception
    when others then
      apex_json.open_object;
      apex_json.write('ok', false);
      apex_json.write('message', regexp_replace(sqlerrm, '^ORA-[0-9]+: ', ''));
      apex_json.close_object;
  end ajax_act;

end demo_ui;
/
