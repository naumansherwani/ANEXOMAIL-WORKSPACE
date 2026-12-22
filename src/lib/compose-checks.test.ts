import { describe, expect, test } from "bun:test";
import { forgotAttachment } from "./compose-checks";

describe("forgotten attachment reminder", () => {
  test("words say attached, no file", () => {
    expect(forgotAttachment("Please find attached the invoice", 0)).toBe(true);
    expect(forgotAttachment("The report is in the attachment.", 0)).toBe(true);
  });
  test("a file is there, or the word is only in the quoted mail", () => {
    expect(forgotAttachment("See attached", 1)).toBe(false);
    expect(forgotAttachment("Thanks!\n> see attached", 0)).toBe(false);
    expect(forgotAttachment("I am attaching great value to this", 0)).toBe(true);
    expect(forgotAttachment("Meeting at 5", 0)).toBe(false);
  });
});

import { recipientsOf, outsideRecipients, lookalikeOf, stripNotes, hasNotes } from "./compose-checks";
describe("his 02:18 list: recipients, outside, look-alike, notes", () => {
  test("recipients and outside", () => {
    const r = recipientsOf("Ali <ali@acme.com>, sara@acme.com", "x@gmail.com;", "ali@acme.com");
    expect(r).toEqual(["ali@acme.com", "sara@acme.com", "x@gmail.com"]);
    expect(outsideRecipients(r, "acme.com")).toEqual(["x@gmail.com"]);
  });
  test("look-alike domains are named, real ones are not", () => {
    expect(lookalikeOf("anexornail.com", ["anexomail.com"])).toBe("anexomail.com");
    expect(lookalikeOf("anexomai1.com", ["anexomail.com"])).toBe("anexomail.com");
    expect(lookalikeOf("paypa1.com", ["paypal.com"])).toBe("paypal.com");
    expect(lookalikeOf("anexomail.com", ["anexomail.com"])).toBeNull();
    expect(lookalikeOf("gmail.com", ["anexomail.com"])).toBeNull();
  });
  test("notes never leave", () => {
    const t = "Hi team\n[[note: check price with Sara]]\nThanks";
    expect(hasNotes(t)).toBe(true);
    expect(stripNotes(t)).toBe("Hi team\n\nThanks");
  });
});
