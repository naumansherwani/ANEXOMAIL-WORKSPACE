import { MailKeyScreen, type MailKeyPolicy } from "@/components/app/mailkey/MailKeyCards";

/**
 * Business Max ONLY (his word 22 Dec 2026 19:40: the codes of the two packages are never mixed). The words and the policy of THIS package live here and nowhere
 * else; the numbers equal SQL E261 pqc_policy_max261 (answer life 30 seconds, advised strength highest, 100 history lines). Colours: the sapphire skin.
 */
export const MAX_MAIL_KEY: MailKeyPolicy & { answerLifeS: 30 } = {
  testId: "max-mail-key",
  eyebrow: "Settings · Mail security · Business Max",
  lead: "One key per mailbox, at the strongest setting. Senders use it to lock mail so that only this mailbox can open it, even against a quantum computer of the future. Your private key never leaves your device.",
  advised: "highest",
  advisedLine: "Advised for your company: Highest (ML-DSA-87 with ML-KEM-1024), the strongest setting the standard defines.",
  answerLifeS: 30,
  answerLifeWords: "30 seconds, then the sender must ask again",
  historyWords: "The last 100 changes are shown.",
};

export function MaxMailKey() {
  return <MailKeyScreen policy={MAX_MAIL_KEY} />;
}
