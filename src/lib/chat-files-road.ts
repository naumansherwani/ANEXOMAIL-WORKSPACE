// P7.1 (P7 wave D): the two roads a file chunk can take, both Rust (Tokio) on the server, and the plain words the screen shows.
// No technology word on the screen (his law); the road name is kept for the database line (file.transfer.mark).
export type FileRoad = "webtransport" | "http3" | "offline";

export function fileRoadWords(road: FileRoad): string {
  if (road === "offline") return "Paused. It carries on when you are back online.";
  return "Sending your file";
}

export function fileRoadChip(road: FileRoad): string {
  if (road === "offline") return "Offline";
  return road === "webtransport" ? "Live" : "Sending";
}
