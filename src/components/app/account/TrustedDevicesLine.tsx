import { useAuth } from "@/lib/auth";
import { surfaceFromSession, trustedDeviceLimit } from "@/lib/plan-surface";
import { trustedDeviceLine } from "@/lib/trusted-devices-pure";

/**
 * "1 of 2 trusted devices" in the Devices section (O-68, demo approved by his word 16 Dec 2026 07:29).
 * The count is the real number of devices listed below; the limit is the plan card number. No number known = no line.
 */
export function TrustedDevicesLine({
  devices,
  loaded,
  trusted = null,
  currentUntrusted = false,
}: {
  devices: number;
  loaded: boolean;
  /** O-71: how many listed devices the engine says are trusted (null = the engine does not say yet, the device count is used as before). */
  trusted?: number | null;
  currentUntrusted?: boolean;
}) {
  const { session, organisation } = useAuth();
  const { billed, copyName } = surfaceFromSession(session?.user, organisation?.slug);
  if (!loaded || copyName === "Choose your plan") return null;
  const line = trustedDeviceLine(trusted ?? devices, trustedDeviceLimit(billed), copyName, currentUntrusted);
  if (!line) return null;
  return (
    <div className="mt-ax-3" data-testid="trusted-devices">
      <div className="flex items-center gap-3">
        <span className={`ax-label ${line.over || currentUntrusted ? "text-amber-500" : "text-foreground"}`}>{line.count}</span>
        <span className="h-1.5 w-28 overflow-hidden rounded-full bg-secondary" aria-hidden>
          <span
            className={`block h-full rounded-full ${line.over ? "bg-amber-500" : "bg-primary"}`}
            style={{ width: `${Math.round(line.ratio * 100)}%` }}
          />
        </span>
      </div>
      <p className="ax-caption mt-1.5">{line.note}</p>
    </div>
  );
}
