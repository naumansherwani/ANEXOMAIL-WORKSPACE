import { MailKeyScreen, type MailKeyPolicy } from "@/components/app/mailkey/MailKeyCards";

/**
 * Business Premium ONLY (his word 22 Dec 2026 19:40: the codes of the two packages are never mixed). The words and the policy of THIS package live here and nowhere
 * else; the numbers equal SQL E261 pqc_policy_premium261 (answer life 120 seconds, advised strength standard, 20 history lines). Colours: the Carbon and Copper skin.
 */
export const PREMIUM_MAIL_KEY: MailKeyPolicy & { answerLifeS: 120 } = {
  testId: "premium-mail-key",
  eyebrow: "Settings · Mail security · Business Premium",
  lead: "One key per mailbox. Senders use it to lock mail so that only this mailbox can open it, even against a quantum computer of the future. Your private key never leaves your device.",
  advised: "standard",
  advisedLine: "Advised for your company: Standard. It is fast on every device; Highest is there for the mailboxes that need it.",
  answerLifeS: 120,
  answerLifeWords: "2 minutes at most, then the sender must ask again",
  historyWords: "The last 20 changes are shown.",
};

export function PremiumMailKey() {
  return <MailKeyScreen policy={PREMIUM_MAIL_KEY} />;
}
