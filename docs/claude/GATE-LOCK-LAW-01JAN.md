# GATE LOCK LAW, THREE LEVELS (his 1 Jan 2027 01:47 word, STANDING)
His words:
> YEH TALA ITNA 3 TRIPPLE LEVEL HARD KERO TUMSE HER COMMIT KA HISAB LE AUR YEH JO TUMNE BANNDED COUNTRIES ADD KIYE HAIN YEH IS PE HARD LOCK LAGAO
> DUSRA CLOCK KE BUGS JA KE DEKHO EK EK BUTTON JA KE DEKHO SNOW WALA CHAL RAHA HOON SNOW FLAKES BANDH NAHI HOTA HAI PEHLE WALA SNOW NAYURAL THA US KO HI WAPIS LEKE AAO

| Level | When | What it does | File |
|---|---|---|---|
| 1 | before a commit | the gate reads the staged files; without 0 fail nothing is committed | .githooks/pre-commit |
| 2 | on the commit | the commit carries a seal made of its own files and of the gate file that approved them; files the gate did not approve get no seal and no commit | .githooks/commit-msg |
| 3 | before it leaves | every commit since the lock is worked out again; one without its right seal and nothing is pushed | .githooks/pre-push |
| server | before an install | pull.sh works the seals out once more; one missing and nothing on the server is changed | docs/cursor-work/server/pull.sh |

The account of every commit: `bash docs/cursor-work/server/gate-lock.sh hisab`.
What the seal is: a proof that the committed files are the approved files. It holds no secret, so it guards against a forgotten or skipped gate, not against somebody who rewrites the gate itself; a changed gate file shows in the commit and changes the seal.
