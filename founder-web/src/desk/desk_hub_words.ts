// His 28 Dec 2026 09:53 word (HUB LOGIN HAI LIVE PAGE MAIN DEKHO JAHAN JAHAN PE DESK KA WORD HAI USE KO ROOT SE KHATHAM KERO):
// the screen never says Desk. Names that come from the server (status labels, team names, record actors) pass through here before they are drawn.
export function hubWords(s: string): string {
  return s
    .replace(/\bAdmin Desk\b/g, "Resolution Hub")
    .replace(/\bthe Desk\b/g, "the Hub")
    .replace(/\bThe Desk\b/g, "The Hub")
    .replace(/\bDesk\b/g, "Hub")
    .replace(/\bdesk\b/g, "hub");
}
