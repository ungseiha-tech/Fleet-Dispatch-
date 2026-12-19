-- =====================================================================
-- HPM One: SAMPLE data (made-up people). Run after hpmone.sql.
-- Positions, request kinds, limits and settings are real starting values to edit.
-- The people are only examples: import the real directory instead
-- (app: Directory → Import CSV, or the one_import_people() function).
-- Generated; the same data is in hpmone/sample-directory.js.
-- =====================================================================

insert into one_departments(id,name,icon) values
  ('EXE','Executive','🏛️'),
  ('OPS','Cleaning Operations','🧹'),
  ('FLT','Fleet','🚐'),
  ('ENG','Engineering','🏗️'),
  ('ADM','Admin & HR','🗂️'),
  ('FIN','Finance','💵')
on conflict (id) do update set name=excluded.name, icon=excluded.icon;

insert into one_positions(name,level,department_id,perms) values
  ('Director',5,'EXE','{director}'),
  ('Operations Manager',4,'OPS','{}'),
  ('Fleet Manager',4,'FLT','{}'),
  ('Engineering Manager',4,'ENG','{}'),
  ('Admin & HR Manager',4,'ADM','{hr}'),
  ('Finance Manager',4,'FIN','{}'),
  ('Site Supervisor',3,'OPS','{}'),
  ('Dispatcher',3,'FLT','{dispatcher}'),
  ('Lead Engineer',3,'ENG','{}'),
  ('HR Officer',3,'ADM','{hr}'),
  ('Chief Accountant',3,'FIN','{}'),
  ('Team Leader',2,'OPS','{}'),
  ('Senior Technician',2,'ENG','{}'),
  ('Engineer',1,'ENG','{}'),
  ('Draftsman',1,'ENG','{}'),
  ('Admin Officer',1,'ADM','{}'),
  ('Accountant',1,'FIN','{}'),
  ('Cleaner',0,'OPS','{}'),
  ('Driver',0,'FLT','{}'),
  ('Guard',0,'ADM','{}')
on conflict (name) do update set level=excluded.level, department_id=excluded.department_id, perms=excluded.perms;

insert into one_request_kinds(kind,label,icon,unit,approver_perm) values
  ('leave','Leave','🏖️','days',null),
  ('purchase','Purchase','🧴','USD',null),
  ('vehicle','Vehicle','🚐','trip','dispatcher'),
  ('overtime','Overtime','⏱️','hours',null),
  ('advance','Cash advance','💵','USD',null)
on conflict (kind) do update set label=excluded.label, icon=excluded.icon, unit=excluded.unit, approver_perm=excluded.approver_perm;

insert into one_limits(kind,level,max_amount) values
  ('leave',3,2),
  ('leave',4,10),
  ('leave',5,null),
  ('purchase',3,200),
  ('purchase',4,2000),
  ('purchase',5,null),
  ('overtime',3,8),
  ('overtime',4,40),
  ('overtime',5,null),
  ('advance',4,500),
  ('advance',5,null)
on conflict (kind,level) do update set max_amount=excluded.max_amount;

insert into one_settings(key,value) values ('escalation','{"steps_min": [0, 15, 45], "max_level": 4}')
on conflict (key) do nothing;

-- Sample people (bosses listed before their staff)
insert into one_people(id,name,position,department_id,site_id,reports_to) values
  ('HPM001','Sok Dara','Director','EXE','HQ',null),
  ('HPM010','Pich Leakhena','Operations Manager','OPS','HQ','HPM001'),
  ('HPM011','Yim Kimly','Fleet Manager','FLT','HQ','HPM001'),
  ('HPM012','Chan Veasna','Engineering Manager','ENG','HQ','HPM001'),
  ('HPM013','Ros Makara','Admin & HR Manager','ADM','HQ','HPM001'),
  ('HPM014','Chea Sreyleak','Finance Manager','FIN','HQ','HPM001'),
  ('HPM101','Keo Rany','Site Supervisor','OPS','HQ','HPM010'),
  ('HPM102','Sam Kosal','Site Supervisor','OPS','TB','HPM010'),
  ('HPM103','Hun Visal','Site Supervisor','OPS','CL','HPM010'),
  ('HPM104','Lim Sreynich','Site Supervisor','OPS','GH','HPM010'),
  ('HPM201','Seng Bopha','Team Leader','OPS','HQ','HPM101'),
  ('HPM501','Kim Malis','Cleaner','OPS','HQ','HPM201'),
  ('HPM502','Heng Bunna','Cleaner','OPS','HQ','HPM201'),
  ('HPM503','Tep Rithy','Cleaner','OPS','HQ','HPM201'),
  ('HPM504','Long Narin','Cleaner','OPS','HQ','HPM201'),
  ('HPM202','Meas Vibol','Team Leader','OPS','TA','HPM101'),
  ('HPM505','Ung Sophea','Cleaner','OPS','TA','HPM202'),
  ('HPM506','Nhem Chenda','Cleaner','OPS','TA','HPM202'),
  ('HPM507','Ouk Samnang','Cleaner','OPS','TA','HPM202'),
  ('HPM508','Vann Nimol','Cleaner','OPS','TA','HPM202'),
  ('HPM203','Sok Vuthy','Team Leader','OPS','TB','HPM102'),
  ('HPM509','Pich Rachana','Cleaner','OPS','TB','HPM203'),
  ('HPM510','Yim Sopheap','Cleaner','OPS','TB','HPM203'),
  ('HPM511','Chan Sothea','Cleaner','OPS','TB','HPM203'),
  ('HPM512','Ros Piseth','Cleaner','OPS','TB','HPM203'),
  ('HPM204','Chea Phalla','Team Leader','OPS','CN','HPM102'),
  ('HPM513','Keo Pisey','Cleaner','OPS','CN','HPM204'),
  ('HPM514','Sam Kanha','Cleaner','OPS','CN','HPM204'),
  ('HPM515','Hun Davy','Cleaner','OPS','CN','HPM204'),
  ('HPM516','Lim Sreymom','Cleaner','OPS','CN','HPM204'),
  ('HPM205','Seng Sokha','Team Leader','OPS','CL','HPM103'),
  ('HPM517','Kim Chantha','Cleaner','OPS','CL','HPM205'),
  ('HPM518','Heng Vanna','Cleaner','OPS','CL','HPM205'),
  ('HPM519','Tep Rotha','Cleaner','OPS','CL','HPM205'),
  ('HPM520','Long Thida','Cleaner','OPS','CL','HPM205'),
  ('HPM206','Meas Dara','Team Leader','OPS','WH','HPM103'),
  ('HPM521','Ung Leakhena','Cleaner','OPS','WH','HPM206'),
  ('HPM522','Nhem Kimly','Cleaner','OPS','WH','HPM206'),
  ('HPM523','Ouk Veasna','Cleaner','OPS','WH','HPM206'),
  ('HPM524','Vann Makara','Cleaner','OPS','WH','HPM206'),
  ('HPM207','Sok Sreyleak','Team Leader','OPS','GH','HPM104'),
  ('HPM525','Pich Rany','Cleaner','OPS','GH','HPM207'),
  ('HPM526','Yim Kosal','Cleaner','OPS','GH','HPM207'),
  ('HPM527','Chan Visal','Cleaner','OPS','GH','HPM207'),
  ('HPM528','Ros Sreynich','Cleaner','OPS','GH','HPM207'),
  ('HPM208','Chea Bopha','Team Leader','OPS','CP','HPM104'),
  ('HPM529','Keo Malis','Cleaner','OPS','CP','HPM208'),
  ('HPM530','Sam Bunna','Cleaner','OPS','CP','HPM208'),
  ('HPM531','Hun Rithy','Cleaner','OPS','CP','HPM208'),
  ('HPM532','Lim Narin','Cleaner','OPS','CP','HPM208'),
  ('HPM111','Seng Vibol','Dispatcher','FLT','HQ','HPM011'),
  ('HPM601','Kim Sophea','Driver','FLT','CP','HPM111'),
  ('HPM602','Heng Chenda','Driver','FLT','CP','HPM111'),
  ('HPM603','Tep Samnang','Driver','FLT','CP','HPM111'),
  ('HPM604','Long Nimol','Driver','FLT','CP','HPM111'),
  ('HPM605','Meas Vuthy','Driver','FLT','CP','HPM111'),
  ('HPM606','Ung Rachana','Driver','FLT','CP','HPM111'),
  ('HPM121','Nhem Sopheap','Lead Engineer','ENG','HQ','HPM012'),
  ('HPM122','Ouk Sothea','Senior Technician','ENG','HQ','HPM121'),
  ('HPM401','Vann Piseth','Engineer','ENG','HQ','HPM121'),
  ('HPM402','Sok Phalla','Engineer','ENG','HQ','HPM121'),
  ('HPM403','Pich Pisey','Engineer','ENG','HQ','HPM121'),
  ('HPM404','Yim Kanha','Draftsman','ENG','HQ','HPM122'),
  ('HPM405','Chan Davy','Draftsman','ENG','HQ','HPM122'),
  ('HPM131','Ros Sreymom','HR Officer','ADM','HQ','HPM013'),
  ('HPM301','Chea Sokha','Admin Officer','ADM','HQ','HPM131'),
  ('HPM302','Keo Chantha','Admin Officer','ADM','HQ','HPM131'),
  ('HPM701','Sam Vanna','Guard','ADM','HQ','HPM131'),
  ('HPM702','Hun Rotha','Guard','ADM','WH','HPM131'),
  ('HPM141','Lim Thida','Chief Accountant','FIN','HQ','HPM014'),
  ('HPM311','Seng Dara','Accountant','FIN','HQ','HPM141'),
  ('HPM312','Kim Leakhena','Accountant','FIN','HQ','HPM141')
on conflict (id) do update set name=excluded.name, position=excluded.position, department_id=excluded.department_id,
  site_id=excluded.site_id, reports_to=excluded.reports_to;

select one_rebuild_paths();
