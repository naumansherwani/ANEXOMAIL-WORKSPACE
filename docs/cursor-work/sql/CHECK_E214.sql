
-- CHECK_E214: animations speed words (E214). Every line must say ok = true.
select item, ok from (
 select 'default of appearance.animations is max' as item, (public.founder_animations_posture214() ->> 'default_max')::boolean as ok, 1 as n
 union all select 'closed list of five words slow medium fast max none', (public.founder_animations_posture214() ->> 'five_words')::boolean, 2
 union all select 'old words full and reduced are refused on a write', (public.founder_animations_posture214() ->> 'legacy_refused')::boolean, 3
 union all select 'no stored full or reduced value is left', (public.founder_animations_posture214() ->> 'no_legacy_stored')::boolean, 4
 union all select 'validator wrapper in place over the E199 chain', (public.founder_animations_posture214() ->> 'wrapper_in_place')::boolean, 5
 union all select 'plain-words info row names Max and None', (public.founder_animations_posture214() ->> 'info_row')::boolean, 6
 union all select 'doors closed to PUBLIC, anon, authenticated', (public.founder_animations_posture214() ->> 'doors_not_public')::boolean, 7
 union all select 'doors open to service_role only', (public.founder_animations_posture214() ->> 'doors_service_only')::boolean, 8
 union all select 'other keys behave as before', (public.founder_animations_posture214() ->> 'other_keys_intact')::boolean, 9
 union all select 'selftest passes and rolls back', (public.founder_animations_selftest214() ->> 'ok')::boolean, 10
) t order by n;
