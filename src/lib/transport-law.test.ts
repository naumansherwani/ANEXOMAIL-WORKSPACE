// His 24 Dec 2026 20:08 PKT word (transport road law, SQL E275): WebTransport primary, HTTP/3 fallback, HTTP/2 only where UDP is blocked,
// high security on every road, and the fallback never on the footer. These tests keep the site and the database law equal.
import { describe, expect, test } from "bun:test";
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";

const footerSrc = readFileSync("src/components/site/SiteFooter.tsx", "utf8");
const e275 = readFileSync("docs/cursor-work/sql/E275_transport_road_law.sql", "utf8");

function footerStack(): Array<[string, string]> {
  const out: Array<[string, string]> = [];
  const re = /\{\s*where:\s*"([^"]+)",\s*what:\s*"([^"]+)"/g;
  for (let m = re.exec(footerSrc); m; m = re.exec(footerSrc)) out.push([m[1], m[2]]);
  return out;
}

function e275Footer(): Array<[string, string]> {
  const out: Array<[string, string]> = [];
  const re = /\((\d+),\s+'([^']+)',\s+'([^']+)',\s+'([a-z_]+)'\)/g;
  for (let m = re.exec(e275); m; m = re.exec(e275)) out.push([m[2], m[3]]);
  return out;
}

// E276 (his 24 Dec 2026 20:47 word) pins footer line 2 through the E275 door; the live footer = E275 rows with the E276 pin on top.
const e276 = readFileSync("docs/cursor-work/sql/E276_footer_engine_line_webtransport.sql", "utf8");
const e279 = readFileSync("docs/cursor-work/sql/E279_attach_road_all_seal.sql", "utf8");
const e280 = readFileSync("docs/cursor-work/sql/E280_footer_versions_law.sql", "utf8");
function lawFooter(): Array<[string, string]> {
  const rows = e275Footer();
  const pin = /select 2, '([^']+)', '([^']+)',/.exec(e276);
  if (pin) rows[1] = [pin[1], pin[2]];
  // E279 (his 25 Dec 2026 07:37 word) writes his thirteen lines through the same E275 door: when present, that list IS the footer law
  // the newest footer version wins: E280 (his 09:10 word) when present, then E279 (his 07:37 word)
  const block = /footer_lines280\(\)[\s\S]*?values\s*([\s\S]*?)\n\$f\$;/.exec(e280) ?? /attach_footer_lines279\(\)[\s\S]*?values\s*([\s\S]*?)\n\$f\$;/.exec(e279);
  if (block) {
    const out: Array<[string, string]> = [];
    const re = /\(\d+, '((?:[^']|'')+)', '((?:[^']|'')+)', '[a-z_]+'\)/g;
    for (let m = re.exec(block[1]); m; m = re.exec(block[1])) out.push([m[1].replace(/''/g, "'"), m[2].replace(/''/g, "'")]);
    if (out.length) return out;
  }
  return rows;
}

function walk(dir: string, acc: string[] = []): string[] {
  for (const name of readdirSync(dir)) {
    const p = join(dir, name);
    if (statSync(p).isDirectory()) walk(p, acc);
    else if (/\.(ts|tsx)$/.test(name) && !/\.test\.tsx?$/.test(name)) acc.push(p);
  }
  return acc;
}

describe("transport road law (E275)", () => {
  test("the footer of the site and the footer rows of E275 are word for word equal", () => {
    const site = footerStack();
    expect(site.length).toBe(13);
    expect(lawFooter()).toEqual(site);
  });

  test("E276: the Backend Engine line says WebTransport primary, HTTP/3 fallback, on the footer and the sign-in panel", () => {
    const line = "Rust + Tokio + Axum engine · WebTransport primary, HTTP/3 fallback";
    expect(footerStack()[1]).toEqual(["Backend Engine", line]);
    expect(readFileSync("src/components/site/AuthCinema.tsx", "utf8")).toContain(`"${line}"`);
    expect(e276).toContain(`'${line}'`);
  });

  test("the HTTP/2 fallback is never written on the footer", () => {
    expect(/http\/2|http2|http\/1\.1/i.test(footerSrc)).toBe(false);
  });

  test("E275 keeps the road order and the security of every road", () => {
    expect(e275).toContain("('webtransport',   1,  'udp', true,  'primary'");
    expect(e275).toContain("('http3',          2,  'udp', true,  'webtransport_missing'");
    expect(e275).toContain("('http2',          3,  'tcp', true,  'udp_blocked'");
    expect(e275).toContain("constraint transport_roads275_security check (tls_min = '1.3' and cipher = 'TLS_AES_256_GCM_SHA384' and kx_first = 'X25519MLKEM768')");
    expect(e275).toContain("('websocket',      92, 'tcp', false, 'never'");
  });

  test("no site code opens a WebSocket", () => {
    const hits = walk("src").filter((f) => /new\s+WebSocket\s*\(|wss:\/\//.test(readFileSync(f, "utf8")));
    expect(hits).toEqual([]);
  });
});
