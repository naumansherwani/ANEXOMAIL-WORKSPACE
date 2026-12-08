-- AD75 = AD01..AD74 CARRIED FORWARD (builds on AD01 desk.fadm_owner (id, display_name, status, active), AD02 desk.fadm_audit + desk.fadm_ledger_kind, AD03 desk.fadm_append_only_guard, AD09 desk.fadm_runbook_staff, AD35 desk.merkle_* (RFC 9162 MTH, audit path, consistency proof, both verifiers), AD53 desk.bridge_append_only, AD74 desk.fadm_photo + the five photo doors + desk.fadm_photo_audit; every older file is untouched)
-- AD75 (phase BL-29CC1-D5C PART 3f COLLEAGUES' PHOTOS, SIDE: RESOLUTION HUB, his 8 Dec 2026 21:21 + 22:27 orders; REWRITTEN to world-class by his 23:46 order 'AD75 sql edit kero duniya ka advance sql phir se likho, websearch se bhi lo, rule 52 advance technology jitni bhi database main dalo'): the Team page and the case timeline show a colleague's picture next to his name; his question 'ID kahan se aaye ga': the id exists, but those two installed signed answers carry NAMES only, so the bridge from a name to a person must be provably safe.
-- THIS FILE IS PLAIN ASCII: every hidden or bidirectional character the skeleton must drop is written as an escape (so GitHub shows no hidden-Unicode warning and the file can be copied without a trap).
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist PP-21 + AD75-1..AD75-14, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) LOOKALIKE-PROOF NAME KEY: desk.fadm_name_skeleton(text) = the Unicode UTS #39 confusable skeleton (NFKC, default-ignorable characters removed, prototype mapping of the best-known Cyrillic / Greek / Latin lookalikes and of I | 0 1, lower case, white space collapsed, NFD). Two people whose names look the same to a human (Cyrillic A for Latin A, zero-width space, double space, fullwidth or maths letters) share ONE skeleton.
--   2) desk.fadm_photo_meta(actor) is REPLACED: for every person who has a picture it says the name and whether the name is UNIQUE by SKELETON among the active staff (so a lookalike is NOT unique and the browser shows initials, never a guess), plus an RFC 9162 Merkle ROOT over the whole list and the newest name-log head. Same arguments, same grants as AD74, still no picture bytes, still only for an ACTIVE staff member.
--   3) BITEMPORAL NAME HISTORY: desk.fadm_name_event is an append-only, hash-chained, forced-RLS log of every name and activity state of every person (valid time = when it became true, recorded time = set by the server clock, never by the writer). A trigger on desk.fadm_owner writes it by itself on insert, rename, deactivate and reactivate; existing people are back-filled once. desk.fadm_name_as_of(name, valid, known) answers who held a name at a past moment, as the database knew it at another moment (one / none / ambiguous). Old case-timeline names stay resolvable after a rename.
--   4) TRANSPARENCY LOG (CONIKS / key-transparency practice with RFC 9162): desk.fadm_name_head = hash-chained signed-tree-head records over the event hashes (tree size only grows, root recomputed inside the table), desk.fadm_name_head_audit() proves every root and every consistency proof between consecutive heads; desk.fadm_name_head_attest keeps the HYBRID attestation of a head (Ed25519 64 bytes AND ML-DSA-65 3309 bytes, both or nothing, composite id-MLDSA65-Ed25519-SHA512, bound to the head hash by a composite FOREIGN KEY); the signatures are made and verified by the Rust signer (the database only keeps the shape and the binding).
--   5) SELF-AUDIT (OWASP logging: security-relevant change recorded, tamper detection, no personal data in the line): desk.fadm_photo_names_audit() verifies the event chain and the heads, counts the pictures the bridge must hide, answers with a CLOSED outcome word (all_clear, name_clash, lookalike_clash, invisible_name, head_broken, log_broken) and writes ONE ledger line only when the outcome CHANGES (advisory lock, counts only, never a name). A broken log is written as the high-severity kind photo.names_log_broken.
--   6) HARDENING: every new function pins search_path with pg_catalog first and pg_temp LAST, is closed to PUBLIC and to the app role (the app role keeps exactly the five AD74 doors), every new table is forced-RLS, append-only and closed to PUBLIC and the app role.
--   7) FULL CONFUSABLES TABLE: the whole UTS #39 MA table of Unicode 18.0.0 (6712 entries) is inside this file, loaded once by desk.fadm_name_confusable_load after its SHA-256 matched, frozen by append-only triggers, and re-proved by desk.fadm_name_confusable_verify() in every self-audit.
--   8) VALID-TIME PERIODS: desk.fadm_name_period (one period per name event, closed once, GiST exclusion constraint on person and period when btree_gist exists, guard trigger always) and desk.fadm_name_as_of answers from it; the event log keeps the second time axis and the selftest proves both answers equal.
--   9) VERIFICATION RECEIPTS + SIGNER DOORS: desk.fadm_name_head_verify (a receipt of an outside ML-DSA + Ed25519 verifier, both halves or not verified), desk.fadm_name_head_pending (the work list of the Rust signer), and the seven doors the app role keeps (picture list, inclusion proof, as-of, self-audit, signer list, attestation, receipt).
-- ADVANCE-RESEARCH: [BL-29CC1-D5C PP-21 + AD75-1..14] web search 8 Dec 2026: (a) audit and activity-feed practice: display names change and repeat, a name join can show the wrong person, the stable actor id is the right key; (b) Unicode UTS #39 section 4 confusable detection: skeleton(X) = NFD, remove Default_Ignorable_Code_Point, replace by prototype, NFD; X and Y are confusable if and only if skeleton(X) = skeleton(Y); a skeleton is for internal comparison only and is not stable across Unicode versions (so the event log stores the skeleton as recorded); restriction levels and mixed-script checks are the next layer; (c) PostgreSQL temporal tables (PG 18 WITHOUT OVERLAPS, PERIOD foreign keys, btree_gist; the docs say system time is not built in and is emulated with triggers): this file keeps both time axes in an event log on any PG 16+; (d) CONIKS (Melara, Blankstein, Bonneau, Freedman, Felten: USENIX Security 2015): a directory that binds names to identities with a Merkle tree, signed roots that include the previous root (a fork shows as a broken chain), consistency checks, monitors, non-equivocation; (e) OWASP Logging Cheat Sheet: log user administration, privilege and configuration changes, no sensitive personal data in the line, built-in tamper detection, structured data; (f) PostgreSQL SECURITY DEFINER guidance (CYBERTEC and the PG docs): set search_path on the function with pg_temp LAST, revoke EXECUTE from PUBLIC. RESULT: the stable key stays the owner id (meta still lists it), the name join is a bridge limited to names that are unique by skeleton, and the next change of the two older signed answers adds the actor id (open item, told to him). ADDED 9 Dec 2026 (web search): (g) the PostgreSQL docs on temporal tables: a temporal primary key or unique constraint is a GiST index, scalar columns need btree_gist, it behaves like EXCLUDE USING gist (id WITH =, valid_at WITH &&) and also forbids empty ranges, and PostgreSQL has no system time (emulated with triggers); (h) the Unicode data file confusables.txt of UTS #39 (Unicode 18.0.0, file date 2026-08-06, the MA table of 6712 single-code-point keys, prototypes of 1 to 18 code points) is the machine-readable source of the skeleton, so the table is loaded whole and fingerprinted instead of kept as a hand-made partial list; (i) ML-DSA verification code exists only in C or Rust libraries (OpenSSL 3.5 EVP_SIGNATURE-ML-DSA, the Linux kernel lib/crypto patch of about 600 lines using 9 to 13 KB of memory), never in PostgreSQL itself, so the database keeps a receipt written by the Rust verifier.
-- ALSO ADDED BY HIS 9 DEC 00:39 ORDER ('YEH SAB SQL EDIT KER KE ADD KERO AUR BAKI SQL INTACT RAKHO'): 7) the FULL UTS #39 MA table (Unicode 18.0.0, 6712 entries) loaded once, frozen, fingerprinted (desk.fadm_name_confusable + _set), the skeleton reads it; 8) the valid-time PERIOD table (the PostgreSQL 18 WITHOUT OVERLAPS idea: a GiST exclusion constraint on (person WITH =, period WITH &&) when btree_gist exists, plus a guard trigger on every server) and AS OF answered from it; 9) the VERIFICATION RECEIPT of an outside ML-DSA verifier (desk.fadm_name_head_verify) and the work list of the Rust signer.
-- NOT IN SQL, TOLD TO HIM: ML-DSA-65 verification itself. PostgreSQL and pgcrypto have no ML-DSA code (FIPS 204 verification needs SHAKE and number-theoretic transforms in C or Rust, as in OpenSSL 3.5 or the Linux kernel patch); the Rust signer of the Desk verifies, the database keeps the receipt, binds it to the attestation and the head hash, refuses a verified receipt without BOTH halves true, and treats one rejected receipt as tamper evidence. The PostgreSQL 18 syntax itself is not used because only PG 16 is available to test here; the constraint it builds is made by hand.
-- SCHEMA-FIRST: read before writing: AD01 (desk.fadm_owner id uuid, display_name text 1..80, status invited/active/suspended/left, active follows status, guard trigger fadm_owner_guard), AD02 (desk.fadm_audit(actor, kind, detail) writes the hash-chained ledger, kind must be on desk.fadm_ledger_kind), AD03 (desk.fadm_append_only_guard), AD35 (desk.merkle_leaf / merkle_node / merkle_mth / merkle_path / merkle_subproof / merkle_verify_inclusion / merkle_verify_consistency), AD53 (desk.bridge_append_only), AD74 (desk.fadm_photo versions, kind set/remove, owner_id REFERENCES desk.fadm_owner, trigger fadm_photo_ro, forced RLS; desk.fadm_photo_meta(uuid) as installed on 8 Dec: people = owner, version, sha256).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD75-check.sql
-- LEDGER: photo.names_audit (notice) and photo.names_log_broken (high), counts only, never a name; the selftest line kind ad75.selftest is registered for the harness.
-- WHAT IT NEVER DOES: never returns picture bytes, never returns an email address, never answers a person who is not active staff, never writes a name or an email into the ledger, never calls the founder side.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The app role keeps exactly the five AD74 doors; PUBLIC gets nothing. It can be run again at any time (every statement is CREATE OR REPLACE / IF NOT EXISTS / ON CONFLICT / NOT EXISTS).

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_owner') IS NULL OR to_regclass('desk.fadm_photo') IS NULL OR to_regprocedure('desk.fadm_photo_meta(uuid)') IS NULL OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL OR to_regprocedure('desk.fadm_photo_remove(uuid,text)') IS NULL
     OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL OR to_regprocedure('desk.fadm_append_only_guard()') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL
     OR to_regprocedure('desk.merkle_mth(bytea[],integer,integer)') IS NULL OR to_regprocedure('desk.merkle_path(bytea[],integer,integer,integer)') IS NULL OR to_regprocedure('desk.merkle_subproof(bytea[],integer,integer,integer,boolean)') IS NULL
     OR to_regprocedure('desk.merkle_verify_inclusion(bytea,bigint,bigint,bytea[],bytea)') IS NULL OR to_regprocedure('desk.merkle_verify_consistency(bigint,bigint,bytea,bytea,bytea[])') IS NULL THEN
    RAISE EXCEPTION 'AD75 needs AD01, AD02, AD03, AD09, AD35, AD53 and AD74 first' USING ERRCODE = 'P0BF0';
  END IF;
  IF (SELECT pg_encoding_to_char(d.encoding) FROM pg_database d WHERE d.datname = current_database()) <> 'UTF8' THEN
    RAISE EXCEPTION 'AD75 needs a UTF8 database (the name skeleton uses Unicode normalization)' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

-- ONE INSTALLER AT A TIME (fix of his editor error XX000 tuple concurrently updated: two sessions, for example the SQL editor and desk-sql-install.sh, or the same run pressed twice, changed the same catalog rows of this file at the same moment). Every later install of AD75 waits here until the first one has committed or rolled back, so its CREATE OR REPLACE, GRANT, REVOKE and ALTER never meet a second writer. Transaction-scoped: released by COMMIT or ROLLBACK, never left behind on a pooled connection. lock_timeout bounds the wait.
SET LOCAL lock_timeout = '120s';
SELECT pg_advisory_xact_lock(hashtextextended('desk.sql.install.AD75', 0));

-- (now inside the install lock) the GiST equality classes for the no-overlap constraint of the period table (the same precedent as AD20 and AD26: when the server refuses, the guard trigger alone keeps the periods apart and the selftest says so)
DO $bg$ BEGIN
  BEGIN CREATE EXTENSION IF NOT EXISTS btree_gist; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'AD75: btree_gist cannot be created here (%), the guard trigger alone keeps the name periods apart', SQLERRM; END;
END $bg$;

-- 0) LEDGER WORDS (the closed list of AD02) ---------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('photo.names_audit', 'notice', 'BL-29CC1-D5C 3f AD75: the self-audit of the name-to-picture bridge changed its outcome (a closed word and counts, never a name)'),
  ('photo.names_log_broken', 'high', 'BL-29CC1-D5C 3f AD75: the name history chain or a transparency-log head failed its proof (tamper evidence)'),
  ('ad75.selftest', 'info', 'BL-29CC1-D5C 3f AD75 selftest line')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE NAME SKELETON (Unicode UTS #39 section 4, the whole MA table, see 1b) --------------------------------------------------------------------------------------------------------------------------------------
-- the first version of this file used these two strings (52 lookalikes + I | 0 1); they stay installed and aligned for the old callers and the selftest, the skeleton now reads the full table below
CREATE OR REPLACE FUNCTION desk.fadm_name_confusable_from() RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT U&'\0430\0441\0435\043E\0440\0445\0443\0456\0458\0455\0501\04BB\051B\051D\04CF\0475\0410\0412\0415\041A\041C\041D\041E\0420\0421\0422\0423\0425\0406\0408\0405\03BF\03BD\03C1\0391\0392\0395\0396\0397\0399\039A\039C\039D\039F\03A1\03A4\03A5\03A7\0131\0251\0261\01C0' || 'I|01'
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_name_confusable_to() RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT 'aceopxyijsdhqwlvabekmhopctyxljsovpabezhlkmnoptyxiagl' || 'llol'
$f$;

-- 1b) THE FULL UTS #39 CONFUSABLES TABLE (data file confusables.txt of Unicode 18.0.0, the MA = mixed-script any-case table, 6712 entries; loaded ONCE, frozen, fingerprinted) -----------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_name_confusable (
  cp        integer PRIMARY KEY CHECK (cp BETWEEN 1 AND 1114111 AND cp NOT BETWEEN 55296 AND 57343),
  proto_cps integer[] NOT NULL CHECK (cardinality(proto_cps) BETWEEN 1 AND 18),
  proto     text NOT NULL CHECK (proto <> '' AND char_length(proto) = cardinality(proto_cps))
);
CREATE TABLE IF NOT EXISTS desk.fadm_name_confusable_set (
  id              integer PRIMARY KEY CHECK (id = 1),
  unicode_version text NOT NULL CHECK (unicode_version ~ '^[0-9]+[.][0-9]+[.][0-9]+$'),
  data_date       text NOT NULL CHECK (data_date ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  source          text NOT NULL CHECK (length(source) BETWEEN 8 AND 300),
  entries         integer NOT NULL CHECK (entries > 0),
  blob_sha256     bytea NOT NULL CHECK (length(blob_sha256) = 32),
  loaded_at       timestamptz NOT NULL DEFAULT clock_timestamp()
);
DROP TRIGGER IF EXISTS fadm_name_confusable_ro ON desk.fadm_name_confusable;
CREATE TRIGGER fadm_name_confusable_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_confusable FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_name_confusable_tr ON desk.fadm_name_confusable;
CREATE TRIGGER fadm_name_confusable_tr BEFORE TRUNCATE ON desk.fadm_name_confusable FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS fadm_name_confusable_set_ro ON desk.fadm_name_confusable_set;
CREATE TRIGGER fadm_name_confusable_set_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_confusable_set FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_name_confusable_set_tr ON desk.fadm_name_confusable_set;
CREATE TRIGGER fadm_name_confusable_set_tr BEFORE TRUNCATE ON desk.fadm_name_confusable_set FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- the fingerprint of the table as it stands: SHA-256 over "cp>proto,proto;..." in code point order (the same text the loader checks before it writes one row)
CREATE OR REPLACE FUNCTION desk.fadm_name_confusable_fingerprint() RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
  SELECT encode(sha256(convert_to(coalesce(string_agg(c.cp::text || '>' || array_to_string(c.proto_cps, ','), ';' ORDER BY c.cp), ''), 'UTF8')), 'hex') FROM desk.fadm_name_confusable c
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_name_confusable_verify() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '20s' AS $f$
  SELECT EXISTS (SELECT 1 FROM desk.fadm_name_confusable_set s WHERE s.id = 1 AND s.entries = (SELECT count(*) FROM desk.fadm_name_confusable) AND encode(s.blob_sha256, 'hex') = desk.fadm_name_confusable_fingerprint())
$f$;

-- the loader: white space is ignored, the SHA-256 of the data must equal the fingerprint given with it BEFORE any row is written; a second call with the same data does nothing, with other data it refuses (the table is frozen)
CREATE OR REPLACE FUNCTION desk.fadm_name_confusable_load(p_data text, p_sha text, p_version text, p_date text, p_source text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '60s' AS $f$
DECLARE d text; have integer; n integer;
BEGIN
  IF p_data IS NULL OR p_sha IS NULL OR p_version IS NULL OR p_date IS NULL OR p_source IS NULL THEN RAISE EXCEPTION 'AD75: the confusables loader needs data, fingerprint, version, date and source' USING ERRCODE = 'null_value_not_allowed'; END IF;
  d := regexp_replace(p_data, '[[:space:]]+', '', 'g');
  IF encode(sha256(convert_to(d, 'UTF8')), 'hex') <> lower(p_sha) THEN RAISE EXCEPTION 'AD75: the confusables data does not match its fingerprint' USING ERRCODE = 'data_exception'; END IF;
  SELECT count(*) INTO have FROM desk.fadm_name_confusable;
  IF have > 0 THEN
    IF desk.fadm_name_confusable_verify() AND (SELECT encode(s.blob_sha256, 'hex') FROM desk.fadm_name_confusable_set s WHERE s.id = 1) = lower(p_sha) THEN RETURN jsonb_build_object('outcome', 'already_loaded', 'entries', have); END IF;
    RAISE EXCEPTION 'AD75: the confusables table is frozen and holds other data (a new Unicode version needs its own table)' USING ERRCODE = 'insufficient_privilege';
  END IF;
  INSERT INTO desk.fadm_name_confusable (cp, proto_cps, proto)
    SELECT split_part(x.t, '>', 1)::integer, string_to_array(split_part(x.t, '>', 2), ',')::integer[],
           (SELECT string_agg(chr(v.cp), '' ORDER BY v.o) FROM unnest(string_to_array(split_part(x.t, '>', 2), ',')::integer[]) WITH ORDINALITY v(cp, o))
      FROM unnest(string_to_array(d, ';')) x(t);
  GET DIAGNOSTICS n = ROW_COUNT;
  INSERT INTO desk.fadm_name_confusable_set (id, unicode_version, data_date, source, entries, blob_sha256) VALUES (1, p_version, p_date, p_source, n, decode(lower(p_sha), 'hex'));
  IF NOT desk.fadm_name_confusable_verify() THEN RAISE EXCEPTION 'AD75: the loaded confusables table does not recompute to its fingerprint' USING ERRCODE = 'data_corrupted'; END IF;
  RETURN jsonb_build_object('outcome', 'loaded', 'entries', n);
END $f$;

-- the data (MA table, one entry per item "code point>prototype code points", sorted by code point, 16 entries a line; source file confusables.txt, Unicode 18.0.0, file date 2026-08-06, SHA-256 of the whole data text below)
SELECT desk.fadm_name_confusable_load($cf$
34>39,39;37>176,47,8320;48>79;49>108;73>108;96>39;109>114,110;124>108;160>32;161>105;162>99,824;165>89,821;166>8335;175>713;178>5310;180>39;
181>956;184>44;185>6387;186>176;188>108,47,52;189>108,47,50;190>51,47,52;198>65,69;208>68,821;215>120;216>79,824;230>97,101;240>8706,821;248>111,824;254>112;272>68,821;
273>100,821;294>72,821;295>104,821;305>105;306>108,74;307>105,106;319>76,183;320>108,183;321>76,824;322>108,824;329>39,110;331>110,809;338>79,69;339>111,101;358>84,821;359>116,821;
383>102;384>98,821;385>39,66;386>98,772;387>98,772;388>98;391>67,39;393>68,821;394>39,68;395>100,772;396>100,772;397>103;401>70,806;402>102;403>71,39;406>108;
407>108,821;408>75,39;409>107,788;410>108,821;411>955,824;413>78,806;414>110,809;415>79,821;420>39,80;421>112,788;422>82;423>50;427>116,806;428>39,84;429>116,788;430>84,808;
435>39,89;436>121,788;437>90,821;438>122,821;439>51;443>50,821;444>53;445>115;447>112;448>108;449>108,108;451>33;452>68,90,774;453>68,122,774;454>100,122,774;455>76,74;
456>76,106;457>108,106;458>78,74;459>78,106;460>110,106;484>71,821;485>103,821;497>68,90;498>68,122;499>100,122;540>51;546>56;547>56;548>90,806;549>122,806;567>106;
569>632;572>99,824;574>84,824;577>63;580>85,821;582>69,824;583>101,824;584>74,821;585>106,821;588>82;589>114,821;590>89,821;591>121,821;593>97;595>98,788;598>100,808;
599>100,788;601>477;602>477,734;603>42899;607>106,821;608>103,788;609>103;611>121;614>104,788;616>105,821;617>105;618>105;619>108,820;621>108,808;622>108,541;623>119;
625>114,110,806;626>110,806;627>110,808;629>111,821;630>111,7431;633>122736;636>114,809;637>114,808;642>115,808;644>102;651>117;655>121;656>122,808;658>541;660>63;661>42958;
672>113,788;675>100,122;676>100,541;677>100,657;678>116,115;679>116,643;680>116,597;681>102,110,809;682>108,115;683>108,122;690>122957;691>6388;696>122945;697>39;698>39,39;699>39;
700>39;701>39;702>39;703>1369;706>60;707>62;708>94;710>94;712>39;714>39;715>39;720>58;721>183;723>1369;727>45;728>711;
729>2417;730>176;732>126;733>39,39;737>6387;738>6389;739>122947;740>705;749>5759;750>39,39;756>39;758>39,39;760>58;763>746;773>772;777>848;
779>769,769;780>774;781>3656;784>774,775;785>770;789>787;791>1616;794>6889;800>817;801>806;802>808;807>806;814>72546;822>821;823>824;825>806;
834>771;837>808;839>819;840>69370;855>848;856>775;869>123023;870>778;878>774;880>11381;885>719;886>1048;887>7438;890>731;891>596;893>42815;
895>74;900>39;913>65;914>66;917>69;918>90;919>72;920>79,821;921>108;922>75;923>581;924>77;925>78;927>79;929>80;931>425;
932>84;933>89;935>88;945>97;946>223;947>121;948>7839;949>42899;951>110,809;952>79,821;953>105;954>312;957>118;959>111;961>112;963>111;
964>7451;965>117;966>632;976>223;977>79,821;978>89;981>632;982>960;987>962;988>70;996>1063;997>1095;1000>50;1001>424;1004>54;1005>111;
1008>312;1009>112;1010>99;1011>106;1012>79,821;1013>42899;1015>222;1016>112;1017>67;1018>77;1021>390;1023>42814;1028>42898;1029>83;1030>108;1032>74;
1040>65;1041>98,772;1042>66;1043>915;1045>69;1047>51;1050>75;1051>581;1052>77;1053>72;1054>79;1055>928;1056>80;1057>67;1058>84;1059>89;
1060>934;1061>88;1067>98,108;1068>98;1070>108,79;1072>97;1073>54;1074>665;1075>114;1077>101;1079>604;1080>7438;1082>312;1084>653;1085>668;1086>111;
1087>960;1088>112;1089>99;1090>7451;1091>121;1092>632;1093>120;1096>119;1098>713,98;1099>389,105;1100>389;1103>7449;1108>42899;1109>115;1110>105;1112>106;
1115>104,821;1119>117,809;1121>119;1122>98,821;1123>98,821;1136>936;1137>968;1138>79,821;1139>111,821;1140>86;1141>118;1144>79,121;1145>111,121;1148>1120,1158,1159;1149>119,1158,1159;1162>1048,806,774;
1163>7438,806,774;1164>98,821;1165>98,821;1168>915,39;1169>114,39;1170>915,821;1171>114,821;1174>1046,809;1175>1078,809;1176>51,806;1177>604,806;1178>75,809;1179>312,809;1182>75,821;1183>312,821;1186>72,809;
1187>668,809;1194>67,806;1195>99,806;1196>84,809;1197>7451,809;1198>89;1199>121;1200>89,821;1201>121,821;1202>88,809;1210>104;1211>104;1213>101;1214>1212,808;1215>101,808;1216>108;
1221>581,806;1222>1083,806;1223>72,806;1224>668,806;1225>72,806;1226>668,806;1227>1206;1228>1207;1229>77,806;1230>653,806;1231>108;1236>65,69;1237>97,101;1240>399;1241>477;1248>51;
1249>541;1256>79,821;1257>111,821;1281>100;1290>502;1292>71;1293>610;1296>400;1297>42899;1306>81;1307>113;1308>87;1309>119;1339>4782;1348>4614;1349>51;
1354>4899;1356>4705;1357>85;1359>83;1363>934;1365>79;1370>39;1371>39;1373>39;1376>114,110;1377>119;1379>113;1382>113;1390>7839;1392>104;1394>110,809;
1397>106;1400>110;1402>624;1404>110;1405>117;1409>103;1410>105;1412>102;1413>111;1414>36;1415>1381,105;1417>58;1436>769;1437>769;1444>1434;1448>1433;
1453>1430;1454>1432;1455>778;1456>1480;1460>803;1465>775;1466>775;1468>1481;1472>108;1473>775;1474>775;1475>58;1476>775;1477>803;1493>108;1496>118;
1497>39;1503>108;1505>111;1520>108,108;1521>108,39;1522>39,39;1523>39;1524>39,39;1545>176,47,8320,8320;1546>176,47,8320,8320,8320;1549>44;1551>1593;1560>769;1561>787;1562>1616;1575>108;
1577>111,776;1579>1609,1755;1588>1587,1755;1597>1609,770;1599>1609,1755;1600>95;1607>111;1610>1609;1611>769,769;1614>769;1615>787;1617>68903;1618>778;1619>771;1622>809;1623>786;
1624>774;1625>772;1626>774;1627>770;1628>803;1629>788;1631>1621;1632>46;1633>108;1637>111;1639>86;1640>581;1642>176,47,8320;1643>44;1644>1548;1645>42;
1646>1609;1647>1697;1648>3656;1650>108,1652;1651>108,1621;1653>108,1652;1654>1608,1652;1655>1608,787,1652;1656>1609,1652;1657>1609,1557;1658>1578;1662>1609,1755;1665>1581,1620;1669>1581,1755;1672>1583,1557;1675>1674,1557;
1678>1583,1755;1679>1583,1755;1681>1585,1557;1682>1585,774;1688>1585,1755;1694>1589,1755;1695>1591,1755;1700>1697,1755;1703>1601;1704>1697,1755;1705>1603;1706>1603;1709>1603,1755;1716>1711,1755;1717>1604,774;1719>1604,1755;
1722>1609;1723>1609,1557;1725>1609,1755;1726>111;1729>111;1731>111,776;1732>1733;1734>1608,774;1735>1608,787;1736>1608,3656;1737>1608,770;1739>1608,1755;1740>1609;1742>1609,774;1744>1659;1745>1609,1755;
1746>1609;1748>45;1749>111;1759>778;1768>774,775;1772>775;1774>1583,770;1775>1585,770;1776>46;1777>108;1778>1634;1779>1635;1780>1636;1781>111;1782>1638;1783>86;
1784>581;1785>1641;1789>1569,69370;1790>1605,69370;1791>111,770;1793>46;1794>46;1795>58;1796>58;1852>803;1856>775;1857>775;1858>803;1863>769;1873>1576,1755;1874>1609,1755;
1878>1609,774;1890>1708;1891>1603,1755;1895>1876;1896>1606,1557;1897>1606,774;1900>1585,1620;1905>1687,1557;1906>1581,1620;1918>1587,770;1958>769;1959>769,769;1960>1616;1961>1616,1616;1962>848;1963>848,848;
1965>1964,1964;1966>1964,848;1968>778;1984>79;1994>108;1995>111;1996>89;2003>70;2005>98;2016>84;2017>916;2027>772;2029>775;2030>770;2034>803;2035>776;
2036>39;2037>39;2042>95;2075>771;2092>778;2096>183;2097>58;2112>111;2127>1603;2136>1593;2138>817;2139>803;2145>2960;2151>1585;2191>1609,778;2209>1576,1620;
2212>1698,1755;2215>1605,1755;2216>1609,1652;2217>1876;2222>1583,804,803;2223>1589,804,803;2224>1711;2225>1608;2226>1586,770;2230>1576,1762;2231>1609,1755,1762;2233>1585,774,775;2234>1609,774,775;2235>1697;2236>1697;2237>1609;
2238>1609,1755,774;2239>1578,774;2240>1609,1557,774;2241>1670,774;2242>1603,774;2277>1612;2280>1612;2282>775;2283>776;2285>803;2286>804;2288>769,769;2289>1612;2290>1613;2291>787;2296>848;
2297>852;2298>853;2303>848;2304>850;2305>774,775;2306>775;2307>58;2308>2309,2374;2310>2309,72145;2312>2352,2381,2311;2317>2319,774;2318>2319,2374;2320>2319,72548;2321>2309,72145,774;2322>2309,72145,2374;2323>2309,72145,72548;
2324>2309,72145,2376;2351>72135;2363>72145,2362;2364>803;2366>72145;2367>2495;2373>774;2375>72548;2377>72145,774;2386>817;2387>768;2388>769;2390>72546;2391>72546,72546;2404>108;2405>108,108;
2406>111;2407>1641;2409>51;2416>176;2418>2309,774;2419>2309,2362;2420>2309,72145,2362;2421>2309,2383;2427>2327,817;2428>2332,817;2429>63;2430>2337,817;2431>2348,817;2433>774,775;2438>2437,2494;2492>803;
2528>2443,2499;2529>2443,2499;2534>111;2538>56;2541>57;2544>2480;2557>176;2562>775;2563>2435;2566>2565,2622;2567>2346,2381,2335,2495;2568>2346,2381,2335,2624;2569>2675,72546;2570>2675,72546,72546;2575>2346,2381,2335,72548;2576>2565,2376;
2580>2565,2636;2581>2357;2588>2340,2381,2340;2591>2335;2592>2336;2596>2313;2599>2346;2603>2338;2606>2349;2613>2361;2616>2350;2620>803;2623>2495;2625>72546;2626>72546,72546;2631>72548;
2632>2376;2635>2374;2637>2381;2662>111;2663>57;2666>56;2674>2346,2381,2335;2678>183;2689>774,775;2690>775;2691>58;2694>2693,2750;2701>2693,2757;2703>2693,2759;2704>2693,2760;2705>2693,2750,2757;
2707>2693,2750,2759;2708>2693,2750,2760;2730>1095;2736>2408;2748>803;2749>2365;2753>2369;2754>2370;2765>2381;2790>111;2792>2408;2793>51;2794>2410;2795>1095;2798>2414;2800>176;
2817>774,775;2819>56;2822>2821,2878;2848>79;2876>803;2899>775;2900>776;2918>111;2920>57;2946>778;2954>2953,2995;2972>2960;2986>73672;2992>2952;3000>2998;3006>2952;
3016>2985;3021>775;3031>2995;3046>111;3047>2965;3048>2953;3050>2970;3051>2952,3009;3052>2970,3009;3053>2958;3054>2949;3056>2991;3058>2970,3010;3060>2990,3008;3061>3059;3063>2958,2997;
3064>2999;3066>2984,3008;3072>774,775;3074>111;3075>2435;3076>778;3091>3090,3157;3092>3090,3148;3094>3222,803;3104>3120,1481;3106>3105,803;3109>3111,1481;3117>3116,803;3118>3125,3137;3127>3125,803;3129>3125,3134;
3138>3137,3134;3140>3139,3134;3168>3083,3134;3169>3084,3134;3174>111;3201>774,775;3202>111;3203>2435;3205>3077;3206>3078;3207>3079;3216>3088;3218>3090;3219>3090,3157;3220>3090,3148;3223>3095;
3228>3100;3229>3101;3230>3102;3231>3103;3235>3107;3238>3110;3240>3112;3247>3119;3248>3120;3249>3121;3250>3122;3251>3123;3263>3135;3265>3137;3267>3139;3292>3164;
3297>3212,3262;3302>79;3303>3175;3304>3176;3311>3183;3328>778;3329>774,775;3330>111;3331>2435;3336>3335,3415;3337>2953;3338>2953,3415;3340>3368,3393;3344>3014,3342;3347>3346,3390;3348>3346,3415;
3350>2997;3353>3368,3393;3356>2960;3359>115;3360>111;3363>2979;3365>2990;3377>3376;3380>2996;3382>2998;3386>2975,3007;3391>3007;3392>3007;3394>3393;3395>3393;3398>3014;
3399>3015;3400>3014,3014;3406>2417;3418>3368,3405,3374;3423>111,3376,111;3425>3358;3430>111;3434>3376,3405;3435>3366,3405,3376;3436>3368,3405,3368;3437>57;3438>3381,3405,3376;3439>3368,3405;3446>3385,3405,3374;3449>3368,3393;3450>2979,3405;
3451>3368,3405;3452>3376,3405;3453>3378,3405;3454>3379,3405;3458>111;3459>2435;3469>3523,3544;3474>3473,3530;3475>3473,3545;3509>3473;3510>3483;3513>3476;3520>3488;3524>3511;3547>3545,3545;3561>3560,3535;
3562>3490;3563>3503;3567>3560,3539;3570>3544,3544;3587>3586;3595>3594;3599>3598;3604>3588;3605>3588;3607>3601;3617>3590;3622>3616;3625>3753;3635>778,3634;3642>803;3649>3648,3648;
3653>3634;3661>778;3664>111;3720>3592;3725>3618;3738>3610;3739>3611;3741>3613;3742>3614;3743>3615;3763>778,3762;3768>3640;3769>3641;3770>803;3777>3776,3776;3784>3656;
3785>3657;3786>3658;3787>3659;3789>778;3792>111;3804>3755,3737;3805>3755,3745;3840>3944,3964,778;3842>3936,3956,3970,2435;3843>3936,3956,3970,3860;3852>3851;3854>3853,3853;3867>3866,3866;3870>3869,3869;3871>3866,3869;3895>805;
3929>3909,3897;3930>3910,3897;3931>3911,3897;3946>3938;3959>4018,3953,3968;3961>4019,3953,3968;3963>3962,3962;3965>3964,3964;3966>778;3967>2435;4016>3953;4046>3869,3866;4053>21328;4054>21325;4096>3376,4140;4098>3376;
4100>99;4112>111,4140;4120>4161,4140;4125>111;4127>4117,4140;4130>4213,4140;4131>3376,4140,4153,3376,4140;4137>4126,4156;4138>4126,4156,2887,4140,4154;4145>2887;4150>778;4151>805;4152>2435;4160>111;4170>108;4171>108,108;
4186>99;4193>4123,4158;4197>4161;4198>4117,4158;4207>4117,4140,4158;4208>4099,4158;4211>770;4222>4221,4158;4225>3376,4158;4254>4227,778;4256>42886;4281>104;4285>83;4295>50;4301>90;4311>111,4140;
4312>3376;4327>121;4339>541;4349>83;4351>111;4353>4352,4352;4356>4355,4355;4360>4359,4359;4362>4361,4361;4363>111;4365>4364,4364;4371>4354,4352;4372>4354,4354;4373>4354,4355;4374>4354,4359;4375>4355,4352;
4376>4357,4354;4377>4357,4357;4378>4357,4370;4379>4357,111;4380>4358,4359;4381>4358,111;4382>4359,4352;4383>4359,4354;4384>4359,4355;4385>4359,4361;4386>4359,4361,4352;4387>4359,4361,4355;4388>4359,4361,4359;4389>4359,4361,4361;4390>4359,4361,4364;4391>4359,4364;
4392>4359,4366;4393>4359,4368;4394>4359,4369;4395>4359,111;4396>4359,4359,111;4397>4361,4352;4398>4361,4354;4399>4361,4355;4400>4361,4357;4401>4361,4358;4402>4361,4359;4403>4361,4359,4352;4404>4361,4361,4361;4405>4361,111;4406>4361,4364;4407>4361,4366;
4408>4361,4367;4409>4361,4368;4410>4361,4369;4411>4357,4370;4413>4412,4412;4415>4414,4414;4417>111,4352;4418>111,4355;4419>111,4358;4420>111,4359;4421>111,4361;4422>111,4416;4423>111,111;4424>111,4364;4425>111,4366;4426>111,4368;
4427>111,4369;4429>4364,111;4431>4430,4430;4433>4432,4432;4434>4366,4367;4435>4366,4370;4438>4369,4359;4439>4369,111;4440>4370,4370;4442>4352,4355;4443>4354,4361;4444>4354,4364;4445>4354,4370;4446>4355,4357;4450>4449,20008;4452>4451,20008;
4454>4453,20008;4456>4455,20008;4458>4457,4449;4459>4457,4449,20008;4460>4457,20008;4463>4462,4453;4464>4462,4453,20008;4465>4462,20008;4467>12540;4468>12540,20008;4469>20008;4470>4449,4457;4471>4449,4462;4472>4451,4457;4473>4451,4461;4474>4453,4457;
4475>4453,4462;4476>4453,12540;4477>4455,4457;4478>4455,4462;4479>4457,4453;4480>4457,4453,20008;4481>4457,4455,20008;4482>4457,4457;4483>4457,4462;4484>4461,4451;4485>4461,4451,20008;4486>4461,4451;4487>4461,4457;4488>4461,20008;4489>4462,4449;4490>4462,4449,20008;
4491>4462,4453,12540;4492>4462,4455,20008;4493>4462,4462;4494>4466,4449;4495>4466,4453;4496>4466,4453,20008;4497>4466,4455;4498>4466,4455,20008;4499>4466,4462;4500>4466,20008;4501>12540,4462;4502>12540,12540;4503>12540,20008,4462;4504>20008,4449;4505>20008,4451;4506>20008,4457;
4507>20008,4462;4508>20008,12540;4509>20008,4510;4511>4510,4453;4512>4510,4462;4513>4510,20008;4514>4510,4510;4515>4449,12540;4516>4451,4462;4517>4455,4451;4518>4457,4451;4519>4457,4451,20008;4520>4352;4521>4352,4352;4522>4352,4361;4523>4354;
4524>4354,4364;4525>4354,4370;4526>4355;4527>4357;4528>4357,4352;4529>4357,4358;4530>4357,4359;4531>4357,4361;4532>4357,4368;4533>4357,4369;4534>4357,4370;4535>4358;4536>4359;4537>4359,4361;4538>4361;4539>4361,4361;
4540>111;4541>4364;4542>4366;4543>4367;4544>4368;4545>4369;4546>4370;4547>4352,4357;4548>4352,4361,4352;4549>4354,4352;4550>4354,4355;4551>4354,4361;4552>4354,4416;4553>4354,4368;4554>4355,4352;4555>4355,4357;
4556>4357,4352,4361;4557>4357,4354;4558>4357,4355;4559>4357,4355,4370;4560>4357,4357;4561>4357,4358,4352;4562>4357,4358,4361;4563>4357,4359,4361;4564>4357,4359,4370;4565>4357,4359,111;4566>4357,4361,4361;4567>4357,4416;4568>4357,4367;4569>4357,4441;4570>4358,4352;4571>4358,4357;
4572>4358,4359;4573>4358,4361;4574>4358,4361,4361;4575>4358,4416;4576>4358,4366;4577>4358,4370;4578>4358,111;4579>4359,4357;4580>4359,4369;4581>4359,4370;4582>4359,111;4583>4361,4352;4584>4361,4355;4585>4361,4357;4586>4361,4359;4587>4416;
4588>111,4352;4589>111,4352,4352;4590>111,111;4591>111,4367;4592>4428;4593>111,4361;4594>111,4416;4595>4369,4359;4596>4369,111;4597>4370,4354;4598>4370,4357;4599>4370,4358;4600>4370,4359;4601>4441;4602>4352,4354;4603>4352,4359;
4604>4352,4366;4605>4352,4367;4606>4352,4370;4607>4354,4354;4608>85;4643>624;4672>934;4704>1352;4756>1393;4816>79;4928>79,821;4958>775;4959>776;4961>58;4965>247;5011>58;
5024>68;5025>82;5026>84;5028>79,795;5029>105;5032>11381;5033>89;5034>65;5035>74;5036>69;5038>63;5040>11381;5041>915;5043>87;5047>77;5051>72;
5053>89;5054>79,821;5055>116,806;5056>71;5058>104;5059>90;5063>1120;5067>400;5068>85,821;5070>52;5071>98;5074>82;5076>87;5077>83;5081>86;5082>83;
5086>76;5087>67;5090>80;5094>75;5095>100;5099>79,821;5102>54;5104>223;5106>104,788;5107>71;5108>66;5115>610;5116>665;5120>61;5123>916;5132>183,5121;
5133>5121,183;5134>183,916;5135>916,183;5136>183,5124;5137>5124,183;5138>183,5125;5139>5125,183;5140>183,5126;5141>5126,183;5143>183,5130;5144>5130,183;5145>183,5131;5146>5131,183;5156>176;5159>183;5160>713;
5161>43;5163>5121,5152;5164>916,5152;5165>5125,5152;5166>5130,5152;5167>86;5169>581;5171>62;5175>183,62;5176>60;5178>183,86;5179>86,183;5180>183,581;5181>581,183;5182>183,5170;5183>5170,183;
5184>183,62;5185>62,183;5186>183,5172;5187>5172,183;5188>183,60;5189>60,183;5190>183,5177;5191>5177,183;5194>39;5196>85;5198>1352;5204>183,5200;5207>183,85;5208>85,183;5209>183,1352;5210>1352,183;
5211>183,5199;5212>5199,183;5213>183,5200;5214>5200,183;5215>183,5201;5216>5201,183;5217>183,5205;5218>5205,183;5219>183,5206;5220>5206,183;5223>85,39;5224>1352,39;5225>5200,39;5226>5205,39;5229>80;5231>100;
5234>98;5235>98,775;5236>183,5227;5237>5227,183;5238>183,80;5239>112,183;5240>183,5230;5241>5230,183;5242>183,100;5243>100,183;5244>183,5232;5245>5232,183;5246>183,98;5247>98,183;5248>183,98,775;5249>98,775,183;
5253>5227,39;5254>80,39;5255>100,39;5256>98,39;5261>74;5266>183,5257;5267>5257,183;5268>183,5259;5269>5259,183;5270>183,5260;5271>5260,183;5272>183,74;5273>74,183;5274>183,5262;5275>5262,183;5276>183,5264;
5277>5264,183;5278>183,5265;5279>5265,183;5285>915;5290>76;5292>183,5283;5293>5283,183;5294>183,915;5295>915,183;5296>183,5286;5297>5286,183;5298>183,5287;5299>5287,183;5300>183,5288;5301>5288,183;5302>183,76;
5303>76,183;5304>183,5291;5305>5291,183;5311>50;5321>183,5312;5322>5312,183;5323>183,5319;5324>5319,183;5325>183,5320;5326>5320,183;5329>5153;5340>183,5331;5341>5331,183;5342>183,5333;5343>5333,183;5344>183,5334;
5345>5334,183;5346>183,5335;5347>5335,183;5348>183,5336;5349>5336,183;5350>183,5338;5351>5338,183;5352>183,5339;5353>5339,183;5366>183,5357;5367>5357,183;5368>183,5359;5369>5359,183;5370>183,5360;5371>5360,183;5372>183,5361;
5373>5361,183;5374>183,5362;5375>5362,183;5376>183,5364;5377>5364,183;5378>183,5365;5379>5365,183;5388>5387,60;5389>5387,5205;5390>5387,98;5391>5387,5264;5399>183,5392;5400>5392,183;5401>183,5393;5402>5393,183;5403>183,5394;
5404>5394,183;5405>183,5395;5406>5395,183;5407>183,5396;5408>5396,183;5409>183,5397;5410>5397,183;5411>183,5398;5412>5398,183;5423>183,52;5424>52,183;5425>183,5416;5426>5416,183;5427>183,5417;5428>5417,183;5429>183,5418;
5430>5418,183;5431>183,5419;5432>5419,183;5433>183,5421;5434>5421,183;5435>183,5422;5436>5422,183;5440>43;5441>120;5454>183,5452;5455>5452,183;5467>183,5466;5468>5466,183;5480>183,5479;5481>5479,183;5487>42,42;
5495>7839;5500>72;5501>120;5502>5456,5228;5503>5456,80;5504>5456,5230;5505>5456,100;5506>5456,5232;5507>5456,98;5508>5456,98,775;5509>5456,5251;5510>1071;5511>82;5518>5525,5258;5519>5525,5259;5520>5525,5260;
5521>5525,74;5522>5525,5262;5523>5525,5264;5524>5525,5265;5551>98;5556>70;5557>8498;5559>43003;5572>11375;5573>65;5598>68;5610>68;5615>1120;5616>77;5623>66;5634>5264;
5635>5257;5636>5331;5639>5338;5654>50;5666>5443;5667>5446;5668>5450;5678>433;5679>937;5684>433;5685>937;5741>88;5742>120;5743>5456,5227;5744>5525,5257;5745>5526,5259;
5746>5526,5260;5747>5526,74;5748>5526,5262;5749>5526,5264;5750>5526,5265;5751>5543,183;5752>5544,183;5753>5545,183;5754>5546,183;5755>5547,183;5756>5548,183;5757>5549,183;5760>32;5798>222;5810>60;5815>88;
5825>108;5826>5821;5829>108,824;5836>39;5840>108;5845>75;5846>77;5848>936;5857>5820;5867>183;5868>58;5869>43;5872>934;5890>51;5930>55;5940>5909;
5941>47;5965>45;5970>772;5987>120;6031>6026;6049>6033,6098,6036;6051>6050;6052>6050,6070;6064>6038,6098,6034;6071>3636;6072>3637;6073>3638;6074>3639;6078>6081,3637;6084>6081,6070;6086>778;
6087>2435;6091>3656;6099>778;6100>3631;6101>3674;6105>3663;6106>3675;6112>111;6147>58;6153>58;6229>6197;6294>6236;6323>183,6321;6326>183,6324;6329>183,6328;6338>183,6336;
6342>183,5314;6343>5314,183;6344>183,5315;6345>5315,183;6346>183,5316;6347>5316,183;6348>183,5317;6349>5317,183;6350>183,5443;6351>183,5446;6352>183,5447;6353>183,5448;6354>183,5449;6355>183,5451;6356>94;6363>6389;
6364>2417,5150;6365>5150,2417;6366>176;6367>2417;6368>5443,183;6371>5470,183;6372>5478,183;6373>5483,183;6376>1071,183;6378>5527,183;6381>1120,183;6384>5620,183;6386>5659,183;6453>1095;6553>4189;6608>6558;
6609>6577;6688>3376,4140;6691>3376;6706>111,4140;6711>4117;6717>4161,4140;6719>4122;6725>111;6728>4126;6740>4159;6741>4156;6742>4153,4124;6749>4153,4117;6750>4153,4126;6752>4153;6754>4148;
6755>4140;6756>4139;6772>778;6783>805;6784>111;6800>111;6825>6824,6824;6827>6826,6824;6836>1755;6839>808;6873>6854;6882>772;6887>6885;6888>772,772;6994>6925;6995>6929;
7000>6952;7004>6992;7007>7006,7006;7040>778;7111>12540;7146>111;7148>120;7155>45;7214>776;7223>803;7228>7227,7227;7295>7294,7294;7298>111;7299>99;7300>55;7317>51;
7351>50;7357>83;7359>79;7376>770;7378>772;7379>39,39;7381>811;7384>72546;7385>813;7386>782;7388>809;7389>803;7390>804;7405>790;7412>774;7413>88;
7416>778;7428>99;7432>604;7435>312;7437>653;7439>111;7440>596;7441>111;7444>477,111;7452>117;7456>118;7457>119;7458>122;7460>424;7462>114;7463>652;
7464>960;7465>7448;7467>1083;7477>122960;7479>122937;7486>6358;7488>122944;7491>122928;7497>122933;7498>122955;7500>122935;7506>176;7510>122942;7522>122984;7531>117,101;7534>102,820;
7535>114,110,820;7536>110,820;7538>114,820;7539>638,820;7540>115,820;7541>116,820;7542>122,820;7544>7476;7547>105,821;7548>105,821;7549>112,821;7550>117,821;7551>650,821;7555>103;7564>121;7567>122729;
7568>587;7577>122747;7580>122943;7583>122935;7586>7501;7601>122958;7602>122946;7610>94;7611>5702;7656>6874;7662>11756;7678>1964;7834>97,39;7837>102;7838>223;7930>108,76;
7935>121;8125>39;8127>39;8128>126;8190>39;8194>32;8195>32;8196>32;8197>32;8198>32;8199>32;8200>32;8201>32;8202>32;8208>45;8209>45;
8210>45;8211>45;8212>12540;8213>12540;8214>108,108;8216>39;8217>39;8218>44;8219>39;8220>39,39;8221>39,39;8223>39,39;8226>183;8228>46;8229>46,46;8230>46,46,46;
8231>183;8232>32;8233>32;8239>32;8240>176,47,8320,8320;8241>176,47,8320,8320,8320;8242>39;8243>39,39;8244>39,39,39;8245>39;8246>39,39;8247>39,39,39;8249>60;8250>62;8252>33,33;8254>713;
8257>47;8259>45;8260>47;8263>63,63;8264>63,33;8265>33,63;8270>42;8274>176,47,8320;8275>126;8279>39,39,39,39;8282>58;8285>11607;8286>11586;8287>32;8304>176;8305>122956;
8313>42864;8316>5759;8336>122961;8337>122966;8338>122972;8339>122977;8347>122985;8353>67,8427;8356>163;8357>114,110,824;8360>82,115;8361>87,821;8363>100,821,817;8364>42898;8365>75,821;8366>84,8427;
8374>108,116;8381>1364;8385>1585,1609,108,1604;8411>1755;8448>97,47,99;8449>97,47,115;8450>67;8451>176,67;8453>99,47,111;8454>99,47,117;8455>400;8456>1069;8457>176,70;8458>103;8459>72;8460>72;
8461>72;8462>104;8463>104,821;8464>108;8465>108;8466>76;8467>108;8469>78;8470>78,111;8473>80;8474>81;8475>82;8476>82;8477>82;8481>84,69,76;8484>90;
8487>433;8488>90;8489>639;8492>66;8493>67;8494>101;8495>101;8496>69;8497>70;8499>77;8500>111;8501>1488;8502>1489;8503>1490;8504>1491;8505>105;
8507>70,65,88;8508>960;8509>121;8510>915;8511>928;8512>425;8513>42216;8514>42230;8515>93952;8517>68;8518>100;8519>101;8520>105;8521>106;8531>108,47,51;8532>50,47,51;
8533>108,47,53;8534>50,47,53;8535>51,47,53;8536>52,47,53;8537>108,47,54;8538>53,47,54;8539>108,47,56;8540>51,47,56;8541>53,47,56;8542>55,47,56;8543>108,47;8544>108;8545>108,108;8546>108,108,108;8547>108,86;8548>86;
8549>86,108;8550>86,108,108;8551>86,108,108,108;8552>108,88;8553>88;8554>88,108;8555>88,108,108;8556>76;8557>67;8558>68;8559>77;8560>105;8561>105,105;8562>105,105,105;8563>105,118;8564>118;
8565>118,105;8566>118,105,105;8567>118,105,105,105;8568>105,120;8569>120;8570>120,105;8571>120,105,105;8572>108;8573>99;8574>100;8575>114,110;8579>390;8580>596;8586>43884;8593>5839;8597>5864;
8629>8626;8634>127246;8638>5850;8639>108;8644>129232;8652>129233;8704>11375;8707>398;8709>79,824;8710>916;8719>928;8721>425;8722>45;8724>43,775;8725>47;8726>92;
8727>42;8728>176;8729>183;8734>111,111;8739>108;8741>108,108;8744>118;8745>1352;8746>85;8747>643;8748>643,643;8749>643,643,643;8751>8750,8750;8752>8750,8750,8750;8758>58;8759>58,58;
8760>45,775;8764>126;8784>61,775;8785>61,803,775;8788>58,61;8789>61,58;8791>61,778;8793>61,770;8794>61,774;8798>61,875;8803>8801;8810>60,60;8811>62,62;8834>5205;8835>5200;8853>66216;
8854>79,821;8857>664;8861>79,821;8868>84;8869>42197;8896>8743;8897>118;8898>1352;8899>85;8900>5852;8901>183;8904>5854;8918>60,183;8919>183,62;8920>60,60,60;8921>62,62,62;
8942>11607;8943>183,183,183;8948>42899;8959>69;8960>79,824;8997>8996;9025>12348;9049>916,818;9050>5852,818;9052>176,818;9055>8859;9057>84,776;9058>8711,776;9059>8902,776;9060>176,776;9061>79,776;
9062>968;9064>126,776;9065>5173;9067>8711,820;9068>79,821;9075>105;9076>112;9077>969;9078>97,818;9079>42899,818;9080>105,818;9081>969,818;9082>97;9087>5821;9116>20008;9119>20008;
9122>20008;9125>20008;9130>20008;9134>20008;9153>9045;9154>9038;9155>9035;9158>9069;9192>8321,8320;9212>9211;9213>108;9214>9790;9290>92,92;9312>10112;9313>10113;9314>10114;
9315>10115;9316>10116;9317>10117;9318>10118;9319>10119;9320>10120;9321>10121;9332>40,108,41;9333>40,50,41;9334>40,51,41;9335>40,52,41;9336>40,53,41;9337>40,54,41;9338>40,55,41;9339>40,56,41;9340>40,57,41;
9341>40,108,79,41;9342>40,108,108,41;9343>40,108,50,41;9344>40,108,51,41;9345>40,108,52,41;9346>40,108,53,41;9347>40,108,54,41;9348>40,108,55,41;9349>40,108,56,41;9350>40,108,57,41;9351>40,50,79,41;9352>108,46;9353>50,46;9354>51,46;9355>52,46;9356>53,46;
9357>54,46;9358>55,46;9359>56,46;9360>57,46;9361>108,79,46;9362>108,108,46;9363>108,50,46;9364>108,51,46;9365>108,52,46;9366>108,53,46;9367>108,54,46;9368>108,55,46;9369>108,56,46;9370>108,57,46;9371>50,79,46;9372>40,97,41;
9373>40,98,41;9374>40,99,41;9375>40,100,41;9376>40,101,41;9377>40,102,41;9378>40,103,41;9379>40,104,41;9380>40,105,41;9381>40,106,41;9382>40,107,41;9383>40,108,41;9384>40,114,110,41;9385>40,110,41;9386>40,111,41;9387>40,112,41;9388>40,113,41;
9389>40,114,41;9390>40,115,41;9391>40,116,41;9392>40,117,41;9393>40,118,41;9394>40,119,41;9395>40,120,41;9396>40,121,41;9397>40,122,41;9400>169;9413>8471;9415>174;9435>9406;9450>127245;9472>12540;9473>12540;
9474>108;9475>108;9487>9484;9507>9500;9578>450;9585>47;9586>92;9587>88;9608>8718;9616>9612;9620>713;9623>9622;9629>9624;9632>8718;9642>8718;9649>9189;
9651>916;9655>8883;9656>9654;9658>9654;9661>66236;9665>8882;9671>5852;9674>5852;9675>176;9678>9022;9696>8978;9702>176;9737>664;9744>9633;9765>67998;9776>926;
9784>9096;9795>119287;9806>8783;9815>129621;9821>129623;9826>5852;9833>119128,119141;9834>119128,119141,119150;9900>176;10088>40;10089>41;10094>60;10095>62;10098>40;10099>41;10100>123;
10101>125;10133>43;10134>45;10135>247;10178>42197;10184>92,5205;10185>5200,47;10187>47;10189>92;10201>84;10216>10092;10217>10093;10240>32;10495>118496;10539>120;10540>120;
10595>108,5850;10597>8643,8642;10606>108,8642;10607>8643,5850;10626>2435;10635>91,817;10636>93,817;10649>11586;10672>9033;10677>118512;10686>9022;10692>12348;10693>9026;10695>9019;10710>66240;10713>10650;
10722>119;10740>58,8594;10741>92;10742>47,772;10744>47;10745>92;10752>664;10753>66216;10754>8855;10755>8845;10756>8846;10757>8851;10758>8852;10764>643,643,643,643;10781>5854;10784>62,62;
10785>5850;10786>43,778;10787>43,770;10788>43,771;10789>43,803;10790>43,816;10791>43,8322;10793>45,787;10794>45,803;10799>120;10800>120,775;10813>8985;10814>10783;10815>8720;10854>61,803;10858>126,775;
10862>61,8432;10868>58,58,61;10869>61,61;10870>61,61,61;10917>62,60;10922>5589;10923>5586;10967>5200,5205;11003>47,47,47;11005>47,47;11158>61,6834;11224>93,183,91;11244>8606;11245>8607;11246>8608;11247>8609;
11367>72,809;11369>75,809;11371>90;11372>122;11394>66;11395>665;11396>915;11397>114;11398>916;11400>42898;11401>42899;11403>962;11404>90;11405>122;11406>72;11407>668;
11408>79,821;11409>111,821;11410>108;11411>105;11412>75;11413>312;11414>955;11415>652;11416>77;11417>653;11418>78;11419>628;11420>51;11421>659;11422>79;11423>111;
11424>928;11425>960;11426>80;11427>112;11428>67;11429>99;11430>84;11431>7451;11432>89;11433>121;11434>934;11435>632;11436>88;11437>967;11438>936;11439>968;
11440>42572;11441>969;11442>45,775;11443>45,775;11444>60,183;11445>60,183;11446>926;11447>8801;11450>45;11451>45;11452>1064;11453>119;11456>1364;11457>1020;11460>51;11461>541;
11462>47;11463>47;11466>57;11467>57;11468>51;11469>541;11470>80;11471>112;11472>76;11473>671;11474>54;11475>54;11484>54;11485>7839;11488>632;11489>632;
11492>983;11496>1364;11497>9767;11513>92,92;11519>39;11565>122;11569>79,821;11575>581;11576>86;11577>69;11578>398;11585>79,824;11592>183,183,183;11593>425;11594>108;11599>108;
11601>33;11604>79;11605>81;11609>664;11613>88;11616>916;11619>5871;11622>60;11752>7647;11754>778;11757>872;11758>6875;11759>879;11766>867;11767>868;11794>44;
11802>45,776;11806>126,775;11807>126,803;11814>5205;11815>5200;11816>40,40;11817>41,41;11818>8757;11819>8756;11820>58,58;11822>1567;11824>176;11825>183;11826>1548;11829>1563;11833>7839;
11837>11586;11839>182;11840>61;11874>40;11875>41;11905>21378;11906>20059;11907>20058;11909>20155;11910>20866;11911>132648;11913>20994;11914>21340;11915>13630;11918>20800;11919>23587;
11920>23586;11921>138178;11922>24051;11923>24186;11924>24401;11925>24400;11926>24516;11927>14586;11928>25164;11929>25909;11931>26081;11933>26376;11934>27514;11935>27597;11936>27665;11937>27701;
11938>27706;11939>28780;11940>29227;11941>29227;11942>20012;11944>29357;11945>29579;11946>150804;11947>32594;11948>31034;11949>31035;11950>154327;11951>31993;11952>32415;11953>32595;11954>32594;
11955>13505;11956>20887;11957>156267;11958>32650;11959>156492;11960>156491;11961>32770;11962>32896;11963>32895;11965>158033;11966>33401;11967>33401;11968>33401;11969>34382;11970>34916;11971>35200;
11972>35199;11973>35265;11974>35282;11975>161970;11976>35744;11977>36125;11978>163767;11979>36710;11980>36790;11981>36790;11982>36790;11983>38429;11984>38021;11985>4368,12540,4354,4364;11986>38264;11987>38271;
11988>38376;11989>167439;11990>38429;11992>38738;11993>38886;11994>39029;11995>39118;11996>39134;11997>39135;11998>169599;11999>39136;12000>39267;12001>170000;12002>39532;12003>39592;12004>39740;
12005>40060;12006>40479;12007>21348;12008>40614;12009>40644;12010>40702;12011>25993;12012>40784;12013>27503;12014>40831;12015>31452;12016>40857;12017>40860;12018>20096;12019>40863;12032>12540;
12033>20008;12034>92;12035>47;12036>20057;12037>20101;12038>20108;12039>20128;12040>20154;12041>20799;12042>20837;12043>20843;12044>20866;12045>20886;12046>20907;12047>20960;12048>20981;
12049>20992;12050>21147;12051>21241;12052>21269;12053>21274;12054>21304;12055>21313;12056>21340;12057>21353;12058>21378;12059>21430;12060>21448;12061>21475;12062>21475;12063>22303;12064>22303;
12065>22786;12066>22794;12067>22805;12068>22823;12069>22899;12070>23376;12071>23424;12072>23544;12073>23567;12074>23586;12075>23608;12076>23662;12077>23665;12078>24027;12079>24037;12080>24049;
12081>24062;12082>24178;12083>24186;12084>24191;12085>24308;12086>24318;12087>24331;12088>24339;12089>24400;12090>24417;12091>24435;12092>24515;12093>25096;12094>25142;12095>25163;12096>25903;
12097>25908;12098>25991;12099>26007;12100>26020;12101>26041;12102>26080;12103>26085;12104>26085;12105>26376;12106>26408;12107>27424;12108>27490;12109>27513;12110>27571;12111>27595;12112>27604;
12113>27611;12114>27663;12115>27668;12116>27700;12117>28779;12118>29226;12119>29238;12120>29243;12121>4354,4462,20008;12122>29255;12123>29273;12124>29275;12125>29356;12126>29572;12127>29577;12128>29916;
12129>29926;12130>29976;12131>29983;12132>29992;12133>30000;12134>30091;12135>30098;12136>30326;12137>30333;12138>30382;12139>30399;12140>30446;12141>30683;12142>30690;12143>30707;12144>31034;
12145>31160;12146>31166;12147>31348;12148>31435;12149>31481;12150>31859;12151>31992;12152>32566;12153>32593;12154>32650;12155>32701;12156>32769;12157>32780;12158>32786;12159>32819;12160>32895;
12161>32905;12162>33251;12163>33258;12164>33267;12165>33276;12166>33292;12167>33307;12168>33311;12169>33390;12170>33394;12171>33400;12172>34381;12173>34411;12174>34880;12175>34892;12176>34915;
12177>35198;12178>35211;12179>35282;12180>35328;12181>35895;12182>35910;12183>35925;12184>35960;12185>35997;12186>36196;12187>36208;12188>36275;12189>36523;12190>36554;12191>36763;12192>36784;
12193>36789;12194>37009;12195>37193;12196>37318;12197>37324;12198>37329;12199>4368,12540,4354,4364;12200>38272;12201>38428;12202>38582;12203>38585;12204>38632;12205>38737;12206>38750;12207>38754;12208>38761;
12209>38859;12210>38893;12211>38899;12212>38913;12213>39080;12214>39131;12215>39135;12216>39318;12217>39321;12218>39340;12219>39592;12220>39640;12221>39647;12222>39717;12223>39727;12224>39730;
12225>39740;12226>39770;12227>40165;12228>40565;12229>40575;12230>40613;12231>40635;12232>40643;12233>40653;12234>40657;12235>40697;12236>40701;12237>40718;12238>40723;12239>40736;12240>40763;
12241>40778;12242>40786;12243>40845;12244>40860;12245>40864;12288>32;12290>755;12291>39,39;12295>79;12296>10092;12297>10093;12306>8376;12308>40;12309>41;12314>10214;12315>10215;
12316>126;12332>778;12333>805;12339>47;12342>8376;12344>21313;12345>33401;12346>21317;12367>10092;12441>65438;12442>778;12443>65438;12444>778;12448>61;12452>20155;12456>24037;
12459>21147;12479>22805;12488>21340;12491>20108;12493>31035;12494>47;12495>20843;12498>21269;12504>12408;12512>21430;12520>24400;12525>21475;12539>183;12561>10092;12562>84;12570>89;
12582>20799;12593>4352;12594>4352,4352;12595>4352,4361;12596>4354;12597>4354,4364;12598>4354,4370;12599>4355;12600>4355,4355;12601>4357;12602>4357,4352;12603>4357,4358;12604>4357,4359;12605>4357,4361;12606>4357,4368;12607>4357,4369;
12608>4357,4370;12609>4358;12610>4359;12611>4359,4359;12612>4359,4361;12613>4361;12614>4361,4361;12615>111;12616>4364;12617>4364,4364;12618>4366;12619>4367;12620>4368;12621>4369;12622>4370;12623>4449;
12624>4449,20008;12625>4451;12626>4451,20008;12627>4453;12628>4453,20008;12629>4455;12630>4455,20008;12631>4457;12632>4457,4449;12633>4457,4449,20008;12634>4457,20008;12635>4461;12636>4462;12637>4462,4453;12638>4462,4453,20008;12639>4462,20008;
12640>4466;12641>12540;12642>12540,20008;12643>20008;12644>4448;12645>4354,4354;12646>4354,4355;12647>4354,4361;12648>4354,4416;12649>4357,4352,4361;12650>4357,4355;12651>4357,4359,4361;12652>4357,4416;12653>4357,4441;12654>4358,4359;12655>4358,4361;
12656>4358,4416;12657>4358,111;12658>4359,4352;12659>4359,4355;12660>4359,4361,4352;12661>4359,4361,4355;12662>4359,4364;12663>4359,4368;12664>4359,111;12665>4359,4359,111;12666>4361,4352;12667>4361,4354;12668>4361,4355;12669>4361,4359;12670>4361,4364;12671>4416;
12672>111,111;12673>4428;12674>111,4361;12675>111,4416;12676>4369,111;12677>4370,4370;12678>4441;12679>4461,4451;12680>4461,4451,20008;12681>4461,20008;12682>4466,4455;12683>4466,4455,20008;12684>4466,20008;12685>4510;12686>4510,20008;12690>12540;
12694>19978;12708>12475;12742>131276;12751>20032;12752>12540;12753>20008;12754>47;12755>47;12756>92;12757>131277;12758>20059;12759>131274;12760>131278;12761>131340;12762>20101;12763>10092;
12764>131275;12765>20032;12766>131281;12767>20058;12768>20057;12769>131342;12800>40,4352,41;12801>40,4354,41;12802>40,4355,41;12803>40,4357,41;12804>40,4358,41;12805>40,4359,41;12806>40,4361,41;12807>40,111,41;12808>40,4364,41;12809>40,4366,41;
12810>40,4367,41;12811>40,4368,41;12812>40,4369,41;12813>40,4370,41;12814>40,4352,4449,41;12815>40,4354,4449,41;12816>40,4355,4449,41;12817>40,4357,4449,41;12818>40,4358,4449,41;12819>40,4359,4449,41;12820>40,4361,4449,41;12821>40,111,4449,41;12822>40,4364,4449,41;12823>40,4366,4449,41;12824>40,4367,4449,41;12825>40,4368,4449,41;
12826>40,4369,4449,41;12827>40,4370,4449,41;12828>40,4364,4462,41;12829>40,111,4457,4364,4453,4354,41;12830>40,111,4457,4370,4462,41;12832>40,12540,41;12833>40,20108,41;12834>40,19977,41;12835>40,22235,41;12836>40,20116,41;12837>40,20845,41;12838>40,19971,41;12839>40,20843,41;12840>40,20061,41;12841>40,21313,41;12842>40,26376,41;
12843>40,28779,41;12844>40,27700,41;12845>40,26408,41;12846>40,37329,41;12847>40,22303,41;12848>40,26085,41;12849>40,26666,41;12850>40,26377,41;12851>40,31038,41;12852>40,21517,41;12853>40,29305,41;12854>40,36001,41;12855>40,31069,41;12856>40,21172,41;12857>40,20195,41;12858>40,21628,41;
12859>40,23398,41;12860>40,30435,41;12861>40,20225,41;12862>40,36039,41;12863>40,21332,41;12864>40,31085,41;12865>40,20241,41;12866>40,33258,41;12867>40,33267,41;12880>80,84,69;12992>108,26376;12993>50,26376;12994>51,26376;12995>52,26376;12996>53,26376;12997>54,26376;
12998>55,26376;12999>56,26376;13000>57,26376;13001>108,79,26376;13002>108,108,26376;13003>108,50,26376;13004>72,103;13005>101,114,103;13006>101,86;13007>76,84,68;13055>20196,21644;13144>79,28857;13145>108,28857;13146>50,28857;13147>51,28857;13148>52,28857;
13149>53,28857;13150>54,28857;13151>55,28857;13152>56,28857;13153>57,28857;13154>108,79,28857;13155>108,108,28857;13156>108,50,28857;13157>108,51,28857;13158>108,52,28857;13159>108,53,28857;13160>108,54,28857;13161>108,55,28857;13162>108,56,28857;13163>108,57,28857;13164>50,79,28857;
13165>50,108,28857;13166>50,50,28857;13167>50,51,28857;13168>50,52,28857;13169>104,80,97;13170>100,97;13171>65,85;13172>98,97,114;13173>111,86;13174>112,99;13175>100,114,110;13178>108,85;13179>24179,25104;13180>26157,21644;13181>22823,119670;13182>26126,27835;
13184>112,65;13185>110,65;13186>956,65;13187>114,110,65;13188>107,65;13189>75,66;13190>77,66;13191>71,66;13192>99,97,108;13193>107,99,97,108;13194>112,70;13195>110,70;13196>956,70;13197>956,103;13198>114,110,103;13199>107,103;
13200>72,122;13201>107,72,122;13202>77,72,122;13203>71,72,122;13204>84,72,122;13205>956,108;13206>114,110,108;13207>100,108;13208>107,108;13209>102,114,110;13210>110,114,110;13211>956,114,110;13212>114,110,114,110;13213>99,114,110;13214>107,114,110;13223>114,110,47,115;
13225>80,97;13226>107,80,97;13227>77,80,97;13228>71,80,97;13229>114,97,100;13230>114,97,100,47,115;13232>112,115;13233>110,115;13234>956,115;13235>114,110,115;13236>112,86;13237>110,86;13238>956,86;13239>114,110,86;13240>107,86;13241>77,86;
13242>112,87;13243>110,87;13244>956,87;13245>114,110,87;13246>107,87;13247>77,87;13248>107,937;13249>77,937;13250>97,46,114,110,46;13251>66,113;13252>99,99;13253>99,100;13254>67,47,107,103;13255>67,111,46;13256>100,66;13257>71,121;
13258>104,97;13259>72,80;13260>105,110;13261>75,75;13262>75,77;13263>107,116;13264>108,114,110;13265>108,110;13266>108,111,103;13267>108,120;13268>114,110,98;13269>114,110,105,108;13270>114,110,111,108;13271>80,72;13272>112,46,114,110,46;13273>80,80,77;
13274>80,82;13275>115,114;13276>83,118;13277>87,98;13278>86,47,114,110;13279>65,47,114,110;13280>108,26085;13281>50,26085;13282>51,26085;13283>52,26085;13284>53,26085;13285>54,26085;13286>55,26085;13287>56,26085;13288>57,26085;13289>108,79,26085;
13290>108,108,26085;13291>108,50,26085;13292>108,51,26085;13293>108,52,26085;13294>108,53,26085;13295>108,54,26085;13296>108,55,26085;13297>108,56,26085;13298>108,57,26085;13299>50,79,26085;13300>50,108,26085;13301>50,50,26085;13302>50,51,26085;13303>50,52,26085;13304>50,53,26085;13305>50,54,26085;
13306>50,55,26085;13307>50,56,26085;13308>50,57,26085;13309>51,79,26085;13310>51,108,26085;13311>103,97,108;13317>12584;13323>13322;13999>191547;14242>12563;14771>13885;15167>177974;15781>191706;16059>191755;16063>191760;16401>191813;
16706>191841;17307>13704;17440>15163;17621>191971;18069>161966;19534>19533;19897>23662;19902>145575;19968>12540;19970>12558;19973>84;19989>4364,4457;19995>4361,4361,12540;20009>12560;20011>89;20022>92;
20031>47;20036>12513;20110>110882;20117>110888;20170>4361,12540,4352;20202>191479;20482>20341;20540>20516;20817>20812;20818>94195;20944>28270;21316>33401;21341>33401;21343>4358,4449;21512>4361,12540,4358;21556>21555;
21577>21555;21855>21843;22231>21475;22635>22625;22763>22303;22783>22699;22892>22888;22970>22969;23087>23067;23089>23067;23296>23215;23395>191580;23890>21926;24028>12557;24064>12589;24066>24063;
24114>24097;24144>15162;24452>191611;24658>24646;24742>24709;24888>177983;25143>25142;25144>25142;25274>25273;25437>25385;25554>25407;25591>25407;25609>14913;25622>25594;25671>25594;25900>186564;
25946>25939;26153>26151;26211>16447;26217>26202;26352>26085;26358>15066;26378>17363;26406>17475;26409>12507;26411>26410;26554>15185;26623>26478;26817>26802;27113>15267;27175>27037;27429>178206;
27491>119670;27722>191683;27820>27819;28058>28055;28234>20945;28275>13523;28327>20947;28336>20946;28356>20948;28357>13525;28397>13526;28476>20951;28500>13527;28505>28296;28556>20952;28575>20956;
28580>20953;28607>20954;28627>28610;28678>20959;28860>191715;29247>4354,4462,20008;29518>22888;29814>29796;30484>151859;30492>30491;30799>30740;31246>31237;32090>32089;32118>32085;32214>32210;32926>189195;
32934>26380;32970>26384;32976>26383;33014>15157;33025>26387;33063>26392;33073>33067;33089>33020;33191>26403;33458>199720;33545>33535;34111>33933;34369>34359;34581>34555;34970>17952;35358>18102;
35453>35374;35500>35498;35617>35616;35727>35718;35939>35932;36230>36223;36346>36325;36507>36503;36530>36529;36647>36607;36851>191968;37015>18612;37027>191977;37129>37111;37141>37111;37613>37555;
37806>37805;38039>191990;38263>4368,12540,4354,4364;38266>192036;38586>23497;39137>28236;39154>39150;39342>28324;39815>19525;40515>40514;40658>40657;40861>16779;40899>16441;42132>41677;42140>41152;42142>41034;
42151>42072;42152>41266;42156>41040;42160>41922;42170>41919;42174>41649;42175>41561;42176>41899;42178>41909;42192>66;42193>80;42194>100;42195>68;42196>84;42198>71;42199>75;
42201>74;42202>67;42203>390;42204>90;42205>70;42206>8498;42207>77;42208>78;42209>76;42210>83;42211>82;42213>581;42214>86;42215>72;42218>87;42219>88;
42220>89;42221>5626;42222>65;42223>11375;42224>69;42225>398;42226>108;42227>79;42228>85;42229>1352;42231>5601;42232>46;42233>44;42234>46,46;42235>46,44;42237>58;
42238>45,46;42239>61;42251>84;42262>108,108,108;42307>54;42324>916;42327>66;42351>108;42358>83;42377>56;42443>69;42447>7839;42508>61;42510>46;42515>400;42564>50;
42565>424;42567>105;42573>969;42576>1066,108;42577>713,98,105;42600>664;42607>8425;42620>774;42622>711;42636>84,808;42637>7451;42645>104,788;42648>79,79;42649>111,111;42650>66216;42653>7495;
42657>1048;42658>111,772,772;42663>12473;42672>5817;42673>11381;42674>89,775;42697>90;42701>673;42702>581;42715>928;42717>57,183;42719>86;42731>63;42735>50;42736>770;42737>772;
42740>42739,42739;42772>747;42774>746;42792>84,51;42793>116,541;42794>400;42801>115;42802>65,65;42803>97,97;42804>65,79;42805>97,111;42806>65,85;42807>97,117;42808>65,86;42809>97,118;42810>65,86;
42811>97,118;42812>65,89;42813>97,121;42816>75,821;42826>79,821;42827>111,821;42830>79,79;42831>111,111;42842>50;42849>119,806;42858>51;42859>541;42862>57;42863>57;42871>116,102;42872>38;
42874>42873;42881>108;42889>58;42890>61;42891>39;42892>39;42895>183;42901>42791;42904>70;42905>102;42906>66578;42907>66618;42909>666;42910>42212;42911>117;42923>51;
42926>108;42929>42197;42930>74;42931>88;42932>66;42933>223;42934>42572;42935>969;42949>83,808;42959>42958;42962>42963;42964>42965;42966>223;42967>223;42970>581;42971>955;
42972>581,824;42978>915;42993>6389;42994>5308;42999>12540;43002>119;43006>108;43019>778;43056>108;43062>176;43214>108;43215>108,108;43253>2408,774,775;43254>51,774,775;43360>4355,4358;43361>4355,4359;
43362>4355,4361;43363>4355,4364;43364>4357,4352;43365>4357,4352,4352;43366>4357,4355;43367>4357,4355,4355;43368>4357,4358;43369>4357,4359;43370>4357,4359,4359;43371>4357,4359,111;43372>4357,4361;43373>4357,4364;43374>4357,4367;43375>4358,4352;43376>4358,4355;43377>4358,4361;
43378>4359,4361,4368;43379>4359,4367;43380>4359,4370;43381>4361,4361,4359;43382>111,4357;43383>111,4370;43384>4364,4364,4370;43385>4368,4368;43386>4369,4370;43387>4370,4361;43388>4441,4441;43410>11327;43427>43421;43462>43472;43471>1634;43603>43521;
43606>43555;43613>108;43622>4188,4140;43644>772;43645>45;43646>4097,4155,4158;43647>4102,4155,4158;43826>101;43829>102;43837>111;43838>111,824;43839>596,824;43841>477,111,824;43842>477,111,821;43843>99,111;43844>99,111,824;
43847>114;43848>114;43853>643;43854>117;43857>114,110,803;43858>117;43859>967;43861>967;43866>121;43872>1113;43874>596,101;43875>117,111;43876>97;43888>7429;43889>640;43890>7451;
43892>111,795;43893>105;43898>7424;43899>7434;43900>7431;43902>578;43904>11382;43905>114;43907>119;43911>653;43915>668;43918>111,821;43920>610;43923>122;43931>42899;43932>117,821;
43934>52;43935>389;43938>640;43940>119;43945>118;43946>115;43950>671;43951>99;43954>7448;43958>312;43963>111,821;43966>54;44012>46;55216>4457,4455;55217>4457,4457,20008;55218>4461,4449;
55219>4461,4449,20008;55220>4461,4453;55221>4462,4455;55222>4462,20008,20008;55223>4466,4449,20008;55224>4466,4457;55225>12540,4449;55226>12540,4453;55227>12540,4453,20008;55228>12540,4457;55229>20008,4451,4457;55230>20008,4451,20008;55231>20008,4455;55232>20008,4455,20008;55233>20008,4457,20008;55234>20008,4461;
55235>20008,4466;55236>20008,20008;55237>4510,4449;55238>4510,4453,20008;55243>4354,4357;55244>4354,4366;55245>4355,4355;55246>4355,4355,4359;55247>4355,4359;55248>4355,4361;55249>4355,4361,4352;55250>4355,4364;55251>4355,4366;55252>4355,4368;55253>4357,4352,4352;55254>4357,4352,4370;
55255>4357,4357,4367;55256>4357,4358,4370;55257>4357,4359,4355;55258>4357,4359,4369;55259>4357,4428;55260>4357,4441,4370;55261>4357,111;55262>4358,4354;55263>4358,4354,4354;55264>4358,4358;55265>4358,4359,4361;55266>4358,4364;55267>4359,4355;55268>4359,4357,4369;55269>4359,4358;55270>4359,4359;
55271>4359,4361,4355;55272>4359,4364;55273>4359,4366;55274>4361,4358;55275>4361,4359,111;55276>4361,4361,4352;55277>4361,4361,4355;55278>4361,4416;55279>4361,4364;55280>4361,4366;55281>4361,4368;55282>4357,4370;55283>4416,4359;55284>4416,4359,111;55285>4428,4358;55286>4428,4370;
55287>4364,4359;55288>4364,4359,4359;55289>4364,4364;55290>4369,4361;55291>4369,4368;64256>102,102;64257>102,105;64258>102,108;64259>102,102,105;64260>102,102,108;64261>102,116;64262>115,116;64275>1396,1398;64276>1396,1381;64277>1396,1387;64278>1406,1398;
64279>1396,1389;64288>1506;64289>1488;64290>1491;64291>1492;64292>1499;64293>1500;64294>1501;64295>1512;64296>1514;64297>45,775;64335>1488,1500;64336>1649;64337>1649;64338>1659;64339>1659;
64340>1659;64341>1659;64342>1609,1755;64343>1609,1755;64344>1609,1755;64345>1609,1755;64346>1664;64347>1664;64348>1664;64349>1664;64350>1578;64351>1578;64352>1578;64353>1578;64354>1663;64355>1663;
64356>1663;64357>1663;64358>1609,1557;64359>1609,1557;64360>1609,1557;64361>1609,1557;64362>1697,1755;64363>1697,1755;64364>1697,1755;64365>1697,1755;64366>1702;64367>1702;64368>1702;64369>1702;64370>1668;64371>1668;
64372>1668;64373>1668;64374>1667;64375>1667;64376>1667;64377>1667;64378>1670;64379>1670;64380>1670;64381>1670;64382>1671;64383>1671;64384>1671;64385>1671;64386>1677;64387>1677;
64388>1676;64389>1676;64390>1583,1755;64391>1583,1755;64392>1583,1557;64393>1583,1557;64394>1585,1755;64395>1585,1755;64396>1585,1557;64397>1585,1557;64398>1603;64399>1603;64400>1603;64401>1603;64402>1711;64403>1711;
64404>1711;64405>1711;64406>1715;64407>1715;64408>1715;64409>1715;64410>1713;64411>1713;64412>1713;64413>1713;64414>1609;64415>1609;64416>1609,1557;64417>1609,1557;64418>1609,1557;64419>1609,1557;
64420>111,1620;64421>111,1620;64422>111;64423>111;64424>111;64425>111;64426>111;64427>111;64428>111;64429>111;64430>1609;64431>1609;64432>1609,1652;64433>1609,1652;64467>1603,1755;64468>1603,1755;
64469>1603,1755;64470>1603,1755;64471>1608,787;64472>1608,787;64473>1608,774;64474>1608,774;64475>1608,3656;64476>1608,3656;64477>1608,787,1652;64478>1608,1755;64479>1608,1755;64480>1733;64481>1733;64482>1608,770;64483>1608,770;64484>1659;
64485>1659;64486>1659;64487>1659;64488>1609;64489>1609;64490>1609,1620,108;64491>1609,1620,108;64492>1609,1620,111;64493>1609,1620,111;64494>1609,1620,1608;64495>1609,1620,1608;64496>1609,1620,1608,787;64497>1609,1620,1608,787;64498>1609,1620,1608,774;64499>1609,1620,1608,774;64500>1609,1620,1608,3656;
64501>1609,1620,1608,3656;64502>1609,1620,1659;64503>1609,1620,1659;64504>1609,1620,1659;64505>1609,1620,1609;64506>1609,1620,1609;64507>1609,1620,1609;64508>1609;64509>1609;64510>1609;64511>1609;64512>1609,1620,1580;64513>1609,1620,1581;64514>1609,1620,1605;64515>1609,1620,1609;64516>1609,1620,1609;
64517>1576,1580;64518>1576,1581;64519>1576,1582;64520>1576,1605;64521>1576,1609;64522>1576,1609;64523>1578,1580;64524>1578,1581;64525>1578,1582;64526>1578,1605;64527>1578,1609;64528>1578,1609;64529>1609,1755,1580;64530>1609,1755,1605;64531>1609,1755,1609;64532>1609,1755,1609;
64533>1580,1581;64534>1580,1605;64535>1581,1580;64536>1581,1605;64537>1582,1580;64538>1582,1581;64539>1582,1605;64540>1587,1580;64541>1587,1581;64542>1587,1582;64543>1587,1605;64544>1589,1581;64545>1589,1605;64546>1590,1580;64547>1590,1581;64548>1590,1582;
64549>1590,1605;64550>1591,1581;64551>1591,1605;64552>1592,1605;64553>1593,1580;64554>1593,1605;64555>1594,1580;64556>1594,1605;64557>1601,1580;64558>1601,1581;64559>1601,1582;64560>1601,1605;64561>1601,1609;64562>1601,1609;64563>1602,1581;64564>1602,1605;
64565>1602,1609;64566>1602,1609;64567>1603,108;64568>1603,1580;64569>1603,1581;64570>1603,1582;64571>1603,1604;64572>1603,1605;64573>1603,1609;64574>1603,1609;64575>1604,1580;64576>1604,1581;64577>1604,1582;64578>1604,1605;64579>1604,1609;64580>1604,1609;
64581>1605,1580;64582>1605,1581;64583>1605,1582;64584>1605,1605;64585>1605,1609;64586>1605,1609;64587>1576,1582;64588>1606,1581;64589>1606,1582;64590>1606,1605;64591>1606,1609;64592>1606,1609;64593>111,1580;64594>111,1605;64595>111,1609;64596>111,1609;
64597>1609,1580;64598>1609,1581;64599>1609,1582;64600>1609,1605;64601>1609,1609;64602>1609,1609;64603>1584,3656;64604>1585,3656;64605>1609,3656;64606>65138,68903;64607>65140,68903;64608>65142,68903;64609>65144,68903;64610>65146,68903;64611>65148,3656;64612>1609,1620,1585;
64613>1609,1620,1586;64614>1609,1620,1605;64615>1609,1620,1606;64616>1609,1620,1609;64617>1609,1620,1609;64618>1576,1585;64619>1576,1586;64620>1576,1605;64621>1576,1606;64622>1576,1609;64623>1576,1609;64624>1578,1585;64625>1578,1586;64626>1578,1605;64627>1578,1606;64628>1578,1609;
64629>1578,1609;64630>1609,1755,1585;64631>1609,1755,1586;64632>1609,1755,1605;64633>1609,1755,1606;64634>1609,1755,1609;64635>1609,1755,1609;64636>1601,1609;64637>1601,1609;64638>1602,1609;64639>1602,1609;64640>1603,108;64641>1603,1604;64642>1603,1605;64643>1603,1609;64644>1603,1609;
64645>1604,1605;64646>1604,1609;64647>1604,1609;64648>1605,108;64649>1605,1605;64650>1606,1585;64651>1606,1586;64652>1606,1605;64653>1606,1606;64654>1606,1609;64655>1606,1609;64656>1609,3656;64657>1609,1585;64658>1609,1586;64659>1609,1605;64660>1609,1606;
64661>1609,1609;64662>1609,1609;64663>1609,1620,1580;64664>1609,1620,1581;64665>1609,1620,1582;64666>1609,1620,1605;64667>1609,1620,111;64668>1576,1580;64669>1576,1581;64670>1576,1582;64671>1576,1605;64672>1576,111;64673>1578,1580;64674>1578,1581;64675>1578,1582;64676>1578,1605;
64677>1578,111;64678>1609,1755,1605;64679>1580,1581;64680>1580,1605;64681>1581,1580;64682>1581,1605;64683>1582,1580;64684>1582,1605;64685>1587,1580;64686>1587,1581;64687>1587,1582;64688>1587,1605;64689>1589,1581;64690>1589,1582;64691>1589,1605;64692>1590,1580;
64693>1590,1581;64694>1590,1582;64695>1590,1605;64696>1591,1581;64697>1592,1605;64698>1593,1580;64699>1593,1605;64700>1594,1580;64701>1594,1605;64702>1601,1580;64703>1601,1581;64704>1601,1582;64705>1601,1605;64706>1602,1581;64707>1602,1605;64708>1603,1580;
64709>1603,1581;64710>1603,1582;64711>1603,1604;64712>1603,1605;64713>1604,1580;64714>1604,1581;64715>1604,1582;64716>1604,1605;64717>1604,111;64718>1605,1580;64719>1605,1581;64720>1605,1582;64721>1605,1605;64722>1576,1582;64723>1606,1581;64724>1606,1582;
64725>1606,1605;64726>1606,111;64727>111,1580;64728>111,1605;64729>111,3656;64730>1609,1580;64731>1609,1581;64732>1609,1582;64733>1609,1605;64734>1609,111;64735>1609,1620,1605;64736>1609,1620,111;64737>1576,1605;64738>1576,111;64739>1578,1605;64740>1578,111;
64741>1609,1755,1605;64742>1609,1755,111;64743>1587,1605;64744>1587,111;64745>1587,1755,1605;64746>1587,1755,111;64747>1603,1604;64748>1603,1605;64749>1604,1605;64750>1606,1605;64751>1606,111;64752>1609,1605;64753>1609,111;64754>95,769,68903;64755>95,787,68903;64756>95,1616,68903;
64757>1591,1609;64758>1591,1609;64759>1593,1609;64760>1593,1609;64761>1594,1609;64762>1594,1609;64763>1587,1609;64764>1587,1609;64765>1587,1755,1609;64766>1587,1755,1609;64767>1581,1609;64768>1581,1609;64769>1580,1609;64770>1580,1609;64771>1582,1609;64772>1582,1609;
64773>1589,1609;64774>1589,1609;64775>1590,1609;64776>1590,1609;64777>1587,1755,1580;64778>1587,1755,1581;64779>1587,1755,1582;64780>1587,1755,1605;64781>1587,1755,1585;64782>1587,1585;64783>1589,1585;64784>1590,1585;64785>1591,1609;64786>1591,1609;64787>1593,1609;64788>1593,1609;
64789>1594,1609;64790>1594,1609;64791>1587,1609;64792>1587,1609;64793>1587,1755,1609;64794>1587,1755,1609;64795>1581,1609;64796>1581,1609;64797>1580,1609;64798>1580,1609;64799>1582,1609;64800>1582,1609;64801>1589,1609;64802>1589,1609;64803>1590,1609;64804>1590,1609;
64805>1587,1755,1580;64806>1587,1755,1581;64807>1587,1755,1582;64808>1587,1755,1605;64809>1587,1755,1585;64810>1587,1585;64811>1589,1585;64812>1590,1585;64813>1587,1755,1580;64814>1587,1755,1581;64815>1587,1755,1582;64816>1587,1755,1605;64817>1587,111;64818>1587,1755,111;64819>1591,1605;64820>1587,1580;
64821>1587,1581;64822>1587,1582;64823>1587,1755,1580;64824>1587,1755,1581;64825>1587,1755,1582;64826>1591,1605;64827>1592,1605;64828>108,769,769;64829>108,769,769;64830>40;64831>41;64848>1578,1580,1605;64849>1578,1581,1580;64850>1578,1581,1580;64851>1578,1581,1605;64852>1578,1582,1605;
64853>1578,1605,1580;64854>1578,1605,1581;64855>1578,1605,1582;64856>1580,1605,1581;64857>1580,1605,1581;64858>1581,1605,1609;64859>1581,1605,1609;64860>1587,1581,1580;64861>1587,1580,1581;64862>1587,1580,1609;64863>1587,1605,1581;64864>1587,1605,1581;64865>1587,1605,1580;64866>1587,1605,1605;64867>1587,1605,1605;64868>1589,1581,1581;
64869>1589,1581,1581;64870>1589,1605,1605;64871>1587,1755,1581,1605;64872>1587,1755,1581,1605;64873>1587,1755,1580,1609;64874>1587,1755,1605,1582;64875>1587,1755,1605,1582;64876>1587,1755,1605,1605;64877>1587,1755,1605,1605;64878>1590,1581,1609;64879>1590,1582,1605;64880>1590,1582,1605;64881>1591,1605,1581;64882>1591,1605,1581;64883>1591,1605,1605;64884>1591,1605,1609;
64885>1593,1580,1605;64886>1593,1605,1605;64887>1593,1605,1605;64888>1593,1605,1609;64889>1594,1605,1605;64890>1594,1605,1609;64891>1594,1605,1609;64892>1601,1582,1605;64893>1601,1582,1605;64894>1602,1605,1581;64895>1602,1605,1605;64896>1604,1581,1605;64897>1604,1581,1609;64898>1604,1581,1609;64899>1604,1580,1580;64900>1604,1580,1580;
64901>1604,1582,1605;64902>1604,1582,1605;64903>1604,1605,1581;64904>1604,1605,1581;64905>1605,1581,1580;64906>1605,1581,1605;64907>1605,1581,1609;64908>1605,1580,1581;64909>1605,1580,1605;64910>1605,1582,1580;64911>1605,1582,1605;64914>1605,1580,1582;64915>111,1605,1580;64916>111,1605,1605;64917>1606,1581,1605;64918>1606,1581,1609;
64919>1606,1580,1605;64920>1606,1580,1605;64921>1606,1580,1609;64922>1606,1605,1609;64923>1606,1605,1609;64924>1609,1605,1605;64925>1609,1605,1605;64926>1576,1582,1609;64927>1578,1580,1609;64928>1578,1580,1609;64929>1578,1582,1609;64930>1578,1582,1609;64931>1578,1605,1609;64932>1578,1605,1609;64933>1580,1605,1609;64934>1580,1581,1609;
64935>1580,1605,1609;64936>1587,1582,1609;64937>1589,1581,1609;64938>1587,1755,1581,1609;64939>1590,1581,1609;64940>1604,1580,1609;64941>1604,1605,1609;64942>1609,1581,1609;64943>1609,1580,1609;64944>1609,1605,1609;64945>1605,1605,1609;64946>1602,1605,1609;64947>1606,1581,1609;64948>1602,1605,1581;64949>1604,1581,1605;64950>1593,1605,1609;
64951>1603,1605,1609;64952>1606,1580,1581;64953>1605,1582,1609;64954>1604,1580,1605;64955>1603,1605,1605;64956>1604,1580,1605;64957>1606,1580,1581;64958>1580,1581,1609;64959>1581,1580,1609;64960>1605,1580,1609;64961>1601,1605,1609;64962>1576,1581,1609;64963>1603,1605,1605;64964>1593,1580,1605;64965>1589,1605,1605;64966>1587,1582,1609;
64967>1606,1580,1609;65008>1589,1604,1609;65009>1602,1604,1609;65010>108,1604,1604,68903,3656,111;65011>108,1603,1576,1585;65012>1605,1581,1605,1583;65013>1589,1604,1593,1605;65014>1585,1587,1608,1604;65015>1593,1604,1609,111;65016>1608,1587,1604,1605;65017>1589,1604,1609;65018>1589,1604,1609,32,108,1604,1604,111,32,1593,1604,1609,111,32,1608,1587,1604,1605;65019>1580,1604,32,1580,1604,108,1604,111;65020>1585,1609,108,1604;65041>12289;65043>58;
65044>59;65045>33;65046>63;65049>11607;65072>58;65073>108;65076>8967;65077>9180;65078>9181;65079>9182;65080>9183;65081>9184;65082>9185;65087>94;65097>713;65098>713;
65099>713;65100>713;65101>95;65102>95;65103>95;65104>44;65105>12289;65106>46;65108>59;65109>58;65110>63;65111>33;65112>45;65113>40;65114>41;65115>123;
65116>125;65117>40;65118>41;65119>35;65120>38;65121>42;65122>43;65123>45;65124>60;65125>62;65126>61;65128>92;65129>36;65130>176,47,8320;65131>64;65137>95,769,769;
65143>95,769;65145>95,787;65147>95,1616;65149>95,68903;65151>95,778;65152>1569;65153>108,771;65154>108,771;65155>108,1652;65156>108,1652;65157>1608,1652;65158>1608,1652;65159>108,1621;65160>108,1621;65161>1609,1652;65162>1609,1652;
65163>1609,1652;65164>1609,1652;65165>108;65166>108;65167>1576;65168>1576;65169>1576;65170>1576;65171>111,776;65172>111,776;65173>1578;65174>1578;65175>1578;65176>1578;65177>1609,1755;65178>1609,1755;
65179>1609,1755;65180>1609,1755;65181>1580;65182>1580;65183>1580;65184>1580;65185>1581;65186>1581;65187>1581;65188>1581;65189>1582;65190>1582;65191>1582;65192>1582;65193>1583;65194>1583;
65195>1584;65196>1584;65197>1585;65198>1585;65199>1586;65200>1586;65201>1587;65202>1587;65203>1587;65204>1587;65205>1587,1755;65206>1587,1755;65207>1587,1755;65208>1587,1755;65209>1589;65210>1589;
65211>1589;65212>1589;65213>1590;65214>1590;65215>1590;65216>1590;65217>1591;65218>1591;65219>1591;65220>1591;65221>1592;65222>1592;65223>1592;65224>1592;65225>1593;65226>1593;
65227>1593;65228>1593;65229>1594;65230>1594;65231>1594;65232>1594;65233>1601;65234>1601;65235>1601;65236>1601;65237>1602;65238>1602;65239>1602;65240>1602;65241>1603;65242>1603;
65243>1603;65244>1603;65245>1604;65246>1604;65247>1604;65248>1604;65249>1605;65250>1605;65251>1605;65252>1605;65253>1606;65254>1606;65255>1606;65256>1606;65257>111;65258>111;
65259>111;65260>111;65261>1608;65262>1608;65263>1609;65264>1609;65265>1609;65266>1609;65267>1609;65268>1609;65269>1604,108,771;65270>1604,108,771;65271>1604,108,1620;65272>1604,108,1620;65273>1604,108,1621;65274>1604,108,1621;
65275>1604,108;65276>1604,108;65281>33;65282>39,39;65283>35;65284>36;65285>176,47,8320;65286>38;65287>39;65288>40;65289>41;65290>42;65291>43;65292>44;65293>12540;65294>46;
65295>47;65296>79;65297>108;65298>50;65299>51;65300>52;65301>53;65302>54;65303>55;65304>56;65305>57;65306>58;65307>59;65308>60;65309>61;65310>62;
65311>63;65312>64;65313>65;65314>66;65315>67;65316>68;65317>69;65318>70;65319>71;65320>72;65321>108;65322>74;65323>75;65324>76;65325>77;65326>78;
65327>79;65328>80;65329>81;65330>82;65331>83;65332>84;65333>85;65334>86;65335>87;65336>88;65337>89;65338>90;65339>91;65340>92;65341>93;65342>94;
65343>95;65344>39;65345>97;65346>98;65347>99;65348>100;65349>101;65350>102;65351>103;65352>104;65353>105;65354>106;65355>107;65356>108;65357>114,110;65358>110;
65359>111;65360>112;65361>113;65362>114;65363>115;65364>116;65365>117;65366>118;65367>119;65368>120;65369>121;65370>122;65371>123;65372>108;65373>125;65374>126;
65375>10629;65376>10630;65377>755;65378>12300;65379>12301;65380>12289;65381>183;65382>12530;65383>12449;65384>12451;65385>12453;65386>12455;65387>12457;65388>12515;65389>12517;65390>12519;
65391>12483;65392>12540;65393>12450;65394>20155;65395>12454;65396>24037;65397>12458;65398>21147;65399>12461;65400>12463;65401>12465;65402>12467;65403>12469;65404>12471;65405>12473;65406>12475;
65407>12477;65408>22805;65409>12481;65410>12484;65411>12486;65412>21340;65413>12490;65414>20108;65415>12492;65416>31035;65417>47;65418>20843;65419>21269;65420>12501;65421>12408;65422>12507;
65423>12510;65424>12511;65425>21430;65426>12513;65427>12514;65428>12516;65429>12518;65430>24400;65431>12521;65432>12522;65433>12523;65434>12524;65435>21475;65436>12527;65437>12531;65439>778;
65440>4448;65441>4352;65442>4352,4352;65443>4352,4361;65444>4354;65445>4354,4364;65446>4354,4370;65447>4355;65448>4355,4355;65449>4357;65450>4357,4352;65451>4357,4358;65452>4357,4359;65453>4357,4361;65454>4357,4368;65455>4357,4369;
65456>4357,4370;65457>4358;65458>4359;65459>4359,4359;65460>4359,4361;65461>4361;65462>4361,4361;65463>111;65464>4364;65465>4364,4364;65466>4366;65467>4367;65468>4368;65469>4369;65470>4370;65474>4449;
65475>4449,20008;65476>4451;65477>4451,20008;65478>4453;65479>4453,20008;65482>4455;65483>4455,20008;65484>4457;65485>4457,4449;65486>4457,4449,20008;65487>4457,20008;65490>4461;65491>4462;65492>4462,4453;65493>4462,4453,20008;65494>4462,20008;
65495>4466;65498>12540;65499>12540,20008;65500>20008;65504>99,824;65505>163;65506>172;65507>713;65508>8335;65509>89,821;65510>87,821;65512>108;65513>8592;65514>5839;65515>8594;65516>8595;
65517>8718;65518>176;65793>183;65856>41;65857>40;65883>58;65905>5833;65918>102;65922>42818;65931>100;65934>78,778;65936>61;65937>45;65942>88,821;65943>86,821;65944>108,821,108,821,83,821;
65945>108,821,108,821;65952>1364;66178>66;66181>916;66182>69;66183>70;66186>108;66189>581;66192>88;66194>79;66196>5852;66197>80;66198>83;66199>84;66203>43;66208>65;
66209>66;66210>67;66211>916;66213>70;66219>79;66221>984;66224>77;66225>84;66226>89;66227>934;66228>88;66229>936;66230>937;66232>11584;66255>72;66273>1583;
66276>1608;66280>1591;66290>1589;66293>90;66305>66;66306>67;66313>108;66319>79;66321>77;66322>984;66325>84;66327>88;66330>56;66332>98;66335>42;66336>108;
66338>88;66349>60;66513>66434;66515>66451;66561>400;66564>79;66577>42230;66581>67;66587>76;66591>11376;66592>83;66595>390;66597>1048;66601>42899;66602>666;66604>111;
66621>99;66623>631;66626>606;66627>671;66632>115;66635>596;66637>7438;66720>66694;66736>581;66740>82;66748>1219;66754>79;66755>664;66756>222;66765>1035;66766>85;
66768>5862;66769>936;66770>55;66776>652;66779>955;66794>111;66795>42601;66806>117;66809>968;66823>90;66829>1048;66830>108;66831>915;66832>581;66835>78;66838>79;
66839>928;66840>75;66843>67;66845>86;66846>79,821;66853>70;66854>76;66855>88;67517>5308;67871>183;67873>5626;67878>108;67884>111;68111>776;68152>772;68154>803;
68176>46;68183>68182,68182;68325>776;68341>58;68627>88;68631>79;68639>86;68640>89;68641>77;68670>108;68738>88;68773>108;68802>120;68858>108;68860>88;68871>111;
68872>1603;68873>1601;68883>1604;68892>1697,1755;69318>1606;69319>1664;69326>778;69328>176,818;69363>774,775,769;69364>1616,69371;69365>774,775,787;69446>803;69448>775;69449>776;69633>775;69634>58;
69703>108;69704>108,108;69707>12540;69715>61;69717>43;69761>775;69762>58;69818>803;69819>176;69824>108;69825>108,108;69889>775;69890>776;69891>4161,4140;69897>3376;69898>4159;
69910>111,4140;69911>4113;69915>4117;69917>4119;69923>4124;69924>111;69927>4148;69928>4141;69930>4143;69939>4153;69953>108;69954>108,108;70003>803;70004>183;70017>775;70018>58;
70085>108;70086>108,108;70087>183;70090>803;70091>2362;70107>43260;70108>43259;70110>8776;70202>58;70205>176;70367>775;70377>803;70400>778;70401>774,775;70402>111;70403>2435;
70409>2953;70410>2953,2995;70428>2960;70435>2979;70436>2980;70440>2984;70447>2991;70453>2997;70454>2998;70457>3001;70459>803;70460>804;70462>2952;70463>3007;70464>3008;70465>3009;
70466>3010;70471>3014;70612>108;70613>108,108;70675>70708,70722,70674;70681>70708,70722,70680;70692>70708,70722,70691;70698>70708,70722,70697;70701>70708,70722,70700;70703>70708,70722,70702;70724>778;70725>56;70726>803;70731>108;70732>108,108;70735>176;
70795>2447;70796>2448;70797>2451;70798>2452;70799>2453;70800>2454;70801>2455;70802>2456;70804>2458;70806>2460;70808>2462;70809>2463;70811>2465;70813>2482;70814>2468;70815>2469;
70816>2470;70817>2471;70818>2472;70819>2474;70823>2478;70824>2479;70825>2476;70826>2467;70827>2480;70829>2487;70830>2488;70832>2494;70833>2495;70841>2503;70845>2519;70847>774,775;
70848>778;70849>2435;70850>2509;70851>803;70852>2493;70853>119,775;70854>176;70864>111;70865>2535;70866>2536;70870>2540;71101>775;71102>58;71104>803;71108>183;71109>108;
71128>71042;71129>71042;71130>71043;71131>71044;71132>71090;71133>71091;71229>775;71233>108;71234>108,108;71235>176;71339>775;71340>58;71351>803;71353>183;71424>114,110;71430>118;
71434>119;71438>119;71439>119;71735>775;71736>58;71737>2381;71738>803;71739>176;71840>86;71842>70;71843>76;71844>89;71846>69;71848>8711;71849>90;71852>57;
71854>69;71855>52;71858>76;71861>79;71863>5852;71864>85;71867>53;71868>84;71872>118;71873>115;71874>70;71875>105;71876>121;71878>55;71880>111;71882>51;
71884>57;71886>42899;71893>54;71894>57;71895>111;71896>117;71900>121;71904>79;71907>114,110;71908>1641;71909>90;71910>87;71913>67;71916>88;71919>87;71922>67;
72130>2346;72138>2357;72154>72548;72155>2376;72159>2435;72248>778;72249>2435;72342>778;72380>90;72382>78;72422>72421,72431;72423>72421,72432;72424>72421,72421;72425>72421,72421,72431;72426>72421,72421,72432;72428>72427,72431;
72429>72427,72427;72430>72427,72427,72431;72436>72435,72431;72437>72435,72432;72438>72435,72435;72439>72435,72435,72431;72440>72435,72435,72432;72458>2342,817;72544>2362;72547>72546,72546;72550>774;72765>778;72766>2435;72769>108;72770>108,108;72882>72874;
72885>778;73109>778;73177>58;73178>108;73184>79;73185>108;73200>778;73201>2480;73784>66458;75106>183;78585>67998;83362>916;83393>95;92265>43;92571>79,821;92609>57;
92630>222;92670>56;92697>114;92716>916;92881>1352;92886>83;92900>108,821;92905>79;92908>60;93539>108;93824>79,821;93826>52;93834>55;93862>928;93866>108;93878>98;
93889>960;93905>389;93959>915;93960>86;93962>84;93974>76;93978>916;93980>42584;93990>42230;93992>108;93997>400;94005>82;94010>83;94011>51;94013>581;94015>62;
94016>65;94018>85;94019>89;94033>39;94034>39;94035>44;94194>20799;110887>23376;117974>65;117975>66;117976>67;117977>68;117978>69;117979>70;117980>71;117981>72;
117982>108;117983>74;117984>75;117985>76;117986>77;117987>78;117988>79;117989>80;117990>81;117991>82;117992>83;117993>84;117994>85;117995>86;117996>87;117997>88;
117998>89;117999>90;118000>79;118001>108;118002>50;118003>51;118004>52;118005>53;118006>54;118007>55;118008>56;118009>57;118011>128760;118511>11586;118516>1634;118524>86;
119040>108;119048>58;119060>123;119079>1616;119080>72546;119092>99;119149>46;119294>55;119298>1278;119302>51;119303>98;119307>1048;119308>87;119309>86;119311>92;119314>55;
119315>70;119316>66236;119317>42230;119318>82;119319>11375;119321>1046;119322>79,821;119323>8516;119324>42197;119329>400;119330>1120;119336>398;119338>76;119339>42230;119344>43003;119350>60;
119351>62;119352>8847;119353>8848;119354>47;119355>92;119359>5835;119365>1352;119392>9837,9837,9837;119394>108,108;119667>84;119671>108;119808>65;119809>66;119810>67;119811>68;119812>69;
119813>70;119814>71;119815>72;119816>108;119817>74;119818>75;119819>76;119820>77;119821>78;119822>79;119823>80;119824>81;119825>82;119826>83;119827>84;119828>85;
119829>86;119830>87;119831>88;119832>89;119833>90;119834>97;119835>98;119836>99;119837>100;119838>101;119839>102;119840>103;119841>104;119842>105;119843>106;119844>107;
119845>108;119846>114,110;119847>110;119848>111;119849>112;119850>113;119851>114;119852>115;119853>116;119854>117;119855>118;119856>119;119857>120;119858>121;119859>122;119860>65;
119861>66;119862>67;119863>68;119864>69;119865>70;119866>71;119867>72;119868>108;119869>74;119870>75;119871>76;119872>77;119873>78;119874>79;119875>80;119876>81;
119877>82;119878>83;119879>84;119880>85;119881>86;119882>87;119883>88;119884>89;119885>90;119886>97;119887>98;119888>99;119889>100;119890>101;119891>102;119892>103;
119894>105;119895>106;119896>107;119897>108;119898>114,110;119899>110;119900>111;119901>112;119902>113;119903>114;119904>115;119905>116;119906>117;119907>118;119908>119;119909>120;
119910>121;119911>122;119912>65;119913>66;119914>67;119915>68;119916>69;119917>70;119918>71;119919>72;119920>108;119921>74;119922>75;119923>76;119924>77;119925>78;
119926>79;119927>80;119928>81;119929>82;119930>83;119931>84;119932>85;119933>86;119934>87;119935>88;119936>89;119937>90;119938>97;119939>98;119940>99;119941>100;
119942>101;119943>102;119944>103;119945>104;119946>105;119947>106;119948>107;119949>108;119950>114,110;119951>110;119952>111;119953>112;119954>113;119955>114;119956>115;119957>116;
119958>117;119959>118;119960>119;119961>120;119962>121;119963>122;119964>65;119966>67;119967>68;119970>71;119973>74;119974>75;119977>78;119978>79;119979>80;119980>81;
119982>83;119983>84;119984>85;119985>86;119986>87;119987>88;119988>89;119989>90;119990>97;119991>98;119992>99;119993>100;119995>102;119997>104;119998>105;119999>106;
120000>107;120001>108;120002>114,110;120003>110;120005>112;120006>113;120007>114;120008>115;120009>116;120010>117;120011>118;120012>119;120013>120;120014>121;120015>122;120016>65;
120017>66;120018>67;120019>68;120020>69;120021>70;120022>71;120023>72;120024>108;120025>74;120026>75;120027>76;120028>77;120029>78;120030>79;120031>80;120032>81;
120033>82;120034>83;120035>84;120036>85;120037>86;120038>87;120039>88;120040>89;120041>90;120042>97;120043>98;120044>99;120045>100;120046>101;120047>102;120048>103;
120049>104;120050>105;120051>106;120052>107;120053>108;120054>114,110;120055>110;120056>111;120057>112;120058>113;120059>114;120060>115;120061>116;120062>117;120063>118;120064>119;
120065>120;120066>121;120067>122;120068>65;120069>66;120071>68;120072>69;120073>70;120074>71;120077>74;120078>75;120079>76;120080>77;120081>78;120082>79;120083>80;
120084>81;120086>83;120087>84;120088>85;120089>86;120090>87;120091>88;120092>89;120094>97;120095>98;120096>99;120097>100;120098>101;120099>102;120100>103;120101>104;
120102>105;120103>106;120104>107;120105>108;120106>114,110;120107>110;120108>111;120109>112;120110>113;120111>114;120112>115;120113>116;120114>117;120115>118;120116>119;120117>120;
120118>121;120119>122;120120>65;120121>66;120123>68;120124>69;120125>70;120126>71;120128>108;120129>74;120130>75;120131>76;120132>77;120134>79;120138>83;120139>84;
120140>85;120141>86;120142>87;120143>88;120144>89;120146>97;120147>98;120148>99;120149>100;120150>101;120151>102;120152>103;120153>104;120154>105;120155>106;120156>107;
120157>108;120158>114,110;120159>110;120160>111;120161>112;120162>113;120163>114;120164>115;120165>116;120166>117;120167>118;120168>119;120169>120;120170>121;120171>122;120172>65;
120173>66;120174>67;120175>68;120176>69;120177>70;120178>71;120179>72;120180>108;120181>74;120182>75;120183>76;120184>77;120185>78;120186>79;120187>80;120188>81;
120189>82;120190>83;120191>84;120192>85;120193>86;120194>87;120195>88;120196>89;120197>90;120198>97;120199>98;120200>99;120201>100;120202>101;120203>102;120204>103;
120205>104;120206>105;120207>106;120208>107;120209>108;120210>114,110;120211>110;120212>111;120213>112;120214>113;120215>114;120216>115;120217>116;120218>117;120219>118;120220>119;
120221>120;120222>121;120223>122;120224>65;120225>66;120226>67;120227>68;120228>69;120229>70;120230>71;120231>72;120232>108;120233>74;120234>75;120235>76;120236>77;
120237>78;120238>79;120239>80;120240>81;120241>82;120242>83;120243>84;120244>85;120245>86;120246>87;120247>88;120248>89;120249>90;120250>97;120251>98;120252>99;
120253>100;120254>101;120255>102;120256>103;120257>104;120258>105;120259>106;120260>107;120261>108;120262>114,110;120263>110;120264>111;120265>112;120266>113;120267>114;120268>115;
120269>116;120270>117;120271>118;120272>119;120273>120;120274>121;120275>122;120276>65;120277>66;120278>67;120279>68;120280>69;120281>70;120282>71;120283>72;120284>108;
120285>74;120286>75;120287>76;120288>77;120289>78;120290>79;120291>80;120292>81;120293>82;120294>83;120295>84;120296>85;120297>86;120298>87;120299>88;120300>89;
120301>90;120302>97;120303>98;120304>99;120305>100;120306>101;120307>102;120308>103;120309>104;120310>105;120311>106;120312>107;120313>108;120314>114,110;120315>110;120316>111;
120317>112;120318>113;120319>114;120320>115;120321>116;120322>117;120323>118;120324>119;120325>120;120326>121;120327>122;120328>65;120329>66;120330>67;120331>68;120332>69;
120333>70;120334>71;120335>72;120336>108;120337>74;120338>75;120339>76;120340>77;120341>78;120342>79;120343>80;120344>81;120345>82;120346>83;120347>84;120348>85;
120349>86;120350>87;120351>88;120352>89;120353>90;120354>97;120355>98;120356>99;120357>100;120358>101;120359>102;120360>103;120361>104;120362>105;120363>106;120364>107;
120365>108;120366>114,110;120367>110;120368>111;120369>112;120370>113;120371>114;120372>115;120373>116;120374>117;120375>118;120376>119;120377>120;120378>121;120379>122;120380>65;
120381>66;120382>67;120383>68;120384>69;120385>70;120386>71;120387>72;120388>108;120389>74;120390>75;120391>76;120392>77;120393>78;120394>79;120395>80;120396>81;
120397>82;120398>83;120399>84;120400>85;120401>86;120402>87;120403>88;120404>89;120405>90;120406>97;120407>98;120408>99;120409>100;120410>101;120411>102;120412>103;
120413>104;120414>105;120415>106;120416>107;120417>108;120418>114,110;120419>110;120420>111;120421>112;120422>113;120423>114;120424>115;120425>116;120426>117;120427>118;120428>119;
120429>120;120430>121;120431>122;120432>65;120433>66;120434>67;120435>68;120436>69;120437>70;120438>71;120439>72;120440>108;120441>74;120442>75;120443>76;120444>77;
120445>78;120446>79;120447>80;120448>81;120449>82;120450>83;120451>84;120452>85;120453>86;120454>87;120455>88;120456>89;120457>90;120458>97;120459>98;120460>99;
120461>100;120462>101;120463>102;120464>103;120465>104;120466>105;120467>106;120468>107;120469>108;120470>114,110;120471>110;120472>111;120473>112;120474>113;120475>114;120476>115;
120477>116;120478>117;120479>118;120480>119;120481>120;120482>121;120483>122;120484>105;120485>106;120486>223;120488>65;120489>66;120490>915;120491>916;120492>69;120493>90;
120494>72;120495>79,821;120496>108;120497>75;120498>581;120499>77;120500>78;120501>926;120502>79;120503>928;120504>80;120505>79,821;120506>425;120507>84;120508>89;120509>934;
120510>88;120511>936;120512>937;120513>8711;120514>97;120515>223;120516>121;120517>7839;120518>42899;120519>950;120520>110,809;120521>79,821;120522>105;120523>312;120524>955;120525>956;
120526>118;120527>958;120528>111;120529>960;120530>112;120531>962;120532>111;120533>7451;120534>117;120535>632;120536>967;120537>968;120538>969;120539>8706;120540>42899;120541>79,821;
120542>312;120543>632;120544>112;120545>960;120546>65;120547>66;120548>915;120549>916;120550>69;120551>90;120552>72;120553>79,821;120554>108;120555>75;120556>581;120557>77;
120558>78;120559>926;120560>79;120561>928;120562>80;120563>79,821;120564>425;120565>84;120566>89;120567>934;120568>88;120569>936;120570>937;120571>8711;120572>97;120573>223;
120574>121;120575>7839;120576>42899;120577>950;120578>110,809;120579>79,821;120580>105;120581>312;120582>955;120583>956;120584>118;120585>958;120586>111;120587>960;120588>112;120589>962;
120590>111;120591>7451;120592>117;120593>632;120594>967;120595>968;120596>969;120597>8706;120598>42899;120599>79,821;120600>312;120601>632;120602>112;120603>960;120604>65;120605>66;
120606>915;120607>916;120608>69;120609>90;120610>72;120611>79,821;120612>108;120613>75;120614>581;120615>77;120616>78;120617>926;120618>79;120619>928;120620>80;120621>79,821;
120622>425;120623>84;120624>89;120625>934;120626>88;120627>936;120628>937;120629>8711;120630>97;120631>223;120632>121;120633>7839;120634>42899;120635>950;120636>110,809;120637>79,821;
120638>105;120639>312;120640>955;120641>956;120642>118;120643>958;120644>111;120645>960;120646>112;120647>962;120648>111;120649>7451;120650>117;120651>632;120652>967;120653>968;
120654>969;120655>8706;120656>42899;120657>79,821;120658>312;120659>632;120660>112;120661>960;120662>65;120663>66;120664>915;120665>916;120666>69;120667>90;120668>72;120669>79,821;
120670>108;120671>75;120672>581;120673>77;120674>78;120675>926;120676>79;120677>928;120678>80;120679>79,821;120680>425;120681>84;120682>89;120683>934;120684>88;120685>936;
120686>937;120687>8711;120688>97;120689>223;120690>121;120691>7839;120692>42899;120693>950;120694>110,809;120695>79,821;120696>105;120697>312;120698>955;120699>956;120700>118;120701>958;
120702>111;120703>960;120704>112;120705>962;120706>111;120707>7451;120708>117;120709>632;120710>967;120711>968;120712>969;120713>8706;120714>42899;120715>79,821;120716>312;120717>632;
120718>112;120719>960;120720>65;120721>66;120722>915;120723>916;120724>69;120725>90;120726>72;120727>79,821;120728>108;120729>75;120730>581;120731>77;120732>78;120733>926;
120734>79;120735>928;120736>80;120737>79,821;120738>425;120739>84;120740>89;120741>934;120742>88;120743>936;120744>937;120745>8711;120746>97;120747>223;120748>121;120749>7839;
120750>42899;120751>950;120752>110,809;120753>79,821;120754>105;120755>312;120756>955;120757>956;120758>118;120759>958;120760>111;120761>960;120762>112;120763>962;120764>111;120765>7451;
120766>117;120767>632;120768>967;120769>968;120770>969;120771>8706;120772>42899;120773>79,821;120774>312;120775>632;120776>112;120777>960;120778>70;120779>989;120782>79;120783>108;
120784>50;120785>51;120786>52;120787>53;120788>54;120789>55;120790>56;120791>57;120792>79;120793>108;120794>50;120795>51;120796>52;120797>53;120798>54;120799>55;
120800>56;120801>57;120802>79;120803>108;120804>50;120805>51;120806>52;120807>53;120808>54;120809>55;120810>56;120811>57;120812>79;120813>108;120814>50;120815>51;
120816>52;120817>53;120818>54;120819>55;120820>56;120821>57;120822>79;120823>108;120824>50;120825>51;120826>52;120827>53;120828>54;120829>55;120830>56;120831>57;
121600>8851;122655>100,8706,821;122656>100,108,541;122658>116,620;122659>116,42894;122660>116,79,821;122667>100,659;122668>116,646;122669>100,788,806;122670>100,122,806;122671>8706,821,806;122672>610,806;122673>121,806;122674>104,821,806;122675>632,806;122676>113,806;
122677>640,806;122678>641,806;122679>114,808,806;122680>116,7562;122681>117,806;122682>42958,806;122683>223,806;122684>79,821,806;122685>967,806;122686>613,821;122687>119,821;122688>65,821;122689>97,821;122690>596,821;122691>7431,821;122692>42899,821;
122693>103,821;122694>104,821;122695>104,788,821;122696>75,821;122697>107,821;122698>77,821;122699>114,110,821;122700>114,110,806,821;122701>78,821;122702>110,821;122703>110,809,821;122704>122736,821;122705>86,821;122706>118,821;122707>631,821;122708>967,821;
122709>121,821;122714>97;122715>663,104;122716>42899,42899;122717>105,101;122718>111,105;122719>111,117;122722>643,104;122723>648,104;122724>116,104;122725>119,104;122727>108,659;122730>65;122732>42898;122733>42899;122734>108,821;
122749>119;122753>69;122773>223;122930>67460;122940>176;122951>7495,7590;122959>67506;122987>122943,806;122988>42652,7590;123186>774;123187>778;123188>772;123200>79;123201>108;123205>86;123628>775;
123629>776;123632>79;123634>57;124415>176;124649>43;124654>6856;125127>108;125128>8736;125129>1635;125131>56;125132>8706;125133>8706,821;125254>772;125256>774;125259>39;126069>1581,111;
126083>1605,108;126086>108,1593,108;126087>1581,1605,108;126089>1604,1605,108;126110>1604,1603,111,111;126111>1604,1603,111,108,1606;126112>1604,1603;126113>1603,1585,1608,1585;126114>1603,1585,1608,1585,108,1609;126115>1604,111;126126>46;126129>1593,111;126130>1593,108;126209>108;126217>1609,1608;126227>1605,108;
126254>1605,1585;126255>1569;126257>1604,1609,1593,108;126258>1581,108;126262>1609,1593,108;126263>1593,108;126268>1641;126464>108;126465>1576;126466>1580;126467>1583;126469>1608;126470>1586;126471>1581;126472>1591;126473>1609;
126474>1603;126475>1604;126476>1605;126477>1606;126478>1587;126479>1593;126480>1601;126481>1589;126482>1602;126483>1585;126484>1587,1755;126485>1578;126486>1609,1755;126487>1582;126488>1584;126489>1590;
126490>1592;126491>1594;126492>1609;126493>1609;126494>1697;126495>1697;126497>1576;126498>1580;126500>111;126503>1581;126505>1609;126506>1603;126507>1604;126508>1605;126509>1606;126510>1587;
126511>1593;126512>1601;126513>1589;126514>1602;126516>1587,1755;126517>1578;126518>1609,1755;126519>1582;126521>1590;126523>1594;126530>1580;126535>1581;126537>1609;126539>1604;126541>1606;126542>1587;
126543>1593;126545>1589;126546>1602;126548>1587,1755;126551>1582;126553>1590;126555>1594;126557>1609;126559>1697;126561>1576,108;126562>1580,108;126564>111,108;126567>1581,108;126568>1591,108;126569>1609,108;126570>1603,108;
126572>1605,108;126573>1606,108;126574>1587,108;126575>1593,108;126576>1601,108;126577>1589,108;126578>1602,108;126580>1587,1755,108;126581>1578,108;126582>1609,1755,108;126583>1582,108;126585>1590,108;126586>1592,108;126587>1594,108;126588>1609,108;126590>1697,108;
126592>108;126593>1576;126594>1580;126595>1583;126596>111;126597>1733;126598>1586;126599>1581;126600>1591;126601>1609;126603>1604;126604>1605;126605>1606;126606>1587;126607>1593;126608>1601;
126609>1589;126610>1602;126611>1585;126612>1587,1755;126613>1578;126614>1609,1755;126615>1582;126616>1584;126617>1590;126618>1592;126619>1594;126625>1576;126626>1580;126627>1583;126629>1608;126630>1586;
126631>1581;126632>1591;126633>1609;126635>1604;126636>1605;126637>1606;126638>1587;126639>1593;126640>1601;126641>1589;126642>1602;126643>1585;126644>1587,1755;126645>1578;126646>1609,1755;126647>1582;
126648>1584;126649>1590;126650>1592;126651>1594;126705>1581,1583;127232>79,46;127233>79,44;127234>108,44;127235>50,44;127236>51,44;127237>52,44;127238>53,44;127239>54,44;127240>55,44;127241>56,44;127242>57,44;
127247>36,8416;127248>40,65,41;127249>40,66,41;127250>40,67,41;127251>40,68,41;127252>40,69,41;127253>40,70,41;127254>40,71,41;127255>40,72,41;127256>40,108,41;127257>40,74,41;127258>40,75,41;127259>40,76,41;127260>40,77,41;127261>40,78,41;127262>40,79,41;
127263>40,80,41;127264>40,81,41;127265>40,82,41;127266>40,83,41;127267>40,84,41;127268>40,85,41;127269>40,86,41;127270>40,87,41;127271>40,88,41;127272>40,89,41;127273>40,90,41;127274>40,83,41;127275>169;127276>174;127341>99,99,8413;127342>67,8416;
127376>68,74;127552>40,26412,41;127553>40,19977,41;127554>40,20108,41;127555>40,23433,41;127556>40,28857,41;127557>40,25171,41;127558>40,30423,41;127559>40,21213,41;127560>40,25943,41;127762>9789;127768>9790;127769>9789;127795>118460;127822>118461;127823>118461;
127826>118462;127827>118463;127863>118458;127970>118459;128013>118010;128067>118012;128276>130042;128626>38;128628>38;128629>38;128768>81,69;128769>42584;128770>916;128772>66236;128775>65,82;128776>86,7652;
128778>9769;128788>79,821;128808>66216;128826>10719;128844>67;128852>5852;128853>8865;128860>115,115,115;128862>8783;128872>84;128875>77,66;128876>86,66;128881>8864;130032>79;130033>108;130034>50;
130035>51;130036>52;130037>53;130038>54;130039>55;130040>56;130041>57;131077>12574;131358>20108;131359>20108;131360>20108;131569>20293;131577>191483;131842>20632;132183>13480;132362>20853;
132581>28230;132583>28204;132584>28203;132591>28278;132595>28307;132597>28354;132598>28303;132605>28475;132606>28474;132607>28402;132610>28465;132614>28537;132616>28538;132617>28555;132618>28611;132619>28622;
132622>28590;132624>28598;132633>28668;132637>28712;132639>28701;132640>28708;132643>28738;132724>20981;132771>12553;132772>12293;132912>132903;133843>12554;134047>21489;134071>21513;134156>21619;134252>132443;
135062>22120;135740>22764;135775>22767;135865>22420;136255>22710;136499>22775;136583>22810;136871>136872;137228>23218;138275>12565;138506>132435;139240>10092;139337>24061;140059>24310;140076>132352;140549>24474;
140733>24535;140799>24637;142094>142062;143543>26035;144247>33084;145388>27396;146752>28037;146797>146667;146877>191908;147325>28536;149193>33309;149615>29537;149757>29605;149864>29730;150017>29800;150546>138508;
150638>131265;150785>30089;151388>30348;151834>151833;152036>152023;152117>191815;152664>30750;153135>31065;153482>31203;153713>153700;153716>31293;153902>31361;154324>36123;154492>31635;154755>31750;154811>31737;
155017>31825;156974>32820;157085>157096;157369>157368;157536>144262;157701>144287;157952>33261;158006>33268;158045>33280;158571>158560;158757>204648;158918>33810;158959>33921;158982>158774;159593>159396;160068>34359;
160341>34453;161781>161777;162548>35641;162866>24406;163828>36298;165084>36920;166842>37977;167571>38534;168413>28650;169056>38937;169079>169077;169238>39006;170420>170388;171032>19479;172018>172003;175325>27121;
175813>149524;176989>191941;177392>192004;177976>21489;177977>24400;177978>23744;177982>144223;178163>191989;179010>30000;179732>38962;180127>31836;180379>21313;180538>145347;180832>191929;182989>37514;184673>21329;
190983>38923;191645>186708;191713>191712;191751>191750;191862>191859;192028>192027;204412>32199;207503>191925
$cf$, '41c6c3e7b90e06ab12a33f1a608294cdf134b50c132b23fdac0df2c9aad1c360', '18.0.0', '2026-08-06', 'confusables.txt of Unicode 18.0.0, MA table (home: https://www.unicode.org/Public/security/latest/confusables.txt, copy: unicode-org/icu icu4c/source/data/unidata/confusables.txt)');


CREATE OR REPLACE FUNCTION desk.fadm_name_skeleton(p_name text) RETURNS text LANGUAGE plpgsql STABLE PARALLEL SAFE STRICT SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
DECLARE x text; y text; i integer;
BEGIN
  x := normalize(p_name, NFKC);
  FOR i IN 1..6 LOOP   -- one round = drop default-ignorable characters, map every character through its prototype, lower case, NFKC; repeated until nothing changes (a prototype can itself turn into a table key when it is lower-cased), so the skeleton of a skeleton is the same skeleton
    y := normalize(lower(coalesce((SELECT string_agg(coalesce(c.proto, u.ch), '' ORDER BY u.ord)
                                     FROM unnest(string_to_array(regexp_replace(x, '[\u00AD\u034F\u061C\u115F\u1160\u17B4\u17B5\u180B-\u180F\u200B-\u200F\u202A-\u202E\u2060-\u206F\u3164\uFE00-\uFE0F\uFEFF\uFFA0\U000E0000-\U000E0FFF]', '', 'g'), NULL)) WITH ORDINALITY u(ch, ord)
                                     LEFT JOIN desk.fadm_name_confusable c ON c.cp = ascii(u.ch)), '')), NFKC);
    EXIT WHEN y = x;
    x := y;
  END LOOP;
  RETURN normalize(btrim(regexp_replace(x, '\s+', ' ', 'g')), NFD);
END $f$;
COMMENT ON FUNCTION desk.fadm_name_skeleton(text) IS 'AD75: Unicode UTS #39 confusable skeleton, table driven (the full MA table of confusables.txt, Unicode 18.0.0): NFKC, then rounds of drop default-ignorable characters + prototype mapping + lower case + NFKC until nothing changes, collapse white space, NFD. Equal skeleton = a human may confuse the two names. For internal comparison only, never for display.';

-- 2) THE BITEMPORAL, APPEND-ONLY, HASH-CHAINED NAME HISTORY ---------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_name_event (
  id          bigserial PRIMARY KEY,
  owner_id    uuid NOT NULL REFERENCES desk.fadm_owner(id),
  kind        text NOT NULL CHECK (kind IN ('seen', 'renamed', 'deactivated', 'reactivated')),
  name        text NOT NULL CHECK (length(name) BETWEEN 1 AND 80),
  skeleton    text NOT NULL CHECK (length(skeleton) <= 2000),
  active      boolean NOT NULL,
  valid_from  timestamptz NOT NULL,
  recorded_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash   bytea NOT NULL CHECK (length(prev_hash) = 32),
  hash        bytea NOT NULL CHECK (length(hash) = 32),
  CHECK ((kind = 'seen' AND active) OR (kind = 'deactivated' AND NOT active) OR (kind = 'reactivated' AND active) OR kind = 'renamed'),
  CHECK (valid_from <= recorded_at)
);
CREATE INDEX IF NOT EXISTS fadm_name_event_asof_ix ON desk.fadm_name_event (owner_id, valid_from DESC, id DESC);
DROP TRIGGER IF EXISTS fadm_name_event_ro ON desk.fadm_name_event;
CREATE TRIGGER fadm_name_event_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_event FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_name_event_tr ON desk.fadm_name_event;
CREATE TRIGGER fadm_name_event_tr BEFORE TRUNCATE ON desk.fadm_name_event FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

CREATE OR REPLACE FUNCTION desk.fadm_name_event_hash(p_owner uuid, p_kind text, p_name text, p_skeleton text, p_active boolean, p_valid timestamptz, p_recorded timestamptz, p_prev bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT sha256(convert_to('anexomail.desk.nameevent.v1' || chr(31) || p_owner::text || chr(31) || p_kind || chr(31) || p_name || chr(31) || p_skeleton || chr(31) || p_active::text || chr(31) ||
    ((extract(epoch FROM p_valid) * 1000000)::bigint)::text || chr(31) || ((extract(epoch FROM p_recorded) * 1000000)::bigint)::text || chr(31) || encode(p_prev, 'hex'), 'UTF8'))
$f$;

-- the server clock sets the recorded time (a writer can never choose it); one writer at a time so the chain has no fork
CREATE OR REPLACE FUNCTION desk.fadm_name_event_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
DECLARE prev bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_name_event.chain'));
  SELECT e.hash INTO prev FROM desk.fadm_name_event e ORDER BY e.id DESC LIMIT 1;
  NEW.recorded_at := clock_timestamp();
  NEW.prev_hash := coalesce(prev, sha256(convert_to('anexomail.desk.nameevent.genesis.v1', 'UTF8')));
  NEW.hash := desk.fadm_name_event_hash(NEW.owner_id, NEW.kind, NEW.name, NEW.skeleton, NEW.active, NEW.valid_from, NEW.recorded_at, NEW.prev_hash);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_name_event_chain ON desk.fadm_name_event;
CREATE TRIGGER fadm_name_event_chain BEFORE INSERT ON desk.fadm_name_event FOR EACH ROW EXECUTE FUNCTION desk.fadm_name_event_chain();

CREATE OR REPLACE FUNCTION desk.fadm_name_event_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '30s' AS $f$
DECLARE e record; prev bytea := sha256(convert_to('anexomail.desk.nameevent.genesis.v1', 'UTF8'));
BEGIN
  FOR e IN SELECT * FROM desk.fadm_name_event ORDER BY id LOOP
    IF e.prev_hash <> prev OR e.hash <> desk.fadm_name_event_hash(e.owner_id, e.kind, e.name, e.skeleton, e.active, e.valid_from, e.recorded_at, e.prev_hash) THEN RETURN false; END IF;
    prev := e.hash;
  END LOOP;
  RETURN true;
END $f$;

-- the owner table writes its own history: insert, rename, deactivate, reactivate (anything else adds nothing)
CREATE OR REPLACE FUNCTION desk.fadm_name_event_from_owner() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
DECLARE k text;
BEGIN
  IF TG_OP = 'INSERT' THEN k := CASE WHEN NEW.active THEN 'seen' ELSE 'deactivated' END;
  ELSIF NEW.display_name IS DISTINCT FROM OLD.display_name THEN k := 'renamed';
  ELSIF NEW.active IS DISTINCT FROM OLD.active THEN k := CASE WHEN NEW.active THEN 'reactivated' ELSE 'deactivated' END;
  ELSE RETURN NULL; END IF;
  INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (NEW.id, k, NEW.display_name, desk.fadm_name_skeleton(NEW.display_name), NEW.active, clock_timestamp());
  RETURN NULL;
END $f$;
DROP TRIGGER IF EXISTS fadm_owner_name_event ON desk.fadm_owner;
CREATE TRIGGER fadm_owner_name_event AFTER INSERT OR UPDATE ON desk.fadm_owner FOR EACH ROW EXECUTE FUNCTION desk.fadm_name_event_from_owner();


-- 2b) THE VALID-TIME PERIODS = the PostgreSQL 18 WITHOUT OVERLAPS idea on any PG 16+ (PG docs: a temporal key is a GiST exclusion constraint on (key WITH =, period WITH &&); here the same constraint is made by hand, backed by a guard trigger) ----------------
CREATE TABLE IF NOT EXISTS desk.fadm_name_period (
  id       bigserial PRIMARY KEY,
  owner_id uuid NOT NULL REFERENCES desk.fadm_owner(id),
  event_id bigint NOT NULL UNIQUE REFERENCES desk.fadm_name_event(id),
  name     text NOT NULL CHECK (length(name) BETWEEN 1 AND 80),
  skeleton text NOT NULL CHECK (length(skeleton) <= 2000),
  active   boolean NOT NULL,
  valid    tstzrange NOT NULL CHECK (NOT isempty(valid) AND NOT lower_inf(valid) AND lower_inc(valid) AND NOT upper_inc(valid))
);
CREATE INDEX IF NOT EXISTS fadm_name_period_owner_ix ON desk.fadm_name_period (owner_id);
CREATE INDEX IF NOT EXISTS fadm_name_period_valid_ix ON desk.fadm_name_period USING gist (valid);
DO $x$ BEGIN
  -- PostgreSQL 18 or newer: the REAL temporal key of the SQL standard, UNIQUE (person, period WITHOUT OVERLAPS). The statement is built as text because an older server cannot even parse it;
  -- if this server refuses it for any reason the block says so and the exclusion constraint below takes its place, so the rule is never missing (his 9 Dec 2026 01:14 order: write the PG 18 syntax).
  IF current_setting('server_version_num')::int >= 180000 AND EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'btree_gist')
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_name_period'::regclass AND conname IN ('fadm_name_period_temporal', 'fadm_name_period_no_overlap')) THEN
    BEGIN
      EXECUTE 'ALTER TABLE desk.fadm_name_period ADD CONSTRAINT fadm_name_period_temporal UNIQUE (owner_id, valid WITHOUT OVERLAPS)';
      RAISE NOTICE 'AD75: PostgreSQL 18 temporal key (WITHOUT OVERLAPS) is on the name periods';
    EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'AD75: the PostgreSQL 18 temporal key was refused here (%), the exclusion constraint is used instead', SQLERRM; END;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'btree_gist') AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_name_period'::regclass AND conname IN ('fadm_name_period_temporal', 'fadm_name_period_no_overlap')) THEN
    ALTER TABLE desk.fadm_name_period ADD CONSTRAINT fadm_name_period_no_overlap EXCLUDE USING gist (owner_id WITH =, valid WITH &&);
  END IF;
END $x$;

-- the ONE allowed change of a period: an open period (no end) gets its end, once; nothing else moves, nothing is deleted or truncated
CREATE OR REPLACE FUNCTION desk.fadm_name_period_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
BEGIN
  IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'AD75: a name period is never deleted' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF NOT upper_inf(OLD.valid) OR upper_inf(NEW.valid) OR lower(NEW.valid) <> lower(OLD.valid) OR upper(NEW.valid) <= lower(OLD.valid)
     OR NEW.id <> OLD.id OR NEW.owner_id <> OLD.owner_id OR NEW.event_id <> OLD.event_id OR NEW.name <> OLD.name OR NEW.skeleton <> OLD.skeleton OR NEW.active <> OLD.active THEN
    RAISE EXCEPTION 'AD75: a name period can only be closed once and never changed' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_name_period_ro ON desk.fadm_name_period;
CREATE TRIGGER fadm_name_period_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_period FOR EACH ROW EXECUTE FUNCTION desk.fadm_name_period_guard();
DROP TRIGGER IF EXISTS fadm_name_period_tr ON desk.fadm_name_period;
CREATE TRIGGER fadm_name_period_tr BEFORE TRUNCATE ON desk.fadm_name_period FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- the guard trigger that works on every server: two periods of one person never overlap (the constraint above is the second line when btree_gist is there)
CREATE OR REPLACE FUNCTION desk.fadm_name_period_nooverlap() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_name_period'));
  IF EXISTS (SELECT 1 FROM desk.fadm_name_period p WHERE p.owner_id = NEW.owner_id AND p.valid && NEW.valid) THEN RAISE EXCEPTION 'AD75: two name periods of one person cannot overlap' USING ERRCODE = 'exclusion_violation'; END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_name_period_nooverlap ON desk.fadm_name_period;
CREATE TRIGGER fadm_name_period_nooverlap BEFORE INSERT ON desk.fadm_name_period FOR EACH ROW EXECUTE FUNCTION desk.fadm_name_period_nooverlap();

-- one event makes (or extends) the periods of its person: the open period gets its end, a new open period starts (the start never goes backwards when a clock steps back)
CREATE OR REPLACE FUNCTION desk.fadm_name_period_apply(p_event bigint) RETURNS void LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
DECLARE e record; prev record; lo timestamptz;
BEGIN
  SELECT * INTO e FROM desk.fadm_name_event v WHERE v.id = p_event;
  IF NOT FOUND THEN RAISE EXCEPTION 'AD75: no such name event' USING ERRCODE = 'no_data_found'; END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_name_period p WHERE p.event_id = p_event) THEN RETURN; END IF;
  lo := e.valid_from;
  SELECT p.id, lower(p.valid) AS lo INTO prev FROM desk.fadm_name_period p WHERE p.owner_id = e.owner_id AND upper_inf(p.valid) FOR UPDATE;
  IF FOUND THEN
    lo := greatest(e.valid_from, prev.lo + interval '1 microsecond');
    UPDATE desk.fadm_name_period SET valid = tstzrange(prev.lo, lo, '[)') WHERE id = prev.id;
  END IF;
  INSERT INTO desk.fadm_name_period (owner_id, event_id, name, skeleton, active, valid) VALUES (e.owner_id, e.id, e.name, e.skeleton, e.active, tstzrange(lo, NULL, '[)'));
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_name_period_from_event() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
BEGIN PERFORM desk.fadm_name_period_apply(NEW.id); RETURN NULL; END $f$;
DROP TRIGGER IF EXISTS fadm_name_event_period ON desk.fadm_name_event;
CREATE TRIGGER fadm_name_event_period AFTER INSERT ON desk.fadm_name_event FOR EACH ROW EXECUTE FUNCTION desk.fadm_name_period_from_event();

-- the proof: one period per event, the same facts as the event, every person has periods that touch end to start and exactly one open period, none overlap
CREATE OR REPLACE FUNCTION desk.fadm_name_period_verify() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '20s' AS $f$
  SELECT (SELECT count(*) FROM desk.fadm_name_period) = (SELECT count(*) FROM desk.fadm_name_event)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_name_period p JOIN desk.fadm_name_event e ON e.id = p.event_id
                      WHERE p.owner_id <> e.owner_id OR p.name <> e.name OR p.skeleton <> e.skeleton OR p.active <> e.active OR lower(p.valid) < e.valid_from)
     AND NOT EXISTS (SELECT 1 FROM (SELECT q.valid, lead(lower(q.valid)) OVER (PARTITION BY q.owner_id ORDER BY lower(q.valid), q.id) AS nxt FROM desk.fadm_name_period q) z
                      WHERE (z.nxt IS NOT NULL AND upper(z.valid) IS DISTINCT FROM z.nxt) OR (z.nxt IS NULL AND NOT upper_inf(z.valid)))
$f$;

-- who held this name at a past moment, as the database knew it at another moment (bitemporal AS OF; one / none / ambiguous, ambiguous = a lookalike or a twin, never a guess)
-- the event log answers when a recorded-time is given (the second time axis); the period table answers the plain question (valid time only), and the selftest proves both give the same answer
CREATE OR REPLACE FUNCTION desk.fadm_name_as_of_log(p_name text, p_valid timestamptz, p_known timestamptz) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE known timestamptz := coalesce(p_known, clock_timestamp()); sk text; n integer; o uuid;
BEGIN
  IF p_name IS NULL OR p_valid IS NULL OR length(p_name) > 200 THEN RETURN jsonb_build_object('outcome', 'bad_input'); END IF;
  sk := desk.fadm_name_skeleton(p_name);
  IF sk = '' THEN RETURN jsonb_build_object('outcome', 'none'); END IF;
  SELECT count(*), min(c.owner_id::text)::uuid INTO n, o
    FROM (SELECT DISTINCT ON (e.owner_id) e.owner_id, e.name, e.active FROM desk.fadm_name_event e WHERE e.valid_from <= p_valid AND e.recorded_at <= known ORDER BY e.owner_id, e.valid_from DESC, e.id DESC) c
   WHERE c.active AND desk.fadm_name_skeleton(c.name) = sk;   -- the skeleton of the name is worked out NOW on both sides, so a newer Unicode table never leaves old rows unanswerable
  RETURN CASE WHEN n = 1 THEN jsonb_build_object('outcome', 'one', 'owner', o) WHEN n = 0 THEN jsonb_build_object('outcome', 'none') ELSE jsonb_build_object('outcome', 'ambiguous') END;
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_name_as_of(p_name text, p_valid timestamptz, p_known timestamptz DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE sk text; n integer; o uuid;
BEGIN
  IF p_name IS NULL OR p_valid IS NULL OR length(p_name) > 200 THEN RETURN jsonb_build_object('outcome', 'bad_input'); END IF;
  IF p_known IS NOT NULL THEN RETURN desk.fadm_name_as_of_log(p_name, p_valid, p_known); END IF;
  sk := desk.fadm_name_skeleton(p_name);
  IF sk = '' THEN RETURN jsonb_build_object('outcome', 'none'); END IF;
  SELECT count(*), min(p.owner_id::text)::uuid INTO n, o FROM desk.fadm_name_period p WHERE p.valid @> p_valid AND p.active AND desk.fadm_name_skeleton(p.name) = sk;
  RETURN CASE WHEN n = 1 THEN jsonb_build_object('outcome', 'one', 'owner', o) WHEN n = 0 THEN jsonb_build_object('outcome', 'none') ELSE jsonb_build_object('outcome', 'ambiguous') END;
END $f$;
-- the door for the Rust server: the same answer, but only for an ACTIVE staff member who asks
CREATE OR REPLACE FUNCTION desk.fadm_photo_names_asof(p_actor uuid, p_name text, p_valid timestamptz, p_known timestamptz DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  RETURN desk.fadm_name_as_of(p_name, p_valid, p_known);
END $f$;

-- 3) THE TRANSPARENCY LOG OVER THE EVENT HASHES (RFC 9162 tree, CONIKS-style chained heads) --------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_name_leaves(p_size bigint) RETURNS bytea[] LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
  SELECT coalesce(array_agg(s.hash ORDER BY s.id), ARRAY[]::bytea[]) FROM (SELECT e.id, e.hash FROM desk.fadm_name_event e ORDER BY e.id LIMIT greatest(p_size, 0)) s
$f$;

CREATE TABLE IF NOT EXISTS desk.fadm_name_head (
  id          bigserial PRIMARY KEY,
  tree_size   bigint NOT NULL UNIQUE CHECK (tree_size >= 1),
  root        bytea NOT NULL CHECK (length(root) = 32),
  prev_hash   bytea NOT NULL CHECK (length(prev_hash) = 32),
  hash        bytea NOT NULL CHECK (length(hash) = 32),
  recorded_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (id, hash)
);
DROP TRIGGER IF EXISTS fadm_name_head_ro ON desk.fadm_name_head;
CREATE TRIGGER fadm_name_head_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_head FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_name_head_tr ON desk.fadm_name_head;
CREATE TRIGGER fadm_name_head_tr BEFORE TRUNCATE ON desk.fadm_name_head FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

CREATE OR REPLACE FUNCTION desk.fadm_name_head_hash(p_size bigint, p_root bytea, p_prev bytea, p_recorded timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT sha256(convert_to('anexomail.desk.namehead.v1' || chr(31) || p_size::text || chr(31) || encode(p_root, 'hex') || chr(31) || encode(p_prev, 'hex') || chr(31) || ((extract(epoch FROM p_recorded) * 1000000)::bigint)::text, 'UTF8'))
$f$;

-- the table itself refuses a head whose tree does not grow, is larger than the log, or whose root is not the RFC 9162 MTH of the event hashes
CREATE OR REPLACE FUNCTION desk.fadm_name_head_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
DECLARE prev record; lv bytea[];
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_name_head.chain'));
  SELECT h.tree_size, h.hash INTO prev FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1;
  IF prev.tree_size IS NOT NULL AND NEW.tree_size <= prev.tree_size THEN RAISE EXCEPTION 'AD75: a name-log head must be larger than the one before (% <= %)', NEW.tree_size, prev.tree_size USING ERRCODE = 'check_violation'; END IF;
  lv := desk.fadm_name_leaves(NEW.tree_size);
  IF cardinality(lv) <> NEW.tree_size THEN RAISE EXCEPTION 'AD75: a name-log head cannot be larger than the log' USING ERRCODE = 'check_violation'; END IF;
  IF desk.merkle_mth(lv, 0, NEW.tree_size::integer) <> NEW.root THEN RAISE EXCEPTION 'AD75: the root is not the Merkle tree hash of the log' USING ERRCODE = 'check_violation'; END IF;
  NEW.recorded_at := clock_timestamp();
  NEW.prev_hash := coalesce(prev.hash, sha256(convert_to('anexomail.desk.namehead.genesis.v1', 'UTF8')));
  NEW.hash := desk.fadm_name_head_hash(NEW.tree_size, NEW.root, NEW.prev_hash, NEW.recorded_at);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_name_head_chain ON desk.fadm_name_head;
CREATE TRIGGER fadm_name_head_chain BEFORE INSERT ON desk.fadm_name_head FOR EACH ROW EXECUTE FUNCTION desk.fadm_name_head_chain();

-- extend the log: one new head when (and only when) the event log has grown since the last head
CREATE OR REPLACE FUNCTION desk.fadm_name_head_record() RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '20s' SET lock_timeout = '3s' AS $f$
DECLARE n bigint; last_size bigint; lv bytea[]; r bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_name_event.chain'));   -- the same lock the event writer takes: the count and the leaves cannot move while we read them
  SELECT count(*) INTO n FROM desk.fadm_name_event;
  SELECT h.tree_size INTO last_size FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1;
  IF n = 0 THEN RETURN jsonb_build_object('outcome', 'empty', 'new', false); END IF;
  lv := desk.fadm_name_leaves(n); r := desk.merkle_mth(lv, 0, n::integer);
  IF last_size IS NOT NULL AND last_size >= n THEN RETURN jsonb_build_object('outcome', 'unchanged', 'new', false, 'size', last_size, 'root', encode((SELECT h.root FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1), 'hex')); END IF;
  INSERT INTO desk.fadm_name_head (tree_size, root, prev_hash, hash) VALUES (n, r, sha256(''::bytea), sha256(''::bytea));   -- prev_hash and hash are placeholders, the BEFORE INSERT trigger sets both
  RETURN jsonb_build_object('outcome', 'recorded', 'new', true, 'size', n, 'root', encode(r, 'hex'));
END $f$;


-- prove the whole log: every head chain link, every root recomputed from the event hashes, every consecutive pair consistent (RFC 9162 2.1.4); and what the signers said: heads signed, heads verified, a REJECTED receipt is tamper evidence
CREATE OR REPLACE FUNCTION desk.fadm_name_head_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '20s' AS $f$
DECLARE h record; prevhash bytea := sha256(convert_to('anexomail.desk.namehead.genesis.v1', 'UTF8')); lv bytea[]; path bytea[]; n integer := 0; have_prev boolean := false; prev_size bigint; prev_root bytea; sg bigint; vf bigint; rj bigint;
BEGIN
  SELECT count(*) INTO sg FROM desk.fadm_name_head_attest;
  SELECT count(DISTINCT v.attest_id) FILTER (WHERE v.result = 'verified'), count(*) FILTER (WHERE v.result = 'rejected') INTO vf, rj FROM desk.fadm_name_head_verify v;
  FOR h IN SELECT * FROM desk.fadm_name_head ORDER BY id LOOP
    n := n + 1;
    IF h.prev_hash <> prevhash OR h.hash <> desk.fadm_name_head_hash(h.tree_size, h.root, h.prev_hash, h.recorded_at) THEN RETURN jsonb_build_object('ok', false, 'heads', n, 'why', 'head_chain', 'signed', sg, 'verified', vf); END IF;
    lv := desk.fadm_name_leaves(h.tree_size);
    IF cardinality(lv) <> h.tree_size OR desk.merkle_mth(lv, 0, h.tree_size::integer) <> h.root THEN RETURN jsonb_build_object('ok', false, 'heads', n, 'why', 'root', 'signed', sg, 'verified', vf); END IF;
    IF have_prev THEN
      IF h.tree_size <= prev_size THEN RETURN jsonb_build_object('ok', false, 'heads', n, 'why', 'size', 'signed', sg, 'verified', vf); END IF;
      path := desk.merkle_subproof(lv, prev_size::integer, 0, h.tree_size::integer, true);
      IF NOT desk.merkle_verify_consistency(prev_size, h.tree_size, prev_root, h.root, path) THEN RETURN jsonb_build_object('ok', false, 'heads', n, 'why', 'consistency', 'signed', sg, 'verified', vf); END IF;
    END IF;
    have_prev := true; prev_size := h.tree_size; prev_root := h.root; prevhash := h.hash;
  END LOOP;
  IF rj > 0 THEN RETURN jsonb_build_object('ok', false, 'heads', n, 'why', 'signature_rejected', 'signed', sg, 'verified', vf); END IF;
  RETURN jsonb_build_object('ok', true, 'heads', n, 'why', NULL, 'signed', sg, 'verified', vf);
END $f$;

-- 4) THE HYBRID ATTESTATION OF A HEAD (Rule 52: Ed25519 AND ML-DSA-65, both or nothing; the Rust signer signs and verifies, the table keeps the shape and the binding) ---------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_name_head_attest (
  id          bigserial PRIMARY KEY,
  head_id     bigint NOT NULL UNIQUE,
  head_hash   bytea NOT NULL CHECK (length(head_hash) = 32),
  alg         text NOT NULL CHECK (alg = 'id-MLDSA65-Ed25519-SHA512'),
  key_id      text NOT NULL CHECK (key_id ~ '^[A-Za-z0-9_.:-]{8,64}$'),
  ed_sig      bytea NOT NULL CHECK (length(ed_sig) = 64),
  pq_sig      bytea NOT NULL CHECK (length(pq_sig) = 3309),
  attested_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  FOREIGN KEY (head_id, head_hash) REFERENCES desk.fadm_name_head (id, hash)
);
DROP TRIGGER IF EXISTS fadm_name_head_attest_ro ON desk.fadm_name_head_attest;
CREATE TRIGGER fadm_name_head_attest_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_head_attest FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_name_head_attest_tr ON desk.fadm_name_head_attest;
CREATE TRIGGER fadm_name_head_attest_tr BEFORE TRUNCATE ON desk.fadm_name_head_attest FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

CREATE OR REPLACE FUNCTION desk.fadm_name_head_attest_put(p_head bigint, p_key text, p_ed bytea, p_pq bytea) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE hh bytea;
BEGIN
  IF p_head IS NULL OR p_key IS NULL OR p_ed IS NULL OR p_pq IS NULL OR length(p_ed) <> 64 OR length(p_pq) <> 3309 OR p_key !~ '^[A-Za-z0-9_.:-]{8,64}$' THEN RETURN jsonb_build_object('ok', false, 'why', 'bad_input'); END IF;
  SELECT h.hash INTO hh FROM desk.fadm_name_head h WHERE h.id = p_head;
  IF hh IS NULL THEN RETURN jsonb_build_object('ok', false, 'why', 'no_such_head'); END IF;
  INSERT INTO desk.fadm_name_head_attest (head_id, head_hash, alg, key_id, ed_sig, pq_sig) VALUES (p_head, hh, 'id-MLDSA65-Ed25519-SHA512', p_key, p_ed, p_pq) ON CONFLICT (head_id) DO NOTHING;
  RETURN jsonb_build_object('ok', true, 'duplicate', NOT FOUND);
END $f$;

-- the same attestation can be re-checked and its composite key is the binding a receipt must carry
DO $u$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_name_head_attest'::regclass AND conname = 'fadm_name_head_attest_bind') THEN
    ALTER TABLE desk.fadm_name_head_attest ADD CONSTRAINT fadm_name_head_attest_bind UNIQUE (id, head_id, head_hash);
  END IF;
END $u$;

-- 4b) THE VERIFICATION RECEIPT: what an outside verifier (the Rust signer, an outside monitor) says about an attestation. The database does NOT verify ML-DSA (no such code exists in PostgreSQL or pgcrypto); it keeps the receipt, refuses a "verified"
--     that does not carry BOTH halves true, binds the receipt to the attestation and the head hash, and the audit counts verified heads and treats one REJECTED receipt as tamper evidence.
CREATE TABLE IF NOT EXISTS desk.fadm_name_head_verify (
  id          bigserial PRIMARY KEY,
  attest_id   bigint NOT NULL,
  head_id     bigint NOT NULL,
  head_hash   bytea NOT NULL CHECK (length(head_hash) = 32),
  verifier    text NOT NULL CHECK (verifier ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  ed_ok       boolean NOT NULL,
  pq_ok       boolean NOT NULL,
  result      text NOT NULL CHECK (result IN ('verified', 'rejected')),
  verified_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK ((result = 'verified') = (ed_ok AND pq_ok)),
  UNIQUE (attest_id, verifier),
  FOREIGN KEY (attest_id, head_id, head_hash) REFERENCES desk.fadm_name_head_attest (id, head_id, head_hash)
);
DROP TRIGGER IF EXISTS fadm_name_head_verify_ro ON desk.fadm_name_head_verify;
CREATE TRIGGER fadm_name_head_verify_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_head_verify FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_name_head_verify_tr ON desk.fadm_name_head_verify;
CREATE TRIGGER fadm_name_head_verify_tr BEFORE TRUNCATE ON desk.fadm_name_head_verify FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

CREATE OR REPLACE FUNCTION desk.fadm_name_head_verify_put(p_attest bigint, p_verifier text, p_ed_ok boolean, p_pq_ok boolean) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE a record; res text;
BEGIN
  IF p_attest IS NULL OR p_verifier IS NULL OR p_ed_ok IS NULL OR p_pq_ok IS NULL OR p_verifier !~ '^[A-Za-z0-9_.:-]{3,64}$' THEN RETURN jsonb_build_object('ok', false, 'why', 'bad_input'); END IF;
  SELECT t.id, t.head_id, t.head_hash INTO a FROM desk.fadm_name_head_attest t WHERE t.id = p_attest;
  IF NOT FOUND THEN RETURN jsonb_build_object('ok', false, 'why', 'no_such_attestation'); END IF;
  res := CASE WHEN p_ed_ok AND p_pq_ok THEN 'verified' ELSE 'rejected' END;
  INSERT INTO desk.fadm_name_head_verify (attest_id, head_id, head_hash, verifier, ed_ok, pq_ok, result) VALUES (a.id, a.head_id, a.head_hash, p_verifier, p_ed_ok, p_pq_ok, res) ON CONFLICT (attest_id, verifier) DO NOTHING;
  RETURN jsonb_build_object('ok', true, 'duplicate', NOT FOUND, 'result', res);
END $f$;

-- the work list of the Rust signer: heads that still need a hybrid signature, and attestations that still have no receipt (counts and hashes only, no name)
-- ML-DSA-65 (FIPS 204) VERIFICATION INSIDE THE DATABASE, pure PL/pgSQL, no extension (his 9 Dec 2026 01:14 order). Keccak-f[1600] (FIPS 202) on 25 signed 64-bit lanes,
-- SHAKE128 / SHAKE256, the number-theoretic transform over q = 8380417, ExpandA, SampleInBall, UseHint, exactly as FIPS 204 Algorithms 3, 8, 21, 29, 30, 32, 36, 40, 41, 42 say.
CREATE OR REPLACE FUNCTION desk.fadm_keccak_f(s bigint[]) RETURNS bigint[] LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
DECLARE
  rc CONSTANT bigint[] := ARRAY[1,32898,-9223372036854742902,-9223372034707259392,32907,2147483649,-9223372034707259263,-9223372036854743031,138,136,2147516425,2147483658,2147516555,-9223372036854775669,-9223372036854742903,-9223372036854743037,-9223372036854743038,-9223372036854775680,32778,-9223372034707292150,-9223372034707259263,-9223372036854742912,2147483649,-9223372034707259384]::bigint[];
  rot CONSTANT int[] := ARRAY[0,1,62,28,27,36,44,6,55,20,3,10,43,25,39,41,45,15,21,8,18,2,61,56,14];
  dst CONSTANT int[] := ARRAY[1,11,21,6,16,17,2,12,22,7,8,18,3,13,23,24,9,19,4,14,15,25,10,20,5];
  a bigint[] := s; b bigint[] := s; c bigint[] := ARRAY[0,0,0,0,0]::bigint[]; d bigint; v bigint; n int; r int; x int; y int;
BEGIN
  IF s IS NULL OR array_length(s, 1) IS DISTINCT FROM 25 THEN RAISE EXCEPTION 'keccak: the state is 25 lanes'; END IF;
  FOR r IN 1..24 LOOP
    FOR x IN 1..5 LOOP c[x] := a[x] # a[x + 5] # a[x + 10] # a[x + 15] # a[x + 20]; END LOOP;
    FOR x IN 1..5 LOOP
      v := c[x % 5 + 1];
      d := c[(x + 3) % 5 + 1] # ((v << 1) | ((v >> 63) & 1));
      a[x] := a[x] # d; a[x + 5] := a[x + 5] # d; a[x + 10] := a[x + 10] # d; a[x + 15] := a[x + 15] # d; a[x + 20] := a[x + 20] # d;
    END LOOP;
    b[1] := a[1];
    FOR x IN 2..25 LOOP
      v := a[x]; n := rot[x];
      b[dst[x]] := (v << n) | ((v >> (64 - n)) & ((1::bigint << n) - 1));
    END LOOP;
    FOR y IN 0..4 LOOP
      n := 5 * y;
      a[n + 1] := b[n + 1] # ((~ b[n + 2]) & b[n + 3]);
      a[n + 2] := b[n + 2] # ((~ b[n + 3]) & b[n + 4]);
      a[n + 3] := b[n + 3] # ((~ b[n + 4]) & b[n + 5]);
      a[n + 4] := b[n + 4] # ((~ b[n + 5]) & b[n + 1]);
      a[n + 5] := b[n + 5] # ((~ b[n + 1]) & b[n + 2]);
    END LOOP;
    a[1] := a[1] # rc[r];
  END LOOP;
  RETURN a;
END $f$;

-- SHAKE with rate 168 (SHAKE128) or 136 (SHAKE256): absorb the message with the 0x1F .. 0x80 padding, squeeze p_out bytes.
CREATE OR REPLACE FUNCTION desk.fadm_shake(p_rate integer, p_msg bytea, p_out integer) RETURNS bytea LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
DECLARE m bytea; pad int; s bigint[] := array_fill(0::bigint, ARRAY[25]); off int := 0; i int; j int; v bigint; lanes int; o bytea := ''::bytea; blk bytea; t bytea;
BEGIN
  IF p_rate IS NULL OR p_rate NOT IN (136, 168) OR p_msg IS NULL OR p_out IS NULL OR p_out < 1 OR p_out > 65536 THEN RAISE EXCEPTION 'shake: bad input'; END IF;
  lanes := p_rate / 8; pad := p_rate - (length(p_msg) % p_rate);
  IF pad = 1 THEN m := p_msg || '\x9f'::bytea; ELSE m := p_msg || '\x1f'::bytea || decode(repeat('00', pad - 2), 'hex') || '\x80'::bytea; END IF;
  WHILE off < length(m) LOOP
    FOR i IN 0..lanes - 1 LOOP
      v := 0; FOR j IN REVERSE 7..0 LOOP v := (v << 8) | get_byte(m, off + 8 * i + j); END LOOP;
      s[i + 1] := s[i + 1] # v;
    END LOOP;
    s := desk.fadm_keccak_f(s); off := off + p_rate;
  END LOOP;
  LOOP
    blk := decode(repeat('00', p_rate), 'hex');
    FOR i IN 0..lanes - 1 LOOP
      t := int8send(s[i + 1]);
      FOR j IN 0..7 LOOP blk := set_byte(blk, 8 * i + j, get_byte(t, 7 - j)); END LOOP;
    END LOOP;
    o := o || blk;
    EXIT WHEN length(o) >= p_out;
    s := desk.fadm_keccak_f(s);
  END LOOP;
  RETURN substring(o FROM 1 FOR p_out);
END $f$;

-- Forward transform (FIPS 204 Algorithm 41) and inverse (Algorithm 42); p_z is the table zeta[k] = 1753^brv(k) mod q, 1-based.
CREATE OR REPLACE FUNCTION desk.fadm_mldsa_ntt(p_w bigint[], p_z bigint[], p_inverse boolean) RETURNS bigint[] LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
DECLARE q CONSTANT bigint := 8380417; w bigint[] := p_w; m int; len int; st int; j int; z bigint; t bigint;
BEGIN
  IF NOT p_inverse THEN
    m := 0; len := 128;
    WHILE len >= 1 LOOP
      st := 0;
      WHILE st < 256 LOOP
        m := m + 1; z := p_z[m + 1];
        FOR j IN st + 1..st + len LOOP
          t := (z * w[j + len]) % q; w[j + len] := (w[j] - t + q) % q; w[j] := (w[j] + t) % q;
        END LOOP;
        st := st + 2 * len;
      END LOOP;
      len := len / 2;
    END LOOP;
  ELSE
    m := 256; len := 1;
    WHILE len < 256 LOOP
      st := 0;
      WHILE st < 256 LOOP
        m := m - 1; z := q - p_z[m + 1];
        FOR j IN st + 1..st + len LOOP
          t := w[j]; w[j] := (t + w[j + len]) % q; w[j + len] := (z * ((t - w[j + len] + q) % q)) % q;
        END LOOP;
        st := st + 2 * len;
      END LOOP;
      len := len * 2;
    END LOOP;
    FOR j IN 1..256 LOOP w[j] := (8347681 * w[j]) % q; END LOOP;
  END IF;
  RETURN w;
END $f$;

-- ML-DSA.Verify (FIPS 204 Algorithm 3 with Algorithm 8), parameter set ML-DSA-65: public key 1952 bytes, signature 3309 bytes, context at most 255 bytes.
-- Returns true only for a valid signature; any malformed input is false, never an error.
CREATE OR REPLACE FUNCTION desk.fadm_mldsa65_verify(p_pk bytea, p_msg bytea, p_sig bytea, p_ctx bytea) RETURNS boolean LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, desk, pg_temp AS $f$
DECLARE
  q CONSTANT bigint := 8380417; g2 CONSTANT bigint := 523776;   -- 2 * gamma2, gamma2 = (q - 1) / 32
  zt bigint[] := array_fill(0::bigint, ARRAY[256]); pw bigint[] := array_fill(0::bigint, ARRAY[256]);
  rho bytea; ct bytea; tr bytea; mu bytea; buf bytea; w1 bytea := decode(repeat('00', 768), 'hex');
  zh bigint[]; th bigint[]; ch bigint[]; c bigint[]; a bigint[]; acc bigint[]; p bigint[]; h int[] := array_fill(0, ARRAY[1536]);
  i int; j int; k int; r int; s int; b int; sh int; v bigint; e int; n int; pos int; len int; idx int; fst int; lim int; ok boolean; r0 bigint; r1 bigint; hb int; lo int;
BEGIN
  IF p_pk IS NULL OR p_msg IS NULL OR p_sig IS NULL OR p_ctx IS NULL OR length(p_pk) <> 1952 OR length(p_sig) <> 3309 OR length(p_ctx) > 255 THEN RETURN false; END IF;
  -- zeta table
  v := 1; FOR i IN 0..255 LOOP pw[i + 1] := v; v := (v * 1753) % q; END LOOP;
  FOR i IN 0..255 LOOP
    e := 0; FOR j IN 0..7 LOOP e := e | (((i >> j) & 1) << (7 - j)); END LOOP;
    zt[i + 1] := pw[e + 1];
  END LOOP;
  rho := substring(p_pk FROM 1 FOR 32); ct := substring(p_sig FROM 1 FOR 48);
  -- z: 5 polynomials, 20 bits per coefficient, value = gamma1 - packed; infinity norm must be below gamma1 - beta = 524092
  zh := array_fill(0::bigint, ARRAY[1280]);
  FOR i IN 0..4 LOOP
    FOR j IN 0..255 LOOP
      b := 48 + 640 * i + (20 * j) / 8; sh := (20 * j) % 8;
      v := 524288 - (((get_byte(p_sig, b) | (get_byte(p_sig, b + 1) << 8) | (get_byte(p_sig, b + 2) << 16)) >> sh) & 1048575);
      IF v >= 524092 OR v <= -524092 THEN RETURN false; END IF;
      zh[256 * i + j + 1] := (v + q) % q;
    END LOOP;
  END LOOP;
  -- hint (Algorithm 21): omega = 55, k = 6
  idx := 0;
  FOR i IN 0..5 LOOP
    lim := get_byte(p_sig, 3248 + 55 + i);
    IF lim < idx OR lim > 55 THEN RETURN false; END IF;
    fst := idx;
    WHILE idx < lim LOOP
      IF idx > fst AND get_byte(p_sig, 3248 + idx - 1) >= get_byte(p_sig, 3248 + idx) THEN RETURN false; END IF;
      h[256 * i + get_byte(p_sig, 3248 + idx) + 1] := 1; idx := idx + 1;
    END LOOP;
  END LOOP;
  FOR i IN idx..54 LOOP IF get_byte(p_sig, 3248 + i) <> 0 THEN RETURN false; END IF; END LOOP;
  -- c = SampleInBall(c tilde), tau = 49
  len := 272;
  LOOP
    buf := desk.fadm_shake(136, ct, len); c := array_fill(0::bigint, ARRAY[256]); pos := 8; ok := true;
    FOR i IN 207..255 LOOP
      LOOP
        IF pos >= len THEN ok := false; EXIT; END IF;
        j := get_byte(buf, pos); pos := pos + 1;
        EXIT WHEN j <= i;
      END LOOP;
      EXIT WHEN NOT ok;
      n := i - 207;
      c[i + 1] := c[j + 1];
      c[j + 1] := CASE WHEN ((get_byte(buf, n / 8) >> (n % 8)) & 1) = 1 THEN q - 1 ELSE 1 END;
    END LOOP;
    EXIT WHEN ok;
    len := len * 2;
  END LOOP;
  ch := desk.fadm_mldsa_ntt(c, zt, false);
  FOR i IN 0..4 LOOP
    p := desk.fadm_mldsa_ntt(zh[256 * i + 1:256 * i + 256], zt, false);
    FOR j IN 1..256 LOOP zh[256 * i + j] := p[j]; END LOOP;
  END LOOP;
  tr := desk.fadm_shake(136, p_pk, 64);
  mu := desk.fadm_shake(136, tr || '\x00'::bytea || set_byte('\x00'::bytea, 0, length(p_ctx)) || p_ctx || p_msg, 64);
  FOR r IN 0..5 LOOP
    acc := array_fill(0::bigint, ARRAY[256]);
    FOR s IN 0..4 LOOP
      -- A[r][s] = RejNTTPoly(rho || s || r)
      len := 840;
      LOOP
        buf := desk.fadm_shake(168, rho || set_byte('\x00'::bytea, 0, s) || set_byte('\x00'::bytea, 0, r), len);
        a := array_fill(0::bigint, ARRAY[256]); n := 0; pos := 0;
        WHILE n < 256 AND pos + 2 < len LOOP
          v := get_byte(buf, pos) | (get_byte(buf, pos + 1) << 8) | ((get_byte(buf, pos + 2) & 127) << 16); pos := pos + 3;
          IF v < q THEN n := n + 1; a[n] := v; END IF;
        END LOOP;
        EXIT WHEN n = 256;
        len := len * 2;
      END LOOP;
      FOR j IN 1..256 LOOP acc[j] := (acc[j] + a[j] * zh[256 * s + j]) % q; END LOOP;
    END LOOP;
    -- t1 row r: 10 bits per coefficient, times 2^13
    th := array_fill(0::bigint, ARRAY[256]);
    FOR j IN 0..255 LOOP
      b := 32 + 320 * r + (10 * j) / 8; sh := (10 * j) % 8;
      th[j + 1] := ((((get_byte(p_pk, b) | (get_byte(p_pk, b + 1) << 8)) >> sh) & 1023)::bigint << 13);
    END LOOP;
    th := desk.fadm_mldsa_ntt(th, zt, false);
    FOR j IN 1..256 LOOP acc[j] := (acc[j] - (ch[j] * th[j]) % q + q) % q; END LOOP;
    acc := desk.fadm_mldsa_ntt(acc, zt, true);
    -- UseHint (Algorithm 40) and w1Encode: 4 bits per coefficient
    FOR j IN 0..255 LOOP
      v := acc[j + 1]; r0 := v % g2; IF r0 > 261888 THEN r0 := r0 - g2; END IF;
      IF v - r0 = q - 1 THEN r1 := 0; r0 := r0 - 1; ELSE r1 := (v - r0) / g2; END IF;
      IF h[256 * r + j + 1] = 1 THEN IF r0 > 0 THEN r1 := (r1 + 1) % 16; ELSE r1 := (r1 + 15) % 16; END IF; END IF;
      b := 128 * r + j / 2;
      IF j % 2 = 0 THEN w1 := set_byte(w1, b, r1::int); ELSE w1 := set_byte(w1, b, get_byte(w1, b) | (r1::int << 4)); END IF;
    END LOOP;
  END LOOP;
  RETURN desk.fadm_shake(136, mu || w1, 48) = ct;
EXCEPTION WHEN OTHERS THEN RETURN false;
END $f$;

-- The exact text the Rust signer signs for a head (C2SP checkpoint shape plus the head hash), rebuilt here byte for byte.
CREATE OR REPLACE FUNCTION desk.fadm_name_head_base(p_size bigint, p_root bytea, p_hash bytea) RETURNS bytea LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT convert_to('commandcenteros.anexomail.com/names' || chr(10) || p_size::text || chr(10) || translate(encode(p_root, 'base64'), chr(10), '') || chr(10) || encode(p_hash, 'hex') || chr(10), 'UTF8');
$f$;

-- THE DATABASE CHECKS THE POST-QUANTUM HALF ITSELF: it rebuilds the signed text from its own head row, runs its own ML-DSA-65 verifier over the stored signature and writes its OWN receipt
-- (verifier sql-mldsa65.<key id>). The public key is given by the caller but is bound: its SHA-256 must be the pq key id inside the attestation. The Ed25519 half is taken from the Rust receipt
-- (there is no Ed25519 code in SQL), so a head is 'verified' by the database only when Rust proved Ed25519 AND the database proved ML-DSA-65. A false answer here turns the head audit red.
CREATE OR REPLACE FUNCTION desk.fadm_name_head_sql_verify(p_attest bigint, p_pq_pub bytea) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '20s' AS $f$
DECLARE a record; kid text; edok boolean; pqok boolean; ver text; res text;
BEGIN
  IF p_attest IS NULL OR p_pq_pub IS NULL OR length(p_pq_pub) <> 1952 THEN RETURN jsonb_build_object('ok', false, 'why', 'bad_input'); END IF;
  SELECT t.id, t.head_id, t.head_hash, t.key_id, t.pq_sig, h.tree_size, h.root INTO a FROM desk.fadm_name_head_attest t JOIN desk.fadm_name_head h ON h.id = t.head_id AND h.hash = t.head_hash WHERE t.id = p_attest;
  IF NOT FOUND THEN RETURN jsonb_build_object('ok', false, 'why', 'no_such_attestation'); END IF;
  kid := substr(encode(sha256(p_pq_pub), 'hex'), 1, 16);
  IF right(a.key_id, 20) <> '.pq:' || kid THEN RETURN jsonb_build_object('ok', false, 'why', 'key_mismatch'); END IF;
  SELECT v.ed_ok INTO edok FROM desk.fadm_name_head_verify v WHERE v.attest_id = a.id AND v.verifier LIKE 'desk-rust.%' ORDER BY v.id LIMIT 1;
  IF NOT FOUND THEN RETURN jsonb_build_object('ok', false, 'why', 'no_ed25519_receipt'); END IF;
  pqok := desk.fadm_mldsa65_verify(p_pq_pub, desk.fadm_name_head_base(a.tree_size, a.root, a.head_hash), a.pq_sig, convert_to('anexo-desk-namelog-v1', 'UTF8'));
  ver := 'sql-mldsa65.' || kid; res := CASE WHEN edok AND pqok THEN 'verified' ELSE 'rejected' END;
  INSERT INTO desk.fadm_name_head_verify (attest_id, head_id, head_hash, verifier, ed_ok, pq_ok, result) VALUES (a.id, a.head_id, a.head_hash, ver, edok, pqok, res) ON CONFLICT (attest_id, verifier) DO NOTHING;
  RETURN jsonb_build_object('ok', true, 'duplicate', NOT FOUND, 'pq_ok', pqok, 'result', res, 'verifier', ver);
END $f$;

-- The attestations of one key that Rust has receipted and the database has not yet checked itself (newest first, a short list).
CREATE OR REPLACE FUNCTION desk.fadm_name_head_sql_pending(p_key text) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
  SELECT COALESCE((SELECT jsonb_agg(q.id ORDER BY q.id DESC) FROM (SELECT a.id FROM desk.fadm_name_head_attest a WHERE a.key_id = p_key
      AND EXISTS (SELECT 1 FROM desk.fadm_name_head_verify v WHERE v.attest_id = a.id AND v.verifier LIKE 'desk-rust.%')
      AND NOT EXISTS (SELECT 1 FROM desk.fadm_name_head_verify v WHERE v.attest_id = a.id AND v.verifier LIKE 'sql-mldsa65.%') ORDER BY a.id DESC LIMIT 10) q), '[]'::jsonb);
$f$;

CREATE OR REPLACE FUNCTION desk.fadm_name_head_pending() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
  SELECT jsonb_build_object(
    'to_sign', (SELECT coalesce(jsonb_agg(jsonb_build_object('id', q.id, 'size', q.tree_size, 'root', encode(q.root, 'hex'), 'hash', encode(q.hash, 'hex')) ORDER BY q.id), '[]'::jsonb)
                  FROM (SELECT h.id, h.tree_size, h.root, h.hash FROM desk.fadm_name_head h WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_name_head_attest a WHERE a.head_id = h.id) ORDER BY h.id LIMIT 20) q),
    'to_verify', (SELECT coalesce(jsonb_agg(jsonb_build_object('attest', q.id, 'head', q.head_id, 'size', q.tree_size, 'root', encode(q.root, 'hex'), 'hash', encode(q.head_hash, 'hex'), 'key', q.key_id, 'ed', encode(q.ed_sig, 'hex'), 'pq', encode(q.pq_sig, 'hex')) ORDER BY q.id), '[]'::jsonb)
                  FROM (SELECT a.id, a.head_id, a.head_hash, a.key_id, a.ed_sig, a.pq_sig, h.tree_size, h.root FROM desk.fadm_name_head_attest a JOIN desk.fadm_name_head h ON h.id = a.head_id AND h.hash = a.head_hash WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_name_head_verify v WHERE v.attest_id = a.id) ORDER BY a.id DESC LIMIT 10) q))   -- newest first: the verifier carries size and root, so it can rebuild the exact text that was signed, and an attestation of a key it does not hold can never keep the newest ones out of its list
$f$;

-- 5) THE PICTURE LIST (the door the Hub already calls) ----------------------------------------------------------------------------------------------------------------------------------------------------
ALTER TABLE desk.fadm_photo ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_photo FORCE ROW LEVEL SECURITY;   -- AD74 rule, asserted again so a later change can not loosen it unseen

-- the internal list: who has a current picture, the name, and whether the name is UNIQUE BY SKELETON among the active staff (a lookalike is not unique); one RFC 9162 leaf per person
CREATE OR REPLACE FUNCTION desk.fadm_photo_list_rows() RETURNS TABLE (owner_id uuid, person_name text, version integer, sha text, sk text, uq boolean, leaf bytea) LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
  WITH act AS (SELECT o.id, o.display_name AS nm, desk.fadm_name_skeleton(o.display_name) AS sk FROM desk.fadm_owner o WHERE o.active),
       cnt AS (SELECT a.sk, count(*) AS n FROM act a GROUP BY a.sk),
       pic AS (SELECT a.id, a.nm, a.sk, c.version, c.small_sha FROM act a CROSS JOIN LATERAL (SELECT p.version, p.kind, p.small_sha FROM desk.fadm_photo p WHERE p.owner_id = a.id ORDER BY p.version DESC LIMIT 1) c WHERE c.kind = 'set')
  SELECT p.id, p.nm, p.version, encode(p.small_sha, 'hex'), p.sk, (p.sk <> '' AND k.n = 1),
         convert_to('anexomail.desk.photolist.v1' || chr(31) || p.id::text || chr(31) || p.version::text || chr(31) || encode(p.small_sha, 'hex') || chr(31) || p.sk || chr(31) || (p.sk <> '' AND k.n = 1)::text, 'UTF8')
    FROM pic p JOIN cnt k ON k.sk = p.sk ORDER BY p.id
$f$;

-- who has a photo, which version, under which name, whether that name is unique, the Merkle root of the whole list, the newest log head (no picture bytes, no email)
CREATE OR REPLACE FUNCTION desk.fadm_photo_meta(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE ppl jsonb; lv bytea[]; n integer; lg jsonb;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object('owner', r.owner_id, 'version', r.version, 'sha256', r.sha, 'name', r.person_name, 'unique', r.uq) ORDER BY r.owner_id), '[]'::jsonb),
         coalesce(array_agg(r.leaf ORDER BY r.owner_id), ARRAY[]::bytea[])
    INTO ppl, lv FROM desk.fadm_photo_list_rows() r;
  n := coalesce(cardinality(lv), 0);
  SELECT jsonb_build_object('size', h.tree_size, 'root', encode(h.root, 'hex')) INTO lg FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1;
  RETURN jsonb_build_object('people', ppl, 'size', n, 'root', encode(desk.merkle_mth(lv, 0, n), 'hex'), 'log', lg);
END $f$;

-- the RFC 9162 inclusion proof of one person in that list (for the kernel and for an outside monitor; closed to the app role until a Rust door asks for it)
CREATE OR REPLACE FUNCTION desk.fadm_photo_list_inclusion(p_actor uuid, p_owner uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE lv bytea[]; ow uuid[]; n integer; i integer; path bytea[]; x bytea; arr jsonb := '[]'::jsonb;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  SELECT coalesce(array_agg(r.leaf ORDER BY r.owner_id), ARRAY[]::bytea[]), coalesce(array_agg(r.owner_id ORDER BY r.owner_id), ARRAY[]::uuid[]) INTO lv, ow FROM desk.fadm_photo_list_rows() r;
  n := coalesce(cardinality(lv), 0);
  i := array_position(ow, p_owner);
  IF p_owner IS NULL OR i IS NULL THEN RETURN jsonb_build_object('outcome', 'not_listed'); END IF;
  path := desk.merkle_path(lv, i - 1, 0, n);
  FOREACH x IN ARRAY path LOOP arr := arr || to_jsonb(encode(x, 'hex')); END LOOP;
  RETURN jsonb_build_object('outcome', 'ok', 'index', i - 1, 'size', n, 'root', encode(desk.merkle_mth(lv, 0, n), 'hex'), 'leaf', encode(lv[i], 'hex'), 'path', arr);
END $f$;

-- 6) THE SELF-AUDIT OF THE NAME BRIDGE (closed outcome words, one ledger line per CHANGE, counts only) --------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_photo_names_classify(p_exact integer, p_look integer, p_invisible integer, p_log_ok boolean, p_head_ok boolean) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT CASE WHEN p_log_ok IS NOT TRUE THEN 'log_broken' WHEN p_head_ok IS NOT TRUE THEN 'head_broken' WHEN coalesce(p_exact, 0) > 0 THEN 'name_clash'
              WHEN coalesce(p_look, 0) > 0 THEN 'lookalike_clash' WHEN coalesce(p_invisible, 0) > 0 THEN 'invisible_name' ELSE 'all_clear' END
$f$;

CREATE OR REPLACE FUNCTION desk.fadm_photo_names_audit() RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '25s' SET lock_timeout = '3s' AS $f$
DECLARE log_ok boolean; head_ok boolean; hd jsonb; ex integer; lk integer; iv integer; wp integer; hid integer; oc text; last_oc text; names jsonb; ev bigint; lg jsonb; logged boolean := false;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_photo_names_audit'));   -- two auditors at once write one line, not two
  log_ok := desk.fadm_name_event_verify() AND desk.fadm_name_confusable_verify() AND desk.fadm_name_period_verify();   -- the history chain, the frozen confusables table and the periods
  IF log_ok THEN PERFORM desk.fadm_name_head_record(); END IF;              -- every audit extends the transparency log when the history grew
  hd := desk.fadm_name_head_audit(); head_ok := (hd ->> 'ok')::boolean;
  WITH act AS (SELECT o.id, lower(btrim(o.display_name)) AS raw, desk.fadm_name_skeleton(o.display_name) AS sk FROM desk.fadm_owner o WHERE o.active),
       grp AS (SELECT a.sk, count(*) AS n, count(DISTINCT a.raw) AS raws FROM act a GROUP BY a.sk),
       pic AS (SELECT a.id, a.sk FROM act a WHERE EXISTS (SELECT 1 FROM desk.fadm_photo p WHERE p.owner_id = a.id AND p.version = (SELECT max(p2.version) FROM desk.fadm_photo p2 WHERE p2.owner_id = a.id) AND p.kind = 'set')),
       cls AS (SELECT p.id, p.sk, g.n, g.raws FROM pic p JOIN grp g ON g.sk = p.sk)
  SELECT count(*) FILTER (WHERE c.sk <> '' AND c.n > 1 AND c.raws = 1), count(*) FILTER (WHERE c.sk <> '' AND c.n > 1 AND c.raws > 1), count(*) FILTER (WHERE c.sk = ''), count(*),
         count(*) FILTER (WHERE c.sk = '' OR c.n > 1), coalesce(jsonb_agg(DISTINCT c.sk ORDER BY c.sk) FILTER (WHERE c.sk <> '' AND c.n > 1), '[]'::jsonb)
    INTO ex, lk, iv, wp, hid, names FROM cls c;
  oc := desk.fadm_photo_names_classify(ex, lk, iv, log_ok, head_ok);
  SELECT l.detail ->> 'outcome' INTO last_oc FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken') ORDER BY l.seq DESC LIMIT 1;
  SELECT count(*) INTO ev FROM desk.fadm_name_event;
  SELECT jsonb_build_object('size', h.tree_size, 'root', encode(h.root, 'hex')) INTO lg FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1;
  IF last_oc IS DISTINCT FROM oc THEN
    PERFORM desk.fadm_audit(NULL, CASE WHEN oc IN ('log_broken', 'head_broken') THEN 'photo.names_log_broken' ELSE 'photo.names_audit' END,
      jsonb_build_object('outcome', oc, 'with_photo', wp, 'hidden_by_name', hid, 'exact_hidden', ex, 'lookalike_hidden', lk, 'invisible_hidden', iv, 'log_events', ev, 'head_size', lg -> 'size'));
    logged := true;
  END IF;
  RETURN jsonb_build_object('outcome', oc, 'with_photo', wp, 'hidden_by_name', hid, 'exact_hidden', ex, 'lookalike_hidden', lk, 'invisible_hidden', iv, 'clashing_names', names, 'log_events', ev, 'head', lg, 'heads_signed', hd -> 'signed', 'heads_verified', hd -> 'verified', 'logged', logged);
END $f$;

COMMENT ON TABLE desk.fadm_name_event IS 'AD75: bitemporal, append-only, hash-chained history of every name and activity state of every staff member (valid time + server-set recorded time).';
COMMENT ON TABLE desk.fadm_name_head IS 'AD75: RFC 9162 signed-tree-head records over the name event hashes (size only grows, root recomputed by the table, chained).';
COMMENT ON TABLE desk.fadm_name_head_attest IS 'AD75: hybrid attestation of a head, Ed25519 (64 bytes) AND ML-DSA-65 (3309 bytes), id-MLDSA65-Ed25519-SHA512, bound to the head hash; the Rust signer verifies, the table keeps shape and binding.';
COMMENT ON FUNCTION desk.fadm_photo_meta(uuid) IS 'AD75: picture list with name, unique-by-skeleton flag, RFC 9162 root of the list and the newest name-log head.';
COMMENT ON FUNCTION desk.fadm_photo_names_audit() IS 'AD75: self-audit of the name-to-picture bridge: closed outcome word, counts only, one ledger line per change (installer and CHECK only).';
COMMENT ON FUNCTION desk.fadm_name_as_of(text, timestamptz, timestamptz) IS 'AD75: who held this name at a past valid time, as known at a past recorded time (one, none, ambiguous).';

-- 7) PRIVILEGES (the app role keeps exactly SEVEN doors: the AD74 picture list, the inclusion proof, the as-of answer, the self-audit and the three doors of the Rust signer; nothing else is open to it or to PUBLIC) ----------------------------------------------
ALTER TABLE desk.fadm_name_event ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_event FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_name_head ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_head FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_name_head_attest ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_head_attest FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_name_head_verify ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_head_verify FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_name_confusable ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_confusable FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_name_confusable_set ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_confusable_set FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_name_period ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_period FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_name_event, desk.fadm_name_head, desk.fadm_name_head_attest, desk.fadm_name_head_verify, desk.fadm_name_confusable, desk.fadm_name_confusable_set, desk.fadm_name_period FROM PUBLIC;
REVOKE ALL ON desk.fadm_name_event, desk.fadm_name_head, desk.fadm_name_head_attest, desk.fadm_name_head_verify, desk.fadm_name_confusable, desk.fadm_name_confusable_set, desk.fadm_name_period FROM desk_app;
REVOKE ALL ON SEQUENCE desk.fadm_name_event_id_seq, desk.fadm_name_head_id_seq, desk.fadm_name_head_attest_id_seq, desk.fadm_name_head_verify_id_seq, desk.fadm_name_period_id_seq FROM PUBLIC;
REVOKE ALL ON SEQUENCE desk.fadm_name_event_id_seq, desk.fadm_name_head_id_seq, desk.fadm_name_head_attest_id_seq, desk.fadm_name_head_verify_id_seq, desk.fadm_name_period_id_seq FROM desk_app;
REVOKE ALL ON FUNCTION desk.fadm_name_confusable_from(), desk.fadm_name_confusable_to(), desk.fadm_name_skeleton(text), desk.fadm_name_event_hash(uuid, text, text, text, boolean, timestamptz, timestamptz, bytea),
  desk.fadm_name_event_chain(), desk.fadm_name_event_verify(), desk.fadm_name_event_from_owner(), desk.fadm_name_as_of(text, timestamptz, timestamptz),
  desk.fadm_name_as_of_log(text, timestamptz, timestamptz), desk.fadm_name_leaves(bigint), desk.fadm_name_head_hash(bigint, bytea, bytea, timestamptz), desk.fadm_name_head_chain(),
  desk.fadm_name_head_record(), desk.fadm_name_head_audit(), desk.fadm_name_head_attest_put(bigint, text, bytea, bytea), desk.fadm_name_head_verify_put(bigint, text, boolean, boolean),
  desk.fadm_name_head_pending(), desk.fadm_name_confusable_fingerprint(), desk.fadm_name_confusable_verify(), desk.fadm_name_confusable_load(text, text, text, text, text),
  desk.fadm_name_period_guard(), desk.fadm_name_period_nooverlap(), desk.fadm_name_period_apply(bigint), desk.fadm_name_period_from_event(),
  desk.fadm_name_period_verify(), desk.fadm_photo_list_rows(), desk.fadm_photo_list_inclusion(uuid, uuid), desk.fadm_photo_names_asof(uuid, text, timestamptz, timestamptz),
  desk.fadm_photo_names_classify(integer, integer, integer, boolean, boolean), desk.fadm_photo_names_audit(), desk.fadm_photo_meta(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_name_confusable_from(), desk.fadm_name_confusable_to(), desk.fadm_name_skeleton(text), desk.fadm_name_event_hash(uuid, text, text, text, boolean, timestamptz, timestamptz, bytea),
  desk.fadm_name_event_chain(), desk.fadm_name_event_verify(), desk.fadm_name_event_from_owner(), desk.fadm_name_as_of(text, timestamptz, timestamptz),
  desk.fadm_name_as_of_log(text, timestamptz, timestamptz), desk.fadm_name_leaves(bigint), desk.fadm_name_head_hash(bigint, bytea, bytea, timestamptz), desk.fadm_name_head_chain(),
  desk.fadm_name_head_record(), desk.fadm_name_head_audit(), desk.fadm_name_head_attest_put(bigint, text, bytea, bytea), desk.fadm_name_head_verify_put(bigint, text, boolean, boolean),
  desk.fadm_name_head_pending(), desk.fadm_name_confusable_fingerprint(), desk.fadm_name_confusable_verify(), desk.fadm_name_confusable_load(text, text, text, text, text),
  desk.fadm_name_period_guard(), desk.fadm_name_period_nooverlap(), desk.fadm_name_period_apply(bigint), desk.fadm_name_period_from_event(),
  desk.fadm_name_period_verify(), desk.fadm_photo_list_rows(), desk.fadm_photo_list_inclusion(uuid, uuid), desk.fadm_photo_names_asof(uuid, text, timestamptz, timestamptz),
  desk.fadm_photo_names_classify(integer, integer, integer, boolean, boolean), desk.fadm_photo_names_audit(), desk.fadm_photo_meta(uuid) FROM desk_app;
REVOKE ALL ON FUNCTION desk.fadm_keccak_f(bigint[]), desk.fadm_shake(integer, bytea, integer), desk.fadm_mldsa_ntt(bigint[], bigint[], boolean), desk.fadm_mldsa65_verify(bytea, bytea, bytea, bytea), desk.fadm_name_head_base(bigint, bytea, bytea), desk.fadm_name_head_sql_verify(bigint, bytea), desk.fadm_name_head_sql_pending(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_keccak_f(bigint[]), desk.fadm_shake(integer, bytea, integer), desk.fadm_mldsa_ntt(bigint[], bigint[], boolean), desk.fadm_mldsa65_verify(bytea, bytea, bytea, bytea), desk.fadm_name_head_base(bigint, bytea, bytea), desk.fadm_name_head_sql_verify(bigint, bytea), desk.fadm_name_head_sql_pending(text) FROM desk_app;
GRANT EXECUTE ON FUNCTION desk.fadm_name_head_sql_verify(bigint, bytea), desk.fadm_name_head_sql_pending(text) TO desk_app;
GRANT EXECUTE ON FUNCTION desk.fadm_photo_meta(uuid), desk.fadm_photo_list_inclusion(uuid, uuid), desk.fadm_photo_names_asof(uuid, text, timestamptz, timestamptz),
  desk.fadm_photo_names_audit(), desk.fadm_name_head_pending(), desk.fadm_name_head_attest_put(bigint, text, bytea, bytea),
  desk.fadm_name_head_verify_put(bigint, text, boolean, boolean) TO desk_app;

-- 8) INSTALL: back-fill the history of the people who exist now (once), extend the log, write the first audit line ----------------------------------------------------------------------------------------
INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from)
  SELECT o.id, CASE WHEN o.active THEN 'seen' ELSE 'deactivated' END, o.display_name, desk.fadm_name_skeleton(o.display_name), o.active, least(o.created_at, clock_timestamp())
    FROM desk.fadm_owner o WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_name_event e WHERE e.owner_id = o.id) ORDER BY o.created_at, o.id;
DO $bf$ DECLARE ev bigint; BEGIN
  FOR ev IN SELECT v.id FROM desk.fadm_name_event v WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_name_period p WHERE p.event_id = v.id) ORDER BY v.id LOOP PERFORM desk.fadm_name_period_apply(ev); END LOOP;   -- the periods of the history that already exists, in order, once
END $bf$;
SELECT desk.fadm_photo_names_audit();

-- SELFTEST (rolled back; P0BFB = success) -------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad75_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD75 selftest: %', msg; END IF; END $f$;
CREATE FUNCTION pg_temp.ad75_person(r jsonb, o uuid) RETURNS jsonb LANGUAGE sql AS $f$ SELECT e FROM jsonb_array_elements(r -> 'people') e WHERE e ->> 'owner' = o::text $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); a uuid; b uuid; c uuid; d uuid; e uuid; f uuid; g uuid; h uuid; k uuid; r jsonb; x jsonb; aud jsonb; big bytea; small bytea; small2 bytea; big2 bytea;
  t1 timestamptz; t2 timestamptz; nm_a text; nm_b text; nm_g text; nm_h text; nm_k text; lv bytea[]; sz bigint; ev1 bigint; idx bigint; pth bytea[]; rt bytea; hd1 jsonb; hd2 jsonb; n0 bigint; n1 bigint; n2 bigint; n3 bigint; cnt integer; head_id bigint; rows_n bigint; lastdetail jsonb; spare bigint; spare2 bigint; pend jsonb; at_id bigint; pcount integer; prevlo timestamptz;
BEGIN
  nm_a := 'Zed Same ' || sfx; nm_b := 'Ayesha Only ' || sfx; nm_g := 'Anaya Lookalike ' || sfx; nm_h := U&'\0410naya Lookalike ' || sfx; nm_k := 'Kamran Unique ' || sfx;
  -- 1..11 the skeleton (UTS #39)
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'\0410yesha'), 'a Cyrillic A and a Latin A have one skeleton');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'\FF21yesha') AND desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'\+01D400yesha'), 'fullwidth and mathematical bold letters fold to the plain letter (NFKC)');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'Ayes\200Bha') AND desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'Ayes\202Eha'), 'zero-width and bidi control characters are dropped (Default_Ignorable)');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ian') = desk.fadm_name_skeleton('lan') AND desk.fadm_name_skeleton('B0b') = desk.fadm_name_skeleton('Bob'), 'capital I = l and 0 = o as in UTS #39');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha  Only') = desk.fadm_name_skeleton(' ayesha only '), 'case, end spaces and double spaces do not make a different name');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha') <> desk.fadm_name_skeleton('Aysha') AND desk.fadm_name_skeleton('Jose') <> desk.fadm_name_skeleton('Jos' || U&'\00E9'), 'different names and accents stay different (UTS keeps marks)');
  PERFORM pg_temp.ad75_ok(length(desk.fadm_name_confusable_from()) = length(desk.fadm_name_confusable_to()) AND length(desk.fadm_name_confusable_from()) = 56, 'the lookalike map is aligned (translate would silently delete a character without a partner)');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton(NULL) IS NULL AND desk.fadm_name_skeleton(U&'\200B\200B') = '', 'NULL stays NULL and an all-invisible name has an empty skeleton');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton(desk.fadm_name_skeleton('Zo' || U&'\00EB' || ' ' || U&'\0410yesha  \200B')) = desk.fadm_name_skeleton('Zo' || U&'\00EB' || ' ' || U&'\0410yesha  \200B'), 'the skeleton of a skeleton is the same skeleton');

  -- 8b the FULL UTS #39 table (Unicode 18.0.0): loaded once, frozen, fingerprinted, and the skeleton reads it
  PERFORM pg_temp.ad75_ok((SELECT count(*) FROM desk.fadm_name_confusable) = 6712 AND (SELECT s.entries FROM desk.fadm_name_confusable_set s) = 6712 AND (SELECT s.unicode_version FROM desk.fadm_name_confusable_set s) = '18.0.0' AND desk.fadm_name_confusable_verify() AND desk.fadm_name_confusable_fingerprint() = '41c6c3e7b90e06ab12a33f1a608294cdf134b50c132b23fdac0df2c9aad1c360', 'the whole UTS #39 MA table is loaded (6712 entries, Unicode 18.0.0) and its fingerprint recomputes');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('modern') = desk.fadm_name_skeleton('rnodern') AND desk.fadm_name_skeleton('m') = 'rn', 'm and rn are one skeleton (an entry the old 52-letter map did not have)');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'\13AAyesha') AND desk.fadm_name_skeleton('Sam') = desk.fadm_name_skeleton(U&'\0455am') AND desk.fadm_name_skeleton('Noor') = desk.fadm_name_skeleton(U&'N\0585\0585r') AND desk.fadm_name_skeleton('Ilyas') = desk.fadm_name_skeleton(U&'\2160lyas'), 'Cherokee, Cyrillic, Armenian and Roman numeral lookalikes are caught by the full table');
  PERFORM pg_temp.ad75_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_name_confusable c WHERE desk.fadm_name_skeleton(desk.fadm_name_skeleton(chr(c.cp))) IS DISTINCT FROM desk.fadm_name_skeleton(chr(c.cp))), 'the skeleton of a skeleton is the same skeleton for EVERY character of the table');
  BEGIN PERFORM desk.fadm_name_confusable_load('65>66', 'abcd', '1.0.0', '2026-01-01', 'https://example.test/x'); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: confusables data with a wrong fingerprint was accepted'; END IF; END;
  BEGIN PERFORM desk.fadm_name_confusable_load('65>66', encode(sha256(convert_to('65>66', 'UTF8')), 'hex'), '1.0.0', '2026-01-01', 'https://example.test/x'); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a second, different confusables table was accepted (the table must be frozen)'; ELSIF SQLSTATE <> '42501' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN UPDATE desk.fadm_name_confusable SET proto = 'x'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a confusables entry was changed (FROZEN broken)'; END IF; END;
  BEGIN DELETE FROM desk.fadm_name_confusable; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a confusables entry was deleted (FROZEN broken)'; END IF; END;
  BEGIN TRUNCATE desk.fadm_name_confusable; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: the confusables table was truncated (FROZEN broken)'; END IF; END;
  BEGIN UPDATE desk.fadm_name_confusable_set SET entries = 1; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: the confusables fingerprint row was changed (FROZEN broken)'; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_confusable (cp, proto_cps, proto) VALUES (55300, ARRAY[97], 'a'); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a surrogate code point was accepted as a key'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_confusable (cp, proto_cps, proto) VALUES (1114111, ARRAY[97, 98], 'a'); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a prototype whose text does not match its code points was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  -- people and pictures
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a75-' || sfx || '@selftest.invalid', nm_a, 'agent', NULL, true, 'active', true) RETURNING id INTO a;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('b75-' || sfx || '@selftest.invalid', nm_b, 'agent', NULL, true, 'active', true) RETURNING id INTO b;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('c75-' || sfx || '@selftest.invalid', ' zed same ' || sfx || ' ', 'agent', NULL, true, 'active', true) RETURNING id INTO c;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('d75-' || sfx || '@selftest.invalid', 'Viewer ' || sfx, 'agent', NULL, true, 'active', true) RETURNING id INTO d;
  t1 := clock_timestamp();
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('e75-' || sfx || '@selftest.invalid', 'Lifecycle ' || sfx, 'agent', NULL, true, 'active', true) RETURNING id INTO e;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('f75-' || sfx || '@selftest.invalid', 'Ayesha  Only ' || sfx, 'agent', NULL, true, 'active', true) RETURNING id INTO f;   -- a double space inside: looks the same
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('g75-' || sfx || '@selftest.invalid', nm_g, 'agent', NULL, true, 'active', true) RETURNING id INTO g;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('h75-' || sfx || '@selftest.invalid', nm_h, 'agent', NULL, true, 'active', true) RETURNING id INTO h;   -- Cyrillic A: the impersonation
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('k75-' || sfx || '@selftest.invalid', nm_k, 'agent', NULL, true, 'active', true) RETURNING id INTO k;
  big := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('ab', 400), 'hex');
  small := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('ef', 200), 'hex');
  PERFORM desk.fadm_photo_put(a, 'req75-aaaaaaaaaaaa' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(b, 'req75-bbbbbbbbbbbb' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(c, 'req75-cccccccccccc' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(g, 'req75-gggggggggggg' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(h, 'req75-hhhhhhhhhhhh' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(k, 'req75-kkkkkkkkkkkk' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  -- 12..19 the history writes itself and is bitemporal
  PERFORM pg_temp.ad75_ok((SELECT count(*) FROM desk.fadm_name_event ev WHERE ev.owner_id IN (a, b, c, d, f, g, h, k) AND ev.kind = 'seen') = 8, 'every new person got exactly one seen event from the owner trigger');
  UPDATE desk.fadm_owner SET status = 'suspended' WHERE id = e; UPDATE desk.fadm_owner SET status = 'active' WHERE id = e;
  PERFORM pg_temp.ad75_ok((SELECT array_agg(ev.kind ORDER BY ev.id) FROM desk.fadm_name_event ev WHERE ev.owner_id = e) = ARRAY['seen', 'deactivated', 'reactivated'], 'suspend and come back = deactivated then reactivated');
  UPDATE desk.fadm_owner SET passkey_required = passkey_required WHERE id = e;
  PERFORM pg_temp.ad75_ok((SELECT count(*) FROM desk.fadm_name_event ev WHERE ev.owner_id = e) = 3, 'a change that is not a name or activity change adds no event');
  t1 := clock_timestamp();
  UPDATE desk.fadm_owner SET display_name = 'Viewer Two ' || sfx WHERE id = d;
  t2 := clock_timestamp();
  PERFORM pg_temp.ad75_ok((SELECT ev.kind || '/' || ev.name FROM desk.fadm_name_event ev WHERE ev.owner_id = d ORDER BY ev.id DESC LIMIT 1) = 'renamed/Viewer Two ' || sfx, 'a rename is recorded with the new name');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_as_of('Viewer ' || sfx, t1) = jsonb_build_object('outcome', 'one', 'owner', d) AND desk.fadm_name_as_of('Viewer ' || sfx, t2) = jsonb_build_object('outcome', 'none'), 'AS OF the valid time: the old name belonged to him before the rename and to nobody after it');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_as_of('Viewer Two ' || sfx, t2) = jsonb_build_object('outcome', 'one', 'owner', d) AND desk.fadm_name_as_of('Viewer Two ' || sfx, t1) = jsonb_build_object('outcome', 'none'), 'the new name belongs to him only from the rename on');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_as_of('Viewer Two ' || sfx, t2, t1) = jsonb_build_object('outcome', 'none') AND desk.fadm_name_as_of('Viewer Two ' || sfx, t2) = jsonb_build_object('outcome', 'one', 'owner', d), 'the second time axis: as the database KNEW it at t1 the rename did not exist yet');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_as_of(nm_a, clock_timestamp()) = jsonb_build_object('outcome', 'ambiguous') AND desk.fadm_name_as_of(nm_h, clock_timestamp()) = jsonb_build_object('outcome', 'ambiguous') AND desk.fadm_name_as_of('Nobody ' || sfx, clock_timestamp()) = jsonb_build_object('outcome', 'none') AND desk.fadm_name_as_of(NULL, clock_timestamp()) = jsonb_build_object('outcome', 'bad_input'), 'twins and lookalikes are ambiguous (never a guess), unknown is none, bad input is bad_input');

  PERFORM pg_temp.ad75_ok(desk.fadm_name_as_of('Viewer ' || sfx, t1) = desk.fadm_name_as_of_log('Viewer ' || sfx, t1, clock_timestamp()) AND desk.fadm_name_as_of('Viewer Two ' || sfx, t2) = desk.fadm_name_as_of_log('Viewer Two ' || sfx, t2, clock_timestamp()) AND desk.fadm_name_as_of('Viewer Two ' || sfx, t1) = desk.fadm_name_as_of_log('Viewer Two ' || sfx, t1, clock_timestamp()) AND desk.fadm_name_as_of(nm_g, clock_timestamp()) = desk.fadm_name_as_of_log(nm_g, clock_timestamp(), clock_timestamp()) AND desk.fadm_name_as_of(nm_k, clock_timestamp()) = desk.fadm_name_as_of_log(nm_k, clock_timestamp(), clock_timestamp()), 'the period table and the event log give the same AS OF answer');
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_names_asof(d, 'Viewer ' || sfx, t1) = jsonb_build_object('outcome', 'one', 'owner', d) AND desk.fadm_photo_names_asof(gen_random_uuid(), 'Viewer ' || sfx, t1) IS NULL AND desk.fadm_photo_names_asof(NULL, 'x', t1) IS NULL, 'the door for the Rust server answers an active staff member and nobody else');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_event_verify(), 'the name event chain recomputes');
  -- 20..27 refusals: append-only, FOREIGN KEY, CHECK
  BEGIN UPDATE desk.fadm_name_event SET name = 'x'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a name event was changed (APPEND-ONLY broken)'; END IF; END;
  BEGIN DELETE FROM desk.fadm_name_event; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a name event was deleted (APPEND-ONLY broken)'; END IF; END;
  BEGIN TRUNCATE desk.fadm_name_event; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: the name event log was truncated (APPEND-ONLY broken)'; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (gen_random_uuid(), 'seen', 'Ghost', 'ghost', true, clock_timestamp()); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: an event for a person who does not exist was accepted (FOREIGN KEY broken)'; ELSIF SQLSTATE <> '23503' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (a, 'bogus', 'x', 'x', true, clock_timestamp()); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a kind outside the closed list was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (a, 'seen', 'x', 'x', false, clock_timestamp()); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a seen event that is not active was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (a, 'renamed', 'x', 'x', true, clock_timestamp() + interval '1 day'); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a fact valid in the future of its own recording was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  PERFORM pg_temp.ad75_ok((SELECT bool_and(c2.relforcerowsecurity AND c2.relrowsecurity) FROM pg_class c2 WHERE c2.oid = ANY (ARRAY['desk.fadm_name_event'::regclass, 'desk.fadm_name_head'::regclass, 'desk.fadm_name_head_attest'::regclass, 'desk.fadm_photo'::regclass])), 'FORCE ROW LEVEL SECURITY is set on the three new tables and still on the photo table');
  -- 28..36 the transparency log
  hd1 := desk.fadm_name_head_record();
  SELECT count(*) INTO sz FROM desk.fadm_name_event;
  PERFORM pg_temp.ad75_ok((hd1 ->> 'size')::bigint = sz AND (hd1 ->> 'root') = encode(desk.merkle_mth(desk.fadm_name_leaves(sz), 0, sz::integer), 'hex'), 'a head covers the whole log and its root is the RFC 9162 tree hash of the event hashes');
  SELECT ev.id INTO ev1 FROM desk.fadm_name_event ev WHERE ev.owner_id = k AND ev.kind = 'seen';
  SELECT count(*) INTO idx FROM desk.fadm_name_event ev WHERE ev.id < ev1;
  lv := desk.fadm_name_leaves(sz); rt := desk.merkle_mth(lv, 0, sz::integer); pth := desk.merkle_path(lv, idx::integer, 0, sz::integer);
  PERFORM pg_temp.ad75_ok(desk.merkle_verify_inclusion((SELECT ev.hash FROM desk.fadm_name_event ev WHERE ev.id = ev1), idx, sz, pth, rt) AND NOT desk.merkle_verify_inclusion('\x00'::bytea || sha256('x'), idx, sz, pth, rt), 'an event is proven to be in the log by its audit path, and a different event is not');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_head_record() ->> 'outcome' = 'unchanged', 'no new head while the log did not grow');
  UPDATE desk.fadm_owner SET display_name = 'Lifecycle Two ' || sfx WHERE id = e;
  hd2 := desk.fadm_name_head_record();
  PERFORM pg_temp.ad75_ok((hd2 ->> 'new')::boolean AND (hd2 ->> 'size')::bigint = sz + 1 AND (desk.fadm_name_head_audit() ->> 'ok')::boolean AND (desk.fadm_name_head_audit() ->> 'heads')::int >= 2, 'a grown log gets a larger head and the whole log audits (chain, every root, every consistency proof)');
  BEGIN INSERT INTO desk.fadm_name_head (tree_size, root, prev_hash, hash) VALUES (sz, rt, sha256('a'), sha256('b')); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a head that does not grow was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_head (tree_size, root, prev_hash, hash) VALUES (sz + 5, sha256('wrong'), sha256('a'), sha256('b')); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a head larger than the log was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN UPDATE desk.fadm_name_head SET root = sha256('forged'); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a head was changed (APPEND-ONLY broken)'; END IF; END;
  SELECT hh.id INTO head_id FROM desk.fadm_name_head hh ORDER BY hh.id DESC LIMIT 1;

  pend := desk.fadm_name_head_pending();
  PERFORM pg_temp.ad75_ok(EXISTS (SELECT 1 FROM jsonb_array_elements(pend -> 'to_sign') px WHERE (px ->> 'id')::bigint = head_id AND px ->> 'hash' = (SELECT encode(hh.hash, 'hex') FROM desk.fadm_name_head hh WHERE hh.id = head_id)), 'a new head waits in the work list of the signer with its hash');
  -- 37..41 the hybrid attestation of a head
  PERFORM pg_temp.ad75_ok((desk.fadm_name_head_attest_put(head_id, 'ad75-key-' || substr(sfx, 1, 8), decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 3309), 'hex')) ->> 'ok')::boolean AND (desk.fadm_name_head_attest_put(head_id, 'ad75-key-' || substr(sfx, 1, 8), decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 3309), 'hex')) ->> 'duplicate')::boolean, 'a head takes ONE hybrid attestation (Ed25519 64 bytes AND ML-DSA-65 3309 bytes) and a second try is a duplicate, not a second row');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_head_attest_put(head_id + 100000, 'ad75-key-' || substr(sfx, 1, 8), decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 3309), 'hex')) ->> 'why' = 'no_such_head' AND desk.fadm_name_head_attest_put(head_id, 'ad75-key-' || substr(sfx, 1, 8), decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 100), 'hex')) ->> 'why' = 'bad_input', 'an unknown head and a short post-quantum signature are refused by the door');
  BEGIN INSERT INTO desk.fadm_name_head_attest (head_id, head_hash, alg, key_id, ed_sig, pq_sig) VALUES (head_id, sha256('not the head'), 'id-MLDSA65-Ed25519-SHA512', 'ad75-key-12345678', decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 3309), 'hex')); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: an attestation bound to another hash was accepted (composite FOREIGN KEY broken)'; ELSIF SQLSTATE <> '23503' AND SQLSTATE <> '23505' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_head_attest (head_id, head_hash, alg, key_id, ed_sig, pq_sig) VALUES (head_id + 1, sha256('x'), 'id-MLDSA65-Ed25519-SHA512', 'ad75-key-12345678', decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 10), 'hex')); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a head with only the classical half of the hybrid signature was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN UPDATE desk.fadm_name_head_attest SET key_id = 'changed-key-id'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: an attestation was changed (APPEND-ONLY broken)'; END IF; END;

  SELECT max(a.id) INTO at_id FROM desk.fadm_name_head_attest a;   -- the attestation put just above is the newest one
  pend := desk.fadm_name_head_pending();
  PERFORM pg_temp.ad75_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(pend -> 'to_sign') px WHERE (px ->> 'id')::bigint = head_id) AND EXISTS (SELECT 1 FROM jsonb_array_elements(pend -> 'to_verify') px WHERE (px ->> 'attest')::bigint = at_id AND length(px ->> 'pq') = 6618 AND length(px ->> 'ed') = 128 AND (px ->> 'size')::bigint = (SELECT hh.tree_size FROM desk.fadm_name_head hh WHERE hh.id = head_id) AND px ->> 'root' = (SELECT encode(hh.root, 'hex') FROM desk.fadm_name_head hh WHERE hh.id = head_id)), 'a signed head leaves the signing list and its attestation waits for a receipt, carrying the size and root of the head it covers');

  -- 41b the receipt of an outside verifier (the database does not verify ML-DSA itself, it keeps the receipt and refuses a false one)
  PERFORM pg_temp.ad75_ok(desk.fadm_name_head_verify_put(at_id, 'rust-fips204', true, true) = jsonb_build_object('ok', true, 'duplicate', false, 'result', 'verified') AND (desk.fadm_name_head_verify_put(at_id, 'rust-fips204', true, true) ->> 'duplicate')::boolean, 'a receipt with both halves true is verified and the same verifier twice is a duplicate, never a second row');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_head_verify_put(at_id + 100000, 'rust-fips204', true, true) ->> 'why' = 'no_such_attestation' AND desk.fadm_name_head_verify_put(at_id, 'x', true, true) ->> 'why' = 'bad_input' AND desk.fadm_name_head_verify_put(NULL, 'rust-fips204', true, true) ->> 'why' = 'bad_input', 'an unknown attestation and a bad verifier name are refused by the door');
  pend := desk.fadm_name_head_pending();
  PERFORM pg_temp.ad75_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(pend -> 'to_verify') px WHERE (px ->> 'attest')::bigint = at_id), 'an attestation with a receipt leaves the verify list');
  BEGIN INSERT INTO desk.fadm_name_head_verify (attest_id, head_id, head_hash, verifier, ed_ok, pq_ok, result) SELECT a.id, a.head_id, a.head_hash, 'monitor-one', true, false, 'verified' FROM desk.fadm_name_head_attest a WHERE a.id = at_id; RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a verified receipt with a failed half was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_head_verify (attest_id, head_id, head_hash, verifier, ed_ok, pq_ok, result) SELECT a.id, a.head_id, sha256('another head'), 'monitor-one', true, true, 'verified' FROM desk.fadm_name_head_attest a WHERE a.id = at_id; RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a receipt bound to another head hash was accepted (composite FOREIGN KEY broken)'; ELSIF SQLSTATE <> '23503' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN UPDATE desk.fadm_name_head_verify SET result = 'rejected'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a receipt was changed (APPEND-ONLY broken)'; END IF; END;
  PERFORM pg_temp.ad75_ok((desk.fadm_name_head_audit() ->> 'ok')::boolean AND (desk.fadm_name_head_audit() ->> 'signed')::int >= 1 AND (desk.fadm_name_head_audit() ->> 'verified')::int >= 1, 'the audit counts the signed heads and the verified heads');
  BEGIN
    PERFORM desk.fadm_name_head_verify_put(at_id, 'monitor-two', true, false);
    PERFORM pg_temp.ad75_ok(desk.fadm_name_head_audit() ->> 'why' = 'signature_rejected' AND NOT (desk.fadm_name_head_audit() ->> 'ok')::boolean, 'ONE rejected receipt turns the log audit red (tamper evidence)');
    RAISE EXCEPTION 'probe done' USING ERRCODE = 'P0BFC';
  EXCEPTION WHEN SQLSTATE 'P0BFC' THEN NULL; END;
  -- ML-DSA-65 inside the database: FIPS 202 known answers, then a REAL signature made by the Rust signer (fips204 crate) over a real head text
  PERFORM pg_temp.ad75_ok(encode(desk.fadm_shake(136, ''::bytea, 32), 'hex') = '46b9dd2b0ba88d13233b3feb743eeb243fcd52ea62b81b82b50c27646ed5762f' AND encode(desk.fadm_shake(168, 'abc'::bytea, 32), 'hex') = '5881092dd818bf5cf8a3ddb793fbcba74097d5c526a6d35f97b83351940f2cc8', 'SHAKE256 and SHAKE128 give the FIPS 202 known answers');
  DECLARE vpk bytea := decode(
    '73a96b7ea67bec5ed14386d59a660635850a1188e5ca8bfeca2a07e3f4e5734d61e617e29150407b3a2705a208904d93098881228d043925d0426a3023cac8b3e70eb26a3e294f99e3efe38a772d33faf95a12febcd528669d2ee0718ce9f7ebf6d4f861' ||
    '1a38fca934672b1104e69ce4e0cecb096f18e546a3639987b4c84e5e60bee226bb47298c8aa91380456b573a8ae01244aa8bec347e7b19aae638323f11bfdd049bf6ce25f9c95aa97a5a5b3c9d64ab5c01b22c38b141be6321d11c84a7c63fbf36dc5304' ||
    '50e11dccfa33feb664cfc1f97757d7604405c1b39887559370f34325990abf1abf2fa71a2720661f5a9f511e4868bdf593cc0e1093e37d029d9aae6491a4135da99012db564729dc683faf0ff783ddbd32172f27a566577234af586a4cde7ffa312b00f8' ||
    '564a9cfe25d266d0b9a91cce013c70067c3e67d0c701ed2175b82ce815908ae133818a12ba5e7090c8422d62309e01f540fa51652956da34d5d46cc2efa820b600ebcbb03334c84454a45cbb5803e48782c108c8f7d422319b69d4e216fe604f71b96db0' ||
    'f3d18f9be8f6d8cf71c0a37746af7765eb9863b790887a18c091eb04b9e479462bf4416e904a0ce527fa658e034588cb90fab6fc8cb0fc55c08d21081019014599939f8fde973e325df2782e86b035a0c487dc477c7d223739bd363d757cda4df329088e' ||
    'd81ebe9a01c6f222706c973375146c308afe887ea06d05a9d70ad9fbed0e04fd6bfe61b9e835369efb48ea7d02aa9d87951172e29e7a7440632e7f860d8046798ec433b03e8a7b1f93af586747c3b335e20336c7c4558d348fe1ebcecac33a3e2d1398ee' ||
    '2e1c9c596fb87a072706853a0d6dc908d72f279cfa32e4d600946a16cecb57149703ac26f1111742f93a7288789bc836653f08d15493cabad35a13073308ee7361de4a5a58294c1f66f08d415be9fe8da6fa1ff6ed5306b2100ac856b9055cf66b101cd6' ||
    'f2421049f58c3007b26f876c994eceb03341a3c8acb7548f172f2a0cbe2418a7e765d8f00535c10909aa164be07de2c72436adcb8543ce928847bdeb76307e0f07608635faa9fabbaa7c97dfc5f4abec18bd97802a62a84d1db6c1dd31e3e7303442e46e' ||
    '16102718eabc97594d990636a373e53aa70c45293d9303c7705e6f4be5eed167fdc201482a99e1c97514c3cedf73a989e8ae4816b024f946d7eeef8705392ccca001a821f874409d5d83c591fc100246ee90c878d6cc2d9f40b93cc3c8927d7e7bcf0cba' ||
    '0b3495e6235f73817deb8da81e1ff7dca106f7aa6fb249fb722416b86e4fb23682049d36da754e181b89d1cd8ea027947d0bda44fe9715b1abe3af7b5c998c2bc353c52b87606b63f2a18219bf7efd15dd8514224b2aafc934365f5b5145c179d9c8da01' ||
    '6e114ffaa697201664ead830c5a9089bf950e4b92f5727fae56d24a6998b874d97f0b7a479ad95a61a2ef2293bcb5faeb874b6cee45e44640a0e7777d23ca0b796ef51679ea2843076dfcf05017a24cd8327d4e440bdae237b9cb2e3d43be2a01a06ed02' ||
    '849d1ee7674f4330f9fbf33f7156ba145f008fda58666467edf2f401d72065a1b45eb0bbbf0e18561208ea32a64e49df03dfc5cf4385f87632bb7b2eeead5b0b5bfcacf555819bc43718181edfa28ff639dcdef8140ec87d7f43c74477c373582b04e206' ||
    '4af7c5c1538209ce0e093cb6615b8abc56e97a0dfd44a48e45fbe2b65b48e24ec3d0bf24ff0ee93861430670f05addf4df8980cb16b45d71d10f3c9dd509ef782f065dfd4fbfca117f02497346a0404da958a09d8dec3e5bca76afd6b6fb10c5612529a8' ||
    'f8fbe1f1fe101e0c2d09867381294b6933f2a0e2af57442b0bb73174903be702aef42aae7cac33341b48f9388bd04980afd4784b9fc28dcd8946850649fc7be9a3af746692b05545833239c32f1fa05b060122aa3e44369e7ab4f2795c01bcb40259e4e9' ||
    'c8f88c0e3bb06671de66b2a19ff198a4a441a6352271e50329b2cc9b91050e13a525d5379429f65dcb924d3a059e622ccaf22b8ea4ffee299798fe37657c5cd867e9112f08612c0d5d2de510af6934be22e7aaeb5f2af6834217fb3e7b950a33a4724e0f' ||
    '73331057179d41f5f9fec3a17bdf0d48569b5c68488f8e693dd940c2c03ba9df6d3825b053e8bdf64d509a669b29f87497603a351aef7a8156e9608d849eec4c5f74f056b3cf1e0de7bd8a0107c8b80880e3e603816158a55f414c73b72a456a2bd5e0d9' ||
    '5108124cbf7a5ad9f678e37d503c5100b379fa011c93421e71758c5caf828ce50e2a8c7a60f935e5d96b8eb6dc692b57c9dc500ccb3c3a9f4ed864ecd6c3b48d5d7208dccd84b7ae974b34852f2fde29dc7086b65fe4b7cd9264c22a7b1af94ba223f381' ||
    '4264d69f214a4705c9753ac5630634801485692dfebbc495f940005894c7f537a74fc66fc15a3421714579818bd3b082ee4a10c91d52724846dac281862e4f7c6792ce95ef5ac00a8727f72cee8e1efdeac760593ed943bb96d2f5720ddf593a18147e7d' ||
    '9f9ff66cbdcbcaabf835d9b27ea6ff94ba68450e1b87a9aedbd63bf79426b31c827c704264d5ba2c4e1feec93af4b6cc5034a43dae1b2d1811f56f88334b18653fe94a24b4f25a40383dc7c18009b9a6d1a30dd59b5da4fc3fa3083a42d2685672d0eb2b' ||
    'faed9ef4cfd5b09f4daba1adea671c4fb8114fa496e931b2fc2cd951b606bae4ff529968b6216206b343900e368825d710c867f9', 'hex');
    vsg bytea := decode(
    'b14e5f3fb263846b84d15e749934a08e97f1d77401e9a4cd71b29f10ad9a0301f648cb3618240c118981bb5bb21f2df16d3aaf74d709a50f95c4f693433b988c7bbbecb7b6bf26a4d1aed87822feb781e8b25d19058c218c702d9be2aebc2233f076374f' ||
    '729fdee7315f42ef0792b1e8984609a7000452bf06be0892bcbf17cff7db8344a2fbb295289e8fb5b5fb2d8aac454a8b2e94103661116434a648095ae0d1a79de08e99be63b3844b45085256e47b447c6f348df6be21790b64778f109c5bb22ab0398068' ||
    '25d1fa62a187c50793f34c9ce1cff2a064124d084b136689a29f779603d7b216c4c8566b6938efbffaaf8875e031bb08b8cb813e6afd5b92a34884570aefaa8da3ed23f4fbfdaf30fbb1902f442203f1cfa0ec8879adffd6cbdd0b870fb2e7600e485587' ||
    'a846d9d5ab167ec0804375febf384842888e7a12d01f001147e85ea8058d9d4b5045dfe59d1e669301c5ac6ccb7236e450131e9a2f28a2c855a007e52d195373106ed2eeca7cf9205c1a46c4f2196a88d2f48e0083d79bfd558dfda0106201ec800eab6b' ||
    'd40d8215fc9cd88a852a4ad781b13b7ca3196f1853d6f643f9889e36119d7b2dfa9c109157e0a22bdcb36f49ed0f531c18ff932426511e01aeea3b27bd9260df07cef683fbb3f9f6b0a3095d644d934745330f781a898dff89664ca9f0c19227df7596ca' ||
    'f8b6a5381190c53fd6275480faff321874875d71ad8ae59248896f252d96620af0c95aa69c7f438127a297841ec5986ff80d461453f61b6e201ae6013457fd8cd1f0282fe15570a0bef3bf844c0f56204111e28aee764efa38c316b83d49210ee872fce4' ||
    '364b33ac577de9d11bbfe39b6d30282005b486b5c5a83d70e901b823c2f36555efb0867eeb3919fffcd952ce89f62c9beaa4c8e39343cdd658d518a3c8b2da94b9e411cd8e9446f53c497da187da267fdb61abf5c4209da0da0e43790db665faa0771fb7' ||
    '1879fef10d54f7c7eeefa2a8c76f53dd69f0adef064887568d75333eb5378b97910a3f2f6bd9cc81ef00edb45440d72d6bc3bbb2e0914185a30f329734f66666b93e3c45351e4d352713849bd65b12ec1fe3b1e685c78bf0f19ef0d98dcc2692f14af96d' ||
    'cfa0239632e7d9bdd5dab952449345672cb265ec4ee4ff3d8543961b5217fbdbdb92dac886d3c88c9cce88c0f988a91e68c105ff775f4c84790fe5f06bb4b8f242a9ffb0156ea5d18bad5180c2fabd9a170c0c2a8e6d018c15e51ff9083d7316b84ae6e9' ||
    '1e8888e97e8971009eb49ac9c2522c4baac6ebb2abd580cd9d83017c80569012a85a6e489bec89a427d2645daa73de785b8aa49da2bed7d7deb28eda7dd0503d7af29dab56aa395b1e5d6ba4e2481425a4c6ef872c198a87c4b5e5ecdb4d0124ac8c2f75' ||
    '8d55c1ff3e353e99795e0ba9b18708b8c86fb077afa3dad236221e384a629e60053443e12a9b017b0e28597b39dd6c5af17dc3efd4f762897eb715b12567e35e316e0efe02d6a29d0de86e6846c8eff79792a748a436a47a36802e8bb08006b433c1a387' ||
    '93bf55a68afea46c2813215d091961ec539af3e567c92098aa84925c174e68be3dd3e476338797bacbbc27cc09f5b3b83d856a6c815cfbb9cf845268f06577e9fc0c0bcf73e1dba32a6b15f223c8aee7f768d3ce2c6b1e0c91777777903bdcd145fa741e' ||
    'e7cdd11eb1e72dc20d0331f656cca050f1785d9c28c249589de279a59f183c13eeda3dcc414d999f95d4c01c528a69856683b48b8130098967da1387e7033bbe092eac53fae723cb3763ff006268a413dee96cdb60e5c2be8219d937b754ed3274b1f12b' ||
    '1386b6fcae248a387d947b9c3676c44401f7fabfd8e20d018890a2b36e193a012e667976b0be9a7bd37d11e214c8d210f75700f48a4bda1753700e03df1b0e3d4e82a2b7956e715e3d3c5dd39e4b8032a63340bf527809dd7e52a5edbf2ee07da2122605' ||
    'b0307b8f65e9b08c1e1dfe75860f22bc17bf22573ccb12be50fbe5c1fd05f544e09f5e5095a2f8961e288185db422943794023fcf4d1fec1bc06431ae34fb10b31e97a164632491c96059fee7fbd25393522e0f1a73667cce7eca1490ad0b24f9584818f' ||
    'cc16803b84449557208ea9e6bc05d32d25c69231375fde83c61f77bb8e6dc91ef19a7f3aa210641566ce6c993264fb52e2c5b5650935f014debd80f90446f339ecc7e43cc853e5a6e01b54cb758cc704ee839d92430b08d0a1557765bda5a3c2972849ba' ||
    'da1f3d3592c9e88adb2c274a03321fe4ed38303999d4325ab464b1bc399461b90bbeae2ee9f287c98b4de6b3b24d362f8043439eb4b5e13dc6239871b727aee2f1269e18db3bb79825a8001c2fa01dc4da08f5a020e7b7f5c0a3d9570003ec463660d257' ||
    '9f1c700cb5368f118c0b9a8c0371de0e50b56b3e3002f6cd404d2d1f2b85bbee37ca6b26a1352b555527898e4572be4bd194c20ea6414d70752f4304ba20e85ec18a7ffeeb30172d610229e40696eab80b749b9fa4df9329b11cb17044dfc46dee0aa2cc' ||
    'f1ae185391947c71e3d27d7fc4ead056959539f68b375a3340be3ac9612358c7a76c07d18be483e3401f7a6c8a54b5cf12869c964bd0d6528fcdef7b9bcdb998f119dd68c17dec3994f3b973c3a188f0389921a4ce51883dba745157fa316b87b9e82190' ||
    'ff9ea6163bb7ad3d9c36643bd1a6a7aa1616af9dfa9b132c36d511665447978e2019a557a70361fcd23ad7caf2f991b2ba7497a76f358693ebefc60f7c00fc9add9b424af12e2281ab29161e252ec18096d19973045f12a9622afcf31de25a7ab706033c' ||
    '9fec187ccf95e39182034b5f2daa871946fb1ae8971b02c7d4c57630062d3affe81cab5f3e01d34b0648ac71f2311cf6b5915167f1bc3be7e5868c604df2f84235e61723f6b451933e56f0201e1df122ba73cef58fcc9d01ddee09219140539298d38bb7' ||
    '2b4b4c327490bff77a28ba65fb1e38a2344e1c30bee35ada744613ed88d8b1da15db0175a5d02f8a5da098cc090006c873f226953283bc9a7aa06f372f5b3916ed916bf2fb2f2a5f2107e021bb95c0fcb714abbc91c7562d68456df0123bc9f958c678be' ||
    '4500e923a48a2d167dde4222cada2b578d829bca2e73cb9b2009575ecaf1be680edf7d1bb1a5f78088cd4e74fac53ed24c0b9f0c31360fd5a5986593301a8ecfdd2b7eef7d3b0fd671e9bc2b4bf23d91a725fc27c3f32d6b56592c67e0416971d99ad833' ||
    '7f5ec6c546c2c6ba14b5992fcd9e8abb3adbdd3fbfdf4435776e9178b060f7255c4bde460f1fc6d595c667cbbc0577f00d58782e572e898a80e91126acd956b37eec1eb90e959250a83f335fba474039e73d98e0da661b070fe80b8921f9832f635501f2' ||
    '9614a492211fc56f4e174023784fa908b118f456e9845d6c04683dfecd3a63b9bde237130b2af40363f12a953bffb68f2daf0b659ba3542ecd78376ca0b43a73af97943bc27df87f58f5981f75ece7ef463f3b97b23d42ed0838e49b992dc492bcadfde5' ||
    '48f4a7b6939485f7d7b4705d7ba43cd7cc46ae6ceef3d96f20bd324062abb6782acc99071ef2a87486574269d0d95ad427e96491dcb64c65a4051229c860df1ffdb1e0d2da0fbacdff3c232b17840c9e7b8c55a27e4bb769b72bfce16b7328098acbedc5' ||
    'cb21a55f688be14f6e0c93f5cfa96789ce6cc53621a4a8c0d7b3afbc503b6f532512f71f622585f78d312f0888184c26a31fc656c4ef909e66be81146571c39d60a32d505cf5ef6c044d9be99d91103cc1d0dab5fedb30036880301b8589d050cea9d1ab' ||
    'bb7b73abdc532ccb77ee867fc2f7b8aa675f313391895fef76090fd82bd949960f2c1e370c14690bc8b1e75200f3ed688d403d44868fc65bbc1d0631b82c28e3767e730c8c139fdc0391de9ee3b19a2cc5192a1b08f66acd7e98948c688399286043801a' ||
    '92e37b25344812c460975d0cf69cce51af9dd99fc902d04e985bb4f38139ca1262d29a18b875d6031923d9012aae8b885f325dea04945eb5f241427440413e32eb9365717ec8e8867d0447d9004835f7996146fc5a5e69de1eb6be63690f16149f39705c' ||
    'f086d6257cb009b05629f9b290fc8793ecb0cb6746d620a4fd12b66d83c13ac89d93c0d1f00c60e8a1ad14258e2b20a9b97e7e2be8fda7cd95883398f1ae7cb73598ca457b24944d6331efc9db371d7e927861e6e48f91511e114902eb3dbdf36603cc64' ||
    '31f303a37b9401b61aea772c81a33578d9e5bc09a3fb69a8a763d74b7015fd2d95a191d46bdcd184ffd5c630d833652413b7ff4190b7a97f422392d5da5a105f31fe3381a69441f4515afa47ea828e508b778eaf580fa04d85f87d9131df8d2f4006bf6b' ||
    '7c14c7f47120d3d333bad34acf1db6113f199be936ae5b2c5050f14064878612ce1e355b5b6d59af3142c602177f679240764aab841895d5d8bd5207a12ac875e1d9b0579d3ce736ee32c2d20511039e084566cef93ca4332354382a40afdc818ba362c8' ||
    'ed1990cfcaa2fd355103d6d0d1675240d7c7d00e9dead696a82f56e99ecacd79f3d8ddd6de2b2af9947de616ab5ed52a5ba2cb016e829295a6a74b6da80e204d696f7379d1d5dee5ee0246696c8084c51a4fc2c7d6dce200000000000000000000000000' ||
    '000000030a0d192027', 'hex');
    vm bytea := desk.fadm_name_head_base(5, decode(repeat('cd', 32), 'hex'), decode(repeat('ab', 32), 'hex')); vc bytea := convert_to('anexo-desk-namelog-v1', 'UTF8');
  BEGIN
    PERFORM pg_temp.ad75_ok(encode(vm, 'hex') = '636f6d6d616e6463656e7465726f732e616e65786f6d61696c2e636f6d2f6e616d65730a350a7a63334e7a63334e7a63334e7a63334e7a63334e7a63334e7a63334e7a63334e7a63334e7a63334e7a63303d0a616261626162616261626162616261626162616261626162616261626162616261626162616261626162616261626162616261626162616261626162616261620a', 'the database rebuilds the signed head text byte for byte as the Rust signer writes it');
    PERFORM pg_temp.ad75_ok(desk.fadm_mldsa65_verify(vpk, vm, vsg, vc), 'the database verifies a real ML-DSA-65 signature of the Rust signer (FIPS 204, pure PL/pgSQL)');
    PERFORM pg_temp.ad75_ok(NOT desk.fadm_mldsa65_verify(vpk, vm || 'x'::bytea, vsg, vc) AND NOT desk.fadm_mldsa65_verify(vpk, vm, vsg, convert_to('another-context', 'UTF8')), 'another message or another context never verifies');
    PERFORM pg_temp.ad75_ok(NOT desk.fadm_mldsa65_verify(vpk, vm, set_byte(vsg, 1700, get_byte(vsg, 1700) # 16), vc) AND NOT desk.fadm_mldsa65_verify(vpk, vm, set_byte(vsg, 5, get_byte(vsg, 5) # 1), vc) AND NOT desk.fadm_mldsa65_verify(set_byte(vpk, 40, get_byte(vpk, 40) # 1), vm, vsg, vc), 'one changed bit in the signature or the key is refused');
    PERFORM pg_temp.ad75_ok(NOT desk.fadm_mldsa65_verify(substring(vpk FROM 1 FOR 100), vm, vsg, vc) AND NOT desk.fadm_mldsa65_verify(vpk, vm, substring(vsg FROM 1 FOR 3308), vc) AND desk.fadm_mldsa65_verify(NULL, vm, vsg, vc) IS NOT TRUE, 'a short key or signature is false, never an error');
    PERFORM pg_temp.ad75_ok(desk.fadm_name_head_sql_verify(at_id, substring(vpk FROM 1 FOR 100)) ->> 'why' = 'bad_input' AND desk.fadm_name_head_sql_verify(-1, vpk) ->> 'why' = 'no_such_attestation' AND desk.fadm_name_head_sql_verify(at_id, vpk) ->> 'why' = 'key_mismatch', 'the database check refuses a bad key, an unknown attestation and a key that is not the one named in the attestation');
    PERFORM desk.fadm_name_head_verify_put(at_id, 'desk-rust.selftest', true, true);
    PERFORM pg_temp.ad75_ok(desk.fadm_name_head_sql_pending('ad75-key-' || substr(sfx, 1, 8)) @> to_jsonb(at_id) AND desk.fadm_name_head_sql_pending('no-such-key-000') = '[]'::jsonb, 'an attestation with a Rust receipt and no database receipt waits on the database list');
    PERFORM pg_temp.ad75_ok(NOT has_function_privilege('desk_app', 'desk.fadm_mldsa65_verify(bytea, bytea, bytea, bytea)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.fadm_name_head_sql_verify(bigint, bytea)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.fadm_name_head_sql_verify(bigint, bytea)', 'EXECUTE'), 'only the one door is open to the app role');
  END;
  -- 42..52 the picture list: skeleton uniqueness, the Merkle root, the proof
  r := desk.fadm_photo_meta(d);
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_meta(gen_random_uuid()) IS NULL AND desk.fadm_photo_meta(NULL) IS NULL, 'a stranger gets nothing');
  x := pg_temp.ad75_person(r, k);
  PERFORM pg_temp.ad75_ok(x ->> 'name' = nm_k AND (x ->> 'unique')::boolean AND (x ->> 'version')::int = 1 AND x ->> 'sha256' = encode(sha256(small), 'hex'), 'a person with a one-off name is listed with the name and unique = true');
  PERFORM pg_temp.ad75_ok(NOT (pg_temp.ad75_person(r, a) ->> 'unique')::boolean AND NOT (pg_temp.ad75_person(r, c) ->> 'unique')::boolean, 'two people with one name (case and end spaces ignored) are both NOT unique');
  PERFORM pg_temp.ad75_ok(NOT (pg_temp.ad75_person(r, b) ->> 'unique')::boolean, 'a colleague with a double space inside the name (no picture) still makes the name not unique: it looks the same on screen');
  PERFORM pg_temp.ad75_ok(NOT (pg_temp.ad75_person(r, g) ->> 'unique')::boolean AND NOT (pg_temp.ad75_person(r, h) ->> 'unique')::boolean AND lower(btrim(nm_g)) <> lower(btrim(nm_h)), 'the Cyrillic-A impersonation: the two names differ byte for byte, both are NOT unique, the browser will show initials for both');
  PERFORM pg_temp.ad75_ok(position('@' IN r::text) = 0 AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(r -> 'people') e2 CROSS JOIN LATERAL jsonb_object_keys(e2) ky WHERE ky NOT IN ('owner', 'version', 'sha256', 'name', 'unique')) AND NOT EXISTS (SELECT 1 FROM jsonb_object_keys(r) ky2 WHERE ky2 NOT IN ('people', 'size', 'root', 'log')) AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(r -> 'people') e2 WHERE e2 ->> 'owner' IN (d::text, f::text)), 'no picture bytes, no email address (only the closed key list, a random hex string can never trip it), and people without a picture are not listed');
  SELECT count(*), array_agg(rr.leaf ORDER BY rr.owner_id) INTO cnt, lv FROM desk.fadm_photo_list_rows() rr;
  PERFORM pg_temp.ad75_ok((r ->> 'size')::int = cnt AND r ->> 'root' = encode(desk.merkle_mth(lv, 0, cnt), 'hex') AND r -> 'log' ->> 'root' = (SELECT encode(hh.root, 'hex') FROM desk.fadm_name_head hh ORDER BY hh.id DESC LIMIT 1), 'the answer carries the RFC 9162 root of the whole list and the newest log head');
  x := desk.fadm_photo_list_inclusion(d, k);
  PERFORM pg_temp.ad75_ok(x ->> 'outcome' = 'ok' AND desk.merkle_verify_inclusion(decode(x ->> 'leaf', 'hex'), (x ->> 'index')::bigint, (x ->> 'size')::bigint, ARRAY(SELECT decode(p.v, 'hex') FROM jsonb_array_elements_text(x -> 'path') WITH ORDINALITY p(v, o) ORDER BY p.o), decode(x ->> 'root', 'hex')), 'the inclusion proof of one person verifies against the root');
  PERFORM pg_temp.ad75_ok(NOT desk.merkle_verify_inclusion('\x00'::bytea || sha256('forged'), (x ->> 'index')::bigint, (x ->> 'size')::bigint, ARRAY(SELECT decode(p.v, 'hex') FROM jsonb_array_elements_text(x -> 'path') WITH ORDINALITY p(v, o) ORDER BY p.o), decode(x ->> 'root', 'hex')) AND desk.fadm_photo_list_inclusion(d, d) ->> 'outcome' = 'not_listed' AND desk.fadm_photo_list_inclusion(gen_random_uuid(), k) IS NULL, 'a forged leaf does not verify, a person without a picture is not listed, a stranger gets nothing');
  big2 := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('12', 400), 'hex'); small2 := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('34', 200), 'hex');
  PERFORM desk.fadm_photo_put(k, 'req75-kkkkkkkkkkk2' || sfx, 'image/webp', big2, small2, sha256(big2), sha256(small2), 'clamav_clean');
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_meta(d) ->> 'root' <> r ->> 'root', 'a new picture version changes the root of the list');
  -- 53..60 the self-audit
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_names_classify(0, 0, 0, true, true) = 'all_clear' AND desk.fadm_photo_names_classify(1, 0, 0, true, true) = 'name_clash' AND desk.fadm_photo_names_classify(0, 2, 0, true, true) = 'lookalike_clash' AND desk.fadm_photo_names_classify(0, 0, 1, true, true) = 'invisible_name', 'the closed outcome words for a clean list, a twin, a lookalike and an invisible name');
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_names_classify(0, 0, 0, false, true) = 'log_broken' AND desk.fadm_photo_names_classify(0, 0, 0, true, false) = 'head_broken' AND desk.fadm_photo_names_classify(3, 2, 1, false, false) = 'log_broken' AND desk.fadm_photo_names_classify(3, 2, 1, true, true) = 'name_clash' AND desk.fadm_photo_names_classify(NULL, NULL, NULL, NULL, NULL) = 'log_broken', 'broken evidence beats a clash, a clash beats a lookalike, an unknown input is never all_clear');
  SELECT count(*) INTO n0 FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken');
  aud := desk.fadm_photo_names_audit();
  SELECT count(*) INTO n1 FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken');
  PERFORM pg_temp.ad75_ok(aud ->> 'outcome' = 'name_clash' AND (aud ->> 'exact_hidden')::int >= 2 AND (aud ->> 'lookalike_hidden')::int >= 2 AND (aud -> 'clashing_names') @> to_jsonb(ARRAY[desk.fadm_name_skeleton(nm_a)]) AND (aud -> 'clashing_names') @> to_jsonb(ARRAY[desk.fadm_name_skeleton(nm_g)]) AND NOT ((aud -> 'clashing_names') @> to_jsonb(ARRAY[desk.fadm_name_skeleton(nm_k)])), 'the self-audit says name_clash, counts the exact twins and the lookalikes and names only the skeletons that clash');
  aud := desk.fadm_photo_names_audit();
  SELECT count(*) INTO n2 FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken');
  PERFORM pg_temp.ad75_ok(n1 - n0 IN (0, 1) AND n2 = n1 AND NOT (aud ->> 'logged')::boolean, 'the same outcome twice writes ONE ledger line (or none when the last line already said it), never a second');
  UPDATE desk.fadm_owner SET status = 'left' WHERE id IN (a, c);   -- the exact twins leave: only the lookalikes are left
  aud := desk.fadm_photo_names_audit();
  SELECT count(*) INTO n3 FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken');
  SELECT l.detail INTO lastdetail FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken') ORDER BY l.seq DESC LIMIT 1;
  PERFORM pg_temp.ad75_ok(aud ->> 'outcome' = 'lookalike_clash' AND (aud ->> 'logged')::boolean AND n3 = n2 + 1 AND lastdetail ->> 'outcome' = 'lookalike_clash', 'when the outcome changes a new ledger line is written');
  PERFORM pg_temp.ad75_ok(lastdetail::text NOT LIKE '%' || sfx || '%' AND lastdetail::text !~* '(@|selftest|anaya)' AND desk.fadm_ledger_verify(), 'the ledger line holds counts and a word, never a name or an email, and the ledger chain still recomputes');
  -- 61..63 the install part is idempotent, the grants are closed, the definers are hardened
  INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) SELECT o.id, 'seen', o.display_name, desk.fadm_name_skeleton(o.display_name), o.active, o.created_at FROM desk.fadm_owner o WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_name_event ev WHERE ev.owner_id = o.id);
  GET DIAGNOSTICS rows_n = ROW_COUNT;
  PERFORM pg_temp.ad75_ok(rows_n = 0, 'the back-fill adds nothing the second time (every person already has a history)');
  PERFORM pg_temp.ad75_ok(has_function_privilege('desk_app', 'desk.fadm_photo_meta(uuid)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.fadm_photo_meta(uuid)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_photo', 'SELECT')
    AND (SELECT count(*) FROM pg_proc p WHERE p.pronamespace = 'desk'::regnamespace AND p.proname IN ('fadm_photo_meta', 'fadm_photo_list_inclusion', 'fadm_photo_names_asof', 'fadm_photo_names_audit', 'fadm_name_head_pending', 'fadm_name_head_attest_put', 'fadm_name_head_verify_put') AND has_function_privilege('desk_app', p.oid, 'EXECUTE') AND NOT has_function_privilege('public', p.oid, 'EXECUTE')) = 7
    AND NOT EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'desk'::regnamespace AND p.proname IN ('fadm_name_confusable_from', 'fadm_name_confusable_to', 'fadm_name_skeleton', 'fadm_name_as_of', 'fadm_name_as_of_log', 'fadm_name_event_verify', 'fadm_name_event_chain', 'fadm_name_event_from_owner', 'fadm_name_head_record', 'fadm_name_head_audit', 'fadm_name_leaves', 'fadm_photo_list_rows', 'fadm_photo_names_classify', 'fadm_name_confusable_load', 'fadm_name_confusable_verify', 'fadm_name_confusable_fingerprint', 'fadm_name_period_apply', 'fadm_name_period_verify', 'fadm_name_period_guard', 'fadm_name_period_nooverlap', 'fadm_name_period_from_event') AND (has_function_privilege('desk_app', p.oid, 'EXECUTE') OR has_function_privilege('public', p.oid, 'EXECUTE')))
    AND NOT EXISTS (SELECT 1 FROM unnest(ARRAY['desk.fadm_name_event', 'desk.fadm_name_head', 'desk.fadm_name_head_attest', 'desk.fadm_name_head_verify', 'desk.fadm_name_confusable', 'desk.fadm_name_confusable_set', 'desk.fadm_name_period']) t(n) WHERE has_table_privilege('desk_app', t.n, 'SELECT, INSERT, UPDATE, DELETE') OR has_table_privilege('public', t.n, 'SELECT')), 'REVOKE PUBLIC: the app role keeps exactly the seven picture-list, as-of, audit and signer doors; every other function and every table is closed to the app role and to PUBLIC');
  PERFORM pg_temp.ad75_ok((SELECT count(*) FROM pg_proc p WHERE p.pronamespace = 'desk'::regnamespace AND p.proname IN ('fadm_photo_meta', 'fadm_photo_list_rows', 'fadm_photo_list_inclusion', 'fadm_photo_names_audit', 'fadm_photo_names_asof', 'fadm_name_as_of', 'fadm_name_as_of_log', 'fadm_name_event_chain', 'fadm_name_event_from_owner', 'fadm_name_head_chain', 'fadm_name_head_record', 'fadm_name_head_audit', 'fadm_name_head_attest_put', 'fadm_name_head_verify_put', 'fadm_name_head_pending', 'fadm_name_event_verify', 'fadm_name_leaves', 'fadm_name_skeleton', 'fadm_name_confusable_load', 'fadm_name_confusable_verify', 'fadm_name_confusable_fingerprint', 'fadm_name_period_apply', 'fadm_name_period_verify', 'fadm_name_period_guard', 'fadm_name_period_nooverlap', 'fadm_name_period_from_event') AND p.prosecdef AND (SELECT bool_or(cf = 'search_path=pg_catalog, desk, pg_temp') FROM unnest(coalesce(p.proconfig, '{}')) cf)) = 26, 'all 26 SECURITY DEFINER doors and helpers pin search_path = pg_catalog, desk, pg_temp (pg_temp LAST)');

  -- 63b the valid-time periods (the WITHOUT OVERLAPS idea): one period per event, touching end to start, never overlapping, closed once
  SELECT count(*) INTO pcount FROM desk.fadm_name_period p WHERE p.owner_id = e;
  PERFORM pg_temp.ad75_ok(pcount = 4 AND (SELECT count(*) FROM desk.fadm_name_period p WHERE p.owner_id = e AND upper_inf(p.valid)) = 1 AND desk.fadm_name_period_verify(), 'one period per event: the lifecycle person has 4 periods, exactly one open one, and the whole table verifies');
  PERFORM pg_temp.ad75_ok((SELECT p.name FROM desk.fadm_name_period p WHERE p.owner_id = e AND upper_inf(p.valid)) = 'Lifecycle Two ' || sfx AND (SELECT NOT p.active FROM desk.fadm_name_period p WHERE p.owner_id = e ORDER BY lower(p.valid) OFFSET 1 LIMIT 1), 'the open period holds the newest name and the closed periods keep the old facts (the second one is the inactive one)');
  BEGIN UPDATE desk.fadm_name_period SET name = 'x'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a period fact was changed (APPEND-ONLY broken)'; END IF; END;
  BEGIN UPDATE desk.fadm_name_period SET valid = tstzrange(lower(valid), upper(valid) + interval '1 day') WHERE owner_id = e AND NOT upper_inf(valid); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a closed period was stretched (closed once, never again)'; END IF; END;
  BEGIN DELETE FROM desk.fadm_name_period; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a period was deleted (APPEND-ONLY broken)'; END IF; END;
  BEGIN TRUNCATE desk.fadm_name_period; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: the period table was truncated (APPEND-ONLY broken)'; END IF; END;
  ALTER TABLE desk.fadm_name_event DISABLE TRIGGER fadm_name_event_period;
  INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (k, 'renamed', nm_k, desk.fadm_name_skeleton(nm_k), true, clock_timestamp()) RETURNING id INTO spare;
  ALTER TABLE desk.fadm_name_event ENABLE TRIGGER fadm_name_event_period;
  BEGIN INSERT INTO desk.fadm_name_period (owner_id, event_id, name, skeleton, active, valid) VALUES (k, spare, nm_k, desk.fadm_name_skeleton(nm_k), true, tstzrange(clock_timestamp() - interval '1 hour', clock_timestamp() + interval '1 hour', '[)')); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: overlapping periods of one person were accepted'; ELSIF SQLSTATE <> '23P01' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  IF EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_name_period'::regclass AND conname IN ('fadm_name_period_temporal', 'fadm_name_period_no_overlap')) THEN
    ALTER TABLE desk.fadm_name_period DISABLE TRIGGER fadm_name_period_nooverlap;
    BEGIN INSERT INTO desk.fadm_name_period (owner_id, event_id, name, skeleton, active, valid) VALUES (k, spare, nm_k, desk.fadm_name_skeleton(nm_k), true, tstzrange(clock_timestamp() - interval '1 hour', clock_timestamp() + interval '1 hour', '[)')); RAISE EXCEPTION 'no refusal';
    EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: the GiST exclusion constraint did not refuse an overlap'; ELSIF SQLSTATE <> '23P01' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
    ALTER TABLE desk.fadm_name_period ENABLE TRIGGER fadm_name_period_nooverlap;
    RAISE NOTICE 'AD75 selftest: the GiST exclusion constraint (the WITHOUT OVERLAPS equivalent) refused an overlap on its own';
  ELSE RAISE NOTICE 'AD75 selftest: no btree_gist on this server, the guard trigger is the only no-overlap layer';
  END IF;
  PERFORM desk.fadm_name_period_apply(spare);
  PERFORM pg_temp.ad75_ok(desk.fadm_name_period_verify() AND (SELECT count(*) FROM desk.fadm_name_period p WHERE p.owner_id = k) = 2, 'the event that was missed gets its period afterwards and the closed period ends where the new one starts');
  SELECT lower(p.valid) INTO prevlo FROM desk.fadm_name_period p WHERE p.owner_id = k AND upper_inf(p.valid);
  INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (k, 'renamed', nm_k, desk.fadm_name_skeleton(nm_k), true, prevlo - interval '10 days') RETURNING id INTO spare2;
  PERFORM pg_temp.ad75_ok(desk.fadm_name_period_verify() AND (SELECT lower(p.valid) FROM desk.fadm_name_period p WHERE p.owner_id = k AND upper_inf(p.valid)) = prevlo + interval '1 microsecond' AND (SELECT count(*) FROM desk.fadm_name_period p WHERE p.owner_id = k) = 3, 'a clock that steps back never makes an empty or overlapping period (the new start is clamped one microsecond after the old start)');
  BEGIN
    INSERT INTO desk.fadm_name_confusable (cp, proto_cps, proto) VALUES (1114111, ARRAY[97], 'a');
    PERFORM pg_temp.ad75_ok(NOT desk.fadm_name_confusable_verify() AND desk.fadm_photo_names_audit() ->> 'outcome' = 'log_broken', 'one extra row in the frozen confusables table is caught by its fingerprint and the audit says log_broken');
    RAISE EXCEPTION 'probe done' USING ERRCODE = 'P0BFC';
  EXCEPTION WHEN SQLSTATE 'P0BFC' THEN NULL; END;
  -- 64 tamper evidence (last: it breaks the chain on purpose; everything is rolled back)
  ALTER TABLE desk.fadm_name_event DISABLE TRIGGER fadm_name_event_ro;
  UPDATE desk.fadm_name_event SET name = 'tampered' WHERE owner_id = k AND kind = 'seen';
  ALTER TABLE desk.fadm_name_event ENABLE TRIGGER fadm_name_event_ro;
  aud := desk.fadm_photo_names_audit();
  PERFORM pg_temp.ad75_ok(NOT desk.fadm_name_event_verify() AND aud ->> 'outcome' = 'log_broken' AND (SELECT l.kind FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken') ORDER BY l.seq DESC LIMIT 1) = 'photo.names_log_broken', 'a rewritten event is caught by the chain, the audit says log_broken and writes the high-severity line');
  RAISE EXCEPTION 'AD75 selftest passed, rolling back' USING ERRCODE = 'P0BFB';
EXCEPTION WHEN SQLSTATE 'P0BFB' THEN RAISE NOTICE 'AD75 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
