/** The pictures of the world. Vite gives each one a hashed address, so a browser keeps it for good. Nothing here is fetched until the engine asks for it. */
import cEve from "@/assets/world/c-eve.webp?url";
import cNight from "@/assets/world/c-night.webp?url";
import depthC from "@/assets/world/depth-c.webp?url";
import depthM from "@/assets/world/depth-m.webp?url";
import depthW from "@/assets/world/depth-w.webp?url";
import mMorn from "@/assets/world/m-morn.webp?url";
import mNight from "@/assets/world/m-night.webp?url";
import roadMorn from "@/assets/world/road-morn.webp?url";
import roadNight from "@/assets/world/road-night.webp?url";
import trainEveBlue from "@/assets/world/train-eve-blue.webp?url";
import trainEve from "@/assets/world/train-eve.webp?url";
import trainMornBlue from "@/assets/world/train-morn-blue.webp?url";
import trainMorn from "@/assets/world/train-morn.webp?url";
import trainNightBlue from "@/assets/world/train-night-blue.webp?url";
import trainNight from "@/assets/world/train-night.webp?url";
import trainNoonBlue from "@/assets/world/train-noon-blue.webp?url";
import trainNoon from "@/assets/world/train-noon.webp?url";
import wEve from "@/assets/world/w-eve.webp?url";
import wMorn from "@/assets/world/w-morn.webp?url";
import wNight from "@/assets/world/w-night.webp?url";
import wNoon from "@/assets/world/w-noon.webp?url";

export const PICTURES: Record<string, string> = {
  W_morn: wMorn,
  W_noon: wNoon,
  W_eve: wEve,
  W_night: wNight,
  C_eve: cEve,
  C_night: cNight,
  M_morn: mMorn,
  M_night: mNight,
};
export const DEPTH: Record<string, string> = { W: depthW, C: depthC, M: depthM };
export const RAIL: Record<string, Record<string, string>> = {
  red: { morn: trainMorn, noon: trainNoon, eve: trainEve, night: trainNight },
  blue: { morn: trainMornBlue, noon: trainNoonBlue, eve: trainEveBlue, night: trainNightBlue },
};
export const ROAD: Record<string, string> = { morn: roadMorn, night: roadNight };
