/**
 * ANEXOMAIL — Phase 7/8: Mail Core + LEO delivery pipeline
 * Source of truth: Supabase 4 (mail_threads / mail_messages / mail_labels /
 * mail_attachments). Postfix delivery hook DB mein sync karta hai.
 * Real data only — koi mock nahi.
 */
import { Router } from "express";
import { admin as supa } from "../lib/supa";
import { resolvePlan, hasFeature } from "../lib/plan";
import { leoSupportPipeline } from "../lib/leo-brain";
import { sendMail } from "../mail/sendmail";
import { loadStaged, toOutAttachments, commitAttached } from "../mail/attachments"; // G38
const likeLit = (v: string) => v.replace(/[\\%_]/g, "\\$&"); // AUDIT 22 Dec 2026: ILIKE wildcards (_ %) escaped, exact address only

export const mailRouter = Router();

type Ctx = { userId: string; orgId: string; userEmail: string };

async function ctx(req: any, res: any): Promise<Ctx | null> {
  const bearer = (req.headers.authorization || "").replace(/^Bearer\s+/i, "");
  const token = bearer || req.cookies?.ax_session || "";
  if (!token) { res.status(401).json({ error: "unauthenticated" }); return null; }
  const { data, error } = await supa.auth.getUser(token);
  if (error || !data?.user) { res.status(401).json({ error: "unauthenticated" }); return null; }
  const userId = data.user.id;
  const userEmail = String(data.user.email || "").toLowerCase();
  const requested = (req.header("x-org-id") || req.query.org_id || "") as string;

  // 1. Try org_members (Business / Pro users + founder after ensureFounderOrg)
  const { data: rows } = await supa.from("org_members").select("org_id").eq("user_id", userId);
  const ids = (rows || []).map((r: any) => r.org_id);
  if (ids.length) {
    const orgId = requested && ids.includes(requested) ? requested : ids[0];
    return { userId, orgId, userEmail };
  }

  // 2. Fallback: find org_id via this user's email in mail_accounts
  if (userEmail) {
    const { data: ma } = await supa
      .from("mail_accounts")
      .select("org_id")
      .ilike("address", likeLit(userEmail))
      .limit(1)
      .maybeSingle();
    if (ma?.org_id) return { userId, orgId: ma.org_id, userEmail };
  }

  res.status(409).json({ error: "no_workspace" });
  return null;
}

const FOLDERS = [
  "inbox", "assigned", "waiting", "sent", "drafts", "archive", "spam", "trash",
] as const;

const list = (v: any): string[] =>
  Array.isArray(v) ? v.filter(Boolean)
  : typeof v === "string" ? v.split(",").map((s) => s.trim()).filter(Boolean)
  : [];

function missingRelation(e: any) {
  const m = String(e?.message || e?.details || e?.code || "");
  return /does not exist|schema cache|PGRST205|42P01/i.test(m);
}

async function labelsFor(threadIds: string[]) {
  const map = new Map<string, string[]>();
  if (!threadIds.length) return map;
  try {
    const { data, error } = await supa
      .from("mail_thread_labels")
      .select("thread_id, mail_labels(id,name)")
      .in("thread_id", threadIds);
    if (error) {
      if (missingRelation(error)) return map;
      throw error;
    }
    for (const row of (data || []) as any[]) {
      const arr = map.get(row.thread_id) || [];
      if (row.mail_labels?.name) arr.push(row.mail_labels.name);
      map.set(row.thread_id, arr);
    }
  } catch (e: any) {
    if (missingRelation(e)) return map;
    throw e;
  }
  return map;
}

function threadItem(t: any, labels: string[]) {
  return {
    id: t.id,
    subject: t.subject || "",
    snippet: t.snippet ?? null,
    from_name: t.from_name ?? null,
    from_address: t.from_address || "",
    account_id: t.account_id ?? null,
    account_address: t.mailbox_address ?? t.mailboxes?.address ?? t.mail_accounts?.address ?? null,
    message_count: t.message_count ?? 0,
    unread: !!(t.unread ?? t.is_unread),
    starred: !!t.starred,
    has_attachments: !!t.has_attachments,
    status: t.status || t.state || "open",
    assignee: t.assignee ?? null,
    labels,
    category: t.category ?? null,
    snoozed_until: t.snoozed_until ?? null,
    last_message_at: t.last_message_at || t.created_at,
  };
}

async function queryThreads(c: Ctx, req: any) {
  const folder = String(req.query.folder || "inbox");
  const account = req.query.account ? String(req.query.account) : null;
  const category = req.query.category ? String(req.query.category) : null;
  const label = req.query.label ? String(req.query.label) : null;
  const q = req.query.q ? String(req.query.q).trim() : "";

  let threadIds: string[] | null = null;
  if (label) {
    const lab = await supa
      .from("mail_labels").select("id").eq("org_id", c.orgId)
      .or(`id.eq.${label},name.eq.${label}`).limit(1).maybeSingle();
    if (lab.error && missingRelation(lab.error)) return { threads: [] };
    const links = await supa
      .from("mail_thread_labels").select("thread_id").eq("label_id", lab.data?.id || label);
    if (links.error && missingRelation(links.error)) return { threads: [] };
    threadIds = (links.data || []).map((r: any) => r.thread_id);
    if (!threadIds.length) return { threads: [] };
  }

  // Canonical columns on mail_threads (phase 52/57/58). Do not embed
  // mail_accounts — that join 500s when FK points at mailboxes.
  let sel = supa
    .from("mail_threads")
    .select("*")
    .eq("org_id", c.orgId)
    .eq("folder", folder === "snoozed" ? "inbox" : folder)
    .order("last_message_at", { ascending: false })
    .limit(100);

  if (account) sel = sel.eq("account_id", account);
  if (category) sel = sel.eq("category", category);
  if (threadIds) sel = sel.in("id", threadIds);
  if (q) sel = sel.or(`subject.ilike.%${q}%,snippet.ilike.%${q}%,from_address.ilike.%${q}%`);

  const { data, error } = await sel;
  if (error) throw error;
  const now = Date.now();
  const rows = ((data || []) as any[]).filter((t) => {
    if (folder === "snoozed") {
      const u = t.snoozed_until ? new Date(t.snoozed_until).getTime() : NaN;
      return !Number.isNaN(u) && u > now;
    }
    if (folder !== "inbox") return true;
    if (!t.snoozed_until) return true;
    const until = new Date(t.snoozed_until).getTime();
    return Number.isNaN(until) || until <= now;
  });
  const lmap = await labelsFor(rows.map((r) => r.id));
  return { threads: rows.map((r) => threadItem(r, lmap.get(r.id) || [])) };
}

mailRouter.get("/threads", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  try { res.json(await queryThreads(c, req)); }
  catch (e: any) { res.status(500).json({ error: e.message }); }
});

mailRouter.get("/search", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  try { res.json(await queryThreads(c, req)); }
  catch (e: any) { res.status(500).json({ error: e.message }); }
});

mailRouter.get("/accounts", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  let rows: any[] = [];
  const boxes = await supa
    .from("mailboxes").select("id,address,box_type").eq("org_id", c.orgId).order("address");
  if (boxes.error && !missingRelation(boxes.error)) {
    return res.status(500).json({ error: boxes.error.message });
  }
  if (!boxes.error && boxes.data?.length) {
    rows = boxes.data;
  } else {
    const acc = await supa
      .from("mail_accounts").select("id,address").eq("org_id", c.orgId).order("address");
    if (acc.error && !missingRelation(acc.error)) {
      return res.status(500).json({ error: acc.error.message });
    }
    rows = acc.data || [];
  }

  const unread = await supa
    .from("mail_threads")
    .select("account_id,mailbox_address")
    .eq("org_id", c.orgId)
    .eq("unread", true)
    .limit(5000);
  const unreadRows = unread.error ? [] : (unread.data || []);
  const byId = new Map<string, number>();
  const byAddr = new Map<string, number>();
  for (const r of unreadRows as any[]) {
    if (r.account_id) byId.set(r.account_id, (byId.get(r.account_id) || 0) + 1);
    if (r.mailbox_address) {
      const k = String(r.mailbox_address).toLowerCase();
      byAddr.set(k, (byAddr.get(k) || 0) + 1);
    }
  }

  res.json({
    accounts: rows.map((a: any) => ({
      id: a.id,
      address: a.address,
      kind: a.box_type === "alias" ? "shared" : "personal",
      unread: byId.get(a.id) || byAddr.get(String(a.address || "").toLowerCase()) || 0,
    })),
  });
});

mailRouter.get("/labels", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  const { data, error } = await supa
    .from("mail_labels").select("id,name,colour").eq("org_id", c.orgId).order("name");
  if (error) {
    if (missingRelation(error)) return res.json({ labels: [] });
    return res.status(500).json({ error: error.message });
  }
  const labels = data || [];
  if (!labels.length) return res.json({ labels: [] });
  const ids = labels.map((l: any) => l.id);
  const links = await supa.from("mail_thread_labels").select("label_id").in("label_id", ids);
  const counts = new Map<string, number>();
  if (!links.error) {
    for (const row of (links.data || []) as any[]) {
      counts.set(row.label_id, (counts.get(row.label_id) || 0) + 1);
    }
  }
  res.json({
    labels: labels.map((l: any) => ({
      ...l,
      thread_count: counts.get(l.id) || 0,
    })),
  });
});

/** Folder unread/total — rail badges. Real counts, never invented. */
mailRouter.get("/counts", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  try {
    const entries = await Promise.all(FOLDERS.map(async (folder) => {
      const totalQ = supa.from("mail_threads")
        .select("id", { count: "exact", head: true })
        .eq("org_id", c.orgId).eq("folder", folder);
      const unreadQ = supa.from("mail_threads")
        .select("id", { count: "exact", head: true })
        .eq("org_id", c.orgId).eq("folder", folder).eq("unread", true);
      const [total, unread] = await Promise.all([totalQ, unreadQ]);
      if (total.error && !missingRelation(total.error)) throw total.error;
      return [folder, { total: total.count ?? 0, unread: unread.count ?? 0 }] as const;
    }));
    res.json({ folders: Object.fromEntries(entries) });
  } catch (e: any) {
    res.status(500).json({ error: e.message });
  }
});

mailRouter.get("/thread/:id", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  const { data: t, error } = await supa
    .from("mail_threads").select("*")
    .eq("org_id", c.orgId).eq("id", req.params.id).maybeSingle();
  if (error) return res.status(500).json({ error: error.message });
  if (!t) return res.status(404).json({ error: "not_found" });

  const { data: msgs } = await supa
    .from("mail_messages")
    .select("*, mail_attachments(id,filename,mime_type,size_bytes,sha256)")
    .eq("thread_id", t.id).order("sent_at", { ascending: true });

  const lmap = await labelsFor([t.id]);
  if (t.unread) await supa.from("mail_threads").update({ unread: false }).eq("id", t.id);

  res.json({
    id: t.id,
    subject: t.subject || "",
    status: t.status || "open",
    assignee: t.assignee ?? null,
    labels: lmap.get(t.id) || [],
    snoozed_until: t.snoozed_until ?? null,
    account_address: (t as any).mailbox_address ?? null,
    messages: ((msgs || []) as any[]).map((m) => ({
      id: m.id,
      direction: m.direction,
      from_name: m.from_name ?? null,
      from_address: m.from_address,
      to: list(m.to_addrs),
      cc: list(m.cc_addrs),
      subject: m.subject ?? null,
      body_text: m.body_text ?? null,
      body_html: m.body_html ?? null,
      sent_at: m.sent_at,
      scheduled_at: m.scheduled_at ?? null,
      attachments: (m.mail_attachments || []).map((a: any) => ({
        id: a.id, filename: a.filename, mime_type: a.mime_type,
        size_bytes: a.size_bytes ?? 0, url: null, stored: !!a.sha256, // G38: server path kabhi client ko nahi
      })),
    })),
  });
});

// K11.1 ATT-42 (his 25 Dec 2026 06:08 word D2): the old Bun sender is CLOSED for every package. Mail goes out only through the engine
// (rpc mail.send / mail.schedule, Rust + Tokio + Axum), which reads every stored file through the shared opener; this road never reads a file again.
export const BUN_SENDER_CLOSED = true;
mailRouter.post("/send", async (req, res) => {
  if (BUN_SENDER_CLOSED) return res.status(410).json({ error: "moved_to_engine", message: "Mail is sent by the engine. Please try again." });
  const c = await ctx(req, res); if (!c) return;
  const b = req.body || {};
  const to = list(b.to), cc = list(b.cc), bcc = list(b.bcc);
  if (!to.length) return res.status(400).json({ error: "to_required" });

  // G38 — attachments: sab ids isi user/org ki, limit ke andar, disk par maujood aur sha256 mel khata hua (kuch bhi galat => mail bani hi nahi)
  const att = await loadStaged(supa, c.orgId, c.userId, b.attachment_ids);
  if (!att.ok) return res.status(att.status).json({ error: att.error, ...(att.detail || {}) });
  if (att.files.length && b.send_at && new Date(b.send_at).getTime() > Date.now()) {
    return res.status(400).json({ error: "use_schedule_for_attachments" });
  }
  let outAtt: Awaited<ReturnType<typeof toOutAttachments>> = [];
  try { outAtt = await toOutAttachments(att.files); }
  catch (e) { return res.status(409).json({ error: "attachment_unavailable", detail: String((e as Error).message).slice(0, 200) }); }

  // mailboxes (post-deploy-mail.sh) → fallback mail_accounts (workspace setup)
  // → fallback by user email (founder protocol)
  let acc: { id: string; address: string } | null = null;
  const boxRes = await supa
    .from("mailboxes").select("id,address").eq("org_id", c.orgId).order("address").limit(1).maybeSingle();
  if (!boxRes.error && boxRes.data) {
    acc = boxRes.data;
  } else {
    const maRes = await supa
      .from("mail_accounts").select("id,address").eq("org_id", c.orgId).order("address").limit(1).maybeSingle();
    if (!maRes.error && maRes.data) acc = maRes.data;
  }
  // Last resort: user's own @anexomail.com address (founder / personal Pro)
  if (!acc && c.userEmail?.endsWith("@anexomail.com")) {
    acc = { id: c.userId, address: c.userEmail };
  }
  if (!acc) return res.status(409).json({ error: "no_mail_account" });

  const scheduled = b.send_at ? new Date(b.send_at) : null;
  const now = new Date();
  const isScheduled = !!scheduled && scheduled.getTime() > now.getTime();

  let threadId: string | null = b.thread_id || null;
  if (!threadId) {
    const { data: t, error } = await supa.from("mail_threads").insert({
      org_id: c.orgId, account_id: acc.id, subject: b.subject || "(no subject)",
      snippet: String(b.body || "").slice(0, 180), from_name: null, from_address: acc.address,
      folder: "sent", status: "open", unread: false, message_count: 0,
      last_message_at: (scheduled || now).toISOString(),
    }).select("id").single();
    if (error) return res.status(500).json({ error: error.message });
    threadId = t.id;
  }

  const { data: msg, error: mErr } = await supa.from("mail_messages").insert({
    org_id: c.orgId, thread_id: threadId, direction: "out",
    from_address: acc.address, to_addrs: to, cc_addrs: cc, bcc_addrs: bcc,
    subject: b.subject || null, body_text: b.body || null,
    sent_at: (scheduled || now).toISOString(),
    scheduled_at: isScheduled ? scheduled!.toISOString() : null,
  }).select("id").single();
  if (mErr) return res.status(500).json({ error: mErr.message });

  // message_count update — sent folder count sahi dikhaye
  await supa.from("mail_threads")
    .update({ message_count: 1, last_message_at: (scheduled || now).toISOString() })
    .eq("id", threadId);

  if (isScheduled) return res.json({ ok: true, scheduled_at: scheduled!.toISOString(), thread_id: threadId, message_id: msg.id });

  const sent = await sendMail({
    from: acc.address,
    fromName: b.from_name || undefined,
    to,
    cc: cc.length ? cc : undefined,
    bcc: bcc.length ? bcc : undefined,
    subject: b.subject || "(no subject)",
    text: b.body || "",
    html: b.html || undefined,
    replyTo: b.reply_to || undefined,
    attachments: outAtt.length ? outAtt : undefined, // G38
  });
  if (!sent.ok) return res.status(502).json({ error: "smtp_failed", detail: sent.error });
  await commitAttached(supa, c.orgId, c.userId, att.files.map((x) => x.id), msg.id); // G38: Sent mein asli rows
  res.json({ ok: true, thread_id: threadId, message_id: msg.id, message_id_smtp: sent.messageId });
});

async function ownThread(c: Ctx, id: string) {
  const { data } = await supa.from("mail_threads").select("id").eq("org_id", c.orgId).eq("id", id).maybeSingle();
  return !!data;
}

mailRouter.post("/thread/:id/status", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  if (!(await ownThread(c, req.params.id))) return res.status(404).json({ error: "not_found" });
  if (!["open", "waiting", "done"].includes(String(req.body?.status))) return res.status(400).json({ error: "bad_status" });
  const { error } = await supa.from("mail_threads").update({ status: req.body?.status }).eq("id", req.params.id).eq("org_id", c.orgId);
  if (error) return res.status(400).json({ error: error.message });
  res.json({ ok: true });
});

mailRouter.post("/thread/:id/snooze", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  if (!(await ownThread(c, req.params.id))) return res.status(404).json({ error: "not_found" });
  const plan = await resolvePlan(c.userId, c.userEmail);
  if (plan === "basic" && req.body?.until) {
    return res.status(403).json({ error: "feature_not_available", plan, message: "Snooze is a Pro+ feature." });
  }
  const rawUntil = req.body?.until ? new Date(req.body.until) : null;
  if (rawUntil && Number.isNaN(rawUntil.getTime())) return res.status(400).json({ error: "bad_until" });
  const until = rawUntil ? rawUntil.toISOString() : null;
  // Snooze never changes the folder (there is no 'snoozed' mail_folder); the inbox hides it until `until`.
  const patch: any = { snoozed_until: until };
  const { error } = await supa.from("mail_threads").update(patch).eq("id", req.params.id);
  if (error) return res.status(400).json({ error: error.message });
  res.json({ ok: true });
});

mailRouter.post("/thread/:id/star", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  if (!(await ownThread(c, req.params.id))) return res.status(404).json({ error: "not_found" });
  const starred = !!req.body?.starred;
  const { error } = await supa.from("mail_threads").update({ starred }).eq("id", req.params.id);
  if (error) return res.status(400).json({ error: error.message });
  res.json({ ok: true, starred });
});

/**
 * Step 5 (plan-feature-wire audit): shared-inbox collision-guard assign,
 * GENUINELY wired (pehle sirf UI chip dikhta tha, save nahi hoti thi).
 * Pro+ gate — Basic plan ko yeh feature nahi milta (pricing table match).
 * Recorded 25 Sep 2026 from the live server patch.
 */
mailRouter.post("/thread/:id/assign", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  if (!(await ownThread(c, req.params.id))) return res.status(404).json({ error: "not_found" });

  const plan = await resolvePlan(c.userId, c.userEmail);
  if (!hasFeature(plan, "sharedInbox")) {
    return res.status(403).json({
      error: "feature_not_available",
      feature: "sharedInbox",
      plan,
      message: "Shared inbox with collision guard is a Pro+ feature. Upgrade to assign threads.",
    });
  }

  const assigneeInput = String(req.body?.assignee || "").trim();
  const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
  let assigneeId: string | null = null;
  if (assigneeInput) {
    if (UUID_RE.test(assigneeInput)) {
      assigneeId = assigneeInput; // already a genuine UUID — no lookup needed
    } else {
      // "Naam ya email" — email (has @) or full_name, matched client-side.
      // NOTE: GoTrue admin /users?email= query param genuinely IGNORES the
      // filter (returns first user unfiltered) — confirmed via live test.
      try {
        const supaUrl = process.env.SUPABASE4_URL || process.env.SUPABASE_URL || "";
        const supaKey = process.env.SUPABASE4_SERVICE_ROLE_KEY || process.env.SUPABASE_SERVICE_ROLE_KEY || "";
        const r = await fetch(
          `${supaUrl.replace(/\/$/, "")}/auth/v1/admin/users?per_page=1000`,
          { headers: { apikey: supaKey, Authorization: `Bearer ${supaKey}` } },
        );
        const j: any = await r.json();
        const needle = assigneeInput.toLowerCase();
        const users: any[] = j?.users || [];
        const match =
          users.find((u) => String(u?.email || "").toLowerCase() === needle) ||
          users.find(
            (u) => String(u?.user_metadata?.full_name || "").toLowerCase() === needle,
          );
        assigneeId = match?.id ?? null;
      } catch (e) {
        console.error("[mail/assign] lookup failed:", e);
      }
      if (!assigneeId) return res.status(400).json({ error: "assignee_not_found" });
    }
  }
  const { data, error } = await supa.rpc("mail_thread_assign", {
    _thread_id: req.params.id,
    _assignee: assigneeId || null, // E85: one function (uuid|null); null removes the assignee
    _org_id: c.orgId,
  });
  if (error) return res.status(400).json({ error: /assignee_not_member/.test(error.message) ? "assignee_not_member" : error.message });
  res.json({ ok: true, thread: data, plan });
});

mailRouter.post("/thread/:id/move", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  if (!(await ownThread(c, req.params.id))) return res.status(404).json({ error: "not_found" });
  if (!["inbox", "assigned", "waiting", "sent", "drafts", "archive", "spam", "trash"].includes(String(req.body?.folder))) {
    return res.status(400).json({ error: "bad_folder" });
  }
  const { error } = await supa.from("mail_threads").update({ folder: req.body?.folder }).eq("id", req.params.id).eq("org_id", c.orgId);
  if (error) return res.status(400).json({ error: error.message });
  res.json({ ok: true });
});

mailRouter.post("/thread/:id/labels", async (req, res) => {
  const c = await ctx(req, res); if (!c) return;
  if (!(await ownThread(c, req.params.id))) return res.status(404).json({ error: "not_found" });
  const add = list(req.body?.add), remove = list(req.body?.remove);
  // names go into a PostgREST filter: refuse anything that could change the filter (commas, parentheses, dots+operators)
  if (add.length > 20 || remove.length > 20 || [...add, ...remove].some((n) => n.length > 60 || /[,()]/.test(n))) {
    return res.status(400).json({ error: "bad_label" });
  }

  for (const name of add) {
    let { data: lab } = await supa.from("mail_labels").select("id")
      .eq("org_id", c.orgId).or(`id.eq.${name},name.eq.${name}`).limit(1).maybeSingle();
    if (!lab) {
      const { data: created } = await supa.from("mail_labels")
        .insert({ org_id: c.orgId, name }).select("id").single();
      lab = created as any;
    }
    if (lab) await supa.from("mail_thread_labels")
      .upsert({ thread_id: req.params.id, label_id: lab.id }, { onConflict: "thread_id,label_id" });
  }
  for (const name of remove) {
    const { data: lab } = await supa.from("mail_labels").select("id")
      .eq("org_id", c.orgId).or(`id.eq.${name},name.eq.${name}`).limit(1).maybeSingle();
    if (lab) await supa.from("mail_thread_labels").delete()
      .eq("thread_id", req.params.id).eq("label_id", lab.id);
  }
  res.json({ ok: true });
});

/** Postfix delivery hook — incoming mail -> Supabase -> LEO pipeline. */
mailRouter.post("/deliver", async (req, res) => {
  const secret = process.env.MAIL_HOOK_SECRET || "";
  if (!secret || req.header("x-mail-hook-secret") !== secret)
    return res.status(401).json({ error: "unauthorized" });

  const b = req.body || {};
  const rcpt = String(b.to || "").toLowerCase();
  if (!rcpt) return res.status(400).json({ error: "to_required" });

  const { data: acc } = await supa.from("mailboxes")
    .select("*").eq("address", rcpt).maybeSingle();
  if (!acc) return res.status(404).json({ error: "unknown_recipient" });

  const subject = b.subject || "(no subject)";
  const from = String(b.from || "").toLowerCase();
  const now = new Date().toISOString();

  let threadId: string | null = null;
  if (b.in_reply_to) {
    const { data: prev } = await supa.from("mail_messages")
      .select("thread_id").eq("message_id_header", b.in_reply_to).maybeSingle();
    threadId = prev?.thread_id ?? null;
  }
  if (!threadId) {
    const { data: t, error } = await supa.from("mail_threads").insert({
      org_id: acc.org_id ?? "dbd5aef3-8d6d-415f-9b5b-8d32f0adce3a", account_id: acc.id, subject,
      snippet: String(b.text || "").slice(0, 180),
      from_name: b.from_name ?? null, from_address: from,
      folder: "inbox", status: "open", unread: true, message_count: 0,
      category: "primary", last_message_at: now,
    }).select("id").single();
    if (error) return res.status(500).json({ error: error.message });
    threadId = t.id;
  } else {
    await supa.from("mail_threads")
      .update({ unread: true, folder: "inbox", last_message_at: now, snippet: String(b.text || "").slice(0, 180) })
      .eq("id", threadId);
  }

  const { data: inserted, error: mErr } = await supa.from("mail_messages").insert({
    org_id: acc.org_id ?? "dbd5aef3-8d6d-415f-9b5b-8d32f0adce3a", thread_id: threadId, direction: "in",
    from_name: b.from_name ?? null, from_address: from,
    to_addresses: [rcpt], cc_addresses: list(b.cc),
    subject, body_text: b.text ?? null, body_html: b.html ?? null,
    message_id: b.message_id ?? null, sent_at: b.date || now,
  }).select("id").single();
  if (mErr) return res.status(500).json({ error: mErr.message });

  // ---- LEO pipeline (no tickets, no queue). Never blocks delivery. ----
  let leo: any = { ran: false };
  try {
    const autoReply = acc.auto_reply !== false;
    const isBot = /auto-(generated|replied|submitted)/i.test(String(b.auto_submitted || b.headers?.["auto-submitted"] || ""))
      || /(mailer-daemon|no-?reply|postmaster)@/i.test(from);
    if (autoReply && !isBot && from && from !== rcpt) {
      leo = await leoSupportPipeline({
        orgId: acc.org_id,
        account: acc,
        threadId,
        messageId: inserted.id,
        from,
        fromName: b.from_name ?? null,
        to: rcpt,
        subject,
        text: b.text ?? "",
        html: b.html ?? null,
      });
      leo = { ran: true, ...(leo || {}) };
    } else {
      leo = { ran: false, reason: isBot ? "loop_guard" : "auto_reply_off" };
    }
  } catch (e: any) {
    leo = { ran: false, error: e?.message || String(e) };
    console.error("[leo] pipeline failed:", e);
  }

  res.json({ ok: true, thread_id: threadId, message_id: inserted.id, leo });
});
