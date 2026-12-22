import { expect, test } from "bun:test";
import { NOT_AVAILABLE_WORDS, plainServerMessage } from "./api";
test("audit 22 Dec: an internal 'door is not here' answer never shows its internal words to a customer", () => {
  expect(plainServerMessage("procedure_not_in_rust", "org.x Rust pe define nahi hai.")).toBe(NOT_AVAILABLE_WORDS);
  expect(plainServerMessage("unknown_proc", "x")).toBe(NOT_AVAILABLE_WORDS);
  expect(plainServerMessage("seat_full", "Your plan is full.")).toBe("Your plan is full.");
  expect(plainServerMessage(undefined, "")).toBe("Something went wrong. Please try again.");
});
