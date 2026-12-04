// Sandbox probe: sends the first flight of a real QUIC client (post-quantum key share)
// to PROBE_ADDR with server name PROBE_NAME. Run only by sandbox-proof.sh.
use std::{sync::Arc, time::Duration};
#[test]
#[ignore]
fn probe() {
    let (addr, name) = (std::env::var("PROBE_ADDR").unwrap(), std::env::var("PROBE_NAME").unwrap());
    let rt = tokio::runtime::Builder::new_current_thread().enable_all().build().unwrap();
    rt.block_on(async move {
        let provider = rustls::crypto::aws_lc_rs::default_provider();
        let mut cfg = rustls::ClientConfig::builder_with_provider(Arc::new(provider))
            .with_protocol_versions(&[&rustls::version::TLS13]).unwrap()
            .with_root_certificates(rustls::RootCertStore::empty()).with_no_client_auth();
        cfg.alpn_protocols = vec![b"h3".to_vec()];
        let q = quinn::crypto::rustls::QuicClientConfig::try_from(cfg).unwrap();
        let mut ep = quinn::Endpoint::client("0.0.0.0:0".parse().unwrap()).unwrap();
        ep.set_default_client_config(quinn::ClientConfig::new(Arc::new(q)));
        let c = ep.connect(addr.parse().unwrap(), &name).unwrap();
        let _ = tokio::time::timeout(Duration::from_millis(1500), c).await;
    });
}
