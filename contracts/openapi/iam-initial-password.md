# IAM initial password contract

Verified from AuthenticationController, InitialPasswordService and MfaChallengeTokens.
Login `/iam/api/auth/login` may return HTTP 200 with
`authenticationStatus=PASSWORD_CHANGE_REQUIRED`, `mfaChallengeToken`,
`challengeExpiresAt` and `availableMethods=[PASSWORD_CHANGE]`. It is a pending
challenge, not an access/refresh token or authenticated session.

`POST /iam/api/auth/initial-password` accepts only `{challengeToken, newPassword}`
without Bearer authorization. 204 means password changed and all pending/existing
sessions revoked. Login again with the new password. 400 covers password policy
and PASSWORD_UNCHANGED; 401 covers an expired/invalid/used challenge.

Mobile holds the challenge/draft only in the login screen's memory, preserves
failed drafts, clears them on success/cancel/disposal, and never bypasses MFA or
the BUSINESS_OWNER product gate.
