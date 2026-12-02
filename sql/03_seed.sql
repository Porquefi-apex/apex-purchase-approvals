declare
  l_id number;

  procedure add_req(p_title varchar2,
                    p_desc  varchar2,
                    p_amt   number,
                    p_by    varchar2,
                    p_days  number,
                    p_steps varchar2 default null,
                    p_notes varchar2 default null) is
    l_k    pls_integer := 0;
    l_note varchar2(1000);
  begin
    insert into demo_purchase_requests(title, description, amount, requested_by, status, created_at)
    values (p_title, p_desc, p_amt, p_by, 'PENDING_MANAGER', systimestamp - numtodsinterval(p_days, 'DAY'))
    returning id into l_id;

    insert into demo_request_history(request_id, action, from_status, to_status, acted_by, acted_at)
    values (l_id, 'SUBMITTED', null, 'PENDING_MANAGER', p_by, systimestamp - numtodsinterval(p_days, 'DAY'));

    for i in 1 .. nvl(length(p_steps), 0) loop
      l_k := l_k + 1;
      l_note := regexp_substr(p_notes, '[^|]+', 1, i);
      demo_pr_workflow.act(l_id,
                           case substr(p_steps, i, 1) when 'A' then 'APPROVE' else 'REJECT' end,
                           case when i = 1 then 'Bilal Ahmed' else 'Sara Malik' end,
                           l_note);
      update demo_request_history
         set acted_at = (systimestamp - numtodsinterval(p_days, 'DAY')) + numtodsinterval(l_k * 5, 'HOUR')
       where id = (select max(id) from demo_request_history where request_id = l_id);
    end loop;
  end add_req;
begin

  add_req('MacBook Pro 14" for the design team',
          'Two units for the UI/UX designers. Current laptops are out of warranty and slow on large files.',
          3600, 'Ayesha Khan', 14, 'AA', 'Approved. Within the Q4 hardware budget.|Budget confirmed, PO issued.');
  add_req('Annual Figma and Notion licences',
          'Renewal for 12 seats across design and product.',
          2880, 'Omar Farooq', 11, 'AA', 'Renewal is fine.|Paid on the company card.');
  add_req('Ergonomic chairs for the dev floor',
          'Eight chairs. Several people reported back pain after long sprints.',
          2400, 'Ayesha Khan', 9, 'AA', 'Good investment.|Approved.');

  add_req('Conference tickets: DevSummit 2027',
          'Five tickets plus travel for the platform team.',
          7500, 'Hina Raza', 8, 'R', 'Too early to commit. Please resubmit next quarter with a split by attendee.');
  add_req('Second 32-inch monitor for every desk',
          'Upgrade for all 30 desks in the office.',
          9600, 'Omar Farooq', 6, 'AR', 'Fine from my side.|Over the monthly equipment limit. Please phase it over two months.');

  add_req('Cloud credits for the demo environment',
          'Prepaid credits so the public demo stays online through the sales season.',
          1800, 'Ayesha Khan', 3, 'A', 'Approved, needs finance sign-off.');
  add_req('Standing desks, design studio',
          'Four electric standing desks for the new studio room.',
          3200, 'Hina Raza', 2, 'A', 'Looks reasonable.');

  add_req('Wireless headsets for support',
          'Twelve noise-cancelling headsets for the customer support team.',
          1500, 'Omar Farooq', 1);
  add_req('Team offsite: venue deposit',
          'Deposit for a two-day offsite, 18 people.',
          4200, 'Ayesha Khan', 1);
  add_req('Security audit by an external firm',
          'Annual penetration test and report for the customer portal.',
          6800, 'Hina Raza', 0.4);
  add_req('Printer and scanner replacement',
          'The HR printer is failing weekly. Replace with a networked unit.',
          620, 'Ayesha Khan', 0.2);

  commit;
end;
/
