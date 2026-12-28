// CONTROL PLANE db.rs (D5a-3b): the ONLY database call is `select cp.lookup($1)::text` as role cp_lookup (EXECUTE on that one function, no table right).
use serde_json::Value;
use std::{sync::Arc, time::Duration};
use tokio_postgres::{config::SslMode, Client, Config, NoTls};

/// B12 side fix (30 Nov 2026): the connection (TLS to the database) has its OWN 8 s budget, outside the 5-8 s query budget. Before, a cold first connection after a restart shared the 5 s of the query and the install selftest failed with a database timeout.
const CONNECT_S: u64 = 8;
pub struct Pg { url: String, ca: Option<String>, c: tokio::sync::Mutex<Option<Arc<Client>>> }
impl Pg {
    pub fn new(url: String, ca: Option<String>) -> Pg { Pg { url, ca, c: tokio::sync::Mutex::new(None) } }
    async fn open(&self) -> Result<Client, String> {
        let cfg: Config = self.url.parse().map_err(|_| "CP_DB_URL is not a valid postgres url".to_string())?;
        if cfg.get_ssl_mode() == SslMode::Disable { let (c, conn) = cfg.connect(NoTls).await.map_err(|e| e.to_string())?; tokio::spawn(async move { let _ = conn.await; }); return Ok(c); }
        let mut roots = rustls::RootCertStore::empty();
        for c in rustls_native_certs::load_native_certs().certs { let _ = roots.add(c); }
        if let Some(p) = &self.ca { let pem = std::fs::read(p).map_err(|e| format!("CP_DB_CA {p}: {e}"))?; for c in rustls_pemfile::certs(&mut pem.as_slice()).flatten() { roots.add(c).map_err(|e| e.to_string())?; } }
        let tls = rustls::ClientConfig::builder_with_provider(Arc::new(rustls::crypto::ring::default_provider())).with_safe_default_protocol_versions().map_err(|e| e.to_string())?.with_root_certificates(roots).with_no_client_auth();
        let (c, conn) = cfg.connect(tokio_postgres_rustls::MakeRustlsConnect::new(tls)).await.map_err(|e| e.to_string())?;
        tokio::spawn(async move { let _ = conn.await; }); Ok(c)
    }
    async fn client(&self) -> Result<Arc<Client>, String> {
        let mut g = self.c.lock().await;
        if let Some(c) = g.as_ref() { if !c.is_closed() { return Ok(c.clone()); } }
        let c = Arc::new(self.open().await?); *g = Some(c.clone()); Ok(c)
    }
    /// Ok(None) = no such company; Err = database unavailable (the caller answers 503, never a made-up value).
    pub async fn lookup(&self, company: &str) -> Result<Option<Value>, String> {
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = c.query_one("select cp.lookup($1::text)::text", &[&company]).await.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(5), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
    /// Phase 1m-5 B6: `select cp.deliverability()::text` (counts only). Err = database unavailable (503).
    pub async fn deliverability(&self) -> Result<Option<Value>, String> {
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = c.query_one("select cp.deliverability()::text", &[]).await.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(8), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
    /// Hub M5 (BL-HUB-MOVEIN): `select cp.movein()::text` (counts only, AD82). Err = database unavailable (503).
    pub async fn movein(&self) -> Result<Option<Value>, String> {
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = c.query_one("select cp.movein()::text", &[]).await.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(8), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
    /// awam K11.1 LV-13: the AD85 doors, read only. The answer is {schema, text, sha256, sha512}: `text` is EXACTLY what the database hashed (card, alerts, ledger checkpoint with its growth proof, benchmark, footer), of one moment. Err = database unavailable (503).
    pub async fn keycopy(&self, call: &crate::keycopy::Call) -> Result<Option<Value>, String> {
        use crate::keycopy::Call;
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = match call {
                Call::Card { seen } => c.query_one("select cp.key_copy_card($1::int8)::text", &[seen]).await,
                Call::AsOf { days_back } => c.query_one("select cp.key_copy_past($1::int4)::text", &[days_back]).await,
                // the security@anexomail.com folder (SQL E283), the newest 50 notices; one envelope {schema, text, sha256, sha512}
                Call::Mailbox => c.query_one("select public.attach_vault_security_box283(50)::text", &[]).await,
            }.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(9), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
    /// awam K11.3.C: the two AD87 doors. Ok(None) = the database does not know this door; Err = database unavailable (503).
    pub async fn deck(&self, call: &crate::deck::Call) -> Result<Option<Value>, String> {
        use crate::deck::Call;
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = match call {
                Call::Read { door } => c.query_one("select cp.hub_deck_read($1::text)::text", &[door]).await,
                Call::Write { door, args, change, dry, employee } => c.query_one("select cp.hub_deck_write($1::text, $2::text, $3::text::jsonb, $4::text::uuid, $5::boolean)::text", &[employee, door, args, change, dry]).await,
            }.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(8), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
    /// Phase 1m-4 B9: `select cp.census($1)::text` (counts only). Ok(None) = the function refused the limits (null); Err = database unavailable (503, never a made-up number).
    pub async fn census(&self, limits: &Value) -> Result<Option<Value>, String> {
        let arg = limits.to_string();
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = c.query_one("select cp.census($1::text::jsonb)::text", &[&arg]).await.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(8), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
    /// Phase 1m Z4b B13: ONE of cp.consent_push / cp.consent_cancel / cp.consent_poll (the only consent doors cp_lookup may run; it has no right to decide). Ok(None) = the database refused (null); Err = database unavailable (503).
    pub async fn consent(&self, call: &crate::consent::Call) -> Result<Option<Value>, String> {
        use crate::consent::Call;
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = match call {
                Call::Push { consent, company, case_ref, scope, reason } => c.query_one("select cp.consent_push($1::text::uuid, $2::text, $3::text, $4::text, $5::text)::text", &[consent, company, case_ref, scope, reason]).await,
                Call::Cancel { consent } => c.query_one("select cp.consent_cancel($1::text::uuid)::text", &[consent]).await,
                Call::Poll { consents } => c.query_one("select cp.consent_poll($1::text[]::uuid[])::text", &[consents]).await,
            }.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(8), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
    /// Phase 1m B13 Z4c-2: ONE of the AD41 customer doors (cp.consent_inbox_for / cp.consent_stepup_issue / cp.consent_decide_bound / cp.consent_revoke_bound), run as role cp_consent_customer (the Pg of this struct is built with that role's url). Ok(None) = the database refused (null); Err = database unavailable (503).
    pub async fn customer(&self, call: &crate::customer::Call) -> Result<Option<Value>, String> {
        use crate::customer::Call;
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = match call {
                Call::Inbox { org, user } => c.query_one("select cp.consent_inbox_for($1::text::uuid, $2::text::uuid)::text", &[org, user]).await,
                Call::Issue { consent, user, purpose, nonce } => c.query_one("select cp.consent_stepup_issue($1::text::uuid, $2::text::uuid, $3::text, decode($4::text, 'hex'))::text", &[consent, user, purpose, nonce]).await,
                Call::Decide { stepup, user, decision, digest } => c.query_one("select cp.consent_decide_bound($1::text::uuid, $2::text::uuid, $3::text, $4::text)::text", &[stepup, user, decision, digest]).await,
                Call::Revoke { stepup, user, digest } => c.query_one("select cp.consent_revoke_bound($1::text::uuid, $2::text::uuid, $3::text)::text", &[stepup, user, digest]).await,
            }.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(8), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
    /// Phase 1m B13 T4e: `select cp.tenant_info($1)::text` (AD31): {exists, name}. Never cached: a deleted company must show at once. Err = database unavailable (503, never a made-up name).
    pub async fn tenant(&self, tenant: &str) -> Result<Option<Value>, String> {
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = c.query_one("select cp.tenant_info($1::text::uuid)::text", &[&tenant]).await.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(5), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
    /// Phase 1m B13 T3b: `select cp.resolve_sender($1,$2,$3)::text` (AD31): a verdict word and, only for "resolved", a tenant UUID. Ok(None) = the function refused (null); Err = database unavailable (503, never a made-up verdict).
    pub async fn resolve(&self, domain: &str, local: &str, aligned: bool) -> Result<Option<Value>, String> {
        let c = tokio::time::timeout(Duration::from_secs(CONNECT_S), self.client()).await.map_err(|_| "database timeout (connect)".to_string())??;
        let work = async {
            let r = c.query_one("select cp.resolve_sender($1::text, $2::text, $3::boolean)::text", &[&domain, &local, &aligned]).await.map_err(|e| e.to_string())?;
            let t: Option<String> = r.get(0);
            match t { None => Ok(None), Some(s) => serde_json::from_str(&s).map(Some).map_err(|e| e.to_string()) }
        };
        tokio::time::timeout(Duration::from_secs(5), work).await.map_err(|_| "database timeout (query)".to_string())?
    }
}
