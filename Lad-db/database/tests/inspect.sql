SELECT tablename,rowsecurity FROM pg_tables WHERE schemaname='public' ORDER BY tablename;
SELECT name,default_cut_pct,max_cut_pct FROM planning_modes ORDER BY max_cut_pct;
SELECT kind,name FROM categories WHERE parent_id IS NULL ORDER BY kind,name;
SELECT name,code FROM banks;
