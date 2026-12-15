import { describe, expect, test } from "bun:test";
import { existingMailFrom } from "./domains";

describe("existing mail on a domain (from the server's own-resolver lookup)", () => {
  test("another provider's MX and SPF are found, our own are ignored", () => {
    const r = existingMailFrom({ ok: true, mx: ["10 aspmx.l.google.com."], txt: ['"v=spf1 include:_spf.google.com ~all"'] });
    expect(r?.provider).toBe("Google Workspace");
    expect(r?.mx).toEqual(["aspmx.l.google.com"]);
    expect(r?.spf).toBe("v=spf1 include:_spf.google.com ~all");
    expect(existingMailFrom({ ok: true, mx: ["10 mail.anexomail.com"], txt: ["v=spf1 a:mail.anexomail.com ~all"] })).toBeNull();
    expect(existingMailFrom(null)).toBeNull();
  });
});
