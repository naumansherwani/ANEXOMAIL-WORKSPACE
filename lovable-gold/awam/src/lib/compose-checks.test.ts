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
