/**
 * "1 of 2 trusted devices" on the Account page (O-68, demo approved 16 Dec 2026 07:29).
 * The count is the real number of devices signed in (the session list); the limit is the plan card number
 * (plan-surface.ts trustedDeviceLimit). Nothing is invented: no limit known = no line.
 */
export type TrustedDeviceLine = { count: string; note: string; over: boolean; ratio: number };

export function trustedDeviceLine(devices: number, limit: number | null, planName: string): TrustedDeviceLine | null {
  if (limit === null || !Number.isFinite(limit) || limit <= 0) return null;
  if (!Number.isFinite(devices) || devices < 0) return null;
  const n = Math.floor(devices);
  const over = n > limit;
  const full = n === limit;
  const note = over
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
