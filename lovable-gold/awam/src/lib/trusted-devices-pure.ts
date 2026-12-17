/**
 * "1 of 2 trusted devices" on the Account page (O-68, demo approved 16 Dec 2026 07:29).
 * The count is the real number of devices signed in (the session list); the limit is the plan card number
 * (plan-surface.ts trustedDeviceLimit). Nothing is invented: no limit known = no line.
 */
export type TrustedDeviceLine = { count: string; note: string; over: boolean; ratio: number };

export function trustedDeviceLine(devices: number, limit: number | null, planName: string, currentUntrusted = false): TrustedDeviceLine | null {
  if (limit === null || !Number.isFinite(limit) || limit <= 0) return null;
  if (!Number.isFinite(devices) || devices < 0) return null;
  const n = Math.floor(devices);
  const over = n > limit;
  const full = n === limit;
  // O-71 (his 17 Dec 2026 word): THIS device is not one of the trusted devices. Sign-in is never refused; the page says how to trust it.
  const note = currentUntrusted
    ? "Remove one to trust this device. Until then it stays signed in for up to 12 hours."
    : over
    ? `Your ${planName} plan keeps up to ${limit} trusted devices. Revoke a device you no longer use.`
    : full
      ? `Your ${planName} plan keeps up to ${limit} trusted devices. To add another, revoke one first.`
      : `Your ${planName} plan keeps up to ${limit} trusted devices.`;
  return {
    count: `${n} of ${limit} trusted device${limit === 1 ? "" : "s"}`,
    note,
    over,
    ratio: Math.min(1, n / limit),
  };
}
