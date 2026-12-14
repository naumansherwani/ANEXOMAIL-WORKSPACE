import { describe, expect, test } from "bun:test";
import { anexomailAddress, companyAddress, signInBoxIsCompany, signInBoxText, signInName } from "./anexomail-address";

// S5 TWO-ID (SQL E242): the sign-in box. @anexomail.com stays printed by default; a whole company address may be typed instead.
describe("company address shape (equal to the Rust and SQL rule)", () => {
  test("accepts a whole company address, case folded", () => {
    expect(companyAddress("  Ali@Example.COM ")).toBe("ali@example.com");
    expect(companyAddress("a.b-c_d@mail.example.co.uk")).toBe("a.b-c_d@mail.example.co.uk");
  });
  test("refuses a bare name, @anexomail.com and malformed text", () => {
    for (const bad of ["ali", "ali@anexomail.com", "ali@mail.anexomail.com", "a@b@c.com", "-ali@example.com", "ali-@example.com", "ali@localhost", "ali@-x.com",
      "ali@x-.com", "a li@example.com", "ali@exa_mple.com", "@example.com", "ali@", "", "ali@example..com"]) {
      expect(companyAddress(bad)).toBeNull();
    }
    expect(companyAddress(`${"a".repeat(65)}@example.com`)).toBeNull();
  });
});

describe("the sign-in box", () => {
  test("a bare name stays a name and the suffix stays printed", () => {
    expect(signInBoxText("Pro.Buyer")).toBe("pro.buyer");
    expect(signInBoxIsCompany(signInBoxText("Pro.Buyer"))).toBe(false);
  });
  test("typing @ keeps the whole text, so the suffix can be replaced by a company domain", () => {
    expect(signInBoxText("ali@")).toBe("ali@");
    expect(signInBoxText("Ali@Exam ple.com")).toBe("ali@example.com");
    expect(signInBoxIsCompany("ali@")).toBe(true);
  });
  test("a complete @anexomail.com address folds back to the name (the printed suffix returns)", () => {
    expect(signInBoxText("ali@anexomail.com")).toBe("ali");
    expect(signInBoxText("ali@anexomail.co")).toBe("ali@anexomail.co");
  });
  test("a second @ and odd characters are dropped", () => {
    expect(signInBoxText("a!li@ex@ample.com")).toBe("ali@example.com");
  });
});

describe("the name the doors are asked with", () => {
  test("a bare name is name@anexomail.com (the old rule, unchanged)", () => {
    expect(signInName("pro.buyer")).toEqual({ kind: "anexomail", address: "pro.buyer@anexomail.com" });
    expect(signInName("pro.buyer@anexomail.com")).toEqual({ kind: "anexomail", address: anexomailAddress("pro.buyer") });
  });
  test("a whole company address is sent as it is", () => {
    expect(signInName("Ali@Example.com")).toEqual({ kind: "company", address: "ali@example.com" });
  });
  test("an unfinished company address is never turned into another account's name", () => {
    expect(signInName("ali@")).toEqual({ kind: "unfinished" });
    expect(signInName("ali@example")).toEqual({ kind: "unfinished" });
  });
  test("nothing typed", () => {
    expect(signInName("   ")).toEqual({ kind: "empty" });
  });
});
