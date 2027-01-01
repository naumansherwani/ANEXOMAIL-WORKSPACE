import { BrandSpinner } from "@/components/state/BrandLoader";
import { PASSWORD_RULE } from "@/lib/password-rule";
import { changePassword as changePasswordDoor, recoveryState, saveRecoveryInbox, updateProfile } from "@/lib/account-doors";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { createFileRoute } from "@tanstack/react-router";
import { useEffect, useState } from "react";
import { Camera, Eye, EyeOff, KeyRound, Laptop, Trash2 } from "lucide-react";

import { ListSkeleton } from "@/components/state/Skeletons";
import { ErrorState, StateBlock } from "@/components/state/StateBlock";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { ApiError } from "@/lib/api";
import { rpc } from "@/lib/rpc";
import { boundMark, browserName, sessionEndErrorText, sessionLooksLikeServer, sessionMeta, sessionTitle, trustMark, trustSummary, type DeviceSession } from "@/lib/account-sessions-pure";
import { useAuth } from "@/lib/auth";
import { notify } from "@/lib/notify";
import { exportErrorMessage, startExport } from "@/lib/account-export";
import { enrolPasskey, PASSKEY_STATUS_KEY, regenerateRecoveryCodes, usePasskeyStatus } from "@/lib/passkey";
import { RecoveryCodesPanel } from "@/components/app/security/RecoveryCodesPanel";
import { SignInNamesSection } from "@/components/app/account/SignInNames";
import { TrustedDevicesLine } from "@/components/app/account/TrustedDevicesLine";
import { ProfilePhotoDialog } from "@/components/app/account/ProfilePhotoDialog";
import { ProfileHero } from "@/components/app/account/ProfileHero";
import { signalAcceptedPasskeys } from "@/lib/passkey-signal";

export const Route = createFileRoute("/app/account")({
  head: () => ({
    meta: [
      { title: "Account & sessions — ANEXOMAIL Workspace" },
      {
        name: "description",
        content:
          "Review the devices signed in to your ANEXOMAIL account, end sessions and manage your passkeys and password.",
      },
      { property: "og:title", content: "Account & sessions — ANEXOMAIL Workspace" },
      {
        property: "og:description",
        content: "Devices, sessions, passkeys and password for your account.",
      },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary_large_image" },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: AccountPage,
});

type DeletionState = {
  scheduled: boolean;
  scheduled_for?: string;
  days_left?: number;
  blockers: { code: string; message: string }[];
};

/** Server sends short codes (ApiError.message); turn the known ones into sentences. */
function deletionErrorText(error: unknown): string {
  // Rust sends {code, message}; the Bun fallback sends the code as the message.
  const raw = error instanceof ApiError && error.code ? error.code : error instanceof Error ? error.message : "";
  if (raw === "email_mismatch") return "That email doesn't match this account.";
  if (raw === "blocked") return "Resolve the items listed above first.";
  return raw || "Try again in a minute.";
}

function AccountPage() {
  const { session, refresh } = useAuth();
  const queryClient = useQueryClient();
  const [newCodes, setNewCodes] = useState<string[] | null>(null);
  const pkStatus = usePasskeyStatus();
  const [currentPassword, setCurrentPassword] = useState("");
  const [newPassword, setNewPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  const [passwordVisible, setPasswordVisible] = useState(false);
  const [displayName, setDisplayName] = useState("");
  const [photoOpen, setPhotoOpen] = useState(false);

  const [deleteConfirm, setDeleteConfirm] = useState("");

  const [recoveryKind, setRecoveryKind] = useState("gmail");
  const [recoveryProof, setRecoveryProof] = useState<string | null>(null); // null = no code asked yet
  const [recoveryEmail, setRecoveryEmail] = useState("");

  const sessions = useQuery<DeviceSession[], ApiError>({
    queryKey: ["auth", "sessions"],
    // AW-SIGNIN S1 (SQL E233): the Rust door lists the devices that are REALLY signed in; the browser names its own device.
    queryFn: () => rpc<DeviceSession[]>("session.list", { ua: browserName() }),
    retry: false,
  });

  const passkeys = useQuery<{ id: string; device_name: string; created_at: string; last_used_at: string | null; credential_id?: string | null }[], ApiError>({
    queryKey: ["auth", "passkeys"],
    queryFn: () =>
      rpc<{ id: string; device_name: string; created_at: string; last_used_at: string | null; credential_id?: string | null }[]>("auth.passkey.list", {}),
    retry: false,
  });

  // S5 TWO-ID: the passkey manager of this browser learns which passkeys the account still accepts, so a removed one is no longer offered
  // (WebAuthn Signal API; sent only when the server named every passkey, never an empty list)
  const accountId = session?.user.id ?? "";
  useEffect(() => {
    if (accountId && passkeys.data && passkeys.data.length > 0) void signalAcceptedPasskeys(accountId, passkeys.data.map((k) => k.credential_id));
  }, [accountId, passkeys.data]);

  const recovery = useQuery<{ set: boolean; kind: string | null; hint: string | null; sms_note: string }, ApiError>({
    queryKey: ["auth", "recovery"],
    queryFn: () => recoveryState(),
    retry: false,
  });

  const revoke = useMutation({
    // the Rust door ends the real sign-in session (the old path only stamped a row); no Bun fallback
    mutationFn: (id: string) => rpc<{ ok: boolean }>("session.end", { id }),
    onSuccess: () => {
      notify.done("Session revoked", "That device has been signed out.");
      void queryClient.invalidateQueries({ queryKey: ["auth", "sessions"] });
    },
    onError: (error: ApiError) =>
      notify.failed("Could not revoke that session", { description: sessionEndErrorText(error.code, error.message) }),
  });

  const visibleSessions = (sessions.data ?? []).filter((s) => !sessionLooksLikeServer(s));
  const trust = trustSummary(visibleSessions);

  // E24 — account deletion (request → 7-day wait → founder-run purge)
  const deletion = useQuery<DeletionState, ApiError>({
    queryKey: ["account-deletion", "state"],
    // E24: Rust /rpc/account.delete.state PRIMARY, Bun fallback.
    queryFn: () =>
      rpc<DeletionState>("account.delete.state"),
    retry: false,
  });

  const requestDeletion = useMutation({
    mutationFn: () =>
      rpc("account.delete.request", { confirm_email: deleteConfirm.trim() }),
    onSuccess: () => {
      setDeleteConfirm("");
      notify.done(
        "Deletion scheduled",
        "Your account will be deleted after the waiting period. You can cancel any time before then.",
      );
      void queryClient.invalidateQueries({ queryKey: ["account-deletion", "state"] });
    },
    onError: (error: ApiError) =>
      notify.failed("Could not schedule deletion", { description: deletionErrorText(error) }),
  });

  const cancelDeletion = useMutation({
    mutationFn: () =>
      rpc("account.delete.cancel", {}),
    onSuccess: () => {
      notify.done("Deletion cancelled", "Your account stays exactly as it is.");
      void queryClient.invalidateQueries({ queryKey: ["account-deletion", "state"] });
    },
    onError: (error: ApiError) =>
      notify.failed("Could not cancel deletion", { description: deletionErrorText(error) }),
  });

  const accountEmail = session?.user.email ?? "";
  const deletionBlocked = (deletion.data?.blockers.length ?? 0) > 0;
  const canRequestDeletion =
    !!accountEmail &&
    deleteConfirm.trim().toLowerCase() === accountEmail.toLowerCase() &&
    !deletionBlocked &&
    !requestDeletion.isPending;

  const changePassword = useMutation({
    mutationFn: async () => {
      if (newPassword !== confirmPassword) throw new Error("New passwords do not match.");
      // S3: the Rust door ends every OTHER sign-in session for real and writes the change on the sign-in ledger
      return changePasswordDoor(currentPassword, newPassword);
    },
    onSuccess: () => {
      setCurrentPassword("");
      setNewPassword("");
      setConfirmPassword("");
      notify.done("Password changed", "Other signed-in devices have been revoked.");
      void queryClient.invalidateQueries({ queryKey: ["auth", "sessions"] });
    },
    onError: (error: Error) => notify.failed("Password not changed", { description: error.message }),
  });

  return (
    <div className="min-h-0 flex-1 overflow-y-auto">
      <div className="mx-auto max-w-2xl space-y-ax-5 p-ax-4">
        <h2 className="ax-heading text-foreground">Profile &amp; sessions</h2>
        <section className="rounded-xl border border-border bg-card p-ax-4">
          <ProfileHero
            name={session?.user.display_name || session?.user.name || session?.user.email?.split("@")[0] || ""}
            address={session?.user.anexomail_address || session?.user.email || "—"}
            smallUrl={session?.user.avatar_url}
            version={session?.user.avatar_url ?? ""}
            onChangePhoto={() => setPhotoOpen(true)}
          />
          <p className="ax-caption mt-ax-2">Your mailbox address does not change when you add a photo. Colleagues in your company see your photo and designation.</p>
          <form
            className="mt-ax-4 space-y-ax-3"
            onSubmit={(event) => {
              event.preventDefault();
              const name = displayName.trim() || session?.user.display_name || session?.user.name || "";
              void updateProfile({ display_name: name })
                .then(() => {
                  notify.done("Profile saved", "Your display name is updated.");
                  void refresh();
                })
                .catch((error: unknown) =>
                  notify.failed("Profile not saved", {
                    description: error instanceof Error ? error.message : "Try again.",
                  }),
                );
            }}
          >
            <div className="space-y-1.5">
              <Label htmlFor="display-name">Display name</Label>
              <Input
                id="display-name"
                value={displayName}
                placeholder={session?.user.display_name || session?.user.name || "Your name"}
                onChange={(event) => setDisplayName(event.target.value)}
              />
            </div>
            <div className="space-y-1.5">
              <Label>Profile photo</Label>
              <div className="flex flex-wrap items-center gap-2">
                <Button type="button" variant="outline" className="min-h-11" data-ax-photo-open="" onClick={() => setPhotoOpen(true)}>
                  <Camera className="size-4" />
                  {session?.user.avatar_url ? "Change profile photo" : "Upload a photo"}
                </Button>
              </div>
              <p className="ax-caption">JPG, PNG or WebP. Made smaller on this device; the location data is removed. Optional.</p>
            </div>
            <Button type="submit">Save name</Button>
          </form>
        </section>

        <ProfilePhotoDialog
          open={photoOpen}
          onOpenChange={setPhotoOpen}
          name={session?.user.display_name || session?.user.name || session?.user.email?.split("@")[0] || ""}
          avatarUrl={session?.user.avatar_url}
          onSaved={() => refresh()}
        />

        {session?.user.id ? <SignInNamesSection accountId={session.user.id} email={session.user.email} /> : null}

        <section className="rounded-xl border border-border bg-card p-ax-4">
          <h2 className="ax-label text-foreground">Security</h2>
          <div className="mt-ax-3 flex flex-wrap gap-ax-2">
            <Button
              variant="outline"
              className="ax-press"
              onClick={() =>
                void enrolPasskey()
                  .then((res) => {
                    void queryClient.invalidateQueries({ queryKey: ["auth", "passkeys"] });
                    void queryClient.invalidateQueries({ queryKey: PASSKEY_STATUS_KEY });
                    if (res.recovery_codes) setNewCodes(res.recovery_codes);
                    else notify.done("Passkey added", "You can now sign in without a password.");
                  })
                  .catch((error: unknown) => {
                    notify.failed("Passkey not added", {
                      description: error instanceof Error ? error.message : "Please try again.",
                    });
                  })
              }
            >
              <KeyRound className="size-4" />
              Add a passkey
            </Button>
            <Button
              variant="outline"
              className="ax-press"
              onClick={() =>
                void enrolPasskey(undefined, "platform")
                  .then((res) => {
                    void queryClient.invalidateQueries({ queryKey: ["auth", "passkeys"] });
                    void queryClient.invalidateQueries({ queryKey: PASSKEY_STATUS_KEY });
                    if (res.recovery_codes) setNewCodes(res.recovery_codes);
                    else notify.done("Passkey added", "You can now sign in without a password.");
                  })
                  .catch((error: unknown) => {
                    notify.failed("Passkey not added", {
                      description: error instanceof Error ? error.message : "Please try again.",
                    });
                  })
              }
            >
              <KeyRound className="size-4" />
              Add this device's fingerprint
            </Button>
          </div>
          {/* his 10 Nov 2026 law (docs/claude/AWAM-NO-2FA-10NOV.md): awam has NO 2FA, not even optional. The card file stays on disk, it is no longer mounted. */}
        </section>

        <section className="rounded-xl border border-border bg-card p-ax-4">
          <h2 className="ax-label text-foreground">Change password</h2>
          <p className="ax-caption mt-1">{PASSWORD_RULE} Other signed-in devices will be signed out.</p>
          <form className="mt-ax-3 space-y-ax-3" onSubmit={(event) => { event.preventDefault(); changePassword.mutate(); }}>
            <PasswordInput id="current-password" label="Current password" value={currentPassword} onChange={setCurrentPassword} visible={passwordVisible} />
            <PasswordInput id="new-password" label="New password" value={newPassword} onChange={setNewPassword} visible={passwordVisible} />
            <PasswordInput id="confirm-password" label="Confirm new password" value={confirmPassword} onChange={setConfirmPassword} visible={passwordVisible} />
            <div className="flex flex-wrap items-center justify-between gap-3">
              <Button type="button" variant="ghost" onClick={() => setPasswordVisible((value) => !value)}>
                {passwordVisible ? <EyeOff className="size-4" /> : <Eye className="size-4" />}
                {passwordVisible ? "Hide passwords" : "Show passwords"}
              </Button>
              <Button type="submit" disabled={changePassword.isPending || !currentPassword || !newPassword || !confirmPassword}>
                {changePassword.isPending && <BrandSpinner className="size-4" />}
                Update password
              </Button>
            </div>
          </form>
        </section>

        <section className="rounded-xl border border-border bg-card p-ax-4">
          <h2 className="ax-label text-foreground">Your data</h2>
          <p className="ax-caption mt-1">
            Download everything that is yours as one ZIP: all mail (.mbox), attachments, contacts (.csv and .vcf) and
            calendar (.ics). It is yours to keep or move — nothing is sent anywhere.
          </p>
          <Button
            variant="outline"
            className="ax-press mt-ax-3"
            data-testid="export-my-data"
            onClick={() =>
              void startExport()
                .then(() => notify.done("Export started", "Your download begins in a moment. Large mailboxes take longer."))
                .catch((error: unknown) => notify.failed("Export not started", { description: exportErrorMessage(error) }))
            }
          >
            Download my data
          </Button>
        </section>

        <section className="rounded-xl border border-border bg-card p-ax-4">
          <h2 className="ax-label text-foreground">Passkeys</h2>
          <p className="ax-caption mt-1">
            Face ID / Touch ID / Windows Hello, or your phone by QR code. Keep two (for example phone and laptop) so losing
            one never locks you out. Remove a passkey if its device is lost.
          </p>
          {pkStatus.data && !pkStatus.data.unknown ? (
            <p className="ax-caption mt-1 font-semibold text-foreground" data-testid="passkey-count">
              {pkStatus.data.count} of {pkStatus.data.target} passkeys · {pkStatus.data.codes_remaining} recovery codes left
            </p>
          ) : null}
          <div className="mt-ax-3">
            {passkeys.isLoading ? (
              <ListSkeleton rows={2} />
            ) : passkeys.error ? (
              <ErrorState body={passkeys.error.message} onRetry={() => void passkeys.refetch()} />
            ) : !passkeys.data?.length ? (
              <p className="ax-caption">No passkey on this account yet. Password still works.</p>
            ) : (
              <ul className="space-y-2">
                {passkeys.data.map((item) => (
                  <li
                    key={item.id}
                    className="flex items-center justify-between gap-3 rounded-lg border border-border px-3 py-2"
                  >
                    <span className="ax-caption truncate text-foreground">{item.device_name}</span>
                    <Button
                      variant="ghost"
                      size="sm"
                      onClick={() =>
                        void rpc("auth.passkey.delete", { id: item.id })
                          .then(() => {
                            notify.done("Passkey removed", "That device can no longer sign in with Face ID.");
                            void queryClient.invalidateQueries({ queryKey: ["auth", "passkeys"] });
                          })
                          .catch((error: unknown) =>
                            notify.failed("Could not remove passkey", {
                              description: error instanceof Error ? error.message : "Try again.",
                            }),
                          )
                      }
                    >
                      Remove
                    </Button>
                  </li>
                ))}
              </ul>
            )}
          </div>
          {pkStatus.data && !pkStatus.data.unknown && pkStatus.data.count > 0 ? (
            <div className="mt-ax-3 border-t border-border pt-ax-3">
              {newCodes ? (
                <RecoveryCodesPanel codes={newCodes} doneLabel="Done" onDone={() => { setNewCodes(null); void queryClient.invalidateQueries({ queryKey: PASSKEY_STATUS_KEY }); }} />
              ) : (
                <Button
                  variant="outline"
                  className="ax-press"
                  onClick={() =>
                    void regenerateRecoveryCodes()
                      .then((codes) => setNewCodes(codes))
                      .catch((error: unknown) =>
                        notify.failed("Could not create recovery codes", {
                          description: error instanceof Error ? error.message : "Try again.",
                        }),
                      )
                  }
                >
                  New recovery codes
                </Button>
              )}
              {!newCodes && <p className="ax-caption mt-1">Creating new codes cancels the old ones.</p>}
            </div>
          ) : null}
        </section>

        <section className="rounded-xl border border-border bg-card p-ax-4">
          <h2 className="ax-label text-foreground">Recovery account</h2>
          <p className="ax-caption mt-1">
            {recovery.data?.set
              ? `On file: ${recovery.data.hint} (${recovery.data.kind}). Reset links go there.`
              : "Add a Gmail, iCloud or other inbox you can open. Not Sign in with Apple."}
          </p>
          <p className="ax-caption mt-1">Recovery codes go to your recovery email. Text-message (SMS) recovery is planned, not available yet.</p>
          <form
            className="mt-ax-3 space-y-ax-3"
            onSubmit={(event) => {
              event.preventDefault();
              void saveRecoveryInbox(recoveryKind, recoveryEmail, recoveryProof ?? "")
                .then(() => {
                  notify.done("Recovery saved", "Password reset will go to that inbox.");
                  setRecoveryEmail("");
                  setRecoveryProof(null);
                  void queryClient.invalidateQueries({ queryKey: ["auth", "recovery"] });
                })
                .catch((error: unknown) => {
                  if (error instanceof ApiError && error.code === "code_needed") {
                    setRecoveryProof("");
                    return notify.info("We sent you a code", error.message);
                  }
                  if (error instanceof ApiError && error.code === "code_is_over") setRecoveryProof("");
                  notify.failed("Recovery not saved", {
                    description: error instanceof Error ? error.message : "Try again.",
                  });
                });
            }}
          >
            <div className="space-y-1.5">
              <Label htmlFor="recovery-kind">Kind</Label>
              <select
                id="recovery-kind"
                className="flex h-10 w-full rounded-md border border-border bg-background px-3 text-sm"
                value={recoveryKind}
                onChange={(event) => setRecoveryKind(event.target.value)}
              >
                <option value="gmail">Gmail</option>
                <option value="apple">Apple / iCloud email</option>
                <option value="outlook">Outlook</option>
                <option value="other_email">Other email</option>
              </select>
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="recovery-email">Recovery email</Label>
              <Input
                id="recovery-email"
                type="email"
                required
                value={recoveryEmail}
                onChange={(event) => {
                  setRecoveryEmail(event.target.value);
                  setRecoveryProof(null);
                }}
              />
            </div>
            {recoveryProof !== null && (
              <div className="space-y-1.5">
                <Label htmlFor="recovery-proof">Code from that inbox</Label>
                <Input id="recovery-proof" inputMode="numeric" autoComplete="one-time-code" maxLength={6} placeholder="6 digits" value={recoveryProof} onChange={(event) => setRecoveryProof(event.target.value.replace(/\D/g, ""))} />
                <p className="ax-caption">Leave it empty and press Save to get a new code.</p>
              </div>
            )}
            <Button type="submit">Save recovery</Button>
          </form>
        </section>

        <section>
          <h2 className="ax-label text-foreground">Devices</h2>
          <p className="ax-caption mt-1">
            Browsers that signed in. Revoke one and that device signs out. Server checks are not listed.
          </p>
          <TrustedDevicesLine devices={visibleSessions.length} trusted={trust?.trusted ?? null} currentUntrusted={trust?.currentUntrusted ?? false} loaded={!sessions.isPending && !sessions.error} />

          <div className="mt-ax-3">
            {sessions.isLoading ? (
              <ListSkeleton rows={3} />
            ) : sessions.error ? (
              <ErrorState
                title="Sessions didn't load"
                body={sessions.error.message}
                onRetry={() => void sessions.refetch()}
              />
            ) : !visibleSessions.length ? (
              <StateBlock title="No other devices" body="You're only signed in here." />
            ) : (
              <ul className="ax-stagger divide-y divide-border rounded-xl border border-border bg-card">
                {visibleSessions.map((s) => (
                  <li key={s.id} className="ax-in flex items-center gap-3 p-ax-3">
                    <Laptop className="size-4 shrink-0 text-steel" />
                    <div className="min-w-0">
                      <p className="ax-label truncate text-foreground">
                        {sessionTitle(s)}
                        {s.current && (
                          <span className="ml-2 rounded-full bg-cyan-accent/15 px-2 py-0.5 text-[10px] font-semibold text-cyan-accent">
                            This device
                          </span>
                        )}
                        {trustMark(s) && (
                          <span
                            className="ml-2 rounded-full bg-amber-500/15 px-2 py-0.5 text-[10px] font-semibold text-amber-500"
                            title="Not one of the trusted devices on your plan"
                            data-ax-untrusted
                          >
                            {trustMark(s)}
                          </span>
                        )}
                        {boundMark(s) && (
                          <span
                            className="ml-2 rounded-full bg-emerald-500/15 px-2 py-0.5 text-[10px] font-semibold text-emerald-500"
                            title="Only this device can keep this sign-in alive"
                            data-ax-bound
                          >
                            {boundMark(s)}
                          </span>
                        )}
                      </p>
                      <p className="ax-caption truncate">{sessionMeta(s)}</p>
                    </div>
                    {!s.current && (
                      <Button
                        variant="ghost"
                        className="ml-auto shrink-0"
                        disabled={revoke.isPending}
                        onClick={() => revoke.mutate(s.id)}
                      >
                        {revoke.isPending && revoke.variables === s.id && (
                          <BrandSpinner className="size-4" />
                        )}
                        Revoke
                      </Button>
                    )}
                  </li>
                ))}
              </ul>
            )}
          </div>
        </section>

        <section className="rounded-xl border border-destructive/40 p-ax-4">
          <h2 className="ax-label text-destructive">Delete account</h2>
          {deletion.isLoading ? (
            <div className="mt-ax-3">
              <ListSkeleton rows={1} />
            </div>
          ) : deletion.error ? (
            deletion.error.isNotImplemented ? (
              <p className="ax-caption mt-1">Account deletion isn't available on this server yet.</p>
            ) : (
              <div className="mt-ax-3">
                <ErrorState
                  title="Deletion status didn't load"
                  body={deletion.error.message}
                  onRetry={() => void deletion.refetch()}
                />
              </div>
            )
          ) : deletion.data?.scheduled ? (
            <div className="mt-1 space-y-ax-3">
              <p className="ax-caption">
                Your account is scheduled to be deleted on{" "}
                <strong className="text-foreground">
                  {deletion.data.scheduled_for
                    ? new Date(deletion.data.scheduled_for).toLocaleDateString(undefined, { dateStyle: "long" })
                    : "—"}
                </strong>
                {typeof deletion.data.days_left === "number" && ` (${deletion.data.days_left} day${deletion.data.days_left === 1 ? "" : "s"} left)`}
                . Until then everything works as usual and you can change your mind.
              </p>
              <Button
                type="button"
                variant="outline"
                disabled={cancelDeletion.isPending}
                onClick={() => cancelDeletion.mutate()}
              >
                {cancelDeletion.isPending && <BrandSpinner className="size-4" />}
                Cancel deletion
              </Button>
            </div>
          ) : (
            <div className="mt-1 space-y-ax-3">
              <p className="ax-caption">
                This permanently removes your sign-in, your @anexomail.com address and all mail and data in
                workspaces where you are the only member. There is a 7-day waiting period and you can cancel any
                time before it ends. After that it cannot be undone.
              </p>
              {deletionBlocked && (
                <ul className="list-disc space-y-1 pl-5 text-[13px] text-destructive">
                  {deletion.data?.blockers.map((b) => (
                    <li key={b.code}>{b.message}</li>
                  ))}
                </ul>
              )}
              <form
                className="space-y-ax-3"
                onSubmit={(event) => {
                  event.preventDefault();
                  if (canRequestDeletion) requestDeletion.mutate();
                }}
              >
                <div className="space-y-1.5">
                  <Label htmlFor="delete-confirm">
                    Type <strong>{accountEmail || "your email"}</strong> to confirm
                  </Label>
                  <Input
                    id="delete-confirm"
                    autoComplete="off"
                    value={deleteConfirm}
                    disabled={deletionBlocked}
                    onChange={(event) => setDeleteConfirm(event.target.value)}
                  />
                </div>
                <Button type="submit" variant="destructive" disabled={!canRequestDeletion}>
                  {requestDeletion.isPending ? (
                    <BrandSpinner className="size-4" />
                  ) : (
                    <Trash2 className="size-4" />
                  )}
                  Delete my account
                </Button>
              </form>
            </div>
          )}
        </section>
      </div>
    </div>
  );
}

function PasswordInput({ id, label, value, onChange, visible }: { id: string; label: string; value: string; onChange: (value: string) => void; visible: boolean }) {
  return (
    <div className="space-y-1.5">
      <Label htmlFor={id}>{label}</Label>
      <Input id={id} type={visible ? "text" : "password"} value={value} minLength={6} maxLength={15} required autoComplete={id === "current-password" ? "current-password" : "new-password"} onChange={(event) => onChange(event.target.value)} />
    </div>
  );
}

