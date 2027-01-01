# AW-SIGNIN-ONE-BUTTON (order row 3c.3d-6, SIDE: AWAM, every package)

## His words, 1 Jan 2027 11:02
"saray test accounts ko bhi awam walay system pe le jao takay hum ko awam ka test bhi maloom hoga"; "passkey ko sirf click ke liye use kerna tha"; "seedha signin button khudi A hilne wala user ko page pe redirect karay"; "test account aur awam ko alag rakho"; "USER CONFUSED HOGA KE UPER PASSKEY BHI SIGN IN WALA KAAM KERTI HAI AUR SIGNIN BHI"; "TEST ACCOUNT KO HUM BINA PASSWORD KE USE KARAY GAY LEKIN YEH PASS BAANA PARAY GA"

| Line | What | File | In the code | State |
|---|---|---|---|---|
| SB-1 | One button works: Passkey. The line under it is no button; it says what happens | src/routes/auth.tsx | `data-testid="signin-state"` | in code |
| SB-2 | When the passkey was right the A moves by itself and the workspace opens | src/routes/auth.tsx | `setKeyStep("right")` | in code |
| SB-3 | The A moves without a cursor, so on a phone too; still for a person who wants no motion | src/styles.css | `.ax-a-slot.ax-a-go` | in code |
| SB-4 | A test account lives by the passkey rule of every customer | docs/cursor-work/sql/E301_test_account_way.sql | `return 'real'; end if; -- E301` | in code |
| SB-5 | The register keeps the test accounts apart; they pay nothing | docs/cursor-work/sql/E301_test_account_way.sql | `the lists stay apart` | in code |
| SB-6 | The engine asks the database whether a test account stands outside; it is no longer a fixed yes | server/rust/passkey_glue.rs | `"signin_mode269", json!({ "p_user": uid, "p_email": email })` | in code |

A test account without a passkey comes in once through Recover my account with its password and then makes its passkey, as a customer does.
