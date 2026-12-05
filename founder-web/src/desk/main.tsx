import { createRoot } from "react-dom/client";
import "../styles.css";
import "../ui.css";
import "../cinema.css";
import "../tailwind.css";
import "../dx.css";
import { DeskApp } from "./DeskPages";
import { bootTransfer } from "./desk_key_transfer";

bootTransfer();   // BL-R3A0-MIGRATE MIG-4: a one-time key transfer link is taken out of the address bar before anything is drawn

createRoot(document.getElementById("root") as HTMLElement).render(<DeskApp />);
